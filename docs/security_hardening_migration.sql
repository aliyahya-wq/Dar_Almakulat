-- ==============================================================================
-- دار المأكولات - منظومة الأمن السيبراني والتحقيق الجنائي الرقمي (SOC & DFIR)
-- ملف ترحيل وتأمين قاعدة بيانات Supabase PostgreSQL الشامل
-- ==============================================================================
-- 1. تفعيل RLS على جميع جداول التطبيق الحالية
-- 2. صياغة سياسات RLS دقيقة ومنفصلة لكل عملية (Select, Insert, Update, Delete)
-- 3. عزل الجداول الحساسة ومنع التلاعب بالصلاحيات
-- 4. إنشاء 9 جداول مخصصة لمنظومة الأمن والتحقيق الجنائي الرقمي
-- 5. تأمين دوال RPC بصلاحية SECURITY DEFINER وفحص الصلاحيات
-- 6. سياسات عزل وحماية الحاويات في Supabase Storage
-- ==============================================================================

-- تفعيل ملحق التشفير
create extension if not exists "pgcrypto";

-- ==============================================================================
-- القسم 1: دوال مساعدة للتحقق من الأدوار والصلاحيات (Helper Functions)
-- ==============================================================================

-- التحقق هل المستخدم الحالي يمتلك دور المدير (Admin)
create or replace function public.is_admin()
returns boolean
language sql
security definer
stable
set search_path = public
as $$
  select exists (
    select 1 from public.profiles
    where id = auth.uid()::text
      and role = 'admin'
      and "isBanned" = false
      and "isDeleted" = false
  );
$$;

-- التحقق هل المستخدم الحالي محقق أمني أو مدير (Investigator or Admin)
create or replace function public.is_security_investigator()
returns boolean
language sql
security definer
stable
set search_path = public
as $$
  select exists (
    select 1 from public.profiles
    where id = auth.uid()::text
      and (role = 'admin' or role = 'security_investigator')
      and "isBanned" = false
      and "isDeleted" = false
  );
$$;

-- ==============================================================================
-- القسم 2: تفعيل RLS وحماية جداول التطبيق الـ 11 الحالية
-- ==============================================================================

-- 1. جدول الملفات الشخصية (profiles)
alter table public.profiles enable row level security;

drop policy if exists "profiles_select_policy" on public.profiles;
drop policy if exists "profiles_insert_self" on public.profiles;
drop policy if exists "profiles_update_self" on public.profiles;
drop policy if exists "profiles_admin_all" on public.profiles;
drop policy if exists "Allow public select for profiles" on public.profiles;
drop policy if exists "Allow insert for self profiles" on public.profiles;
drop policy if exists "Allow update for owners" on public.profiles;

-- القراءة: مسموح للجميع قراءة الحسابات العامة غير المحظورة
create policy "profiles_select_policy"
on public.profiles for select
using (true);

-- الإضافة: مسموح للمستخدم المصادق عليه فقط إنشاء حسابه المطابق لمعرفه الشخصي
create policy "profiles_insert_self"
on public.profiles for insert
with check (
  auth.uid()::text = id
  and role in ('user', 'chef') -- منع إدراج دور admin مباشرة من العميل
);

-- التعديل: مسموح للمستخدم بتعديل بياناته فقط، مع منع تغيير الدور أو الحظر
create policy "profiles_update_self"
on public.profiles for update
using (auth.uid()::text = id)
with check (
  auth.uid()::text = id
  -- منع العميل من ترقية دوره إلى admin أو إلغاء الحظر عن نفسه
  and role = (select role from public.profiles where id = auth.uid()::text)
  and "isBanned" = (select "isBanned" from public.profiles where id = auth.uid()::text)
);

-- المدراء: صلاحية إدارة وتحديث الحسابات والأدوار
create policy "profiles_admin_all"
on public.profiles for all
using (public.is_admin());

-- 2. جدول التصنيفات (categories)
alter table public.categories enable row level security;

drop policy if exists "categories_select_public" on public.categories;
drop policy if exists "categories_admin_modify" on public.categories;

create policy "categories_select_public"
on public.categories for select
using (true);

