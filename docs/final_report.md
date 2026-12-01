# التقرير النهائي — المراحل السبع للأمن السيبراني والتحقيق الجنائي الرقمي
**المنصة:** دار المأكولات / Dar Al-Makulat  
**التاريخ:** 2026-11-26  
**المشروع الحي:** `https://mvkvsmjamzuyddriodew.supabase.co`  
**الحالة:** الكود والاختبارات مكتملة محلياً؛ **لم يُطبَّش شيء على Supabase الحي** لغياب `service_role`/`.env` وCLI.

---

## 1. ملخص تنفيذي

تم توحيد هوية المنصة تحت **دار المأكولات / Dar Al-Makulat** (`dar_almakulat`, `DarAlmakulatApp`, `com.daralmakulat.app`)، واكتملت منظومة الأمن والتحقيق الجنائي الرقمي عبر سبع مراحل: قاعدة بيانات مؤمّنة، مصادقة مشددة، حماية أدلة وتخزين، دوال طرفية fail-closed، لوحة SOC عربية بـ15 قسماً، ربط Flutter صادق بالخادم، ونشر/نسخ احتياطي/توقيع release.

لا توجد بيانات تجريبية تُعرض كحقيقية، ولا `service_role` في الواجهة، ولا كلمات مرور ثابتة، ولا ادعاء بحماية مطلقة أو WAF خارجي غير مُهيّأ.

---

## 2. ما أُنجز في المراحل السبع

| المرحلة | الهدف | ما أُنجز فعلياً | التحقق |
|---|---|---|---|
| **1** | قاعدة البيانات والسياسات | هجرة واحدة معتمدة `supabase/migrations/20261125_security_and_forensics_final.sql`: 9 جداول SOC + `security_rate_limits` + `security_notification_delivery`، أعمدة `event_id`/`notification_sent`/`notification_error`/`retention_until`، RLS وسياسات منفصلة لكل عملية، ownership checks، GRANT/EXECUTE بأقل صلاحيات، Storage policies. لا حذف جداول أو بيانات؛ تُسقط فقط سياسات قديمة مراجَعة عبر `_soc_set_policy` مع `p_schema` صريح. | الهجرة طُبّقت **مرتين** على PostgreSQL 17.1 محلي بلا أخطاء؛ `supabase/tests/rls_negative_tests.sql` مرّ بـ**18/18 PASS** بعد تضييق EXECUTE على `apply_evidence_retention` وثلاث دوال إضافية. |
| **2** | حماية Auth | MFA/TOTP إلزامي للوصول إلى SOC، إعادة مصادقة OTP، إبطال جلسات أخرى/كل الجلسات، تدقيق نجاح/فشل الدخول ببصمة بريد SHA-256، عرض `lastAuditError` بدل ابتلاعه، رفض رفع دور ذاتي، منع كتابة كلمات المرور إلى `profiles`، إزالة `resetPasswordDirect` وجعل الاستعادة OTP-only. | `flutter analyze` نظيف؛ `auth_provider.dart` يمرّر كل مسارات التدقيق؛ لا دور إداري مشتق من البريد. |
| **3** | حماية Storage والأدلة | روابط موقّعة قصيرة الأمد، تحقق SHA-256 خادمي، سجل حيازة `evidence_access_log`، تضييق سياسات `videos`، ولا يُمنح رابط دائم للعميل. الأدلة النصية تُتحقق عبر RPC `verify_evidence_integrity`. | اختبار `STORAGE_OWNERSHIP` نجح؛ `apksigner` و`keytool` استخدمهما للتحقق؛ الدوال الطرفية اجتازت `deno check`. |
| **4** | Edge Functions | 7 دوال: `security-event-ingest`, `security-incident-response`, `security-alert-dispatch`, `investigation-report`, `security-evidence-vault`, `security-event-export`, `security-health-check`. CORS بأصل محدد من `ALLOWED_ORIGINS`، MFA/reauth افتراضياً، rate limiting، تحقق مدخلات، تدقيق، إرسال تنبيه فعلي إن وُجد webhook/Resend، إجراءات استجابة حقيقية (حظر حساب + `signOut(global)`، حظر IP يُطبّق على البوابة، WAF خارجي اختياري). العميل لا يختار `action_taken`؛ بل يثبّته `logged`. | `deno check` نجح على 13 ملف TS بخروج 0؛ `deno test` نجح **7/7**. |
| **5** | لوحة SOC | `SocShell` بـ15 قسماً RTL، بحث/تصفية، Realtime على جداول SOC الـ9 + سجل الحيازة وفق RLS، بث سجلات حساسة للمخولين فقط، ثيمات نهاري/ليلي/تلقائي موحّدة. الأدوار: `admin`/`super_admin` يريان لوحة التحكم + SOC؛ `security_admin`/`security_investigator`/`soc_analyst` يرون SOC فقط. بعد الدخول بأي دور → الصفحة الرئيسية. | `flutter test` **25/25** يشمل `soc_role_navigation_test.dart` و`admin_theme_test.dart`. |
| **6** | الربط والتنظيف | `security_provider.dart` أُعيد بناؤه: لا `_seedSampleData()`، كل البيانات من Supabase، أخطاء `SecurityOperationException`/`SecurityFunctionException` تظهر، الأزرار `async/await` ولا رسالة نجاح إلا بعد تأكيد الخادم. أُزيلت ادعاءات `country_code: 'SA'` وMAC/اسم جهاز وهمي وWAF غير مهيّأ. أُزيل `supabase_auth_ui`. | analyze نظيف؛ محاكاة الهجوم أصبحت اختباراً محلياً للكشف فقط. |
| **7** | النشر والنسخ الاحتياطي | `scripts/deploy_supabase.ps1`، `.github/workflows/ci.yml`، توقيع Release عبر `android/key.properties` بدل debug، `docs/backup_restore.md`. كل الأسرار مستبعدة من Git. | نتائج البناء أدناه؛ `SUPABASE_CLI_NOT_INSTALLED` حالياً؛ النشر الحي مؤجل. |

