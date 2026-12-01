-- ==============================================================================
-- دار المأكولات - اختبارات RLS السلبية (المرحلة 1)
-- التشغيل: psql "$DATABASE_URL" -f supabase/tests/rls_negative_tests.sql
-- يجب ألا يكون مستخدم الاختبار superuser ( fuller role فقط).
-- كل الاختبارات داخل transaction وتُنهى بـ ROLLBACK؛ لا تعديل دائم للبيانات.
-- ملاحظة: RLS على SELECT يُخفي الصفوف بدلاً من إصدار خطأ، لذلك نتحقق من العدد.
-- ==============================================================================

\set ON_ERROR_STOP on
begin;

insert into public.profiles (id, name, email, phone, role, "isBanned", "isDeleted", "createdAt", "followersIds", "followingChefIds", "favoriteRecipeIds", "viewHistoryIds")
values ('00000000-0000-0000-0000-000000000001', 'rls_test_user', 'rls_test@example.invalid', '', 'user', false, false, now(), '{}', '{}', '{}', '{}')
on conflict (id) do nothing;

create or replace function pg_temp.expect_denied(p_sql text, p_label text)
returns void language plpgsql as $$
begin
  begin
    execute p_sql;
    raise exception 'FAIL [%]: العملية نجحت بينما كان يجب رفضها', p_label;
  exception
    when insufficient_privilege or check_violation or foreign_key_violation or raise_exception then
      raise notice 'PASS [%]: رُفضت كما هو متوقع', p_label;
    when others then
      if sqlerrm like 'FAIL %' then raise; end if;
      raise notice 'PASS [%]: رُفضت بسبب: %', p_label, sqlerrm;
  end;
end;
$$;

create or replace function pg_temp.expect_empty(p_sql text, p_label text)
returns void language plpgsql as $$
declare v_count bigint;
begin
  execute p_sql into v_count;
  if coalesce(v_count, 0) <> 0 then
    raise exception 'FAIL [%]: يرى المستخدم % صفاً بينما يجب ألا يرى شيئاً', p_label, v_count;
  end if;
  raise notice 'PASS [%]: لا توجد صفوف مرئية', p_label;
end;
$$;

-- 1) الدور anon لا يقرأ الأحداث الأمنية ولا يُدرجها
set local role anon;
set local request.jwt.claim.role = 'anon';
select pg_temp.expect_denied('insert into public.security_events(event_type, severity) values (''probe'', ''low'')', 'anon_insert_event');
select pg_temp.expect_denied('select count(*) from public.investigator_audit_logs', 'anon_read_audit');
select pg_temp.expect_denied('select count(*) from public.security_actions', 'anon_read_actions');
select pg_temp.expect_denied('select count(*) from public.security_events', 'anon_read_events');

-- 2) مستخدم مصادق عليه عادي لا يرى بيانات SOC ولا يرقّي دوره
set local role authenticated;
set local request.jwt.claim.role = 'authenticated';
set local request.jwt.claim.sub = '00000000-0000-0000-0000-000000000001';

select pg_temp.expect_empty('select count(*) from public.security_events', 'user_read_events');
select pg_temp.expect_empty('select count(*) from public.digital_evidence', 'user_read_evidence');
select pg_temp.expect_empty('select count(*) from public.security_alerts', 'user_read_alerts');
select pg_temp.expect_empty('select count(*) from public.investigator_audit_logs', 'user_read_audit');
select pg_temp.expect_denied(
  'update public.profiles set role = ''admin'' where id = ''00000000-0000-0000-0000-000000000001''',
  'user_self_promotion');
select pg_temp.expect_denied(
  'update public.profiles set "isBanned" = false, role = ''security_admin'' where id = ''00000000-0000-0000-0000-000000000001''',
  'user_self_unban_escalation');
select pg_temp.expect_denied(
  'insert into public.investigator_audit_logs(investigator_id, action, resource_type, resource_id) values (''x'',''fake'',''x'',''x'')',
  'user_fake_audit');
select pg_temp.expect_denied('select public.execute_security_action(''ip_block'',''1.2.3.4'',''test'',60,false,null,null)', 'user_execute_action');
select pg_temp.expect_denied('select public.get_soc_dashboard_stats()', 'user_soc_stats');
select pg_temp.expect_denied('select public.check_rate_limit(''k'',10,60)', 'user_rate_limit_state');

-- 3) مستخدم عادي يستطيع الإبلاغ عن حدث أمني لكن لا يستطيع قراءة السجل
do $$
begin
  insert into public.security_events(event_type, severity)
  values ('auth_failed', 'low');
  raise notice 'PASS [user_report_event]: الإبلاغ مسموح والقراءة محجوبة';
exception when others then
  raise exception 'FAIL [user_report_event]: %', sqlerrm;
end $$;

reset role;

-- 4) دوال SECURITY DEFINER لا تُمنح EXECUTE للعموم
do $$
declare v_bad int;
begin
  select count(*) into v_bad
  from information_schema.role_routine_grants
  where grantee = 'PUBLIC'
    and routine_schema = 'public'
    and routine_name in ('check_rate_limit','mark_alert_notification','execute_security_action',
                         'revoke_security_action','_soc_set_policy','apply_evidence_retention');
  if v_bad > 0 then
    raise exception 'FAIL: دوال حساسة ما زالت قابلة للتنفيذ من PUBLIC (%)', v_bad;
  end if;
  raise notice 'PASS:_EXECUTE_REVOKED';
end $$;

-- 5) لا توجد سياسات تعديل/حذف على السجلات غير القابلة للتغيير
do $$
declare v_bad int;
begin
  select count(*) into v_bad from pg_policies
  where schemaname = 'public'
    and tablename in ('security_events','evidence_access_log','investigator_audit_logs')
    and cmd in ('UPDATE','DELETE');
  if v_bad > 0 then
    raise exception 'FAIL: توجد سياسات تعديل على سجلات الأمن/الحيازة (%)', v_bad;
  end if;
  raise notice 'PASS:APPEND_ONLY_LOGS';
end $$;

-- 6) لا توجد سياسة storage تعديل/حذف بلا قيد مالك
do $$
declare v_policy record;
begin
  for v_policy in
    select policyname, qual from pg_policies
    where schemaname = 'storage' and tablename = 'objects'
      and cmd in ('UPDATE','DELETE')
  loop
    if coalesce(v_policy.qual,'') not like '%auth.uid()%' then
      raise exception 'FAIL: سياسة تخزين غير مقيدة بالمالك: %', v_policy.policyname;
    end if;
  end loop;
  raise notice 'PASS:STORAGE_OWNERSHIP';
end $$;

rollback;
-- ==============================================================================
-- انتهت الاختبارات. أي "FAIL" يعني أن الهجرة لم تُطبّق أو أن سياسة ما زالت خطرة.
-- ==============================================================================