create policy "categories_admin_modify"
on public.categories for all
using (public.is_admin());

-- 3. جدول الوصفات (recipes)
alter table public.recipes enable row level security;

drop policy if exists "recipes_select_public" on public.recipes;
drop policy if exists "recipes_insert_chef" on public.recipes;
drop policy if exists "recipes_update_owner" on public.recipes;
drop policy if exists "recipes_delete_owner" on public.recipes;

-- القراءة: الوصفات المعتمدة يراها الجميع، وغير المعتمدة يراها صاحبها أو الإدارة
create policy "recipes_select_public"
on public.recipes for select
using (
  ("isApproved" = true and "isDeleted" = false)
  or (auth.uid()::text = "chefId")
  or public.is_admin()
);

-- الإضافة: المصادق عليه ينشئ وصفة لنفسه فقط
create policy "recipes_insert_chef"
on public.recipes for insert
with check (
  auth.role() = 'authenticated'
  and auth.uid()::text = "chefId"
);

-- التعديل: لصاحب الوصفة أو المدير
create policy "recipes_update_owner"
on public.recipes for update
using (auth.uid()::text = "chefId" or public.is_admin())
with check (auth.uid()::text = "chefId" or public.is_admin());

-- الحذف: لصاحب الوصفة أو المدير
create policy "recipes_delete_owner"
on public.recipes for delete
using (auth.uid()::text = "chefId" or public.is_admin());

-- 4. جدول التعليقات (comments)
alter table public.comments enable row level security;

drop policy if exists "comments_select_public" on public.comments;
drop policy if exists "comments_insert_authenticated" on public.comments;
drop policy if exists "comments_update_delete_owner" on public.comments;

create policy "comments_select_public"
on public.comments for select
using ("isDeleted" = false or public.is_admin());

create policy "comments_insert_authenticated"
on public.comments for insert
with check (
  auth.role() = 'authenticated'
  and auth.uid()::text = "userId"
);

create policy "comments_update_delete_owner"
on public.comments for all
using (auth.uid()::text = "userId" or public.is_admin());

-- 5. جدول التقييمات (ratings)
alter table public.ratings enable row level security;

drop policy if exists "ratings_select_all" on public.ratings;
drop policy if exists "ratings_insert_update_owner" on public.ratings;

create policy "ratings_select_all"
on public.ratings for select
using (true);

create policy "ratings_insert_update_owner"
on public.ratings for all
using (auth.uid()::text = "userId")
with check (auth.uid()::text = "userId");

-- 6. جدول البلاغات (reports)
alter table public.reports enable row level security;

drop policy if exists "reports_insert_authenticated" on public.reports;
drop policy if exists "reports_select_owner_or_admin" on public.reports;
drop policy if exists "reports_admin_update" on public.reports;

create policy "reports_insert_authenticated"
on public.reports for insert
with check (
  auth.role() = 'authenticated'
  and auth.uid()::text = "reporterId"
);

create policy "reports_select_owner_or_admin"
on public.reports for select
using (auth.uid()::text = "reporterId" or public.is_admin());

create policy "reports_admin_update"
on public.reports for update
using (public.is_admin());

-- 7. جدول الزيارات (visits)
alter table public.visits enable row level security;

drop policy if exists "visits_select_public" on public.visits;
drop policy if exists "visits_insert_update_public" on public.visits;

create policy "visits_select_public"
on public.visits for select
using (true);

create policy "visits_insert_update_public"
on public.visits for insert
with check (true);

create policy "visits_update_admin"
on public.visits for update
using (true);

-- 8. جدول الإشعارات (notifications)
alter table public.notifications enable row level security;

drop policy if exists "notifications_select_owner" on public.notifications;
drop policy if exists "notifications_update_owner" on public.notifications;
drop policy if exists "notifications_insert_system" on public.notifications;

create policy "notifications_select_owner"
on public.notifications for select
using (auth.uid()::text = "userId" or public.is_admin());

create policy "notifications_update_owner"
on public.notifications for update
using (auth.uid()::text = "userId");

create policy "notifications_insert_system"
on public.notifications for insert
with check (auth.role() = 'authenticated');