---

## 3. نتائج التحقق النهائية

| الفحص | النتيجة |
|---|---|
| `flutter analyze` | `No issues found!` |
| `flutter test` | `25/25 — All tests passed!` |
| `flutter build web --release` | نجح → `build/web/index.html` |
| `flutter build apk --release` | نجح → `build/app/outputs/flutter-apk/app-release.apk` (78.2MB) |
| `apksigner verify --print-certs` | `Verifies`؛ v2=true؛ signer DN=`CN=Dar Al-Makulat, OU=Mobile, O=Dar Al-Makulat, L=Riyadh, ST=Riyadh, C=SA`؛ SHA-256=`dbf6e1c301abf48d6d9c821f8390d3f3894c41073c4e20e997b5517c7d56f11c` |
| بصمة APK | `A1A665CB99920E8CF9023D7E07F36D8AD67F4A5CF8CC3D86F16B95B79D51B610` |
| مقارنة بمفتاح debug | بصمة debug `95:72:CB:B2:...:34:6D` **مختلفة**؛ APK ليس موقّعاً بـdebug |
| `deno check --config supabase/functions/deno.json` | خروج 0 لجميع ملفات الدوال والمشاركة |
| `deno test --config supabase/functions/deno.json` | `7 passed | 0 failed` |
| الهجرة المحلية | طُبّقت مرتين بلا أخطاء على `soc_test` Port `55432` |
| اختبارات RLS السلبية | `18/18 PASS` مع `ROLLBACK`؛ لا تعديل دائم |

---

## 4. حدود واضحة وماذا لم يحدث بعد

