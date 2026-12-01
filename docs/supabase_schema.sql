-- =============================================
-- دار المأكولات - Supabase Database Schema
-- =============================================
-- 1. اذهب إلى https://supabase.com/dashboard/project/mvkvsmjamzuyddriodew
-- 2. افتح SQL Editor
-- 3. الصق هذا الملف كاملاً
-- 4. اضغط Run

-- =============================================
-- حذف الجداول السابقة إن وجدت
-- =============================================
drop table if exists activity_logs cascade;
drop table if exists visits cascade;
drop table if exists ratings cascade;
drop table if exists reports cascade;
drop table if exists comments cascade;
drop table if exists recipes cascade;
drop table if exists categories cascade;
drop table if exists profiles cascade;

-- =============================================
-- Enable UUID generation
-- =============================================
create extension if not exists "pgcrypto";

-- =============================================
-- 1. جدول الملفات الشخصية (Profiles)
-- يكافئ users collection في Firebase
-- =============================================
create table profiles (
  id text primary key,
  name text not null default '',
  email text not null default '',
  password text not null default '',
  phone text not null default '',
  "profileImage" text,
  bio text,
  role text not null default 'user',
  "isBanned" boolean not null default false,
  "isVerified" boolean not null default false,
  "createdAt" text not null,
  "followersIds" text[] not null default '{}',
  "followingChefIds" text[] not null default '{}',
  "favoriteRecipeIds" text[] not null default '{}',
  "viewHistoryIds" text[] not null default '{}',
  "isDeleted" boolean not null default false,
  "deletedAt" text
);
alter table profiles disable row level security;

-- =============================================
-- 2. جدول التصنيفات (Categories)
-- =============================================
create table categories (
  id text primary key,
  name text not null default '',
  description text,
  icon text,
  image text,
  "isActive" boolean not null default true,
  "recipesCount" integer not null default 0,
  "createdAt" text not null,
  "isDeleted" boolean not null default false,
  "deletedAt" text
);
alter table categories disable row level security;

-- =============================================
-- 3. جدول الوصفات (Recipes)
-- =============================================
create table recipes (
  id text primary key,
  title text not null default '',
  description text not null default '',
  "chefId" text not null default '',
  "categoryId" text not null default '',
  image text,
  "images" text[] not null default '{}',
  ingredients text[] not null default '{}',
  steps text[] not null default '{}',
  "stepTimers" integer[] not null default '{}',
  "cookingTime" integer not null default 30,
  servings integer not null default 4,
  "averageRating" double precision not null default 0,
  "ratingTaste" double precision not null default 0,
  "ratingEase" double precision not null default 0,
  "ratingPresentation" double precision not null default 0,
  "ratingCount" integer not null default 0,
  "likedByUserIds" text[] not null default '{}',
  "visitCount" integer not null default 0,
  "isApproved" boolean not null default true,
  "isDeleted" boolean not null default false,
  "deletedAt" text,
  difficulty text not null default 'متوسط',
  country text not null default '',
  "dishType" text not null default '',
  "createdAt" text not null,
  "updatedAt" text not null
);

-- Indexes للبحث
create index idx_recipes_chefId on recipes("chefId");
create index idx_recipes_categoryId on recipes("categoryId");
create index idx_recipes_isDeleted on recipes("isDeleted");
create index idx_recipes_isApproved on recipes("isApproved");
alter table recipes disable row level security;

-- =============================================
-- 4. جدول التعليقات (Comments)
-- =============================================
create table comments (
  id text primary key,
  "recipeId" text not null default '',
  "userId" text not null default '',
  text text not null default '',
  replies jsonb not null default '[]',
  "createdAt" text not null,
  "isDeleted" boolean not null default false,
  "deletedAt" text
);

create index idx_comments_recipeId on comments("recipeId");
alter table comments disable row level security;

-- =============================================
-- 5. جدول البلاغات (Reports)
-- =============================================
create table reports (
  id text primary key,
  "reporterId" text not null default '',
  target text not null default '',
  "targetId" text not null default '',
  reason text not null default '',
  description text,
  status text not null default 'pending',
  "createdAt" text not null,
  "resolvedAt" text
);
alter table reports disable row level security;

-- =============================================
-- 6. جدول التقييمات (Ratings)
-- =============================================
create table ratings (
  id text primary key,
  "recipeId" text not null default '',
  "userId" text not null default '',
  rating double precision not null default 0,
  "createdAt" text not null
);
alter table ratings disable row level security;

create index idx_ratings_recipeId on ratings("recipeId");

-- =============================================
-- 7. جدول الزيارات (Visits)
-- =============================================
create table visits (
  id text primary key,
  "recipeId" text not null default '',
  date text not null default '',
  count integer not null default 0,
  "createdAt" text not null default ''
);
alter table visits disable row level security;

-- =============================================
-- 8. جدول سجل النشاطات (Activity Logs)
-- =============================================
create table activity_logs (
  id text primary key,
  "userId" text not null default '',
  action text not null default '',
  "targetId" text,
  "targetType" text,
  details text,
  "createdAt" text not null
);
alter table activity_logs disable row level security;