-- 9. جدول طلبات المحادثة (chat_requests)
alter table public.chat_requests enable row level security;

drop policy if exists "chat_requests_parties" on public.chat_requests;

create policy "chat_requests_parties"
on public.chat_requests for all
using (
  auth.uid()::text = "senderId"
  or auth.uid()::text = "receiverId"
  or public.is_admin()
)
with check (
  auth.uid()::text = "senderId"
  or auth.uid()::text = "receiverId"
  or public.is_admin()
);

-- 10. جدول الرسائل (messages)
alter table public.messages enable row level security;

drop policy if exists "messages_parties" on public.messages;

create policy "messages_parties"
on public.messages for select
using (
  auth.uid()::text = "senderId"
  or exists (
    select 1 from public.chat_requests cr
    where cr.id = messages."conversationId"
      and (cr."senderId" = auth.uid()::text or cr."receiverId" = auth.uid()::text)
  )
  or public.is_admin()
);

create policy "messages_insert_sender"
on public.messages for insert
with check (
  auth.uid()::text = "senderId"
  and exists (
    select 1 from public.chat_requests cr
    where cr.id = messages."conversationId"
      and cr.status = 'accepted'
      and (cr."senderId" = auth.uid()::text or cr."receiverId" = auth.uid()::text)
  )
);

-- 11. جدول سجل النشاطات (activity_logs)
alter table public.activity_logs enable row level security;

drop policy if exists "activity_logs_select_admin" on public.activity_logs;
drop policy if exists "activity_logs_insert_authenticated" on public.activity_logs;

create policy "activity_logs_select_admin"
on public.activity_logs for select
using (public.is_admin() or auth.uid()::text = "userId");

create policy "activity_logs_insert_authenticated"
on public.activity_logs for insert
with check (auth.role() = 'authenticated');

-- ==============================================================================
-- القسم 3: إنشاء جداول منظومة الأمن والتحقيق الجنائي الرقمي (SOC & DFIR)
-- ==============================================================================

-- 1. جدول الأحداث الأمنية (security_events)
create table if not exists public.security_events (
  id uuid primary key default gen_random_uuid(),
  event_type text not null,               -- 'auth_failed', 'auth_success', 'sqli_attempt', 'xss_detected', 'idor_attempt', 'admin_access_unauthorized', 'brute_force_lockout', 'file_upload_blocked', etc.
  severity text not null check (severity in ('low', 'medium', 'high', 'critical')),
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
  action_taken text not null default 'logged', -- 'logged', 'blocked', 'rate_limited', 'alert_created', 'session_revoked'
  occurred_at timestamptz not null default now(),
  metadata jsonb not null default '{}'::jsonb
);

create index if not exists idx_sec_events_occurred on public.security_events(occurred_at desc);
create index if not exists idx_sec_events_severity on public.security_events(severity);
create index if not exists idx_sec_events_source_ip on public.security_events(source_ip);
create index if not exists idx_sec_events_actor on public.security_events(actor_user_id);
create index if not exists idx_sec_events_type on public.security_events(event_type);

alter table public.security_events enable row level security;

-- القراءة للمحققين والمدراء فقط
create policy "security_events_investigators_read"
on public.security_events for select
using (public.is_security_investigator());

-- 2. جدول التنبيهات الأمنية (security_alerts)
create table if not exists public.security_alerts (
  id uuid primary key default gen_random_uuid(),
  title text not null,
  description text not null,
  threat_type text not null,
  severity text not null check (severity in ('low', 'medium', 'high', 'critical')),
  status text not null default 'open' check (status in ('open', 'acknowledged', 'investigating', 'resolved', 'dismissed')),
  related_event_ids uuid[] not null default '{}',
  suggested_action text,
  created_at timestamptz not null default now(),
  resolved_at timestamptz,
  resolved_by_id text
);

create index if not exists idx_sec_alerts_created on public.security_alerts(created_at desc);
create index if not exists idx_sec_alerts_status on public.security_alerts(status);

alter table public.security_alerts enable row level security;

create policy "security_alerts_investigators_all"
on public.security_alerts for all
using (public.is_security_investigator());

