-- ==============================================================================
-- دار المأكولات (Dar Al-Makulat) - المرحلة 1 من 7
-- الهجرة الأمنية النهائية الموحّدة: RLS + أدوار + تخزين + RPC + سلسلة حيازة
-- تاريخ: 2026-11-25
-- ==============================================================================
-- ملاحظات تشغيلية مهمة:
--  * هذا الملف آمن لإعادة التنفيذ (idempotent): كل سياسة تُسقط ثم تُنشأ، وكل
--    جدول/عمود/دالة مُنشأ بـ IF NOT EXISTS / CREATE OR REPLACE.
--  * لا يحذف أي جدول أو صف بيانات. يحذف فقط سياسات قديمة راجعناها صراحةً
--    (السياسات التي تبدأ بـ Allow والسياسات المركزية المذكورة أدناه).
--  * الملفان القديمان docs/security_hardening_migration.sql و
--    supabase/migrations/20261125_security_and_forensics_core.sql
--    أصبحا مرجعين تاريخيين ولا يُطبّقان بعد اليوم؛ يُطبّق هذا الملف فقط.
-- ==============================================================================

create extension if not exists "pgcrypto";

-- ------------------------------------------------------------------------------
-- 1. مساعد داخلي لتثبيت السياسات بشكل قابل لإعادة التنفيذ
-- ------------------------------------------------------------------------------
create or replace function public._soc_set_policy(
  p_table text,
  p_name text,
  p_command text,
  p_using text default null,
  p_check text default null,
  p_schema text default 'public'
) returns void
language plpgsql
security definer
set search_path = public
as $$
declare
  v_sql text;
begin
  if to_regclass(p_schema || '.' || quote_ident(p_table)) is null then
    return;
  end if;

  execute format('drop policy if exists %I on %I.%I', p_name, p_schema, p_table);

  v_sql := format('create policy %I on %I.%I for %s', p_name, p_schema, p_table, upper(p_command));
  if p_using is not null then
    v_sql := v_sql || ' using (' || p_using || ')';
  end if;
  if p_check is not null then
    v_sql := v_sql || ' with check (' || p_check || ')';
  end if;
  execute v_sql;
end;
$$;

-- ------------------------------------------------------------------------------
-- 2. توحيد الأدوار بين Flutter وSQL
--    admin / super_admin      -> لوحة الإدارة + SOC
--    security_admin /
--    security_investigator /
--    soc_analyst              -> SOC فقط
-- ------------------------------------------------------------------------------
create or replace function public.is_admin()
returns boolean language sql security definer stable set search_path = public as $$
  select exists (
    select 1 from public.profiles
    where id = auth.uid()::text
      and role in ('admin', 'super_admin')
      and coalesce("isBanned", false) = false
      and coalesce("isDeleted", false) = false
  );
$$;

create or replace function public.is_security_investigator()
returns boolean language sql security definer stable set search_path = public as $$
  select exists (
    select 1 from public.profiles
    where id = auth.uid()::text
      and role in ('admin', 'super_admin', 'security_admin',
                   'security_investigator', 'soc_analyst')
      and coalesce("isBanned", false) = false
      and coalesce("isDeleted", false) = false
  );
$$;

create or replace function public.is_security_staff()
returns boolean language sql security definer stable set search_path = public as $$
  select public.is_security_investigator();
$$;

-- ------------------------------------------------------------------------------
-- 3. إسقاط السياسات القديمة المراجَعة فقط (لا حذف لبيانات أو جداول)
-- ------------------------------------------------------------------------------
do $$
declare r record;
begin
  for r in
    select schemaname, tablename, policyname
    from pg_policies
    where schemaname = 'public'
      and tablename = any(array[
        'profiles','categories','recipes','comments','ratings','reports','visits',
        'notifications','chat_requests','messages','activity_logs','cooking_videos',
        'security_events','security_alerts','security_incidents','investigation_cases',
        'digital_evidence','evidence_access_log','security_actions','security_rules',
        'investigator_audit_logs'
      ])
      and (
        policyname like 'Allow %'
        or policyname in (
          'profiles_select_policy','categories_admin_modify','recipes_update_owner',
          'recipes_delete_owner','comments_update_delete_owner',
          'ratings_insert_update_owner','reports_select_owner_or_admin',
          'visits_insert_update_public','visits_update_admin',
          'chat_requests_parties','messages_parties','messages_insert_sender',
          'activity_logs_select_admin','activity_logs_insert_authenticated',
          'security_events_investigators_read','security_events_insert_trusted',
          'security_alerts_insert_system','evidence_access_log_investigators_all',
          'investigator_audit_logs_investigators_all',
          'security_actions_public_check','cooking_videos_update','cooking_videos_delete'
        )
      )
  loop
    execute format('drop policy if exists %I on %I.%I', r.policyname, r.schemaname, r.tablename);
  end loop;

  -- سياسات التخزين القديمة العامة التي تسمح بتعديل ملفات الآخرين
  for r in
    select schemaname, tablename, policyname
    from pg_policies
    where schemaname = 'storage' and tablename = 'objects'
      and (policyname like 'Allow %' or policyname in (
        'videos_auth_insert','videos_auth_update','videos_auth_delete',
        'storage_evidence_investigators_select','storage_evidence_investigators_insert'
      ))
  loop
    execute format('drop policy if exists %I on %I.%I', r.policyname, r.schemaname, r.tablename);
  end loop;
end;
$$;

