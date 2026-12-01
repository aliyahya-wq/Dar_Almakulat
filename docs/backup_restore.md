# النسخ الاحتياطي والاستعادة — دار المأكولات / Supabase

> هذا الدليل جزء من المرحلة 7. لا يُخزَّن أي `service_role` أو كلمة مرور قاعدة بيانات داخل المستودع.
> كل الأوامر أدناه تقرأ الأسرار من متغيرات بيئة محلية/مدير أسرار وتطبع فقط أسماء الملفات لا قيم الأسرار.

## 1. القواعد الذهبية

1. خذ نسخة احتياطية **قبل** أي تشغيل للهجرة أو نشر للدوال الطرفية.
2. لا تعتمد على JSON تصديره التطبيق كنسخة احتياطية؛ التصدير للتحقيق فقط.
3. لا تستعيد نسخة قديمة فوق قاعدة حية دون نسخة جديدة أولاً.
4. بعد أي استعادة، أعد تشغيل الهجرة المعتمدة ثم تحقق من RLS والدوال.
5. ملفات Storage لا تدخل في `pg_dump`؛ تحتاج نسخة منفصلة.
6. لا تضع `SUPABASE_DB_URL` أو `SUPABASE_SERVICE_ROLE_KEY` في `.git` أو في سجلات CI.

## 2. المتغيرات المطلوبة

في PowerShell (من مدير الأسرار، لا من ملف مُودَع):

```powershell
$env:SUPABASE_PROJECT_REF = 'mvkvsmjamzuyddriodew'
$env:SUPABASE_ACCESS_TOKEN = '<personal access token>'
$env:SUPABASE_DB_URL = '<postgres connection string from secret manager>'
$env:STORAGE_S3_ENDPOINT = '<supabase storage s3 endpoint>'
$env:STORAGE_S3_BUCKET = '<bucket name>'
$env:STORAGE_S3_ACCESS_KEY = '<from secret manager>'
$env:STORAGE_S3_SECRET_KEY = '<from secret manager>'
```

## 3. النسخ الاحتياطي الكامل قبل النشر

### 3.1 قاعدة البيانات (منطقي — مضغوط)

```powershell
$stamp = Get-Date -Format 'yyyyMMdd_HHmmss'
New-Item -ItemType Directory -Force -Path backups | Out-Null
pg_dump --format=custom --no-owner --no-privileges `
  --schema=public --schema=auth --schema=storage `
  --file "backups/daralmakulat_db_$stamp.dump" $env:SUPABASE_DB_URL
```

إن منعت صلاحياتك تصدير `auth` أو `storage`، استخدم **Point-in-Time Recovery** من لوحة Supabase كمرجع رسمي، وصدّر `public` فقط محلياً.

### 3.2 ملفات Storage

إن كانت حزمة S3 مفعّلة للمشروع:

```powershell
aws s3 sync "s3://$env:STORAGE_S3_BUCKET" "backups/storage_$stamp" `
  --endpoint-url $env:STORAGE_S3_ENDPOINT
```

وإلا استخدم أداة التصدير المتاحة في لوحة Supabase Storage، واحفظ الناتج في `backups/storage_<timestamp>/` مع قائمة بأسماء الملفات وأحجامها وبصمات SHA-256.

### 3.3 فهرس النسخة

أنشئ `backups/manifest_$stamp.txt` يحتوي على:

- وقت النسخة ومعرّف المشروع.
- اسم ملف `pg_dump` وبصمة SHA-256 له.
- عدد ملفات Storage وإجمالي الحجم.
- إصدار الهجرة المنفّذ: `20261125_security_and_forensics_final.sql`.
- إصدار التطبيق/APK إن وُجد.

```powershell
Get-FileHash "backups/daralmakulat_db_$stamp.dump" -Algorithm SHA256 |
  Select-Object Path, Hash | Format-List
