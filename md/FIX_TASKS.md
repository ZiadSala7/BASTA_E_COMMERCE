# BASTA: خطة تصليح المشاكل المتبقية (مقسّمة على جلسات Claude)

كل مهمة هون مكتوبة بحيث تنفهم لحالها. أعطِ كل جلسة **قسم "قواعد لكل جلسة" + مهمة وحدة بس**، وما في داعي تقرأ باقي الملف أو تحلل المشروع من الأول.

- آخر تحديث: 2026-12-06
- حالة الكود وقت كتابة الملف: `flutter analyze` بدون ملاحظات، و`flutter test` فيه **750 اختبار ناجح**.
- التعديلات السابقة كلها **لسا مش معمولها commit** (حوالي 109 ملف معدّل أو جديد).

---

## الحالة (2026-12-07)

كل المهام التالية انعملها merge بـ branch اسمه `fix/audit-round-1`. `flutter analyze` بدون ملاحظات، و**789 اختبار ناجح**.

| المهمة | الحالة | ملاحظة |
|---|---|---|
| T0 | ✅ | commit للتنسيق لحاله، وcommit للتصليحات |
| T1 | ✅ جزء الكود | لسا عليك: upload key جديد من Play Console إذا الريبو عام |
| T2 | ✅ | `test/flutter_test_config.dart` بيحمّل الخطوط قبل الاختبارات |
| T3 | ✅ | الترتيب حسب "الأحدث" بيحتاج `createdAt` من السيرفر (B10) |
| T4 | ✅ | الكوبون مع "اشتري الآن" بيحتاج السيرفر يرجّعه بالسلة (B11) |
| T5 | ✅ | |
| T6 | ✅ | انحذف 42 ملف (حوالي 3600 سطر) |
| T7 | ✅ | |
| T8 | ⏳ | مستنية حساب تجريبي أو رابط staging |
| T9 | ⏳ | مستنية قرارك |

### الجولة الثانية: ✅ خلصت T10 و T11 و T12 و T13، وصاروا 827 اختبار ناجح

الوصف تحت بس للتوثيق.

- **T10 (قائمة المنتجات):** إذا أول صفحة ما عبّت الشاشة، ما في scroll، فالصفحة الثانية ما بتنحمّل أبداً. كمان الشاشة بتعرض الأخطاء بـ `_cleanError` بدل `apiErrorMessage()`.
- **T11 (السلة):** صفحة السلة ما بتقرأ الكوبون المطبّق على السيرفر. صفحة الدفع صارت بتقرأه (T4).
- **T12 (الإشعارات):**
  - إذا المستخدم عمل logout والتطبيق لسا بيسجّل التوكن، ممكن يضل listener بعد الخروج.
  - كمان رفض الإذن ما بينحفظ بين تشغيلات التطبيق، فعلى Android 13+ ممكن الطلب يطلع مرة ثانية.
- **T13 (تنظيف):**
  - دالة "تحويل الرابط النسبي لرابط كامل" مكررة بـ 6 أماكن (`home_media_url.dart` هي الأحدث).
  - ملفات ما حدا بيستوردها:
    - `app_strings.dart`
    - ملفات `index.dart` بـ auth
    - `check_onboarding_usecase.dart`
    - `selection_section.dart`

---

## نص جاهز تلصقه بكل جلسة

```
اقرأ الملف md/FIX_TASKS.md: قسم "قواعد لكل جلسة" والمهمة <TX> بس، ولا تقرأ غيرهم.
نفّذ المهمة ضمن الملفات المذكورة فيها فقط. إذا احتجت تعدّل ملف برا القائمة، وقّف واسألني.
بالآخر احكيلي شو تغيّر، ونتيجة flutter analyze و flutter test.
```

---

## قواعد لكل جلسة