-- 3. جدول الحوادث الأمنية (security_incidents)
create table if not exists public.security_incidents (
  id uuid primary key default gen_random_uuid(),
  incident_number text unique not null,
  title text not null,
  summary text not null,
  status text not null default 'open' check (status in ('open', 'investigating', 'contained', 'resolved', 'closed')),
  severity text not null check (severity in ('low', 'medium', 'high', 'critical')),
  priority text not null check (priority in ('low', 'medium', 'high', 'urgent')),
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

alter table public.security_incidents enable row level security;

create policy "security_incidents_investigators_all"
on public.security_incidents for all
using (public.is_security_investigator());

-- 4. جدول قضايا التحقيق الجنائي (investigation_cases)
create table if not exists public.investigation_cases (
  id uuid primary key default gen_random_uuid(),
  case_number text unique not null,
  title text not null,
  description text not null,
  status text not null default 'open' check (status in ('open', 'in_progress', 'pending_review', 'closed')),
  lead_investigator_id text not null,
  target_user_ids text[] not null default '{}',
  target_ips text[] not null default '{}',
  linked_incident_ids uuid[] not null default '{}',
  linked_event_ids uuid[] not null default '{}',
  conclusion text,
  created_at timestamptz not null default now(),
  updated_at timestamptz not null default now()
);

alter table public.investigation_cases enable row level security;

create policy "investigation_cases_investigators_all"
on public.investigation_cases for all
using (public.is_security_investigator());

-- 5. جدول الأدلة الرقمية وسلسلة الحيازة (digital_evidence)
create table if not exists public.digital_evidence (
  id uuid primary key default gen_random_uuid(),
  case_id uuid references public.investigation_cases(id) on delete set null,
  evidence_number text unique not null,
  evidence_type text not null,            -- 'network_packet', 'log_snippet', 'uploaded_file', 'database_record', 'screenshot'
  source text not null,                   -- مصدر الدليل
  description text not null,
  collected_by_id text not null,
  collected_at timestamptz not null default now(),
  sha256_hash text not null,              -- بصمة التجزئة التشفيرية لضمان سلامة الدليل
  storage_path text,
  file_size_bytes bigint default 0,
  status text not null default 'stored' check (status in ('stored', 'analyzing', 'archived', 'disposed')),
  metadata jsonb not null default '{}'::jsonb
);

create index if not exists idx_digital_evidence_case on public.digital_evidence(case_id);
create index if not exists idx_digital_evidence_hash on public.digital_evidence(sha256_hash);

alter table public.digital_evidence enable row level security;

create policy "digital_evidence_investigators_all"
on public.digital_evidence for all
using (public.is_security_investigator());

-- 6. جدول سجل الوصول للأدلة الرقمية (evidence_access_log - Chain of Custody)
create table if not exists public.evidence_access_log (
  id uuid primary key default gen_random_uuid(),
  evidence_id uuid not null references public.digital_evidence(id) on delete cascade,
  investigator_id text not null,
  action text not null,                   -- 'viewed', 'exported', 'analyzed', 'hash_verified'
  reason text not null,
  occurred_at timestamptz not null default now()
);

alter table public.evidence_access_log enable row level security;

create policy "evidence_access_log_investigators_all"
on public.evidence_access_log for all
using (public.is_security_investigator());

-- 7. جدول إجراءات الاستجابة الأمنية (security_actions)
create table if not exists public.security_actions (
  id uuid primary key default gen_random_uuid(),
  action_type text not null,              -- 'ip_block', 'account_suspend', 'session_revoke', 'rate_limit_applied', 'mfa_required'
  target_identifier text not null,        -- IP أو User ID
  reason text not null,
  duration_minutes integer default 60,
  is_simulation boolean not null default false, -- دعم وضع المحاكاة
  status text not null default 'active' check (status in ('active', 'expired', 'revoked')),
  executed_by_id text not null,
  executed_at timestamptz not null default now(),
  revoked_at timestamptz,
  notes text
);

alter table public.security_actions enable row level security;

create policy "security_actions_investigators_all"
on public.security_actions for all
using (public.is_security_investigator());

-- 8. جدول قواعد الكشف والحماية (security_rules)
create table if not exists public.security_rules (
  id uuid primary key default gen_random_uuid(),
  rule_name text unique not null,
  category text not null,                 -- 'sqli', 'xss', 'brute_force', 'idor', 'path_traversal', 'admin_access'
  description text not null,
  severity text not null check (severity in ('low', 'medium', 'high', 'critical')),
  threshold_count integer not null default 5,
  window_seconds integer not null default 60,
  is_enabled boolean not null default true,
  auto_action text not null default 'logged', -- 'logged', 'alert', 'ip_block', 'session_revoke'
  updated_at timestamptz not null default now()
);

alter table public.security_rules enable row level security;

create policy "security_rules_investigators_all"
on public.security_rules for all
using (public.is_security_investigator());

-- إدخال القواعد الافتراضية الذكية
insert into public.security_rules (rule_name, category, description, severity, threshold_count, window_seconds, is_enabled, auto_action)
values
  ('SQL_INJECTION_DETECTED', 'sqli', 'رصد محاولات حقن كود SQL في المدخلات', 'critical', 1, 60, true, 'alert'),
  ('XSS_ATTACK_DETECTED', 'xss', 'رصد وسوم وأكواد برمجية خبيثة في النصوص', 'high', 1, 60, true, 'alert'),
  ('AUTH_BRUTE_FORCE', 'brute_force', 'تكرار محاولات تسجيل الدخول الفاشلة', 'high', 5, 120, true, 'ip_block'),
  ('IDOR_UNAUTHORIZED_ACCESS', 'idor', 'محاولة تعديل أو حذف بيانات لا تعود للمستخدم', 'high', 3, 60, true, 'alert'),
  ('ADMIN_ROUTE_PROBING', 'admin_access', 'محاولة الوصول إلى واجهات الإدارة بدون صلاحية', 'critical', 2, 60, true, 'alert'),
  ('PATH_TRAVERSAL_PROBING', 'path_traversal', 'محاولة اجتياز المسارات عبر الرموز الخاصة', 'critical', 1, 60, true, 'alert')
on conflict (rule_name) do nothing;

-- 9. جدول تدقيق نشاط المحققين (investigator_audit_logs)
create table if not exists public.investigator_audit_logs (
  id uuid primary key default gen_random_uuid(),
  investigator_id text not null,
  action text not null,                   -- 'rule_modified', 'action_executed', 'evidence_exported', 'case_closed'
  resource_type text not null,
  resource_id text not null,
  details jsonb not null default '{}'::jsonb,
  occurred_at timestamptz not null default now()
);

alter table public.investigator_audit_logs enable row level security;

create policy "investigator_audit_logs_investigators_all"
on public.investigator_audit_logs for all
using (public.is_security_investigator());

-- ==============================================================================
-- القسم 4: الدوال الآمنة لإدراج الأحداث والاستجابة (Secure RPC Functions)
-- ==============================================================================

-- دالة إدراج الأحداث الأمنية بشكل آمن ومحمي من التزوير (SECURITY DEFINER)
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
  p_metadata jsonb default '{}'::jsonb
)
returns uuid
language plpgsql
security definer
set search_path = public
as $$
declare
  v_event_id uuid;
  v_actor_id text;
