-- توحيد بريد العرض في قاعدة البيانات تحت اسم «دار المأكولات»
-- نُفِّذ بالفعل على المشروع السحابي عبر REST بصلاحية حساب المدير.
-- يمكن إعادة تشغيله بأمان من SQL Editor؛ لا يغيّر كلمات المرور ولا معرّفات المستخدمين.

update public.profiles
set email = replace(email, '@maanaklna.com', '@daralmakulat.com')
where email like '%@maanaklna.com';

-- تحقق: يجب أن يعيد 0 صفوف
select id, email
from public.profiles
where email like '%@maanaklna.com';

-- ملاحظة مهمة:
-- Supabase Auth لا يزال يحتفظ ببريد الحسابات التجريبية القديم في جدول auth.users،
-- لأن تغيير بريد Auth بدون service_role أو تأكيد من صندوق البريد غير ممكن.
-- التطبيق يتعامل مع ذلك تلقائياً عبر SupabaseService._authEmailFor():
--   admin@daralmakulat.com  -> admin@maanaklna.com
--   subadmin@daralmakulat.com -> subadmin@maanaklna.com
--   sec-admin@daralmakulat.com -> sec-admin@maanaklna.com
--   user001..099@daralmakulat.com -> user001..099@maanaklna.com
-- أي مستخدم جديد يُسجَّل بالبريد الجديد يعمل مباشرة بدون تحويل.