1. **ملفاتك هي المذكورة بمهمتك وبس.** إذا احتجت ملف برا القائمة، وقّف واسأل، لأنه ممكن تكون جلسة ثانية شغالة عليه.
2. **ما تشغّل `dart format lib`** ولا أي أداة تنسيق على مجلد كامل. نسّق الملفات اللي عدّلتها بس: `dart format <file>`.
3. **بوابة الدفع MPGS بتضل على بيئة الاختبار.** ما تغيّر `payment_webview_config.dart` ولا `payment_webview_controller.dart`.
4. **ما تعمل طلبات على السيرفر الحقيقي `api.bs6a.com`** إلا إذا مهمتك بتقول هيك صراحة.
5. **قبل ما تخلص:**
   - `flutter analyze` لازم يطلع `No issues found!`.
   - `flutter test` لازم ينجح كله: 750 اختبار + أي اختبار جديد ضفته.
   - إذا اختبار قديم فشل بسبب تغيير مقصود، احكي ليش قبل ما تعدّله.
6. **ضيف اختبار لكل تصليح.** استخدم الأدوات الجاهزة بـ `test/helpers/`:
   - `FakeApi.install()` مع `api.handler` أو `api.routes({...})`: سيرفر وهمي بدون شبكة.
   - `setUpTestApp()` و`pumpPage(tester, page, screen: smallPhone)` و`settle` و`unmount` و`ignoringFontErrors`.
   - بيانات بنفس شكل ردود السيرفر الحقيقي موجودة بـ `test/helpers/fixtures.dart`.
   - أمثلة: `test/features/home/home_behaviour_test.dart` و`test/screens/screens_resilience_test.dart`.
7. **ما تعمل commit ولا push** إلا إذا انطلب منك. والأفضل كل جلسة تشتغل على branch أو worktree خاص فيها.
8. **رسائل الأخطاء للمستخدم** بتطلع من `apiErrorMessage()` بـ `lib/core/api/api_error.dart`. ما تعرض نص Dio الخام.
9. **الـ State management بالمشروع:** Cubit للحساب والإعدادات، `ChangeNotifier` لعدّاد السلة والمفضلة والإشعارات، و`setState` بأغلب الشاشات. **التزم بنفس النمط** اللي مستخدم بالشاشة اللي بتعدّلها، وما تعمل إعادة هيكلة.

---

## ترتيب التنفيذ

```
المرحلة 0 (أنت، قبل أي جلسة):  T0
المرحلة 1 (بالتوازي):          T1   T2   T3   T4   T5
المرحلة 2 (بعد ما تخلص 1):     T6   T7       ← بالتوازي مع بعض
مستنية منك:                    T8 (فحص السيرفر)   T9 (توحيد الـ state management، اختياري)
للباكند (مش لجلسة Flutter):    B1 … B8
```

ليش هالترتيب؟ عشان ولا ملف يكون مع جلستين بنفس الوقت:

| ملف مشترك | مين بيستخدمه | الحل |
|---|---|---|
| `pubspec.yaml` | T2، T6 | T2 بالمرحلة 1، وT6 بالمرحلة 2 |
| `lib/main.dart` | T2، T7 | T2 بالمرحلة 1، وT7 بالمرحلة 2 |
| `test/helpers/test_app.dart` | T2 | T2 بس |

---

## T0: نقطة بداية آمنة (أنت بتعملها، مش جلسة)

**الأولوية:** 🔴 قبل أي إشي | **الحجم:** 5 دقايق

بدون هالخطوة، إذا جلسة خرّبت إشي ما في نسخة ترجعلها.

1. **قرّر شو بتعمل بالـ 43 ملف اللي تغيّروا بالتنسيق بس** (ما فيهم أي تغيير بالمنطق). القائمة بالملف:
   `C:\Users\2024\AppData\Local\Temp\claude\94ad51d224f99adc\7cdfa568-0e7b-466d-aaf3-e53f353741f4\scratchpad\format_only_files.txt`
   - إذا بدك ترجعهم:
     ```bash
     git checkout HEAD -- $(cat "C:/Users/2024/AppData/Local/Temp/claude/94ad51d224f99adc/7cdfa568-0e7b-466d-aaf3-e53f353741f4/scratchpad/format_only_files.txt")
     ```
   - إذا بدك تخليهم، اعملهم commit لحالهم باسم `style: dart format`، عشان ما يختلطوا بالمراجعة.