```

## 4. النشر المعتمد

```powershell
$env:SUPABASE_PROJECT_REF = 'mvkvsmjamzuyddriodew'
$env:SUPABASE_ACCESS_TOKEN = '<from secret manager>'
./scripts/deploy_supabase.ps1 -Yes
```

السكربت:

- يرفض العمل بدون `SUPABASE_PROJECT_REF` و`SUPABASE_ACCESS_TOKEN` وCLI مثبّت.
- يطبّق `supabase/migrations/20261125_security_and_forensics_final.sql` عبر `supabase db push` (قابل لإعادة التنفيذ).
- يضبط أسرار الدوال الطرفية من `.env.supabase` (مستبعد من Git) أو من متغيرات بيئة مسموح بها فقط، دون طباعتها.
- ينشر الدوال السبع: `security-event-ingest`, `security-incident-response`, `security-alert-dispatch`, `investigation-report`, `security-evidence-vault`, `security-event-export`, `security-health-check`.

## 5. الاستعادة

### 5.1 استعادة قاعدة البيانات

لحالة طوارئ، استخدم PITR من لوحة Supabase إلى نقطة زمنية سابقة.

لاستعادة نسخة منطقية إلى قاعدة فارغة/مخصصة للاختبار:

```powershell
pg_restore --no-owner --no-privileges `
  --dbname "$env:SUPABASE_DB_URL" "backups/daralmakulat_db_$stamp.dump"
```

إذا أردت استبدال مخطط موجود، أضف `--clean --if-exists` **فقط** بعد نسخة احتياطية جديدة وتأكيد كتابي من المالك. لا تستخدمه على قاعدة إنتاج مباشرة.

### 5.2 استعادة Storage

```powershell
aws s3 sync "backups/storage_$stamp" "s3://$env:STORAGE_S3_BUCKET" `
  --endpoint-url $env:STORAGE_S3_ENDPOINT
```

ثم قارن عدد الملفات وبصماتها بـ`manifest`.

### 5.3 بعد الاستعادة

1. أعد تشغيل الهجرة المعتمدة (قد تُعيد النسخة القديمة سياسات قديمة):

```powershell
./scripts/deploy_supabase.ps1 -SkipFunctions -SkipSecrets -Yes
```

2. نفّذ فحوص ما بعد النشر في القسم 6.
3. فعّل MFA لحسابات `admin`/`super_admin`/`security_admin`/`security_investigator`.
4. أعد نشر الدوال الطرفية إن كانت النسخة أقدم من الكود الحالي:

```powershell
./scripts/deploy_supabase.ps1 -SkipMigration -Yes
```

## 6. فحوص ما بعد النشر

connects عبر `psql $env:SUPABASE_DB_URL` أو SQL Editor بحساب مخول.

### 6.1 وجود الجداول وتفعيل RLS

```sql
select c.relname, c.relrowsecurity
from pg_class c
join pg_namespace n on n.oid = c.relnamespace
where n.nspname = 'public'
  and c.relname in (
    'security_events','security_alerts','security_incidents',
    'investigation_cases','digital_evidence','evidence_access_log',
    'security_actions','security_rules','investigator_audit_logs',
    'security_rate_limits','security_notification_delivery'
  )
order by c.relname;
```

المتوقع: `relrowsecurity = true` لكل الصفوف.

### 6.2 سياسات منفصلة لكل عملية

```sql
select tablename, cmd, count(*) as policies
from pg_policies
where schemaname = 'public'
  and tablename in (
    'security_events','security_alerts','security_incidents',
    'investigation_cases','digital_evidence','evidence_access_log',
    'security_actions','security_rules','investigator_audit_logs'
  )
group by tablename, cmd
order by tablename, cmd;
```

المتوقع: لا توجد سياسة `all` على جداول الأدلة/التدقيق، ولا `security_actions_public_check`.

### 6.3 دوال `SECURITY DEFINER`

```sql
select p.proname, p.prosecdef
from pg_proc p
join pg_namespace n on n.oid = p.pronamespace
where n.nspname = 'public'
  and p.proname in (
    'is_security_staff','is_soc_viewer','is_target_blocked',
    'execute_security_action','verify_evidence_integrity',
    'security_rate_limit_check'
  )
order by p.proname;
```

راجع كل `true` يدوياً؛ يجب أن تكون الدوال مضبوطة بـ`search_path = public` وتتحقق من الصلاحية داخلياً.

### 6.4 حسابات الأدوار

```sql
select email, raw_app_meta_data->>'role' as role
from auth.users
where raw_app_meta_data->>'role' in
  ('admin','super_admin','security_admin','security_investigator','soc_analyst')
