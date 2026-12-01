-- ============================================================================
-- منظومة إدارة إصدارات تطبيق الهاتف وتتبع التحميلات الحقيقية
-- (App Releases & Real Downloads Tracking System)
-- ============================================================================

-- 1. تنظيف أي جداول سابقة غير مكتملة
DROP TABLE IF EXISTS public.app_downloads CASCADE;
DROP TABLE IF EXISTS public.app_releases CASCADE;

-- 2. جدول إصدارات تطبيق الهاتف (App Releases)
CREATE TABLE public.app_releases (
    id TEXT PRIMARY KEY DEFAULT gen_random_uuid()::text,
    version TEXT NOT NULL DEFAULT '1.0.1',
    build_number INTEGER NOT NULL DEFAULT 2,
    -- رابط APK حقيقي على مستودع GitHub القديم؛ لا يُغيّر قبل وجود release جديد.
    file_url TEXT NOT NULL DEFAULT 'https://github.com/aliyahya-wq/maanaklna/releases/download/1.0.1/app-release.apk',
    file_name TEXT NOT NULL DEFAULT 'dar-almakulat-v1.0.1.apk',
    file_size_bytes BIGINT NOT NULL DEFAULT 68157440, -- 65.0 MB تقريباً
    file_size_display TEXT NOT NULL DEFAULT '65.0 ميجابايت',
    release_notes TEXT DEFAULT 'نسخة مستقرة تدعم الهوية البصرية العصرية لمشاركة الطعام والتعرف التلقائي على الأجهزة.',
    min_os_version TEXT DEFAULT 'Android 6.0 فما فوق',
    is_active BOOLEAN NOT NULL DEFAULT true,
    download_count BIGINT NOT NULL DEFAULT 0,
    created_at TIMESTAMPTZ NOT NULL DEFAULT now(),
    updated_at TIMESTAMPTZ NOT NULL DEFAULT now()
);

-- 3. جدول سجل التحميلات الفعلي الحقيقي (App Downloads Log)
-- تم ضبط user_id كـ TEXT ليتطابق مع profiles.id
CREATE TABLE public.app_downloads (
    id TEXT PRIMARY KEY DEFAULT gen_random_uuid()::text,
    release_id TEXT REFERENCES public.app_releases(id) ON DELETE SET NULL,
    downloaded_at TIMESTAMPTZ NOT NULL DEFAULT now(),
    device_fingerprint TEXT,
    ip_address TEXT,
    platform TEXT DEFAULT 'Android',
    user_agent TEXT,
    user_id TEXT REFERENCES public.profiles(id) ON DELETE SET NULL,
    source TEXT DEFAULT 'web_home'
);

-- فهارس لتحسين سرعة الاستعلامات والتقارير
CREATE INDEX IF NOT EXISTS idx_app_downloads_downloaded_at ON public.app_downloads(downloaded_at DESC);
CREATE INDEX IF NOT EXISTS idx_app_downloads_device ON public.app_downloads(device_fingerprint);
CREATE INDEX IF NOT EXISTS idx_app_releases_active ON public.app_releases(is_active);

-- 4. تفعيل أمان مستوى الصفوف (Row Level Security - RLS)
ALTER TABLE public.app_releases ENABLE ROW LEVEL SECURITY;
ALTER TABLE public.app_downloads ENABLE ROW LEVEL SECURITY;

-- سياسات جدول الإصدارات:
-- أي زائر يمكنه قراءة الإصدارات النشطة لمعرفة رابط وبيانات التطبيق
DROP POLICY IF EXISTS "Public can view active app releases" ON public.app_releases;
CREATE POLICY "Public can view active app releases"
    ON public.app_releases FOR SELECT
    USING (true);

-- المديرون فقط يمكنهم إضافة أو تعديل بيانات الإصدار ورابط التحميل
DROP POLICY IF EXISTS "Admins can manage app releases" ON public.app_releases;
CREATE POLICY "Admins can manage app releases"
    ON public.app_releases FOR ALL
    USING (
        EXISTS (
            SELECT 1 FROM public.profiles
            WHERE profiles.id = auth.uid()::text AND profiles.role = 'admin'
        )
    );

-- سياسات جدول سجل التحميلات:
-- أي زائر أو مستخدم يمكنه تسجيل عملية تحميل (INSERT)
DROP POLICY IF EXISTS "Public can insert download logs" ON public.app_downloads;
CREATE POLICY "Public can insert download logs"
    ON public.app_downloads FOR INSERT
    WITH CHECK (true);

-- المديرون فقط يمكنهم استعراض سجل التحميلات والتحليلات
DROP POLICY IF EXISTS "Admins can view download logs" ON public.app_downloads;
CREATE POLICY "Admins can view download logs"
    ON public.app_downloads FOR SELECT
    USING (
        EXISTS (
            SELECT 1 FROM public.profiles
            WHERE profiles.id = auth.uid()::text AND profiles.role = 'admin'
        )
    );

-- 5. إجراء مخزن (RPC) لتسجيل التحميل وزيادة العداد الذري بشكل حقيقي
CREATE OR REPLACE FUNCTION public.record_app_download(
    p_release_id TEXT DEFAULT NULL,
    p_fingerprint TEXT DEFAULT NULL,
    p_ip TEXT DEFAULT NULL,
    p_platform TEXT DEFAULT 'Android',
    p_user_agent TEXT DEFAULT NULL,
    p_user_id TEXT DEFAULT NULL,
    p_source TEXT DEFAULT 'web_home'
)
RETURNS BIGINT
LANGUAGE plpgsql
SECURITY DEFINER
AS $$
DECLARE
    v_new_count BIGINT;
    v_actual_release_id TEXT := p_release_id;
BEGIN
    -- إذا لم يتم تمرير معرف إصدار محدد، نأخذ الإصدار النشط الحالي
    IF v_actual_release_id IS NULL OR v_actual_release_id = '' THEN
        SELECT id INTO v_actual_release_id 
        FROM public.app_releases 
        WHERE is_active = true 
        ORDER BY created_at DESC 
        LIMIT 1;
    END IF;

    -- إدراج سجل التحميل الفعلي
    INSERT INTO public.app_downloads (
        release_id,
        device_fingerprint,
        ip_address,
        platform,
        user_agent,
        user_id,
        source
    ) VALUES (
        v_actual_release_id,
        p_fingerprint,
        p_ip,
        COALESCE(p_platform, 'Android'),
        p_user_agent,
        p_user_id,
        COALESCE(p_source, 'web_home')
    );

    -- زيادة عداد التحميلات الفعلي في جدول الإصدار
    IF v_actual_release_id IS NOT NULL THEN
        UPDATE public.app_releases
        SET download_count = download_count + 1,
            updated_at = now()
        WHERE id = v_actual_release_id
        RETURNING download_count INTO v_new_count;
    ELSE
        SELECT COUNT(*) INTO v_new_count FROM public.app_downloads;
    END IF;

    RETURN COALESCE(v_new_count, 1);
END;
$$;

-- 6. إدراج الإصدار الافتراضي الأولي
INSERT INTO public.app_releases (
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
) VALUES (
    '1.0.1',
    2,
    'https://github.com/aliyahya-wq/maanaklna/releases/download/1.0.1/app-release.apk',
    'dar-almakulat-v1.0.1.apk',
    68157440,
    '65.0 ميجابايت',
    'إصدار مستقر يتميز بسرعة عالية، وتصميم دافئ لمجتمع مشاركة الطعام، ونظام التعرف الذكي على الأجهزة.',
    'Android 6.0 فما فوق',
    true,
    0
);