2. شغّل `flutter test` وتأكد إنه الـ 750 ناجحين.
3. اعمل commit للشغل الحالي على branch، مثلاً `fix/audit-round-1`.
4. لكل مهمة اعمل branch أو worktree منفصل من هالـ commit، مثلاً `git worktree add ../basta-T3 -b fix/T3`.

---

## T1: إخراج مفتاح التوقيع من git

**الأولوية:** 🔴 أمان | **الحجم:** صغير بالكود، والباقي شغل يدوي منك
**الملفات:** `.gitignore` فقط (+ أوامر git)

**المشكلة:**
- `upload-keystore.jks` (المفتاح اللي بتتوقّع فيه نسخ Google Play) موجود بالريبو ومرفوع على `github.com/ZiadSala7/BASTA_E_COMMERCE`.
- `android/app/google-services.json` كمان مرفوع. هذا الملف أقل خطورة، لأنه مفاتيحه بتكون مكشوفة أصلاً جوا الـ APK.
- `key.properties` (كلمات السر) **مش** مرفوع، وهذا منيح.

**المطلوب من الجلسة:**
1. ضيف للـ `.gitignore`: `*.jks` و`*.keystore` و`key.properties` (إذا مش موجودين).
2. `git rm --cached upload-keystore.jks`. هالأمر بيشيله من git بس، والملف بيضل على جهازك.
3. **ما تحذف الملف من الجهاز، وما تعدّل تاريخ git** (filter-repo / force push) بدون موافقة صريحة.
4. شيّك إنه `android/app/build.gradle*` بيقرأ المسار من `key.properties` مش مسار ثابت. لا تغيّر إشي، بس احكي.

**المطلوب منك (يدوي):**
- إذا الريبو **عام أو كان عام بأي وقت**:
  - اطلب "upload key reset" من Google Play Console ← App integrity.
  - غيّر كلمة سر الـ keystore.
- قيّد مفتاح Android API بـ Google Cloud Console على package name التطبيق وبصمة SHA-1.
- المفتاح القديم بيضل بتاريخ git. إذا الريبو عام، الحل الكامل هو إعادة كتابة التاريخ (`git filter-repo`)، وهذا قرارك.

**التحقق:** `git ls-files | grep -i jks` ما بيطلع إشي، والـ build لسا شغال.

---

## T2: خط Cairo يكون جوا التطبيق بدل ما ينزل من الإنترنت

**الأولوية:** 🟠 | **الحجم:** صغير لمتوسط
**الملفات:** `pubspec.yaml`، `assets/google_fonts/` (جديد)، `lib/main.dart` (سطر واحد)، `test/helpers/test_app.dart` (دالة `loadRealFonts`)

**المشكلة:**
- `GoogleFonts.cairo(...)` مستخدم **381 مرة بـ 122 ملف** بأوزان من 400 لـ 900. فوقهم `spaceMono` مستخدم مرتين.
- الحزمة بتنزّل الخط من الإنترنت وقت التشغيل، فأول تشغيل بدون نت أو مع نت بطيء بيطلع النص بخط ثاني، والنص بيتحرك لما الخط يوصل.
- الموجود حالياً بـ `assets/fonts` هو `Cairo-Regular/Medium/ExtraBold.ttf` بس، ومش معرّفين بالـ pubspec أصلاً.

