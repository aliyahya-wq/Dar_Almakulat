-- ============================================================================
-- جدول إعدادات المنصة: بيانات التواصل والحسابات الاجتماعية
-- (Site Settings — Contact Info & Social Accounts)
-- نفّذ هذا الملف من: Supabase Dashboard → SQL Editor → New query → Run
-- ============================================================================

-- 1. دالة التحقق من صلاحية المدير (آمنة للتكرار)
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
      and coalesce("isBanned", false) = false
      and coalesce("isDeleted", false) = false
  );
$$;

-- 2. جدول الإعدادات (صف واحد فقط بالمعرّف site)
create table if not exists public.site_settings (
    id text primary key default 'site',
    contact_email text not null default 'support@daralmakulat.com',
    contact_phone text not null default '+966500000000',
    whatsapp text not null default '+966500000000',
    support_hours text not null default 'يومياً من 9 صباحاً حتى 9 مساءً',
    address text not null default 'الرياض، المملكة العربية السعودية',
    instagram_url text not null default 'https://instagram.com/daralmakulat',
    tiktok_url text not null default 'https://tiktok.com/@daralmakulat',
    youtube_url text not null default 'https://youtube.com/@daralmakulat',
    facebook_url text not null default 'https://facebook.com/daralmakulat',
    x_url text not null default 'https://x.com/daralmakulat',
    updated_at timestamptz not null default now()
);

-- 3. إنشاء الصف الافتراضي (روابط وهمية قابلة للتعديل من لوحة التحكم)
insert into public.site_settings (id)
values ('site')
on conflict (id) do nothing;

-- 4. تفعيل الحماية وسياسات الوصول
alter table public.site_settings enable row level security;

drop policy if exists "site_settings_public_read" on public.site_settings;
drop policy if exists "site_settings_admin_insert" on public.site_settings;
drop policy if exists "site_settings_admin_update" on public.site_settings;

-- الجميع (زوار ومسجلون) يقرأون بيانات التواصل والروابط لعرضها في التذييل
create policy "site_settings_public_read"
on public.site_settings
for select
using (true);

-- المدير فقط يستطيع الإضافة والتعديل من لوحة التحكم
create policy "site_settings_admin_insert"
on public.site_settings
for insert
with check (public.is_admin());

create policy "site_settings_admin_update"
on public.site_settings
for update
using (public.is_admin())
with check (public.is_admin());

-- 5. التأكد من وجود صف الإصدار النشط لتظهر نسخة التطبيق تلقائياً
-- ملاحظة: رابط APK التالي حقيقي ويشير إلى مستودع الإصدار القديم على GitHub؛
-- تغييره إلى مسار جديد قبل إنشاء release جديد سيكسر زر التحميل، لذلك يُبقى كما هو.
insert into public.app_releases (
    version,
    build_number,
    file_url,
    file_name,
    file_size_bytes,
    file_size_display,
    release_notes,
    min_os_version,
    is_active,
    download_count
)
select
    '1.0.1',
    2,
    'https://github.com/aliyahya-wq/maanaklna/releases/download/1.0.1/app-release.apk',
    'dar-almakulat-v1.0.1.apk',
    68157440,
    '65.0 ميجابايت',
    'نسخة مستقرة تدعم الهوية البصرية العصرية لمشاركة الطعام والتعرف التلقائي على الأجهزة.',
    'Android 6.0 فما فوق',
    true,
    0
where not exists (select 1 from public.app_releases);