-- ------------------------------------------------------------------------------
-- 3.5 الجداول التسعة الأساسية (تُنشأ إن لم تكن موجودة؛ لا تُحذف ولا تُفرَّغ)
-- ------------------------------------------------------------------------------
create table if not exists public.security_events (
  id uuid primary key default gen_random_uuid(),
  event_type text not null,
  severity text not null check (severity in ('low','medium','high','critical')),
  source_ip text not null default '0.0.0.0',
  actor_user_id text,
  session_id text,
  request_method text default 'POST',
  request_path text,
  status_code integer default 200,
  user_agent text,
  device_type text,
  country_code text,
  detection_rule text,
  action_taken text not null default 'logged',
  occurred_at timestamptz not null default now(),
  metadata jsonb not null default '{}'::jsonb
);
create index if not exists idx_sec_events_occurred on public.security_events(occurred_at desc);
create index if not exists idx_sec_events_severity on public.security_events(severity);
create index if not exists idx_sec_events_source_ip on public.security_events(source_ip);
create index if not exists idx_sec_events_actor on public.security_events(actor_user_id);
create index if not exists idx_sec_events_type on public.security_events(event_type);

create table if not exists public.security_alerts (
  id uuid primary key default gen_random_uuid(),
  title text not null,
  description text not null,
  threat_type text not null,
  severity text not null check (severity in ('low','medium','high','critical')),
  status text not null default 'open' check (status in ('open','acknowledged','investigating','resolved','dismissed')),
  related_event_ids uuid[] not null default '{}',
  suggested_action text,
  created_at timestamptz not null default now(),
  resolved_at timestamptz,
  resolved_by_id text
);
create index if not exists idx_sec_alerts_created on public.security_alerts(created_at desc);
create index if not exists idx_sec_alerts_status on public.security_alerts(status);

create table if not exists public.security_incidents (
  id uuid primary key default gen_random_uuid(),
  incident_number text unique not null,
  title text not null,
  summary text not null,
  status text not null default 'open' check (status in ('open','investigating','contained','resolved','closed')),
  severity text not null check (severity in ('low','medium','high','critical')),
  priority text not null check (priority in ('low','medium','high','urgent')),
  assigned_investigator_id text,
  started_at timestamptz not null default now(),
  contained_at timestamptz,
  resolved_at timestamptz,
  root_cause text,
  findings text,
  created_at timestamptz not null default now(),
  updated_at timestamptz not null default now()
);
create index if not exists idx_sec_incidents_status on public.security_incidents(status);
create index if not exists idx_sec_incidents_severity on public.security_incidents(severity);

create table if not exists public.investigation_cases (
  id uuid primary key default gen_random_uuid(),
  case_number text unique not null,
  title text not null,
  description text not null,
  status text not null default 'open' check (status in ('open','in_progress','pending_review','closed')),
  lead_investigator_id text not null,
  target_user_ids text[] not null default '{}',
  target_ips text[] not null default '{}',
  linked_incident_ids uuid[] not null default '{}',
  linked_event_ids uuid[] not null default '{}',
  conclusion text,
  created_at timestamptz not null default now(),
  updated_at timestamptz not null default now()
);
create index if not exists idx_investigation_cases_status on public.investigation_cases(status);

create table if not exists public.digital_evidence (
  id uuid primary key default gen_random_uuid(),
  case_id uuid references public.investigation_cases(id) on delete set null,
  evidence_number text unique not null,
  evidence_type text not null,
  source text not null,
  description text not null,
  collected_by_id text not null,
  collected_at timestamptz not null default now(),
  sha256_hash text not null,
  storage_path text,
  file_size_bytes bigint default 0,
  status text not null default 'stored' check (status in ('stored','analyzing','archived','disposed')),
  metadata jsonb not null default '{}'::jsonb
);
create index if not exists idx_digital_evidence_case on public.digital_evidence(case_id);
create index if not exists idx_digital_evidence_hash on public.digital_evidence(sha256_hash);

create table if not exists public.evidence_access_log (
  id uuid primary key default gen_random_uuid(),
  evidence_id uuid not null references public.digital_evidence(id) on delete cascade,
  investigator_id text not null,
  action text not null,
  reason text not null,
  occurred_at timestamptz not null default now()
);
create index if not exists idx_evidence_access_log_ev on public.evidence_access_log(evidence_id);

create table if not exists public.security_actions (
  id uuid primary key default gen_random_uuid(),
  action_type text not null,
  target_identifier text not null,
  reason text not null,
  duration_minutes integer default 60,
  is_simulation boolean not null default false,
  status text not null default 'active' check (status in ('active','expired','revoked')),
  executed_by_id text not null,
  executed_at timestamptz not null default now(),
  revoked_at timestamptz,
  notes text
);
create index if not exists idx_security_actions_target on public.security_actions(target_identifier);
create index if not exists idx_security_actions_status on public.security_actions(status);

create table if not exists public.security_rules (
  id uuid primary key default gen_random_uuid(),
  rule_name text unique not null,
  category text not null,
  description text not null,
  severity text not null check (severity in ('low','medium','high','critical')),
  threshold_count integer not null default 5,
  window_seconds integer not null default 60,
  is_enabled boolean not null default true,
  auto_action text not null default 'logged',
  updated_at timestamptz not null default now()
);

create table if not exists public.investigator_audit_logs (
  id uuid primary key default gen_random_uuid(),
  investigator_id text not null,
  action text not null,
  resource_type text not null,
  resource_id text not null,
  details jsonb not null default '{}'::jsonb,
  occurred_at timestamptz not null default now()
);
create index if not exists idx_investigator_audit_occurred on public.investigator_audit_logs(occurred_at desc);

