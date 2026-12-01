-- =============================================
-- إعداد قاعدة البيانات - تنفيذ هذا الملف في Supabase SQL Editor
-- https://supabase.com/dashboard/project/mvkvsmjamzuyddriodew/sql
-- =============================================

-- =============================================
-- الخطوة 1: إصلاح جداول البيانات (إعادة إنشاء إن لزم)
-- =============================================

-- حذف الجداول القديمة بشكل آمن
drop table if exists activity_logs cascade;
drop table if exists visits cascade;
drop table if exists ratings cascade;
drop table if exists reports cascade;
drop table if exists comments cascade;
drop table if exists recipes cascade;
drop table if exists categories cascade;
drop table if exists profiles cascade;

-- تفعيل UUID
create extension if not exists "pgcrypto";

-- =============================================
-- إنشاء الجداول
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
  "viewHistoryIds" text[] not null default '{}'
);

create table categories (
  id text primary key,
  name text not null default '',
  description text,
  icon text,
  image text,
  "isActive" boolean not null default true,
  "recipesCount" integer not null default 0,
  "createdAt" text not null
);

create table recipes (
  id text primary key,
  title text not null default '',
  description text not null default '',
  "chefId" text not null default '',
  "categoryId" text not null default '',
  image text,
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
  difficulty text not null default 'متوسط',
  country text not null default '',
  "dishType" text not null default '',
  "createdAt" text not null,
  "updatedAt" text not null
);

create index idx_recipes_chefId on recipes("chefId");
create index idx_recipes_categoryId on recipes("categoryId");
create index idx_recipes_isDeleted on recipes("isDeleted");
create index idx_recipes_isApproved on recipes("isApproved");

create table comments (
  id text primary key,
  "recipeId" text not null default '',
  "userId" text not null default '',
  text text not null default '',
  replies jsonb not null default '[]',
  "createdAt" text not null
);

create index idx_comments_recipeId on comments("recipeId");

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

create table ratings (
  id text primary key,
  "recipeId" text not null default '',
  "userId" text not null default '',
  rating double precision not null default 0,
  "createdAt" text not null
);

create index idx_ratings_recipeId on ratings("recipeId");

create table visits (
  id text primary key,
  "recipeId" text not null default '',
  date text not null default '',
  count integer not null default 0,
  "createdAt" text not null default ''
);

create table activity_logs (
  id text primary key,
  "userId" text not null default '',
  action text not null default '',
  "targetId" text,
  "targetType" text,
  details text,
  "createdAt" text not null
);

-- =============================================
-- الخطوة 2: تعطيل RLS كاملاً لجميع الجداول
-- =============================================
alter table profiles disable row level security;
alter table recipes disable row level security;
alter table categories disable row level security;
alter table comments disable row level security;
alter table reports disable row level security;
alter table ratings disable row level security;
alter table visits disable row level security;
alter table activity_logs disable row level security;

-- =============================================
-- الخطوة 3: إضافة بيانات تجريبية
-- =============================================

-- تصنيفات
insert into categories (id, name, description, icon, "isActive", "recipesCount", "createdAt") values
('cat_1', 'حلويات', 'أشهى الحلويات العربية والغربية', '🍰', true, 2, '2024-01-01T00:00:00.000Z'),
('cat_2', 'أطباق رئيسية', 'الأطباق الرئيسية والمأكولات الشهية', '🍲', true, 3, '2024-01-01T00:00:00.000Z'),
('cat_3', 'مشروبات', 'مشروبات منعشة وصحية', '🥤', true, 1, '2024-01-01T00:00:00.000Z'),
('cat_4', 'سلطات', 'سلطات طازجة ومتنوعة', '🥗', true, 1, '2024-01-01T00:00:00.000Z'),
('cat_5', 'مقبلات', 'مقبلات لذيذة للمناسبات', '🍟', true, 0, '2024-01-01T00:00:00.000Z');

-- =============================================
-- الخطوة 4: إضافة حساب المدير في profiles
-- ملاحظة هامة: يجب أولاً إنشاء الحساب من Supabase Auth
-- اتبع الخطوات التالية:
-- 1. اذهب إلى Authentication > Users في لوحة Supabase
-- 2. اضغط "Invite User" أو "Add User"
-- 3. أدخل: admin@gmail.com / admin123
-- 4. انسخ الـ UUID الذي يظهر
-- 5. استبدل 'REPLACE_WITH_ADMIN_UUID' أدناه بالـ UUID
-- ثم نفّذ هذا الأمر:
-- =============================================

-- INSERT INTO profiles (id, name, email, password, phone, role, "isBanned", "isVerified", "createdAt")
-- VALUES (
--   'REPLACE_WITH_ADMIN_UUID',
--   'مدير النظام',
--   'admin@gmail.com',
--   '',
--   '0500000000',
--   'admin',
--   false,
--   true,
--   '2024-01-01T00:00:00.000Z'
-- );

-- =============================================
-- بيانات تجريبية: مستخدم شيف وبعض الوصفات
-- سيتم إضافتهم بعد إنشاء الحسابات الحقيقية
-- =============================================
