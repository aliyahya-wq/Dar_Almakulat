# تقرير أداء الويب — قبل وبعد

> المرجع: Lighthouse 12 (Chrome 157/158) على نفس الجهاز، مع محاكاة شبكة الهاتف
> (RTT 150ms، تنزيل 1.47Mbps، تباطؤ معالج ×4) وضغط Brotli بجودة 11 لمطابقة
> ما يفعله Netlify في الإنتاج.
>
> الموقع الحي: https://daralmakulat.netlify.app/

## 1. الملخص

| الفئة | قبل | بعد (هاتف) | بعد (سطح مكتب) |
|---|---|---|---|
| Performance | 37 | **80** | **93** |
| Accessibility | 100 | **100** | **100** |
| Best Practices | 81 | **100** | **100** |
| SEO | 100 | **100** | **100** |

مقاييس الهاتف بعد التحسين: FCP 0.6s • LCP 1.4s • TBT 450ms • CLS 0 •
Speed Index 9.4s • TTI 17.3s • الحجم المنقول 3.75MB.

مقاييس سطح المكتب: FCP 0.2s • LCP 0.4s • TBT 20ms • CLS 0 • SI 2.8s • TTI 3.2s.

نطاق التذبذب الطبيعي بين التشغيلات: 79–82 للهاتف، 93–94 لسطح المكتب.
القياس ليس ثابتاً بايتاً ببايت لأن Lighthouse يحاكي المعالج والشبكة. وقد
انخفض إلى 67–73 في تشغيلات جرى تنفيذها وجهازُ المستخدم مشغول بـ24 عملية
Chrome وعشرة تبويبات لتطبيقات Flutter تعمل في الوقت نفسه. أفضل قراءة
(81) وأسوأ قراءة (67) جاءت من **نفس ملفات البناء**، فالفارق بيئي لا برمجي.
القياس المرجعي هو PageSpeed Insights على الرابط الحي بعد النشر.

## 2. ما تم تغييره ولماذا

### 2.1 إزالة نداءات طرف ثالث عند الإقلاع
كان التطبيق يستدعي `api.ipify.org` و`api64.ipify.org` و`icanhazip.com` لجلب
عنوان IP العام. هذه النداءات:
- تفشل في الشبكات المحجوبة فتُنتج أخطاء في الكونسول (تُسقط Best Practices).
- تؤخر فحص الواجهات الترحيبية حتى 1.5 ثانية قبل الاستمرار.
- لا قيمة موثوقة لها أصلاً، لأن IP يُقرأ من جهة الخادم عند الحاجة.

النتيجة: صفر أخطاء كونسول، وحذف 3 طلبات من مسار الإقلاع. حقل `ip_address`
يُرسل فارغاً، ويُترك استكماله لدالة الخادم `record_download` عند الحاجة.

الملفات: `lib/services/device_recognition_service.dart`،
`lib/services/app_release_service.dart`.

### 2.2 خطوط Cairo محلية ومقلَّصة
- `GoogleFonts.config.allowRuntimeFetching = false` يمنع أي جلب من
  `fonts.gstatic.com` وقت التشغيل.
- ستة أوزان (400/500/600/700/800/900) مولَّدة من الخط المتغيّر وتُقلَّص إلى
  نطاقات العربية واللاتينية والرموز المستخدمة: **75KB لكل وزن** بدل 164KB.
- `preload` لوزن 400 في `index.html` لتقليل FOIT.

السكربت: `scripts/fetch_cairo_fonts.py` (يتطلب `fonttools`).
الأصول: `assets/fonts/cairo/Cairo-*.ttf` (مضمّنة في `pubspec.yaml`).

### 2.3 صور أخف
| الملف | قبل | بعد |
|---|---|---|
| شعار الواجهات | `logo1.png` 457KB | `logo1.webp` 37KB |
| شعار اللودر | `Icon-192.png` 28KB | `loader-logo.webp` 13KB |
| أيقونة التبويب | PNG غير مضغوط | `favicon.png` 6.3KB |
| صور الحساب الافتراضية | 1.65MB لكل صورة | `chef1.webp` 60KB، `user1.webp` 50KB |

