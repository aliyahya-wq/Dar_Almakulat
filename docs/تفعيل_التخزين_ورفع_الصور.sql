-- ============================================================
-- تفعيل حاويات Supabase Storage وسياساتها
-- مشروع: دار المأكولات
-- التاريخ: 2026-11-25
-- ============================================================
-- شغّل هذا الملف من: Supabase Dashboard > SQL Editor > Run
-- لا يحتاج مفتاح service_role؛ أنت تُنفّذ بصلاحية مالك المشروع.
-- بعد تشغيله، أبلغ المساعد ليكمل رفع الـ76 صورة وتحديث الوصفات.
-- ============================================================

-- 1) إنشاء الحاويات العامة (إن لم تكن موجودة)
insert into storage.buckets (id, name, public, file_size_limit, allowed_mime_types)
values
  ('recipes', 'recipes', true, 52428800, array['image/jpeg','image/png','image/webp']::text[]),
  ('profiles', 'profiles', true, 52428800, array['image/jpeg','image/png','image/webp']::text[]),
  ('videos', 'videos', true, 52428800, null)
on conflict (id) do update set
  public = excluded.public,
  file_size_limit = excluded.file_size_limit,
  allowed_mime_types = excluded.allowed_mime_types;

-- 2) حذف أي سياسات قديمة بنفس الاسم لتجنب تكرارها
drop policy if exists "Allow public read on profiles bucket" on storage.objects;
drop policy if exists "Allow authenticated upload on profiles bucket" on storage.objects;
drop policy if exists "Allow authenticated update on profiles bucket" on storage.objects;
drop policy if exists "Allow authenticated delete on profiles bucket" on storage.objects;
drop policy if exists "Allow public read on recipes bucket" on storage.objects;
drop policy if exists "Allow authenticated upload on recipes bucket" on storage.objects;
drop policy if exists "Allow authenticated update on recipes bucket" on storage.objects;
drop policy if exists "Allow authenticated delete on recipes bucket" on storage.objects;
drop policy if exists "Allow public read on videos bucket" on storage.objects;
drop policy if exists "Allow authenticated upload on videos bucket" on storage.objects;

-- 3) سياسات حاوية profiles
create policy "Allow public read on profiles bucket"
  on storage.objects for select to public
  using (bucket_id = 'profiles');

create policy "Allow authenticated upload on profiles bucket"
  on storage.objects for insert to authenticated
  with check (bucket_id = 'profiles');

create policy "Allow authenticated update on profiles bucket"
  on storage.objects for update to authenticated
  using (bucket_id = 'profiles');

create policy "Allow authenticated delete on profiles bucket"
  on storage.objects for delete to authenticated
  using (bucket_id = 'profiles');

-- 4) سياسات حاوية recipes
create policy "Allow public read on recipes bucket"
  on storage.objects for select to public
  using (bucket_id = 'recipes');

create policy "Allow authenticated upload on recipes bucket"
  on storage.objects for insert to authenticated
  with check (bucket_id = 'recipes');

create policy "Allow authenticated update on recipes bucket"
  on storage.objects for update to authenticated
  using (bucket_id = 'recipes');

create policy "Allow authenticated delete on recipes bucket"
  on storage.objects for delete to authenticated
  using (bucket_id = 'recipes');

-- 5) سياسات حاوية videos
create policy "Allow public read on videos bucket"
  on storage.objects for select to public
  using (bucket_id = 'videos');

create policy "Allow authenticated upload on videos bucket"
  on storage.objects for insert to authenticated
  with check (bucket_id = 'videos');

-- 6) تحقق سريع (يجب أن تظهر ثلاث حاويات)
select id, name, public from storage.buckets order by name;