**الحل (بدون ما تلمس الـ 122 ملف):** حزمة `google_fonts` بتستخدم الخط من الـ assets تلقائياً إذا أسماء الملفات طابقت.
1. نزّل ملفات Cairo الثابتة من Google Fonts (رخصة OFL، مسموح تضمينها): Regular، Medium، SemiBold، Bold، ExtraBold، Black. وكمان `SpaceMono-Regular` و`SpaceMono-Bold`.
2. حطهم بـ `assets/google_fonts/` بنفس الأسماء اللي بتتوقعها الحزمة، مثلاً `Cairo-SemiBold.ttf`. ضيف `OFL.txt` جنبهم.
3. ضيف `- assets/google_fonts/` تحت `assets:` بالـ `pubspec.yaml`.
4. بـ `main.dart` قبل `runApp`، ضيف: `GoogleFonts.config.allowRuntimeFetching = false;`
5. حدّث `loadRealFonts()` بـ `test/helpers/test_app.dart` عشان يقرأ من المجلد الجديد.
6. **شيّك:** هل ملفات `assets/fonts/Cairo-*.ttf` القديمة مستخدمة بأي مكان؟ وهل عائلتي `NotoSansArabic` و`Montserrat` المعرّفتين بالـ pubspec مستخدمات (`grep -rn "NotoSansArabic\|Montserrat" lib`)؟ إذا لا، احكي وما تحذف.

**التحقق:** شغّل التطبيق مع وضع الطيران أول مرة، ولازم يطلع الخط Cairo. وكل الاختبارات لازم تنجح.

---

## T3: البحث والترتيب والتحميل بصفحة قائمة المنتجات

**الأولوية:** 🟠 | **الحجم:** متوسط
**الملفات:**
- `lib/features/products/presentation/pages/products_listing_page_parts/products_listing_page_state.dart`
- (إذا لزم) ملفات `products_listing_page_parts/` الثانية
- `lib/features/home/data/models/home_product_model.dart`
- `lib/features/home/domain/entities/home_product_entity.dart`

**المشاكل:**
1. **البحث محلي بس** (السطر ~261): بيفلتر المنتجات اللي انحمّلت فعلاً. باراميتر `search` موجود بـ `getProducts(search:)` وشغّال على السيرفر بس مش مستخدم.
2. **ترتيب "الأحدث" عشوائي** (السطر ~291): `b.id.compareTo(a.id)` بيقارن UUID.
3. **التحميل على دفعات مكسور:** `_hasMore = products.length == _pageLimit` (السطور 68 و97).
   - الباكند بيتجاهل `limit` (شوف B1)، فلو رجّع 8 أو 25 منتج، الشرط بيطلع `false` وما بيتحمّل إشي بعدها.

**المطلوب:**
1. **البحث:** يروح للسيرفر مع debounce حوالي 400ms، وبيرجّع الصفحة لـ 1. خلّي الفلترة المحلية للسعر والخصم زي ما هي.
2. **الترتيب:**
   - ضيف `createdAt` (`DateTime?`) للـ model والـ entity، واقرأ `createdAt` أو `created_at`.
   - رتّب فيه، والمنتج اللي ما إله تاريخ بيروح للآخر.
   - **قبل:** شيّك من `test/helpers/fixtures.dart` أو التوثيق `md/FLUTTER_PRODUCT_DOCUMENTATION.md` إنه السيرفر بيرجّع `createdAt` للمنتجات. إذا مش متأكد، احكي.
3. **التحميل على دفعات:**
   - إذا الرد فيه `totalPages`، استخدمه.
   - غير هيك: `_hasMore = products.isNotEmpty`، مع حذف المنتجات المكررة حسب `id`، ووقّف التحميل إذا ما إجا ولا منتج جديد.
   - شيّك كيف `GetHomeProductsUseCase` بيرجّع البيانات: إذا ما بيرجّع `totalPages`، استخدم الحل الثاني بس، وما توسّع الـ usecase.

**الاختبارات:**
- كتابة نص بالبحث بتبعت `search=` للسيرفر (`api.lastRequestTo('api/products').queryParameters`).
- الترتيب بـ `createdAt`.
- سيرفر بيرجّع 25 منتج بالصفحة الأولى ومنتجات جديدة بالثانية: التحميل لازم يكمّل.
- صفحة بترجع نفس المنتجات: التحميل لازم يوقف.

---

## T4: صفحة الدفع: الكوبون مع "اشتري الآن"، والشحن قبل الحساب

