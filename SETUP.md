# إعداد «الكهف» — الحالة الحالية

✅ **تم الربط**: التطبيق مربوط بمشروع Firebase الجديد **alkahf-mounib**
(Spark مجاني، Auth + Firestore فقط)، و`google-services.json` في
`android/app/` وإعداداته في `lib/data/firebase_options.dart`.
لم يُلمس أي مشروع موجود.

## ما تبقّى مرة واحدة في Firebase Console

1. **Authentication ← Sign-in method**: تأكد من تفعيل
   **Email/Password** و**Google** (بريد الدعم: حسابك).
2. **Firestore Database**: أنشئ قاعدة في Production mode بأقرب منطقة
   (eur3)، ثم تبويب **Rules**: الصق محتوى `firestore.rules` كاملًا
   واضغط **Publish**. بدون هذه الخطوة لن تعمل المنشورات والرسائل.
3. **SHA-1 لدخول Google** (مهم): دخول Google يحتاج بصمة مفتاح
   توقيع APK مسجّلة في المشروع:
   Project settings ← Your apps ← Android ← **Add fingerprint**.
   - البناء الحالي موقّع بمفتاح debug يتولّد على خادم GitHub Actions
     وقد تتغيّر بصمته بين البناءات، لذا الحل الثابت: أنشئ keystore
     خاصًا بك مرة واحدة، سجّل SHA-1 وSHA-256 منه في Firebase، واحفظه
     في مكانين + أسرار GitHub للبناء. حتى ذلك الحين يعمل الدخول
     بالبريد/كلمة المرور عاديًا، وقد يفشل زر Google فقط.
   - بعد إضافة البصمة أعد تنزيل `google-services.json` واستبدله.

## أول دخول

سجّل ببريد المدير `khaldimounib1@gmail.com`، افتح رابط التأكيد في بريدك،
ثم اضغط «تحديث الحالة» فتصبح مديرًا (الدخول بـGoogle مؤكد أصلًا).
من كان مديرًا في v4.1 يبقى مديرًا. ثم من **حسابي ← إدارة الدائرة**: أنشئ رموز دعوة لأصدقائك
(يدخلون فورًا) أو وافق على طلبات انضمامهم.

## الترقية إلى v5 (بهذا الترتيب)

1. احتفظ بنسخة من القواعد المنشورة حاليًا في Console (نسخة v4.1 محفوظة في
   `docs/backup/firestore.rules.v4.1`).
2. انشر `firestore.rules` من هذا الفرع **قبل** توزيع v5، ثم وزّعه للجميع قريبًا.
   تطبيق v4.1 مع القواعد الجديدة يفقد: التسجيل بدعوة، قرارات المدير، وتحديث الحضور.
3. افتح «إدارة الدائرة» مرة واحدة: يُحذف بريد الأعضاء القديم من الوثائق العامة.
4. للتراجع: الصق نسخة v4.1 — لكنها تعيد ثغرة الاعتماد الذاتي.

## مفتاح توقيع ثابت

```bash
keytool -genkey -v -keystore cave.jks -keyalg RSA -keysize 2048 -validity 10000 -alias cave
keytool -list -v -keystore cave.jks -alias cave   # SHA-1 وSHA-256 لـFirebase
base64 -w0 cave.jks                               # قيمة CAVE_KEYSTORE_B64
```

أضف في أسرار GitHub: `CAVE_KEYSTORE_B64`، `CAVE_KEYSTORE_PASSWORD`،
`CAVE_KEY_ALIAS`، `CAVE_KEY_PASSWORD`. أول تثبيت بالمفتاح الجديد يتطلب حذف
النسخة القديمة من الهاتف. احفظ الملف في مكانين: ضياعه يمنع التحديث لاحقًا.

## TURN للمكالمات على 4G

1. من لوحة Metered انسخ username وcredential.
2. في GitHub: Settings ← Secrets and variables ← Actions ← New repository secret.
   أضف `TURN_USERNAME` ثم `TURN_PASSWORD`.
3. أعد تشغيل البناء. لا تكتب القيمتين في `lib/data/config.dart`: المستودع عام.

القيمتان تُضمَّنان في ملف APK، ومن يملك الملف يستطيع استخراجهما واستهلاك الحصة.

## قريب بلا نت

من **حسابي ← قريب بلا نت**: رسائل مباشرة بين جهازين قريبين عبر
Nearby Connections (بلوتوث + Wi-Fi Direct يختارهما النظام) بلا
إنترنت وبلا خادم. جهاز يضغط «أظهر هاتفي» والآخر «ابحث عن صديق»
ثم «اتصل»، والقبول يدوي مع رمز تحقق يظهر على الجهازين. يلزم
تشغيل البلوتوث والواي فاي والموقع ومنح الأذونات. المكالمات بلا نت
خطوة لاحقة (إشارة WebRTC محلية).

## حدود صادقة

- المكالمات مباشرة، وعبر Metered TURN حين يتعذر ذلك: 500MB في الشهر للجميع.
- الإشعارات داخل التطبيق؛ دفع FCM يحتاج خادم إرسال لاحقًا.
- حدود Spark تكفي دائرة أصدقاء. الصور مضغوطة داخل Firestore لأن
  Storage صار يتطلب Blaze للمشاريع الجديدة.
