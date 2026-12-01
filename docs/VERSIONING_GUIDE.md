# دليل إدارة وتحديث رقم إصدار الموقع والتطبيق (Versioning Guide)

يوثق هذا الدليل كيفية عمل نظام الإصدارات الحقيقي في مشروع **دار المأكولات**، وكيفية تغيير وتحديث رقم الإصدار بسهولة عند إضافة ميزات جديدة أو إصلاحات.

---

## 1. البنية المركزية لنظام الإصدارات

يعتمد المشروع على نظام إصدارات ديناميكي وحقيقي متعدد الطبقات:

```mermaid
graph TD
    A[pubspec.yaml <br> version: 1.0.1+2] -->|Flutter Build| B[PackageInfo - حزمة package_info_plus]
    B -->|قراءة تلقائية| C[AppVersion Service <br> lib/config/app_version.dart]
    D[الثوابت الاحتياطية Fallback] -->|عند تعذر المنصة| C
    C --> E[AppFooter - تذييل صفحات الموقع]
    C --> F[AppFooterCompact - القائمة الجانبية]
    C --> G[SettingsScreen - بطاقة حول المنصة والإصدار]
    C --> H[نافذة سجل التحديثات Changelog Dialog]
```

### المكونات الرئيسية:
1. **[pubspec.yaml](file:///d:/Default%20Project/maanaklna_app/pubspec.yaml)**:
   - المصدر القياسي لرقم الإصدار في Flutter.
   - السطر: `version: 1.0.1+2` (رقم الإصدار `1.0.1` + رقم البناء `2`).
2. **[app_version.dart](file:///d:/Default%20Project/maanaklna_app/lib/config/app_version.dart)**:
   - خدمة مركزية تقوم باستدعاء `PackageInfo.fromPlatform()` عند بدء التشغيل في `main.dart`.
   - توفر دوال سهلة الاستخدام: `AppVersion.fullVersion`, `AppVersion.displayVersion`, `AppVersion.version`, `AppVersion.buildNumber`.
   - توفر نافذة تفاعلية (`AppVersion.showChangelogDialog`) عند النقر على رقم الإصدار.
3. **[app_footer.dart](file:///d:/Default%20Project/maanaklna_app/lib/widgets/app_footer.dart)**:
   - عنصر تذييل الصفحة الأنيق في أسفل الموقع.
   - يعرض رقم الإصدار الحقيقي مع مؤشر أخضر مضيء يدل على استقرار النسخة.
   - يتيح للزائر النقر للاطلاع على تاريخ آخر تحديث وسجل المميزات.

---

## 2. كيفية تغيير رقم الإصدار عند تطوير ميزات جديدة

توجد 3 طرق بسيطة لتغيير رقم الإصدار حسب سير العمل:

### الطريقة الأولى: من خلال `pubspec.yaml` (الطريقة القياسية الموصى بها)
1. افتح الملف `pubspec.yaml`.
2. ابحث عن السطر:
   ```yaml
   version: 1.0.1+2
   ```
3. قم بتعديله إلى الإصدار الجديد، مثلاً:
   ```yaml
   version: 1.0.2+3
   ```
   * **الرقم الأول (1.0.2)**: يمثل `Major.Minor.Patch` (الإصدار الظاهر للمستخدمين).
   * **الرقم بعد علامة الزائد (3)**: يمثل رقم البناء التراكمي `Build Number`.

4. نفّذ الأمر التالي لتطبيق التغييرات:
   ```bash
   flutter pub get
   ```

---

### الطريقة الثانية: من خلال أوامر البناء (CI/CD وسطر الأوامر)
إذا أردت تحديد رقم الإصدار والبناء مباشرة أثناء عملية بناء الويب أو التطبيق دون تعديل الملف يدوياً:

**لبناء الموقع (Web):**
```bash
flutter build web --release --build-name=1.0.2 --build-number=3
```

**لبناء تطبيق الأندرويد (APK):**
```bash
flutter build apk --release --build-name=1.0.2 --build-number=3
```

تقوم Flutter تلقائياً بحقن هذه الأرقام في الحزمة البرمجية وتقرأها `AppVersion` في الموقع فور تشغيله.

---

### الطريقة الثالثة: تحديث الثوابت الاحتياطية وسجل التحديثات في `lib/config/app_version.dart`
في ملف `lib/config/app_version.dart`:
```dart
static const String fallbackVersion = '1.0.2';
static const String fallbackBuildNumber = '3';
static const String releaseDate = 'نوفمبر 2026';
```
يمكنك أيضاً إضافة عناصر جديدة لمصفوفة `latestChanges` لتوثيق التحسينات الجديدة التي تظهر للمستخدم عند النقر على شارة الإصدار في أسفل الموقع.

---

## 3. أين يظهر رقم الإصدار في الموقع والتطبيق؟

1. **أسفل الصفحة الرئيسية (`HomeScreen`)**:
   - في تذييل الموقع بعد قائمة الوصفات وقائمة الطهاة.
   - شارة تفاعلية أنيقة: `إصدار الموقع: v1.0.1 (بناء 2)`.
2. **القائمة الجانبية (`Drawer`)**:
   - شارة مدمجة في أسفل القائمة: `الإصدار: v1.0.1`.
3. **صفحة الإعدادات (`SettingsScreen`)**:
   - قسم مخصص: "معلومات الإصدار والمنصة" مع زر "التفاصيل" لسجل التحديثات.
4. **صفحة سياسة الخصوصية ومركز المساعدة**:
   - تذييل موحد في أسفل الصفحة.
5. **كود الويب المصدري (`web/index.html`)**:
   - وسوم Meta Tags القياسية لمحركات البحث:
     ```html
     <meta name="version" content="1.0.1">
     <meta name="build-number" content="2">
     ```