order by role, email;
```

المتوقع: وجود حساب إداري واحد على الأقل، وحساب محقق/مدير أمني، وكلها مفعّل لها MFA.

### 6.5 الدوال الطرفية

من عميل يملك مفتاح `anon` فقط (لا `service_role`):

```powershell
$url = 'https://mvkvsmjamzuyddriodew.supabase.co/functions/v1/security-health-check'
$body = '{}'
$headers = @{ 'Content-Type' = 'application/json'; 'Authorization' = "Bearer $env:SUPABASE_ANON_KEY" }
try {
  Invoke-RestMethod -Uri $url -Method Post -Headers $headers -Body $body | ConvertTo-Json -Depth 5
} catch {
  Write-Host "HTTP $([int]$_.Exception.Response.StatusCode): $($_.Exception.Message)"
}
```

المتوقع: يستجيب بـ401/403 عند غياب جلسة مخول أو MFA حديث، ولا يعطي تفاصيل حساسة. لا يُعدّ 404 مقبولاً بعد النشر.

### 6.6 CORS

أرسل `Origin` غير مسموح به وتأكد أن الاستجابة لا تتضمن `access-control-allow-origin`. يُضبط عبر `ALLOWED_ORIGINS` و`ALLOW_DEV_CORS=false` في الإنتاج.

## 7. الأسرار الاختيارية وسلوك الفشل الآمن

| المتغير | الغرض | عند الغياب |
|---|---|---|
| `ALLOWED_ORIGINS` | قوائم CORS المسموحة | يُرفض أصل غير معروف |
| `ALLOW_DEV_CORS` | السماح بأصل محلي أثناء التطوير | `false` في الإنتاج |
| `REQUIRE_MFA_FOR_SECURITY` | اشتراط AAL2 | `true` افتراضياً |
| `REQUIRE_RECENT_AUTH` | اشتراط إعادة مصادقة حديثة | `true` افتراضياً |
| `MAX_AUTH_AGE_MINUTES` | نافذة إعادة المصادقة | قيمة قصيرة آمنة |
| `INGEST_RATE_LIMIT` / `INGEST_RATE_WINDOW` | تحديد معدل الاستيعاب | حد افتراضي fail-closed |
| `ALERT_WEBHOOK_URL` + `ALERT_WEBHOOK_SECRET` | إرسال تنبيه فعلي | يُسجَّل فشل الإرسال ولا يُدعى الإرسال |
| `RESEND_API_KEY` + `ALERT_EMAIL_TO` + `ALERT_EMAIL_FROM` | تنبيه بريدي فعلي | يُسجَّل فشل الإرسال |
| `IP_BLOCK_WEBHOOK_URL` + `IP_BLOCK_WEBHOOK_SECRET` | تطبيق الحظر على بوابة خارجية | يُطبَّق حظر التطبيق فقط ولا يُدعى WAF |

## 8. توقيع APK

المفتاح المحلي `android/daralmakulat-release.jks` و`android/key.properties` مستبعدان من Git ومخصصان للبناء المحلي فقط. للإنتاج استخدم أسرار CI:

- `ANDROID_KEYSTORE_BASE64`
- `ANDROID_STORE_PASSWORD`
- `ANDROID_KEY_ALIAS`
- `ANDROID_KEY_PASSWORD`

التحقق من أن APK ليس موقّعاً بمفتاح debug:

```powershell
& 'C:\Program Files\Java\jdk-17\bin\keytool.exe' -printcert `
  -jarfile build\app\outputs\flutter-apk\app-release.apk `
  -CERT SHA256
```

قارن البصمة ببصمة مفتاح الإنتاج المعتمد. لا توزّع APK إذا كانت البصمة تطابق مفتاح debug.

## 9. سجل النشر

دوّن لكل نشر في `docs/deploy_log.md` (أو سجل الفريق):

- التاريخ والمشروع.
- بصمة الهجرة، بصمة APK، إصدار Flutter/Deno.
- من نفّذ النشر، ونتيجة فحوص القسم 6.
- أي متغيرات أسرار غائبة أو مفعّلة (بدون قيمها).