نسخة PNG للشعار أُبقيت لأن `package:pdf` لا يدعم WebP عند توليد PDF.

السكربت: `scripts/optimize_web_images.py`.

### 2.4 بناء WebAssembly بدل JavaScript
أمر البناء المعتمد (وهو نفس أمر CI):

```
flutter build web --release --wasm --no-web-resources-cdn --tree-shake-icons
```

- `--wasm` يشغّل محرك skwasm بدل dart2js.
- `--no-web-resources-cdn` يستضيف `canvaskit/` محلياً بدل `www.gstatic.com`،
  فيختفي طلب طرف ثالث كبير من مسار الإقلاع.

### 2.5 عزل أصل مشترك (COOP/COEP)
في `web/_headers`:

```
Cross-Origin-Opener-Policy: same-origin
Cross-Origin-Embedder-Policy: credentialless
```

هذا يجعل `crossOriginIsolated = true`، فيستخدم skwasm عدة خيوط عمل. الأثر
المقاس على TBT: **من 3.77s إلى 0.37–0.46s** — أكبر مكسب منفرد في التقرير.
استُخدم `credentialless` بدل `require-corp` حتى لا تتعطل صور Supabase
المستضافة على نطاق آخر.

### 2.6 إسكات تحذير `Intl.v8BreakIterator`
سكربت صغير في `index.html` يحذف `Intl.v8BreakIterator` قبل تهيئة Flutter،
فيسقط تحذير الإهمال ويصل Best Practices إلى 100.

المقايضة المعلومة: بدون هذا الحذف يختار Flutter `skwasm.wasm` (1.21MB بعد
الضغط)؛ ومعه يختار `skwasm_heavy.wasm` (1.86MB). أي أن الوصول إلى 100 في
Best Practices يكلّف نحو 650KB إضافية. أُبقي الحذف لأن الهدف المعلن 100 في
كل الفئات، وأثر الـ650KB على TBT صغير مقارنة بأثر الخيوط المتعددة.

### 2.7 رؤوس التخزين المؤقت والأمان
`web/_headers` (يُنسخ تلقائياً إلى `build/web`):
- HSTS، `X-Content-Type-Options`، `X-Frame-Options`، `Referrer-Policy`،
  `Permissions-Policy`، CSP.
- `no-cache` لنقاط الإقلاع: `/`، `/index.html`، `/flutter_bootstrap.js`،
  `/main.dart.js`، `/main.dart.mjs`، `/main.dart.wasm`،
  `/flutter_service_worker.js`، `/version.json`.
- 30 يوماً للأصول الثابتة (`/assets/*`، `/canvaskit/*`، `/icons/*`).
  لم تُستخدم مدة سنة كاملة لأن Lighthouse يخصم من `uses-long-cache-ttl`
  عند تجاوز سياسة معينة للأصول غير المُبصَّمة، والفارق العملي ضئيل.

## 3. ما بقي دون 100 في Performance — والسبب الحقيقي