**الأولوية:** 🟠 | **الحجم:** صغير
**الملفات:**
- `lib/features/products/presentation/pages/product_detail_page_parts/product_detail_page_state.dart` (`_buyNow`، السطر ~287)
- `lib/features/cart/presentation/pages/cart_checkout_page_parts/cart_checkout_page_state.dart`
- `lib/features/cart/presentation/pages/cart_checkout_page_parts/` (ملفات العرض إذا لزم)

**المشاكل:**
1. **"اشتري الآن" بيضيع الكوبون:**
   - `_buyNow` بيضيف المنتج للسلة وبعدين بيفتح `const CartCheckoutPage()` بدون `couponCode`.
   - صفحة السلة بتمرّر الكوبون (`cart_page_state.dart:472`)، فلو الزبون كان مطبّق كوبون، ما بيوصل لصفحة الدفع.
2. **"اشتري الآن" بيدفع كل السلة:** بيفتح صفحة الدفع لكل اللي بالسلة، مش للمنتج لحاله. **هذا قرار منتج:** الجلسة ما بتغيّره، بس بتحكي إذا صفحة الدفع بتوضّح للزبون إنه رح يدفع كل السلة.
3. **شحن وهمي:** `_liveShippingFee = 5.0` (السطر 21) بيبيّن 5 دنانير قبل ما ينحسب الشحن الحقيقي، فالمجموع اللي بيشوفه الزبون غلط.

**المطلوب:**
1. **الكوبون:** خلّي صفحة الدفع تقرأ الكوبون المطبّق من السلة (من رد `GET /api/carts`، شوف `cart_coupon_model.dart` و`cart_data_model.dart`) إذا ما انمرّرلها كوبون. هيك بتشتغل من كل مكان، حتى من الـ router (`app_router.dart:183`) بدون ما نعدّله.
2. **الشحن:** خلّي القيمة `null` لحد ما ينحسب الشحن. اعرض "يُحسب بعد اختيار العنوان" أو "—"، والمجموع بدون شحن مع ملاحظة.
   - زر الدفع **أصلاً** موقّف إذا ما في مدينة محسوب عليها الشحن (`_quotedCity`). تأكد إنه لسا هيك.

**الاختبارات:**
- سلة فيها كوبون + فتح صفحة الدفع بدون باراميتر: الكوبون بيظهر وبينبعت `couponCode` مع الـ checkout.
- قبل حساب الشحن ما بتظهر "5.00".

---

## T5: صور الفئات وشعارات المتاجر

**الأولوية:** 🟡 | **الحجم:** صغير لمتوسط
**الملفات:**
- `lib/features/home/data/models/home_category_model.dart` و`home_store_model.dart`
- الـ entities المقابلة بـ `lib/features/home/domain/entities/`
- الـ widgets اللي بتعرض الفئات والمتاجر بـ `lib/features/home/presentation/widgets/` و`home_page_parts/`
  - ابحث عن مكان استخدام `HomeCategoryEntity` و`HomeStoreEntity` قبل ما تبلش.
  - **ما تلمس** ملفات `enhanced_*` (رح تنحذف بـ T6).

**المشكلة:** السيرفر بيرجّع `imageUrl` للفئات و`logoUrl` للمتاجر (تأكدت منها بالسيرفر الحقيقي)، والتطبيق ما بيقرأهم، فبيعرض أيقونات ثابتة.

**المطلوب:**
1. ضيف `imageUrl` و`logoUrl` كـ `String?`، واقرأ كمان `image_url` و`logo_url`.
2. الروابط النسبية (`/uploads/...`) لازم تتركّب على `ApiKeys.baseUrl`، بنفس الطريقة المستخدمة بـ `home_product_model.dart`.
3. اعرض الصورة مع fallback للأيقونة الحالية إذا الرابط فاضي أو الصورة فشلت (`errorBuilder`).

**الاختبارات:**
- parsing للحقلين.
- شاشة الرئيسية مع صورة فاشلة: ما في exception، والأيقونة البديلة بتظهر.

---

