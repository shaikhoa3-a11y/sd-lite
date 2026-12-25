# ZUNO

تطبيق اجتماعي للهواتف مبني باستخدام Flutter وFirebase، مع واجهة عربية RTL وهوية ZUNO.

**المطوّر:** Shaikho / شيخو  
**Android package:** `com.shaikho.sd_lite`  
**Firebase plan:** Spark المجاني فقط

## بنية المشروع

- `android/`: تطبيق Flutter وواجهات المستخدم.
- `firestore.rules`: قواعد الوصول والأمان لبيانات Firestore.
- `backend/`: أساس API اختياري باستخدام Node.js 24.12+ وExpress وPostgreSQL.
- `docs/NEXT_VERSION_PLAN.md`: نطاق الإصدار وبوابات الجاهزية المتبقية.

## البناء والاختبارات

- GitHub Actions يبني Debug APK ويشغّل اختبارات Flutter وتحليل Dart.
- GitHub Actions يفحص TypeScript backend.
- GitHub Actions يشغّل اختبارات قواعد Firestore عبر Emulator.
- نجاح CI لا يعني أن التطبيق اجتاز اختباراً ميدانياً على جهاز أو أصبح جاهزاً للنشر العام.

## إعدادات خارجية لم تكتمل

- نشر backend وربطه بعنوان HTTPS حقيقي.
- ربط تطبيق Android بالـ API بعد النشر باستخدام `--dart-define=ZUNO_API_BASE_URL=https://your-api-host`.
- تكامل رفع ImageKit الكامل: عميل Flutter، والتحقق من الملفات بعد الرفع، والحذف.
- ربط واجهة Android برمز التحقق المكوّن من ستة أرقام في backend؛ التسجيل الحالي في Android يستخدم رابط التحقق المرسل من Firebase.
- اختبار البريد على مزود حقيقي، وإعداد مرسل موثّق وSPF/DKIM/DMARC.
- إعداد توقيع إصدار Android، واختبارات جهازين وحسابين، وسياسة الخصوصية وبيانات Google Play.

## مبادئ الأمان

- لا تضع مفاتيح Firebase الخاصة أو ImageKit private key أو JWT/SMTP secrets في تطبيق Android أو Git.
- لا تسمح بترقية المستخدم إلى مالك من داخل حساب عادي.
- يجب إنشاء أول مالك موثوق يدوياً في `admins/{uid}` بقيمة `role: super_admin` بعد التحقق من UID.
- لا تفعّل Firebase Blaze أو أي اعتماد مدفوع دون موافقة صريحة من مالك المشروع.

**الحالة:** مشروع قيد التطوير والاختبار؛ لا يُعلن جاهزاً للإطلاق قبل إغلاق بوابات الجاهزية المذكورة أعلاه.