1. **لا تطبيق حي:** لا `service_role` ولا `.env.supabase` في المستودع، وSupabase CLI غير مثبّت حالياً. لم تُنفَّذ الهجرة أو الدوال على المشروع الحي؛ الفحوص السابقة أظهرت 404s لجداول/دوال SOC. لا يُعدّ العمل منتهياً تشغيلِياً قبل تشغيل `scripts/deploy_supabase.ps1` ثم فحوص `docs/backup_restore.md`.
2. **التنبيهات:** لا `ALERT_WEBHOOK_URL` ولا `RESEND_API_KEY` مُهيّأة؛ الكود يُسجّل فشل الإرسال ولا يدّعي وصول تنبيه.
3. **WAF/CDN:** لا `IP_BLOCK_WEBHOOK_URL`؛ المطبَّق فعلياً هو حظر على مستوى التطبيق/الجلسات. لا يُعرض ادعاء حظر WAF خارجي إلا عند ضبط الـwebhook.
4. **MFA:** مُفعّل في الكود والدوال افتراضياً، لكن حسابات Supabase الحقيقية تحتاج تسجيل عامل TOTP فعلي من بوابة SOC. لا يُقال إن جميع الحسابات مسجّلة إلا بعد التحقق من `auth.users`.
5. **قاعدة الاختبار المحلية:** `soc_test` مع stub `auth`/`storage` ليست Supabase الحي؛ نجاحها يعني صحة SQL/RLS منطقياً لا أكثر.
6. **توقيع Android:** keystore المحلي `android/daralmakulat-release.jks` وكلمة `ChangeMeLocalOnly` للبناء المحلي فقط ومستبعدان من Git. الإنتاج يحتاج أسرار CI: `ANDROID_KEYSTORE_BASE64`, `ANDROID_STORE_PASSWORD`, `ANDROID_KEY_ALIAS`, `ANDROID_KEY_PASSWORD`. بدونها يتخطّى workflow بناء APK.
7. **مفتاح Firebase الخارجي** (`maanaklna`) لم يُغيّر، وجسر البريد القديم في `supabase_service.dart` أُبقي لضمان الدخول؛ رابط APK لم يتغير: `https://github.com/aliyahya-wq/maanaklna/releases/download/1.0.1/app-release.apk`.
8. **الحماية ليست مطلقة:** هذه ضوابط هندسية قابلة للتحقق، لا ضمان أمني مطلق.

---

## 5. ملفات محورية

- `supabase/migrations/20261125_security_and_forensics_final.sql` — الهجرة النهائية الوحيدة المطبَّقة.
- `supabase/tests/rls_negative_tests.sql` — 18 فحصاً سلبياً.
- `supabase/functions/` — 7 دوال + `_shared`.
- `lib/services/security_function_client.dart`, `security_auth_service.dart`, `security_response_service.dart`, `evidence_vault_service.dart`, `security_monitoring_service.dart`.
- `lib/providers/auth_provider.dart`, `security_provider.dart`.
- `lib/screens/security/soc_dashboard_screen.dart`, `soc_login_screen.dart`.
- `scripts/deploy_supabase.ps1`, `.github/workflows/ci.yml`, `docs/backup_restore.md`.
- `android/app/build.gradle.kts`, `android/key.properties` (مستبعد من Git), `.gitignore`.

الملفان القديمان `docs/security_hardening_migration.sql` و`supabase/migrations/20261125_security_and_forensics_core.sql` **مرجعان تاريخيان ولا يُطبّقان**.

---

## 6. الخطوة التالية للمالك

1. وفّر Supabase CLI و`SUPABASE_ACCESS_TOKEN` وبيانات `service_role` في مدير أسرار فقط.
2. خذ نسخة احتياطية حسب `docs/backup_restore.md`.
3. شغّل `./scripts/deploy_supabase.ps1 -Yes`.
4. نفّذ فحوص ما بعد النشر في `docs/backup_restore.md` (RLS، السياسات، EXECUTE، الأدوار، health-check، CORS).
5. فعّل MFA لحسابات الإدارة/المحققين، ثم أعد بناء APK بالأسرار الإنتاجية واستبدل رابط الإصدار إن لزم.
6. دوّن النشر في سجل التغييرات مع بصمتي الهجرة وAPK.