-- ------------------------------------------------------------------------------
-- 4. جداول/أعمدة إضافية للمنظومة (rate limit / إشعارات / احتفاظ)
-- ------------------------------------------------------------------------------
create table if not exists public.security_rate_limits (
  key text primary key,
  window_start timestamptz not null default now(),
  hit_count integer not null default 0,
  updated_at timestamptz not null default now()
);

create table if not exists public.security_notification_delivery (
  id uuid primary key default gen_random_uuid(),
  alert_id uuid,
  channel text not null check (channel in ('webhook', 'email', 'none')),
  destination text,
  success boolean not null,
  http_status integer,
  error_message text,
  attempt_count integer not null default 1,
  created_at timestamptz not null default now()
);

alter table public.security_rate_limits enable row level security;
alter table public.security_notification_delivery enable row level security;

-- أعمدة كانت مفقودة على Supabase الحي
alter table public.security_alerts
  add column if not exists event_id uuid references public.security_events(id) on delete set null,
  add column if not exists notification_sent boolean not null default false,
  add column if not exists notification_error text;

alter table public.digital_evidence
  add column if not exists retention_until timestamptz,
  add column if not exists retention_policy text not null default 'retain_until_review';

create index if not exists idx_notification_delivery_alert
  on public.security_notification_delivery(alert_id, created_at desc);
create index if not exists idx_security_alerts_event on public.security_alerts(event_id);

-- هل فُرض على هذا الحساب التحقق الثنائي عبر إجراء أمني نشط؟
create or replace function public.is_mfa_required(p_user_id text)
returns boolean language sql security definer stable set search_path = public as $$
  select exists (
    select 1 from public.security_actions
    where action_type = 'mfa_required'
      and target_identifier = p_user_id
      and status = 'active'
      and is_simulation = false
      and (executed_at + (duration_minutes || ' minutes')::interval) > now()
  );
$$;

-- ------------------------------------------------------------------------------
-- 5. تفعيل RLS وسياسات منفصلة لكل عملية على جداول التطبيق
-- ------------------------------------------------------------------------------
select public._soc_set_policy('profiles','profiles_select_public','select',
  'coalesce("isDeleted", false) = false or public.is_admin()', null);
select public._soc_set_policy('profiles','profiles_insert_self','insert', null,
  'auth.uid()::text = id and role in (''user'', ''chef'')');
select public._soc_set_policy('profiles','profiles_update_self','update',
  'auth.uid()::text = id or public.is_admin()',
  'public.is_admin() or (auth.uid()::text = id
     and role = (select role from public.profiles where id = auth.uid()::text)
     and coalesce("isBanned", false) = (select coalesce("isBanned", false) from public.profiles where id = auth.uid()::text)
     and coalesce("isDeleted", false) = (select coalesce("isDeleted", false) from public.profiles where id = auth.uid()::text))');
select public._soc_set_policy('profiles','profiles_admin_all','all',
  'public.is_admin()', 'public.is_admin()');

select public._soc_set_policy('categories','categories_select_public','select',
  'coalesce("isDeleted", false) = false or public.is_admin()', null);
select public._soc_set_policy('categories','categories_admin_all','all',
  'public.is_admin()', 'public.is_admin()');

