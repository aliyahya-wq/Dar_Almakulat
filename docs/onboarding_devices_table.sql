-- =========================================================================
-- جدول التعرف على الأجهزة والشبكة لمنع تكرار الواجهات الترحيبية
-- (Onboarding Device & IP Recognition Table)
-- =========================================================================
-- يتم تنفيذ هذا الاستعلام داخل Supabase SQL Editor
-- الرابط: https://supabase.com/dashboard/project/mvkvsmjamzuyddriodew/sql
-- =========================================================================

-- 1. إنشاء جدول تتبع الأجهزة المسجلة
CREATE TABLE IF NOT EXISTS onboarding_devices (
  id TEXT PRIMARY KEY,                           -- معرّف السجل الفريد (dev_...)
  device_uuid TEXT,                              -- المعرف الثابت المولد للجهاز
  device_fingerprint TEXT NOT NULL,             -- البصمة الرقمية المشفرة SHA-256
  ip_address TEXT,                               -- عنوان الـ IP الحقيقي للشبكة
  platform TEXT,                                 -- نظام التشغيل (android, iOS, windows, macOS, etc.)
  is_web BOOLEAN DEFAULT FALSE,                  -- هل الدخول عبر متصفح الويب؟
  screen_resolution TEXT,                        -- دقة الشاشة وكثافة البكسل
  language TEXT,                                 -- لغة وإقليم الجهاز
  timezone TEXT,                                 -- المنطقة الزمنية للجهاز
  has_seen_onboarding BOOLEAN NOT NULL DEFAULT TRUE, -- تم مشاهدة الواجهات الترحيبية
  first_seen_at TEXT NOT NULL,                  -- تاريخ أول ظهور للجهاز
  last_seen_at TEXT NOT NULL                    -- تاريخ آخر دخول للجهاز
);

-- 2. إنشاء الفهارس للبحث السريع والفوري في أجزاء من الثانية
CREATE INDEX IF NOT EXISTS idx_onboarding_devices_fingerprint 
  ON onboarding_devices(device_fingerprint);

CREATE INDEX IF NOT EXISTS idx_onboarding_devices_ip 
  ON onboarding_devices(ip_address);

CREATE INDEX IF NOT EXISTS idx_onboarding_devices_platform 
  ON onboarding_devices(platform);

-- 3. تفعيل سياسات الأمان (RLS) للسماح بقراءة وتسجيل الأجهزة لجميع الزوار (anon & authenticated)
ALTER TABLE onboarding_devices ENABLE ROW LEVEL SECURITY;

DROP POLICY IF EXISTS "allow_public_read_onboarding_devices" ON onboarding_devices;
CREATE POLICY "allow_public_read_onboarding_devices"
  ON onboarding_devices FOR SELECT
  TO anon, authenticated
  USING (true);

DROP POLICY IF EXISTS "allow_public_insert_onboarding_devices" ON onboarding_devices;
CREATE POLICY "allow_public_insert_onboarding_devices"
  ON onboarding_devices FOR INSERT
  TO anon, authenticated
  WITH CHECK (true);

DROP POLICY IF EXISTS "allow_public_update_onboarding_devices" ON onboarding_devices;
CREATE POLICY "allow_public_update_onboarding_devices"
  ON onboarding_devices FOR UPDATE
  TO anon, authenticated
  USING (true);

-- 4. تعليق وصفي للجدول في قاعدة البيانات
COMMENT ON TABLE onboarding_devices IS 'جدول التعرف الذكي على أجهزة المستخدمين وعناوين الـ IP لضمان عرض واجهات الترحيب لمرة واحدة فقط';