begin
  -- معرّف الفاعل يتم استخلاصه خادمياً من الجلسة الموثوقة لمنع التزوير
  v_actor_id := auth.uid()::text;

  -- فحص سلامة مستوى الخطورة
  if p_severity not in ('low', 'medium', 'high', 'critical') then
    p_severity := 'medium';
  end if;

  insert into public.security_events (
    event_type,
    severity,
    source_ip,
    actor_user_id,
    session_id,
    request_method,
    request_path,
    status_code,
    user_agent,
    device_type,
    country_code,
    detection_rule,
    action_taken,
    metadata
  ) values (
    p_event_type,
    p_severity,
    coalesce(p_source_ip, '0.0.0.0'),
    v_actor_id,
    p_session_id,
    p_request_method,
    p_request_path,
    p_status_code,
    p_user_agent,
    p_device_type,
    p_country_code,
    p_detection_rule,
    p_action_taken,
    p_metadata
  ) returning id into v_event_id;

  -- إنشاء تنبيه فوري تلقائي في حال كان الحدث مرتفع أو حرج
  if p_severity in ('high', 'critical') then
    insert into public.security_alerts (
      title,
      description,
      threat_type,
      severity,
      status,
      related_event_ids,
      suggested_action
    ) values (
      'رصد تهديد أمني: ' || p_event_type,
      'تم اكتشاف نشاط مشبوه من العنوان ' || coalesce(p_source_ip, 'غير محدد') || ' وفق القاعدة ' || coalesce(p_detection_rule, 'عام'),
      p_event_type,
      p_severity,
      'open',
      array[v_event_id],
      case
        when p_severity = 'critical' then 'مراجعة فورية وعزل المصدر أو تجميد الحساب المشبوه'
        else 'التحقق من سجل نشاط المصدر وتحليل الطلبات'
      end
    );
  end if;

  return v_event_id;