-- =============================================
-- 9. إنشاء مستخدم Admin (اختياري)
-- =============================================
-- ملاحظة: يجب إنشاء الحساب عبر Supabase Auth أولاً
-- ثم إدراج السجل في جدول profiles
-- سنقوم بذلك من التطبيق لاحقاً


-- 1. السماح لأي شخص بقراءة الحسابات (لأنه تطبيق تواصل اجتماعي للوصفات)
create policy "Allow public select for profiles" 
on profiles for select 
using (true);

-- 2. السماح للمستخدم عند التسجيل بإدخال بياناته (نقوم بتحويل UUID الخاص بـ Auth لنص لمقارنته بالـ id)
create policy "Allow insert for self profiles" 
on profiles for insert 
with check (auth.uid()::text = id);

-- 3. السماح للمستخدم بتعديل حسابه الشخصي فقط
create policy "Allow update for owners" 
on profiles for update 
using (auth.uid()::text = id);




-- =============================================
-- 9. جدول الإشعارات (Notifications)
-- =============================================
create table notifications (
  id text primary key,
  "userId" text not null default '',
  type text not null default 'update',
  title text not null default '',
  body text not null default '',
  "relatedUserId" text,
  "relatedRecipeId" text,
  "isRead" boolean not null default false,
  "createdAt" text not null
);
alter table notifications disable row level security;

-- =============================================
-- 10. جدول طلبات المحادثة (Chat Requests)
-- =============================================
create table chat_requests (
  id text primary key,
  "senderId" text not null default '',
  "receiverId" text not null default '',
  status text not null default 'pending',
  "createdAt" text not null
);
alter table chat_requests disable row level security;

-- =============================================
-- 11. جدول الرسائل (Messages)
-- =============================================
create table messages (
  id text primary key,
  "conversationId" text not null default '',
  "senderId" text not null default '',
  text text not null default '',
  "isRead" boolean not null default false,
  "createdAt" text not null
);

alter table messages disable row level security;

ALTER TABLE categories DISABLE ROW LEVEL SECURITY;
ALTER TABLE recipes DISABLE ROW LEVEL SECURITY;
ALTER TABLE comments DISABLE ROW LEVEL SECURITY;
ALTER TABLE ratings DISABLE ROW LEVEL SECURITY;
ALTER TABLE reports DISABLE ROW LEVEL SECURITY;
ALTER TABLE visits DISABLE ROW LEVEL SECURITY;
ALTER TABLE activity_logs DISABLE ROW LEVEL SECURITY;
ALTER TABLE profiles DISABLE ROW LEVEL SECURITY;
ALTER TABLE categories DISABLE ROW LEVEL SECURITY;
ALTER TABLE recipes DISABLE ROW LEVEL SECURITY;
ALTER TABLE comments DISABLE ROW LEVEL SECURITY;
ALTER TABLE reports DISABLE ROW LEVEL SECURITY;
ALTER TABLE ratings DISABLE ROW LEVEL SECURITY;
ALTER TABLE visits DISABLE ROW LEVEL SECURITY;
ALTER TABLE activity_logs DISABLE ROW LEVEL SECURITY;
ALTER TABLE notifications DISABLE ROW LEVEL SECURITY;
ALTER TABLE chat_requests DISABLE ROW LEVEL SECURITY;
ALTER TABLE messages DISABLE ROW LEVEL SECURITY;

-- =============================================
-- سياسات التخزين (Storage)
-- =============================================
-- السماح للمستخدمين برفع وقراءة الصور في buckets
CREATE POLICY "Allow public read on profiles bucket"
ON storage.objects FOR SELECT
USING (bucket_id = 'profiles');

CREATE POLICY "Allow authenticated upload on profiles bucket"
ON storage.objects FOR INSERT
WITH CHECK (bucket_id = 'profiles' AND auth.role() = 'authenticated');

CREATE POLICY "Allow authenticated update on profiles bucket"
ON storage.objects FOR UPDATE
USING (bucket_id = 'profiles' AND auth.role() = 'authenticated');

CREATE POLICY "Allow authenticated delete on profiles bucket"
ON storage.objects FOR DELETE
USING (bucket_id = 'profiles' AND auth.role() = 'authenticated');

CREATE POLICY "Allow public read on recipes bucket"
ON storage.objects FOR SELECT
USING (bucket_id = 'recipes');

CREATE POLICY "Allow authenticated upload on recipes bucket"
ON storage.objects FOR INSERT
WITH CHECK (bucket_id = 'recipes' AND auth.role() = 'authenticated');

CREATE POLICY "Allow authenticated update on recipes bucket"
ON storage.objects FOR UPDATE
USING (bucket_id = 'recipes' AND auth.role() = 'authenticated');

CREATE POLICY "Allow authenticated delete on recipes bucket"
ON storage.objects FOR DELETE
USING (bucket_id = 'recipes' AND auth.role() = 'authenticated');