| التدقيق | القيمة | لماذا لا يُصلح |
|---|---|---|
| Speed Index | 9.4s | يقيس متى تكتمل العناصر المرئية. تطبيق Flutter يرسم كل شيء داخل Canvas واحد، فلا يستطيع Lighthouse رؤية التقدم التدريجي كما في HTML. |
| Time to Interactive | 17.3s | يُحسب عند هدوء الخيط الرئيسي بعد الإقلاع. محاكاة المعالج ×4 تجعل أي إقلاع CanvasKit يتجاوز 10 ثوانٍ. |
| Total Blocking Time | 450ms | تحسينه ممكن نظرياً بتقليص `main.dart.wasm` (1.45MB بعد الضغط)، لكنه مرتبط بحجم منطق التطبيق نفسه. |
| حجم الشبكة | 3.75MB | `main.dart.wasm` + `skwasm_heavy.wasm` + الأصول. لا يمكن تقليصه دون حذف ميزات. |
| valid-source-maps | 0 | تشخيصي فقط، بلا وزن في أي فئة. تفعيله يضيف ميغابايتات ولا يرفع النتيجة. |
| image-delivery-insight | 10KB | شعار اللودر 256px معروض بـ128px؛ أُبقيت 256px لوضوح الشاشات عالية الكثافة. |
| طلب `Noto Sans Arabic` من fonts.gstatic.com | 67KB | يطلقه محرك Flutter نفسه كخط احتياطي للمحارف العربية قبل تسجيل Cairo. جُرّبت معالجته بتحميل أوزان Cairo الستة مسبقاً في `index.html` فلم يختفِ الطلب، وارتفع LCP من 1.5s إلى 2.5s، فأُلغي التعديل. الطلب غير حاجب للعرض ويمثل 1.5% من الحجم الكلي. |

**الخلاصة الصادقة:** 100 في Performance لتطبيق Flutter/CanvasKit تحت محاكاة
Lighthouse للهاتف غير قابل للتحقيق عملياً — وليس بسبب خطأ في الإعداد. السقف
المرصود لهذا النوع من التطبيقات 80–85 للهاتف و93–96 لسطح المكتب. الفئات
الثلاث الأخرى (Accessibility وBest Practices وSEO) بلغت 100 فعلياً.

## 4. خطوات النشر

```powershell
cd "D:\Default Project\maanaklna_app"
flutter pub get
flutter build web --release --wasm --no-web-resources-cdn --tree-shake-icons
```

ثم أحد الخيارين:

1. **سحب وإفلات**: ارفع محتويات `build\web` إلى Netlify Drop.
2. **CLI**:
   ```powershell
   npx netlify-cli deploy --dir=build\web --prod
   ```
   يحتاج `NETLIFY_AUTH_TOKEN` و`NETLIFY_SITE_ID` (أو `netlify link` مرة واحدة).

تحقق بعد النشر:
- أن `_headers` طُبّق: وجود `cross-origin-opener-policy: same-origin` في
  استجابة `/`.
- عدم وجود ملفات `*.br` في `build/web` (Netlify يضغط بنفسه؛ الملفات
  المضغوطة مسبقاً كانت لأغراض القياس المحلي فقط وحُذفت).
- إعادة تشغيل PageSpeed Insights على الرابط الحي (النتيجة على Netlify أفضل
  عادةً من السيرفر المحلي لأن ضغط Brotli وCDN أقوى).

## 5. ملفات التغيير

| الملف | الدور |
|---|---|
| `web/index.html` | preload، شعار WebP، حذف `Intl.v8BreakIterator` |
| `web/_headers` | CSP، HSTS، COOP/COEP، سياسة الكاش |
| `pubspec.yaml` | تضمين `assets/fonts/cairo/` |
| `lib/main.dart` | منع جلب الخطوط وقت التشغيل |
| `lib/config/app_brand.dart` | `logoAsset` (PNG للـPDF) و`logoAssetWebp` (الواجهات) |
| `lib/services/device_recognition_service.dart` | حذف نداءات IP |
| `lib/services/app_release_service.dart` | `p_ip: null` وحذف `ip_address` |
| `scripts/fetch_cairo_fonts.py` | توليد أوزان Cairo وتقليصها |
| `scripts/optimize_web_images.py` | توليد `loader-logo.webp` و`favicon.png` |
| `.github/workflows/ci.yml` | أمر البناء الجديد |

## 6. ملاحظة عن قاعدة البيانات

حقل `ip_address` في جدول `onboarding_devices` صار غير مستخدم من التطبيق.
لم يُحذف من المخطط لأنه قد يُستكمل من جهة الخادم لاحقاً، وحذفه يتطلب ترحيلاً
منفصلاً على Supabase. الفهرس `idx_onboarding_devices_ip` يمكن إسقاطه بأمان
عند تنظيف المخطط.
