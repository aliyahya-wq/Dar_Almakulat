-- ═══════════════════════════════════════════════════════════════════
--  دار المأكولات — الوصفات المعروضة للبيع + فيديوهات تعلم الطبخ
--  شغّل هذا الملف مرة واحدة من: Supabase Dashboard → SQL Editor → New query
-- ═══════════════════════════════════════════════════════════════════

-- ───────────────────────────────────────────────────────────────────
-- 1) أعمدة البيع في جدول الوصفات
-- ───────────────────────────────────────────────────────────────────
alter table public.recipes
  add column if not exists "isForSale" boolean not null default false,
  add column if not exists "showIngredientsAndSteps" boolean not null default true,
  add column if not exists "price" numeric(10, 2) not null default 0,
  add column if not exists "currency" text not null default 'SAR';

comment on column public.recipes."isForSale" is 'هل الوصفة معروضة للبيع';
comment on column public.recipes."showIngredientsAndSteps" is 'إظهار المكونات والخطوات (false = مخفية للمشترين)';
comment on column public.recipes."price" is 'سعر الوصفة';
comment on column public.recipes."currency" is 'عملة السعر (SAR, AED, EGP ...)';

-- ───────────────────────────────────────────────────────────────────
-- 2) جدول فيديوهات تعلم الطبخ
-- ───────────────────────────────────────────────────────────────────
create table if not exists public.cooking_videos (
  id                text primary key,
  "chefId"          text not null,
  "chefName"        text not null default '',
  title             text not null,
  description       text not null default '',
  category          text not null default 'أساسيات',
  level             text not null default 'مبتدئ',
  "durationMinutes" integer not null default 0,
  "sourceType"      text not null default 'link',   -- link | upload | local
  "videoUrl"        text not null,
  provider          text not null default 'other',  -- youtube | vimeo | facebook | instagram | tiktok | dailymotion | direct | other
  "thumbnailUrl"    text,
  "isApproved"      boolean not null default true,
  "isDeleted"       boolean not null default false,
  views             integer not null default 0,
  "createdAt"       timestamptz not null default now(),
  "updatedAt"       timestamptz not null default now()
);

create index if not exists idx_cooking_videos_chef
  on public.cooking_videos ("chefId");
create index if not exists idx_cooking_videos_created
  on public.cooking_videos ("createdAt" desc);

alter table public.cooking_videos enable row level security;

-- قراءة عامة للفيديوهات غير المحذوفة
drop policy if exists "cooking_videos_select" on public.cooking_videos;
create policy "cooking_videos_select" on public.cooking_videos
  for select using ("isDeleted" = false);

-- النشر: للمستخدم المسجّل باسمه فقط
drop policy if exists "cooking_videos_insert" on public.cooking_videos;
create policy "cooking_videos_insert" on public.cooking_videos
  for insert to authenticated
  with check (auth.uid()::text = "chefId");

-- التعديل: لصاحب الفيديو فقط
drop policy if exists "cooking_videos_update" on public.cooking_videos;
create policy "cooking_videos_update" on public.cooking_videos
  for update to authenticated
  using (auth.uid()::text = "chefId")
  with check (auth.uid()::text = "chefId");

-- الحذف: لصاحب الفيديو فقط
drop policy if exists "cooking_videos_delete" on public.cooking_videos;
create policy "cooking_videos_delete" on public.cooking_videos
  for delete to authenticated
  using (auth.uid()::text = "chefId");

-- ───────────────────────────────────────────────────────────────────
-- 3) حاوية التخزين للفيديوهات المرفوعة من الجهاز
-- ───────────────────────────────────────────────────────────────────
insert into storage.buckets (id, name, public)
values ('videos', 'videos', true)
on conflict (id) do nothing;

drop policy if exists "videos_public_read" on storage.objects;
create policy "videos_public_read" on storage.objects
  for select using (bucket_id = 'videos');

drop policy if exists "videos_auth_insert" on storage.objects;
create policy "videos_auth_insert" on storage.objects
  for insert to authenticated
  with check (bucket_id = 'videos');

drop policy if exists "videos_auth_update" on storage.objects;
create policy "videos_auth_update" on storage.objects
  for update to authenticated
  using (bucket_id = 'videos');

drop policy if exists "videos_auth_delete" on storage.objects;
create policy "videos_auth_delete" on storage.objects
  for delete to authenticated
  using (bucket_id = 'videos');

-- ═══════════════════════════════════════════════════════════════════
--  انتهى ✅
-- ═══════════════════════════════════════════════════════════════════
