-- =============================================================
-- ترحيل: إضافة دعم الصور المتعددة للوصفات (Multiple Recipe Images)
-- التاريخ: نوفمبر 2026
-- =============================================================
-- التنفيذ:
--   1) اذهب إلى Supabase Dashboard > SQL Editor
--   2) الصق هذا الملف كاملاً واضغط Run
--
-- الوصف:
--   يضيف عمود "images" (مصفوفة نصية) إلى جدول recipes لتخزين روابط
--   جميع صور الوصفة. عمود "image" القديم يبقى كما هو (الصورة الرئيسية)
--   حفاظاً على التوافقية مع البيانات القديمة والتطبيقات السابقة.
-- =============================================================

-- 1) إضافة عمود الصور المتعددة (إن لم يكن موجوداً)
alter table recipes add column if not exists "images" text[] not null default '{}';

-- 2) ترحيل البيانات القديمة: تعبئة "images" من "image" للوصفات التي لا تملك صوراً متعددة
update recipes
set "images" = array["image"]
where ("image" is not null and "image" <> '')
  and ("images" is null or array_length("images", 1) is null or cardinality("images") = 0);

-- 3) تعبئة "image" من أول صورة في "images" للوصفات القديمة (عكس الترحيل للحفاظ على الاتساق)
update recipes
set "image" = "images"[1]
where ("image" is null or "image" = '')
  and cardinality("images") > 0;

-- 4) فهرس اختياري لتحسين الاستعلامات التي تفلتر على وجود صور
create index if not exists idx_recipes_images on recipes using gin ("images");

-- تم ✅ — يمكن الآن حفظ وعرض أي عدد من الصور لكل وصفة.