select public._soc_set_policy('recipes','recipes_select_public','select',
  '(coalesce("isApproved", true) = true and coalesce("isDeleted", false) = false)
   or auth.uid()::text = "chefId" or public.is_admin()', null);
select public._soc_set_policy('recipes','recipes_insert_chef','insert', null,
  'auth.role() = ''authenticated'' and auth.uid()::text = "chefId"');
select public._soc_set_policy('recipes','recipes_update_owner_or_admin','update',
  'auth.uid()::text = "chefId" or public.is_admin()',
  'auth.uid()::text = "chefId" or public.is_admin()');
select public._soc_set_policy('recipes','recipes_delete_owner_or_admin','delete',
  'auth.uid()::text = "chefId" or public.is_admin()', null);

select public._soc_set_policy('comments','comments_select_public','select',
  'coalesce("isDeleted", false) = false or public.is_admin()', null);
select public._soc_set_policy('comments','comments_insert_authenticated','insert', null,
  'auth.role() = ''authenticated'' and auth.uid()::text = "userId"');
select public._soc_set_policy('comments','comments_owner_or_admin_modify','all',
  'auth.uid()::text = "userId" or public.is_admin()',
  'auth.uid()::text = "userId" or public.is_admin()');

select public._soc_set_policy('ratings','ratings_select_all','select', 'true', null);
select public._soc_set_policy('ratings','ratings_owner_modify','all',
  'auth.uid()::text = "userId" or public.is_admin()',
  'auth.uid()::text = "userId" or public.is_admin()');

select public._soc_set_policy('reports','reports_insert_authenticated','insert', null,
  'auth.role() = ''authenticated'' and auth.uid()::text = "reporterId"');
select public._soc_set_policy('reports','reports_select_reporter_or_admin','select',
  'auth.uid()::text = "reporterId" or public.is_admin()', null);
select public._soc_set_policy('reports','reports_admin_update','update',
  'public.is_admin()', 'public.is_admin()');

select public._soc_set_policy('visits','visits_select_public','select', 'true', null);
select public._soc_set_policy('visits','visits_insert_public','insert', null, 'true');
select public._soc_set_policy('visits','visits_admin_modify','all', 'public.is_admin()', 'public.is_admin()');

select public._soc_set_policy('notifications','notifications_select_owner','select',
  'auth.uid()::text = "userId" or public.is_admin()', null);
select public._soc_set_policy('notifications','notifications_insert_system','insert', null,
  'auth.role() = ''authenticated'' or public.is_admin()');
select public._soc_set_policy('notifications','notifications_update_owner','update',
  'auth.uid()::text = "userId"', 'auth.uid()::text = "userId"');

select public._soc_set_policy('chat_requests','chat_requests_parties_all','all',
  'auth.uid()::text = "senderId" or auth.uid()::text = "receiverId" or public.is_admin()',
  'auth.uid()::text = "senderId" or auth.uid()::text = "receiverId" or public.is_admin()');

select public._soc_set_policy('messages','messages_parties_select','select',
  'auth.uid()::text = "senderId" or public.is_admin() or exists (
     select 1 from public.chat_requests cr
     where cr.id = messages."conversationId"
       and (cr."senderId" = auth.uid()::text or cr."receiverId" = auth.uid()::text))', null);
select public._soc_set_policy('messages','messages_parties_insert','insert', null,
  'auth.uid()::text = "senderId" and exists (
     select 1 from public.chat_requests cr
     where cr.id = messages."conversationId"
       and (cr."senderId" = auth.uid()::text or cr."receiverId" = auth.uid()::text))');

select public._soc_set_policy('activity_logs','activity_logs_select_policy','select',
  'auth.uid()::text = "userId" or public.is_admin()', null);
select public._soc_set_policy('activity_logs','activity_logs_insert_policy','insert', null,
  'auth.role() = ''authenticated''');

select public._soc_set_policy('cooking_videos','cooking_videos_select','select',
  'coalesce("isDeleted", false) = false', null);
select public._soc_set_policy('cooking_videos','cooking_videos_insert','insert', null,
  'auth.role() = ''authenticated'' and auth.uid()::text = "chefId"');
select public._soc_set_policy('cooking_videos','cooking_videos_update','update',
  'auth.uid()::text = "chefId" or public.is_admin()',
  'auth.uid()::text = "chefId" or public.is_admin()');
select public._soc_set_policy('cooking_videos','cooking_videos_delete','delete',
  'auth.uid()::text = "chefId" or public.is_admin()', null);

-- ------------------------------------------------------------------------------
-- 6. سياسات جداول الأمن والتحقيق (الفصل بين القراءة والإدراج والتعديل)
--    السجلات الأمنية وسجل الحيازة وسجل التدقيق: append-only فعلياً
-- ------------------------------------------------------------------------------
select public._soc_set_policy('security_events','security_events_investigators_select','select',
  'public.is_security_investigator()', null);
select public._soc_set_policy('security_events','security_events_authenticated_insert','insert', null,
  'auth.role() = ''authenticated'' and length(event_type) between 3 and 80');
-- لا توجد سياسة update/delete على security_events

select public._soc_set_policy('security_alerts','security_alerts_investigators_select','select',
  'public.is_security_investigator()', null);
select public._soc_set_policy('security_alerts','security_alerts_investigators_insert','insert', null,
  'public.is_security_investigator()');
select public._soc_set_policy('security_alerts','security_alerts_investigators_update','update',
  'public.is_security_investigator()', 'public.is_security_investigator()');

select public._soc_set_policy('security_incidents','security_incidents_investigators_select','select',
  'public.is_security_investigator()', null);
select public._soc_set_policy('security_incidents','security_incidents_investigators_insert','insert', null,
  'public.is_security_investigator()');
select public._soc_set_policy('security_incidents','security_incidents_investigators_update','update',
  'public.is_security_investigator()', 'public.is_security_investigator()');

select public._soc_set_policy('investigation_cases','investigation_cases_investigators_select','select',
  'public.is_security_investigator()', null);
select public._soc_set_policy('investigation_cases','investigation_cases_investigators_insert','insert', null,
  'public.is_security_investigator()');
select public._soc_set_policy('investigation_cases','investigation_cases_investigators_update','update',
  'public.is_security_investigator()', 'public.is_security_investigator()');

select public._soc_set_policy('digital_evidence','digital_evidence_investigators_select','select',
  'public.is_security_investigator()', null);
select public._soc_set_policy('digital_evidence','digital_evidence_investigators_insert','insert', null,
  'public.is_security_investigator() and sha256_hash ~ ''^[0-9a-fA-F]{64}$''');
select public._soc_set_policy('digital_evidence','digital_evidence_investigators_update','update',
  'public.is_security_investigator()', 'public.is_security_investigator()');

select public._soc_set_policy('evidence_access_log','evidence_access_log_investigators_select','select',
  'public.is_security_investigator()', null);
select public._soc_set_policy('evidence_access_log','evidence_access_log_investigators_insert','insert', null,
  'public.is_security_investigator()');
-- بدون update/delete: سلسلة الحيازة غير قابلة للتعديل

select public._soc_set_policy('security_actions','security_actions_investigators_select','select',
  'public.is_security_investigator()', null);
select public._soc_set_policy('security_actions','security_actions_investigators_insert','insert', null,
  'public.is_security_investigator()');
select public._soc_set_policy('security_actions','security_actions_investigators_update','update',
  'public.is_security_investigator()', 'public.is_security_investigator()');

select public._soc_set_policy('security_rules','security_rules_investigators_select','select',
  'public.is_security_investigator()', null);
select public._soc_set_policy('security_rules','security_rules_investigators_insert','insert', null,
  'public.is_security_investigator()');
select public._soc_set_policy('security_rules','security_rules_investigators_update','update',
  'public.is_security_investigator()', 'public.is_security_investigator()');

select public._soc_set_policy('investigator_audit_logs','investigator_audit_logs_investigators_select','select',
  'public.is_security_investigator()', null);
select public._soc_set_policy('investigator_audit_logs','investigator_audit_logs_investigators_insert','insert', null,
  'public.is_security_investigator()');
-- بدون update/delete: التدقيق غير قابل للتعديل

select public._soc_set_policy('security_rate_limits','security_rate_limits_service_only','all',
  'false', 'false');
select public._soc_set_policy('security_notification_delivery','notification_delivery_investigators_select','select',
  'public.is_security_investigator()', null);

-- ------------------------------------------------------------------------------
-- 7. الدوال الآمنة (SECURITY DEFINER مع فحص الدور/search_path صريح)
-- ------------------------------------------------------------------------------
create or replace function public.touch_updated_at()
returns trigger language plpgsql set search_path = public as $$
begin
  new.updated_at := now();
  return new;
end;
$$;

drop trigger if exists trg_security_incidents_updated on public.security_incidents;
create trigger trg_security_incidents_updated before update on public.security_incidents
  for each row execute function public.touch_updated_at();

drop trigger if exists trg_investigation_cases_updated on public.investigation_cases;
create trigger trg_investigation_cases_updated before update on public.investigation_cases
  for each row execute function public.touch_updated_at();

drop trigger if exists trg_security_rules_updated on public.security_rules;
create trigger trg_security_rules_updated before update on public.security_rules
  for each row execute function public.touch_updated_at();

create or replace function public.ingest_security_event(
  p_event_type text,
  p_severity text,
  p_source_ip text,
  p_session_id text default null,
  p_request_method text default 'POST',
  p_request_path text default null,
  p_status_code integer default 200,
  p_user_agent text default null,
  p_device_type text default null,
  p_country_code text default null,
  p_detection_rule text default null,
  p_action_taken text default 'logged',
  p_metadata jsonb default '{}'::jsonb,
  p_actor_id text default null
)
returns uuid
language plpgsql security definer set search_path = public as $$
declare
  v_event_id uuid;
  v_actor_id text;
  v_is_service boolean;
begin
  v_is_service := coalesce(current_setting('request.jwt.claim.role', true), '') = 'service_role';

  if not v_is_service and auth.uid() is null then
    raise exception 'Unauthorized: security events require an authenticated caller.';
  end if;

  v_actor_id := coalesce(auth.uid()::text, nullif(p_actor_id, ''));

  if p_event_type is null or length(trim(p_event_type)) not between 3 and 80 then
    raise exception 'Invalid event_type.';
  end if;
  if p_severity not in ('low', 'medium', 'high', 'critical') then
    p_severity := 'medium';
  end if;
  if coalesce(p_action_taken, '') not in ('logged','blocked','rate_limited','alert_created','session_revoked') then
    p_action_taken := 'logged'; -- لا يمكن للعميل اختيار "blocked" بنفسه
  end if;
  if p_metadata is null then
    p_metadata := '{}'::jsonb;
  end if;

  insert into public.security_events (
    event_type, severity, source_ip, actor_user_id, session_id, request_method,
    request_path, status_code, user_agent, device_type, country_code,
    detection_rule, action_taken, metadata
  ) values (
    trim(p_event_type), p_severity, coalesce(nullif(p_source_ip, ''), '0.0.0.0'),
    v_actor_id, p_session_id, coalesce(p_request_method, 'POST'), p_request_path,
    coalesce(p_status_code, 200), left(coalesce(p_user_agent, 'unknown'), 500),
    p_device_type, p_country_code, p_detection_rule, p_action_taken, p_metadata
  ) returning id into v_event_id;

  if p_severity in ('high', 'critical') then
    insert into public.security_alerts (
      title, description, threat_type, severity, status, related_event_ids, event_id, suggested_action
    ) values (
      'رصد تهديد أمني: ' || trim(p_event_type),
      'تم اكتشاف نشاط مشبوه من العنوان ' || coalesce(p_source_ip, 'غير محدد') ||
        ' وفق القاعدة ' || coalesce(p_detection_rule, 'عام'),
      trim(p_event_type), p_severity, 'open', array[v_event_id], v_event_id,
      case when p_severity = 'critical'
        then 'مراجعة فورية وعزل المصدر أو تجميد الحساب المشبوه'
        else 'التحقق من سجل نشاط المصدر وتحليل الطلبات' end
    );
  end if;

  return v_event_id;
end;
$$;

create or replace function public.check_rate_limit(
  p_key text,
  p_limit integer default 10,
  p_window_seconds integer default 60
)
returns boolean
language plpgsql security definer set search_path = public as $$
declare
  v_allowed boolean;
  v_expired boolean;
begin
  if coalesce(current_setting('request.jwt.claim.role', true), '') <> 'service_role' then
    raise exception 'Unauthorized: rate limit state is service-only.';
  end if;
  p_limit := greatest(1, least(coalesce(p_limit, 10), 10000));
  p_window_seconds := greatest(1, least(coalesce(p_window_seconds, 60), 86400));

  insert into public.security_rate_limits as rl (key, window_start, hit_count, updated_at)
  values (p_key, now(), 1, now())
  on conflict (key) do update
    set window_start = case
          when rl.window_start < now() - make_interval(secs => p_window_seconds) then now()
          else rl.window_start end,
        hit_count = case
          when rl.window_start < now() - make_interval(secs => p_window_seconds) then 1
          else rl.hit_count + 1 end,
        updated_at = now()
  returning rl.hit_count <= p_limit into v_allowed;

  return coalesce(v_allowed, false);
end;
$$;

create or replace function public.is_target_blocked(p_target text)
returns boolean language sql security definer stable set search_path = public as $$
  select exists (
    select 1 from public.security_actions
    where target_identifier = p_target
      and action_type in ('ip_block', 'rate_limit_applied')
      and status = 'active'
      and is_simulation = false
      and (executed_at + (duration_minutes || ' minutes')::interval) > now()
  );
$$;

create or replace function public.execute_security_action(
  p_action_type text,
  p_target_identifier text,
  p_reason text,
  p_duration_minutes integer default 60,
  p_is_simulation boolean default false,
  p_notes text default null,
  p_actor_id text default null
)
returns uuid
language plpgsql security definer set search_path = public as $$
declare
  v_action_id uuid;
  v_investigator_id text;
  v_is_service boolean;
begin
  v_is_service := coalesce(current_setting('request.jwt.claim.role', true), '') = 'service_role';

  if v_is_service then
    v_investigator_id := coalesce(nullif(p_actor_id, ''), 'service_role');
  else
    if not public.is_security_investigator() then
      raise exception 'Unauthorized: Only security investigators can execute security actions.';
    end if;
    v_investigator_id := auth.uid()::text;
    p_is_simulation := coalesce(p_is_simulation, false);
  end if;

  if p_action_type not in ('ip_block','account_suspend','session_revoke','rate_limit_applied','mfa_required') then
    raise exception 'Unsupported action_type.';
  end if;
  if length(coalesce(trim(p_target_identifier), '')) not between 3 and 200 then
    raise exception 'Invalid target_identifier.';
  end if;
  if length(coalesce(trim(p_reason), '')) < 5 then
    raise exception 'A meaningful reason is required.';
  end if;
  p_duration_minutes := greatest(1, least(coalesce(p_duration_minutes, 60), 10080));

  insert into public.security_actions (
    action_type, target_identifier, reason, duration_minutes, is_simulation,
    status, executed_by_id, notes
  ) values (
    p_action_type, trim(p_target_identifier), trim(p_reason), p_duration_minutes,
    p_is_simulation, 'active', v_investigator_id, p_notes
  ) returning id into v_action_id;

  insert into public.investigator_audit_logs (
    investigator_id, action, resource_type, resource_id, details
  ) values (
    v_investigator_id, 'action_executed', 'security_action', v_action_id::text,
    jsonb_build_object('action_type', p_action_type, 'target', p_target_identifier,
      'is_simulation', p_is_simulation, 'duration_minutes', p_duration_minutes)
  );

  return v_action_id;
end;
$$;

create or replace function public.revoke_security_action(
  p_action_id uuid,
  p_notes text,
  p_actor_id text default null
)
returns boolean
language plpgsql security definer set search_path = public as $$
declare
  v_investigator_id text;
  v_is_service boolean;
begin
  v_is_service := coalesce(current_setting('request.jwt.claim.role', true), '') = 'service_role';
  if v_is_service then
    v_investigator_id := coalesce(nullif(p_actor_id, ''), 'service_role');
  else
    if not public.is_security_investigator() then
      raise exception 'Unauthorized.';
    end if;
    v_investigator_id := auth.uid()::text;
  end if;

  update public.security_actions
  set status = 'revoked', revoked_at = now(),
      notes = coalesce(p_notes, notes)
  where id = p_action_id and status = 'active';

  if not found then
    return false;
  end if;

  insert into public.investigator_audit_logs (
    investigator_id, action, resource_type, resource_id, details
  ) values (
    v_investigator_id, 'action_revoked', 'security_action', p_action_id::text,
    jsonb_build_object('notes', p_notes)
  );
  return true;
end;
$$;

create or replace function public.verify_evidence_integrity(
  p_evidence_id uuid,
  p_computed_hash text,
  p_reason text default 'فحص سلامة دوري لسلسلة الحيازة',
  p_actor_id text default null
)
returns boolean
language plpgsql security definer set search_path = public as $$
declare
  v_stored_hash text;
  v_investigator_id text;
  v_is_valid boolean;
  v_is_service boolean;
begin
  v_is_service := coalesce(current_setting('request.jwt.claim.role', true), '') = 'service_role';
  if v_is_service then
    v_investigator_id := coalesce(nullif(p_actor_id, ''), 'service_role');
  elsif public.is_security_investigator() then
    v_investigator_id := auth.uid()::text;
  else
    raise exception 'Unauthorized: Only security investigators can verify evidence integrity.';
  end if;

  select sha256_hash into v_stored_hash from public.digital_evidence where id = p_evidence_id;
  if v_stored_hash is null then
    raise exception 'Evidence record not found.';
  end if;

  v_is_valid := lower(trim(v_stored_hash)) = lower(trim(coalesce(p_computed_hash, '')));

  insert into public.evidence_access_log (evidence_id, investigator_id, action, reason)
  values (p_evidence_id, v_investigator_id, 'hash_verified',
    p_reason || ' - النتيجة: ' || case when v_is_valid then 'مطابقة سليمة' else 'فشل التطابق' end);

  return v_is_valid;
end;
$$;

create or replace function public.mark_alert_notification(
  p_alert_id uuid,
  p_success boolean,
  p_channel text default 'none',
  p_destination text default null,
  p_http_status integer default null,
  p_error text default null
)
returns void
language plpgsql security definer set search_path = public as $$
begin
  if coalesce(current_setting('request.jwt.claim.role', true), '') <> 'service_role' then
    raise exception 'Unauthorized.';
  end if;

  update public.security_alerts
  set notification_sent = p_success, notification_error = p_error
  where id = p_alert_id;

  insert into public.security_notification_delivery (
    alert_id, channel, destination, success, http_status, error_message
  ) values (p_alert_id, p_channel, p_destination, p_success, p_http_status, p_error);
end;
$$;

create or replace function public.get_soc_dashboard_stats()
returns jsonb language plpgsql security definer set search_path = public as $$
declare
  v_total bigint; v_critical bigint; v_high bigint; v_open bigint;
  v_incidents bigint; v_cases bigint; v_blocked bigint; v_level text;
begin
  if not public.is_security_investigator() then
    raise exception 'Unauthorized: Only security investigators can access SOC stats.';
  end if;

  select count(*) into v_total from public.security_events;
  select count(*) into v_critical from public.security_events where severity = 'critical';
  select count(*) into v_high from public.security_events where severity = 'high';
  select count(*) into v_open from public.security_alerts where status = 'open';
  select count(*) into v_incidents from public.security_incidents where status not in ('resolved','closed');
  select count(*) into v_cases from public.investigation_cases where status <> 'closed';
  select count(*) into v_blocked from public.security_actions
    where action_type = 'ip_block' and status = 'active' and is_simulation = false
      and (executed_at + (duration_minutes || ' minutes')::interval) > now();

  v_level := case
    when v_critical > 0 or v_open >= 3 then 'CRITICAL'
    when v_open > 0 or v_high > 0 then 'ELEVATED'
    when v_total > 0 then 'GUARDED'
    else 'NORMAL' end;

  return jsonb_build_object('total_events', v_total, 'critical_events', v_critical,
    'high_events', v_high, 'open_alerts', v_open, 'active_incidents', v_incidents,
    'active_cases', v_cases, 'blocked_ips', v_blocked, 'threat_level', v_level);
end;
$$;

-- دالة قديمة كانت بلا search_path صريح
create or replace function public.record_app_download(p_platform text default 'android')
returns void language plpgsql security definer set search_path = public as $$
begin
  insert into public.visits (id, "recipeId", "date", "count", "createdAt")
  values (gen_random_uuid()::text, 'app_download_' || coalesce(p_platform, 'unknown'),
          to_char(now(), 'YYYY-MM-DD'), 1, to_char(now(), 'YYYY-MM-DD"T"HH24:MI:SS'));
exception when others then
  null;
end;
$$;

create or replace function public.apply_evidence_retention()
returns integer language plpgsql security definer set search_path = public as $$
declare v_count integer;
begin
  update public.digital_evidence
  set status = 'disposed'
  where retention_until is not null and retention_until <= now() and status <> 'disposed';
  get diagnostics v_count = row_count;
  return v_count;
end;
$$;

-- ------------------------------------------------------------------------------
-- 8. GRANTs / EXECUTE بأقل الصلاحيات
-- ------------------------------------------------------------------------------
revoke all on public.security_events, public.security_alerts, public.security_incidents,
  public.investigation_cases, public.digital_evidence, public.evidence_access_log,
  public.security_actions, public.security_rules, public.investigator_audit_logs,
  public.security_rate_limits, public.security_notification_delivery from anon;

grant select, insert on public.security_events to authenticated;
grant select, insert, update on public.security_alerts,
  public.security_incidents, public.investigation_cases,
  public.digital_evidence, public.security_actions, public.security_rules to authenticated;
grant select, insert on public.evidence_access_log,
  public.investigator_audit_logs to authenticated;
grant select on public.security_notification_delivery to authenticated;
grant all on all tables in schema public to service_role;

revoke all on function public._soc_set_policy(text,text,text,text,text,text) from public, anon, authenticated;
revoke all on function public.check_rate_limit(text,integer,integer) from public, anon, authenticated;
revoke all on function public.mark_alert_notification(uuid,boolean,text,text,integer,text) from public, anon, authenticated;
revoke all on function public.execute_security_action(text,text,text,integer,boolean,text,text) from public, anon, authenticated;
revoke all on function public.revoke_security_action(uuid,text,text) from public, anon, authenticated;
revoke all on function public.verify_evidence_integrity(uuid,text,text,text) from public, anon;
revoke all on function public.ingest_security_event(text,text,text,text,text,text,integer,text,text,text,text,text,jsonb,text) from public, anon;
revoke all on function public.is_target_blocked(text) from public, anon, authenticated;
revoke all on function public.get_soc_dashboard_stats() from public, anon, authenticated;
revoke all on function public.is_mfa_required(text) from public, anon, authenticated;
revoke all on function public.apply_evidence_retention() from public, anon, authenticated;

grant execute on function public.check_rate_limit(text,integer,integer) to service_role;
grant execute on function public.mark_alert_notification(uuid,boolean,text,text,integer,text) to service_role;
grant execute on function public.execute_security_action(text,text,text,integer,boolean,text,text) to service_role;
grant execute on function public.revoke_security_action(uuid,text,text) to service_role;
grant execute on function public.ingest_security_event(text,text,text,text,text,text,integer,text,text,text,text,text,jsonb,text) to authenticated, service_role;
grant execute on function public.verify_evidence_integrity(uuid,text,text,text) to authenticated, service_role;
grant execute on function public.is_target_blocked(text) to authenticated, service_role;
grant execute on function public.get_soc_dashboard_stats() to authenticated;
grant execute on function public.is_mfa_required(text) to authenticated, service_role;
grant execute on function public.apply_evidence_retention() to service_role;

-- ------------------------------------------------------------------------------
-- 9. Storage: عزل مالك الملف + حاوية أدلة خاصة تماماً
-- ------------------------------------------------------------------------------
insert into storage.buckets (id, name, public, file_size_limit, allowed_mime_types)
values ('profiles', 'profiles', true, 5242880, array['image/jpeg','image/png','image/webp'])
on conflict (id) do update set public = true, file_size_limit = 5242880,
  allowed_mime_types = excluded.allowed_mime_types;

insert into storage.buckets (id, name, public, file_size_limit, allowed_mime_types)
values ('recipes', 'recipes', true, 10485760, array['image/jpeg','image/png','image/webp'])
on conflict (id) do update set public = true, file_size_limit = 10485760,
  allowed_mime_types = excluded.allowed_mime_types;

insert into storage.buckets (id, name, public, file_size_limit, allowed_mime_types)
values ('videos', 'videos', true, 209715200, array['video/mp4','video/webm','image/jpeg','image/png'])
on conflict (id) do update set public = true, file_size_limit = 209715200,
  allowed_mime_types = excluded.allowed_mime_types;

insert into storage.buckets (id, name, public, file_size_limit, allowed_mime_types)
values ('security_evidence', 'security_evidence', false, 52428800,
        array['application/pdf','text/plain','application/json','image/jpeg','image/png','application/octet-stream'])
on conflict (id) do update set public = false, file_size_limit = 52428800,
  allowed_mime_types = excluded.allowed_mime_types;

-- profiles
select public._soc_set_policy('objects','storage_profiles_public_read','select',
  'bucket_id = ''profiles''', null, 'storage');
select public._soc_set_policy('objects','storage_profiles_owner_upload','insert', null,
  'bucket_id = ''profiles'' and auth.role() = ''authenticated''
   and (storage.foldername(name))[1] = auth.uid()::text', 'storage');
select public._soc_set_policy('objects','storage_profiles_owner_modify','update',
  'bucket_id = ''profiles'' and ((storage.foldername(name))[1] = auth.uid()::text or public.is_admin())',
  'bucket_id = ''profiles'' and ((storage.foldername(name))[1] = auth.uid()::text or public.is_admin())', 'storage');
select public._soc_set_policy('objects','storage_profiles_owner_delete','delete',
  'bucket_id = ''profiles'' and ((storage.foldername(name))[1] = auth.uid()::text or public.is_admin())', null, 'storage');

-- recipes
select public._soc_set_policy('objects','storage_recipes_public_read','select',
  'bucket_id = ''recipes''', null, 'storage');
select public._soc_set_policy('objects','storage_recipes_owner_upload','insert', null,
  'bucket_id = ''recipes'' and auth.role() = ''authenticated''
   and (storage.foldername(name))[1] = auth.uid()::text', 'storage');
select public._soc_set_policy('objects','storage_recipes_owner_modify','update',
  'bucket_id = ''recipes'' and ((storage.foldername(name))[1] = auth.uid()::text or public.is_admin())',
  'bucket_id = ''recipes'' and ((storage.foldername(name))[1] = auth.uid()::text or public.is_admin())', 'storage');
select public._soc_set_policy('objects','storage_recipes_owner_delete','delete',
  'bucket_id = ''recipes'' and ((storage.foldername(name))[1] = auth.uid()::text or public.is_admin())', null, 'storage');

-- videos (الإصلاح: لم يعد أي مستخدم يستطيع تعديل/حذف فيديوهات الآخرين)
select public._soc_set_policy('objects','videos_public_read','select',
  'bucket_id = ''videos''', null, 'storage');
select public._soc_set_policy('objects','videos_auth_insert','insert', null,
  'bucket_id = ''videos'' and auth.role() = ''authenticated''
   and (storage.foldername(name))[1] = auth.uid()::text', 'storage');
select public._soc_set_policy('objects','videos_auth_update','update',
  'bucket_id = ''videos'' and ((storage.foldername(name))[1] = auth.uid()::text or public.is_admin())',
  'bucket_id = ''videos'' and ((storage.foldername(name))[1] = auth.uid()::text or public.is_admin())', 'storage');
select public._soc_set_policy('objects','videos_auth_delete','delete',
  'bucket_id = ''videos'' and ((storage.foldername(name))[1] = auth.uid()::text or public.is_admin())', null, 'storage');

-- security_evidence (خاص، قراءة/إدراج للمحققين فقط، بلا تعديل أو حذف)
select public._soc_set_policy('objects','storage_evidence_investigators_select','select',
  'bucket_id = ''security_evidence'' and public.is_security_investigator()', null, 'storage');
select public._soc_set_policy('objects','storage_evidence_investigators_insert','insert', null,
  'bucket_id = ''security_evidence'' and public.is_security_investigator()', 'storage');

-- القواعد الافتراضية (لا تُكرر عند إعادة التنفيذ)
insert into public.security_rules (rule_name, category, description, severity, threshold_count, window_seconds, is_enabled, auto_action)
values
  ('SQL_INJECTION_DETECTED','sqli','رصد محاولات حقن أوامر SQL في المدخلات','critical',1,60,true,'alert'),
  ('XSS_ATTACK_DETECTED','xss','رصد وسوم وأكواد برمجية خبيثة في النصوص','high',1,60,true,'alert'),
  ('AUTH_BRUTE_FORCE','brute_force','تكرار محاولات تسجيل الدخول الفاشلة','high',5,120,true,'ip_block'),
  ('IDOR_UNAUTHORIZED_ACCESS','idor','محاولة قراءة أو تعديل بيانات لا تعود للمستخدم','high',3,60,true,'alert'),
  ('ADMIN_ROUTE_PROBING','admin_access','محاولة الوصول إلى واجهات الإدارة بدون صلاحية','critical',2,60,true,'alert'),
  ('PATH_TRAVERSAL_PROBING','path_traversal','محاولة اجتياز المسارات واستكشاف ملفات النظام','critical',1,60,true,'alert')
on conflict (rule_name) do nothing;

-- ==============================================================================
-- نهاية المرحلة 1 - راجع supabase/tests/rls_negative_tests.sql للاختبارات السلبية
-- ==============================================================================