## T6: حذف الكود الميت و`device_preview` (المرحلة 2)

**الأولوية:** 🟡 | **الحجم:** متوسط (أغلبه حذف)
**الملفات:**
- `lib/features/home/presentation/pages/enhanced_home_page*` (الملف والمجلد)
- `lib/features/cart/presentation/pages/enhanced_checkout_page*`
- `lib/features/splash/presentation/pages/enhanced_splash_page*`
- `lib/features/offers/` (`offers_page*` و`products_page*`)
- `lib/test_page.dart` و`lib/core/test/responsive_test_page.dart`
- `lib/core/api/api_endpoints.dart` (نسخة مكررة من `class Endpoints`، والمستخدم هو `endpoints.dart`)
- الجلسة الوهمية لـ Google (`mock_google_session`) بـ `auth_repository_impl.dart`
- `lib/ionbit_e_commerce.dart` و`pubspec.yaml` (`device_preview`)
- `app_router.dart` (إذا في route لهالصفحات)

**المطلوب:**
1. **قبل ما تحذف أي ملف:** `grep -rn "<ClassName>\|<file_name>" lib test` لتتأكد إنه ما حدا بيستخدمه، ولا من الـ router ولا من deep links ولا من الإشعارات.
   - إذا لقيت استخدام حقيقي، **ما تحذف** واحكي.
   - `lib/features/home/presentation/pages/enhanced_home_page_parts/flash_sale_section.dart` و`recommended_section.dart`: شيّك إذا الصفحة الرئيسية الحالية بتستخدمهم.
2. **`device_preview`:**
   - شيل `DevicePreview.locale(context) ??` و`DevicePreview.appBuilder` من `ionbit_e_commerce.dart`.
   - انقل الحزمة لـ `dev_dependencies` أو احذفها.
   - الـ `locale` لازم يضل `languageState.locale`، وأي `builder` موجود لازم يضل شغّال.
3. **الجلسة الوهمية لـ Google:** احذفها بس إذا ما في مسار حقيقي بيستخدمها. إذا مربوطة بـ `kDebugMode`، احكي وما تحذف.

**التحقق:** `flutter analyze` نظيف، الـ 750 اختبار ناجحين، و`flutter build apk --debug` بيشتغل.

---

## T7: طلب إذن الإشعارات بالوقت المناسب (المرحلة 2)

**الأولوية:** 🟡 | **الحجم:** صغير
**الملفات:**
- `lib/main.dart` (السطر ~46: `await LocalNotificationService.requestPermissions();`)
- `lib/features/notifications/domain/services/notifications_controller.dart` (فيه `requestPermission` أصلاً بالسطر ~76)
- (إذا لزم) `lib/core/notifications/local_notification_service.dart`

**المشكلة:**
- إذن الإشعارات بيطلع **أول ما يفتح التطبيق**، قبل الـ splash والـ onboarding. هذا بيقلّل نسبة الموافقة، وApple بتنتقده بالمراجعة.
- وكمان التطبيق بيطلب الإذن **مرتين**: مرة بـ `main.dart` ومرة بالـ controller.

**المطلوب:**
1. شيل الطلب من `main.dart`. خلّي `initialize()` و`configureForegroundPresentation()` و`listenForForegroundMessages()` زي ما هم.
2. خلّي الطلب يصير من مكان واحد بس: لما `NotificationsController` يتهيّأ بعد تسجيل الدخول أو أول دخول للرئيسية.
   - شيّك وين بيتهيّأ هلّأ قبل ما تقرّر.
   - ما تعدّل ملفات الـ onboarding.

**الاختبارات:** شغّل `main` كامل، أو تأكد بالاختبار إنه `requestPermission` ما بينطلب قبل تسجيل الدخول. استخدم `FakeMessaging` بـ `test/helpers/test_app.dart` وضيفله عدّاد إذا لزم.

---

## T8: فحص الـ endpoints اللي بدها تسجيل دخول على السيرفر (مستنية منك)

**الأولوية:** 🟠 | **الحجم:** متوسط | **مستنية:** واحد من الخيارات تحت