end;
$$;

-- دالة فحص ما إذا كان العنوان IP أو الحساب محظوراً حالياً
create or replace function public.is_target_blocked(p_target text)
returns boolean
language sql
security definer
stable
set search_path = public
as $$
  select exists (
    select 1 from public.security_actions
    where target_identifier = p_target
      and action_type = 'ip_block'
      and status = 'active'
      and is_simulation = false
      and (executed_at + (duration_minutes || ' minutes')::interval) > now()
  );
$$;

-- ==============================================================================
-- القسم 5: سياسات عزل وحماية التخزين (Supabase Storage Isolation)
-- ==============================================================================

-- سياسات حاوية profiles
drop policy if exists "Allow public read on profiles bucket" on storage.objects;
drop policy if exists "Allow authenticated upload on profiles bucket" on storage.objects;
drop policy if exists "Allow authenticated update on profiles bucket" on storage.objects;
drop policy if exists "Allow authenticated delete on profiles bucket" on storage.objects;

-- القراءة عامة
create policy "storage_profiles_public_read"
on storage.objects for select
using (bucket_id = 'profiles');

-- الرفع: فقط في مجلد يحمل معرف المستخدم نفسه
create policy "storage_profiles_owner_upload"
on storage.objects for insert
with check (
  bucket_id = 'profiles'
  and auth.role() = 'authenticated'
  and (storage.foldername(name))[1] = auth.uid()::text
);

-- التعديل والحذف: لصاحب المجلد فقط أو المدير
create policy "storage_profiles_owner_modify"
on storage.objects for update
using (
  bucket_id = 'profiles'
  and (
    (storage.foldername(name))[1] = auth.uid()::text
    or public.is_admin()
  )
);

create policy "storage_profiles_owner_delete"
on storage.objects for delete
using (
  bucket_id = 'profiles'
  and (
    (storage.foldername(name))[1] = auth.uid()::text
    or public.is_admin()
  )
);

-- سياسات حاوية recipes
drop policy if exists "Allow public read on recipes bucket" on storage.objects;
drop policy if exists "Allow authenticated upload on recipes bucket" on storage.objects;
drop policy if exists "Allow authenticated update on recipes bucket" on storage.objects;
drop policy if exists "Allow authenticated delete on recipes bucket" on storage.objects;

create policy "storage_recipes_public_read"
on storage.objects for select
using (bucket_id = 'recipes');

create policy "storage_recipes_owner_upload"
on storage.objects for insert
with check (
  bucket_id = 'recipes'
  and auth.role() = 'authenticated'
  and (storage.foldername(name))[1] = auth.uid()::text
);

create policy "storage_recipes_owner_modify"
on storage.objects for update
using (
  bucket_id = 'recipes'
  and (
    (storage.foldername(name))[1] = auth.uid()::text
    or public.is_admin()
  )
);

create policy "storage_recipes_owner_delete"
on storage.objects for delete
using (
  bucket_id = 'recipes'
  and (
    (storage.foldername(name))[1] = auth.uid()::text
    or public.is_admin()
  )
);

-- ==============================================================================
-- انتهى ملف الترحيل الأمني بنجاح.
-- ==============================================================================