**ليش:** شكل الرد لـ `/users/me` و`/carts` و`/orders/me` و`/orders/:id` و`/coupons/my-coupons` و`/notifications` لسا ما انفحص على السيرفر الحقيقي. الاختبارات الحالية مبنية على التوثيق.

**بحتاج واحد من هدول:**
1. حساب **زبون** للاختبار (مش admin ولا تاجر)، وتكتب بالجلسة صراحة: "مسموح تسجّل دخول بهالحساب على api.bs6a.com".
2. أو إذن `curl` على `api.bs6a.com` من `/permissions`.
3. أو، الأأمن، رابط staging، والتطبيق بيدعمه: `--dart-define=API_BASE_URL=...`

**المطلوب من الجلسة:**
1. طلبات قراءة بس، بالإضافة لعمليات بترجع (إضافة منتج للسلة وحذفه). بدون checkout، وبدون دفع، وبدون تغيير كلمة سر أو بروفايل.
2. التوكن بيضل بالـ scratchpad، وما بينطبع ولا بيتخزن بالريبو.
3. قارن كل رد مع `test/helpers/fixtures.dart` ومع الـ models. وصلّح أي حقل اسمه مختلف. مثال معروف:
   - `UserModel` (`lib/features/auth/data/models/user_model.dart:39`) بيقرأ `phone` بس، والتوثيق بيقول `phoneNumber`.
   - خلّيه يقرأ الاثنين.
4. حدّث `fixtures.dart` بالشكل الحقيقي، **بعد ما تشيل أي بيانات شخصية**.
5. بعد ما تخلص، غيّر كلمة سر حساب الاختبار.

---

## T9: توحيد الـ state management (اختياري، بعد كل اشي)

**الأولوية:** ⚪ تحسين | **الحجم:** كبير | **ما يشتغل بالتوازي مع أي مهمة.**

**الوضع:**
- منطق الشراء (السلة، الدفع، الطلبات، قائمة المنتجات) كله `setState` جوا الشاشات.
- `cart_checkout_page_state.dart` لحاله فيه حسابات الشحن والكوبون والدفع.
- هذا بيصعّب الاختبار، وبيخلّي أي تعديل مخاطرة.

**الاقتراح:** شاشة وحدة بكل جلسة، بالترتيب: الدفع ← السلة ← الطلبات ← قائمة المنتجات.
- انقل المنطق لـ `Cubit` بنفس نمط `AccountCubit` و`CouponsCubit`.
- خلّي الواجهة زي ما هي.
- اختبارات `test/screens/` الحالية لازم تضل ناجحة بدون تعديل. هي الضمان إنه ما في إشي انكسر.

**قرارك:** تبلش فيها هلّأ ولا بعد الإصدار؟

---

## مهام الباكند (تنبعت لفريق السيرفر، مش لجلسة Flutter)

كلها تأكدت منها بطلبات قراءة على `api.bs6a.com`.

| # | المشكلة | الأثر على التطبيق | الأولوية |
|---|---|---|---|
| B1 | `GET /api/products?limit=2` بيرجّع 8 منتجات، يعني `limit` بيتجاهله، و`page` بيعمل offset بس | التحميل على دفعات مش مضبوط، والتطبيق بيحمّل أكثر من اللازم | 🟠 |
| B2 | `totalPages` بيرجع `null` لما تفلتر حسب `category` أو `store` | التطبيق ما بيعرف إذا في صفحات كمان | 🟠 |
| B3 | `compareAtPrice` بيضل يرجع بعد ما يخلص `discountEndDate` | التطبيق بيخفي الخصم المنتهي (انصلح عندنا)، بس أي client ثاني رح يعرضه | 🟠 |
| B4 | `DELETE /api/carts` بيرجع 404 | لازم نتأكد إنه السيرفر بيفضّي السلة لحاله بعد ما يتأكد الدفع. إذا لا، الزبون بيلاقي المنتجات بالسلة بعد الشراء | 🔴 تأكيد |
| B5 | `POST /api/users/logout` بيرجع 404 | التوكن وتوكن FCM ما بينلغوا بالسيرفر. التطبيق بيمسحهم محلياً بس | 🟡 |
| B6 | `GET /api/stores/:slug` ما بيرجّع منتجات المتجر | التطبيق بيعمل طلب ثاني على `/products?store=` | 🟡 |
| B7 | هل `postalCode` إجباري بالـ checkout؟ التطبيق بيبعت `11183` ثابت لما الموقع من الخريطة | إذا مش إجباري، بنشيله | 🟡 سؤال |
| B8 | Postman قديم: فيه `/api/stores/banners` (404)، والصح `/api/banners`، وفيه `POST /payments/verify` اللي مش موجود | ناس جديدة بتشتغل على endpoints غلط | 🟡 |
| B10 | المنتجات بـ `/api/products` ما فيها `createdAt` | ترتيب "الأحدث" بيضل بترتيب السيرفر | 🟡 |
| B11 | `GET /api/carts` ما بيرجّع الكوبون المطبّق | "اشتري الآن" وصفحة السلة ما بيعرفوا إنه في كوبون مطبّق | 🟠 |
| B9 | إحصائيات الحساب بتنزّل كل الطلبات وكل المفضلة بس عشان تعدّها | بطء للمستخدمين اللي عندهم طلبات كثير. الحل: endpoint للعدد، أو `limit=1` + `totalItems` بعد ما ينصلح B1 | ⚪ |

### نتائج فحص كود الباكند محلياً (2026-12-07)

شغّلنا ريبو `Pasta-e-Commerce` على الجهاز (التفاصيل بـ `.dev/README.md`)، ومرّرنا رحلة الزبون كاملة: السلة ← الكوبون ← الشحن ← الطلب ← الطلبات ← المفضلة ← الإشعارات. كله نجح.

| # | النتيجة |
|---|---|
| B1 | ❌ تصحيح: `limit` **ما بينطبق** حتى بالكود الحالي. `?limit=1` بيرجّع كل العناصر، مع إنه `totalPages` بينحسب. السبب المرجّح بـ `validate.ts:15-20`: الـ query بعد ما يتحقق منه ما بينحفظ مع Express 5 (من فحص A1) |
| B2 | تأكّد من الكود: `?category=` بيرجّع `totalPages: null` |
| B4 | ✅ السلة بتتفضى بعد الـ checkout (جرّبناه بالدفع عند الاستلام COD) |
| B5 | تأكّد: `POST /api/users/logout` مش موجود |
| B10 | تأكّد: منتجات القائمة ما فيها `createdAt` |
| B11 | السلة ما بتحفظ الكوبون أصلاً. `apply-coupon` بيتحقق منه وبيحسب الخصم بس، والكود لازم ينبعت مع الـ checkout. يعني التطبيق لازم يحفظ الكوبون عنده، أو الباكند لازم يضيف عمود كوبون للسلة |
| B12 | **ملفات الـ migrations ناقصة عن الـ schema** (مثلاً `categories.parent_id`)، فقاعدة جديدة مبنية منها بتعطي 500 على `/api/categories`. واضح إنه الإنتاج ماشي على `drizzle-kit push`. لازم migration جديد يكمّل الفرق |
| B13 | ما في رقم طلب للعرض، يعني ما في `orderNumber` بالـ schema. التطبيق بيعرض أول 8 أحرف من الـ ID |
| B14 | التقييم بيحتاج يكون الزبون اشترى المنتج واستلمه. التطبيق لازم يعرض هالرسالة بوضوح |
| B15 | التواريخ مخزّنة `timestamp` بدون timezone، فالصح بيعتمد إنه السيرفر والقاعدة على UTC |

**مؤجّل بقرار منك:** رابط بوابة MPGS الحقيقية (هلّأ على `test-network.mtf.gateway.mastercard.com`). قبل الإصدار بيتمرّر بـ `--dart-define=MPGS_CHECKOUT_JS_URL=...`.
