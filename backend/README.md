# ZUNO Backend Foundation

خادم API لـ ZUNO باستخدام Node.js + Express + TypeScript + PostgreSQL. يبقى Firebase Authentication مصدر الهوية؛ يرسل تطبيق Android رمز Firebase ID token إلى `POST /api/auth/session`، ويتحقق الخادم منه عبر Firebase Admin ثم يربط UID بسجل مستخدم UUID في PostgreSQL. إعداد `ZUNO_API_BASE_URL` في بناء Android مطلوب لتفعيل الاتصال.

## متطلبات التشغيل
- Node.js 24.12 أو أحدث (مطابق لمتطلبات تبعيات Firebase Admin الحالية).
- PostgreSQL متاح عبر `DATABASE_URL`.
- `JWT_SECRET` و`VERIFICATION_HMAC_SECRET`، وكل منهما قيمة عشوائية قوية بطول 32 بايت على الأقل.
- إعداد مزود بريد واحد: Resend عبر `RESEND_API_KEY` أو SMTP عبر `SMTP_HOST`, `SMTP_USER`, `SMTP_PASS`.
- `EMAIL_FROM` عنوان مرسل موثّق لدى مزود البريد.
- Firebase Admin وImageKit مطلوبان فقط عند استخدام مسار توقيع رفع ImageKit.

## التحقق بالبريد الإلكتروني
- `POST /api/auth/register` ينشئ حساباً بحالة pending ويعيد رمز جلسة محدود الصلاحية (15 دقيقة) مخصصاً للتحقق فقط.
- أرسل الرمز المحدود في ترويسة `Authorization: Bearer <verification-token>` إلى `POST /api/auth/email-verification/request` مع البريد الإلكتروني.
- أدخل الرمز المكون من 6 أرقام في `POST /api/auth/email-verification/verify` مع البريد الإلكتروني والرمز.
- رمز التحقق صالح افتراضياً 10 دقائق، أحادي الاستخدام، ومخزن بصيغة HMAC-SHA256 لا كنص صريح.
- المحاولات الخاطئة تُحتسب داخل معاملة وقفل قاعدة البيانات لمنع تجاوز الحد بطلبات متزامنة. طلب إعادة الإرسال يخضع لقفل حساب المستخدم ومدة انتظار.
- بعد نجاح التحقق ينتقل الحساب pending إلى active. رمز التحقق لا يسمح باستخدام موجز الشبكة أو مسارات الإدارة.
- لا يرى المالك رموز المستخدمين ولا كلمات مرور البريد؛ يستطيع فقط تعديل الإعدادات ورؤية إجمالي حالات التسليم.
- يجب تهيئة نطاق ومرسل البريد وSPF وDKIM وDMARC واختبار Gmail وOutlook قبل الإنتاج.

## تكامل ImageKit (مرحلة المصادقة فقط)
- المسار `POST /api/media/imagekit/auth` يصدر بيانات توقيع رفع قصيرة العمر (5 دقائق).
- يشترط Firebase Authentication ID token في ترويسة `Authorization: Bearer <Firebase-ID-token>` ويتحقق منه Firebase Admin.
- يحدد مجلداً لكل مستخدم وغرض الرفع، والحد المعلن 20 MiB وأنواع MIME للصور والفيديو.
- هذه نقطة إصدار صلاحية فقط؛ عميل Flutter للرفع والتحقق الخادمي من الملف بعد الرفع والحذف لم تكتمل بعد. لا تعتبرها ميزة رفع جاهزة.

### أسرار الخادم
اضبط في بيئة الاستضافة فقط:
- `DATABASE_URL`, `JWT_SECRET`, `VERIFICATION_HMAC_SECRET`
- `EMAIL_FROM` وأحد مزودي البريد: `RESEND_API_KEY` أو بيانات SMTP.
- `FIREBASE_PROJECT_ID=sd-lite-911b9`, `FIREBASE_SERVICE_ACCOUNT_JSON`
- `IMAGEKIT_URL_ENDPOINT=https://ik.imagekit.io/zunoapp2026`, `IMAGEKIT_PUBLIC_KEY`, `IMAGEKIT_PRIVATE_KEY`

لا تضع أي سر في تطبيق Android أو المستودع أو المحادثة. لا تضع المفتاح الخاص لـ ImageKit أو Firebase service-account JSON في أي عميل.

## تشغيل محلي
1. انسخ `.env.example` إلى `.env` واضبط القيم محلياً.
2. شغّل PostgreSQL.
3. `npm install`
4. `npm run migrate`
5. `npm run dev`
6. اختبر `GET /health`.

## ما الموجود
- تسجيل مستخدم وتشفير كلمة المرور باستخدام bcrypt.
- تسجيل دخول يصدر Access Token قصير العمر (20 دقيقة).
- كل طلب API محمي يتحقق من Firebase ID token مع فحص الإلغاء، ثم يعيد قراءة حالة الحساب ودوره الحاليين من PostgreSQL؛ لا تُقبل أدوار يرسلها العميل.
- `POST /api/auth/session` يزامن Firebase UID والبريد المؤكد والاسم مع سجل PostgreSQL. يحتفظ الخادم بمعرّف UUID الداخلي حتى تبقى العلاقات الحالية سليمة.
- يتطلب التشغيل ترحيل `005_firebase_identity.sql` بعد `001_init.sql` و`004_email_verification.sql`.
- رمز تسجيل محدود للتحقق بالبريد لا يفتح بقية واجهات API.
- طلب رمز تحقق، إعادة إرساله، والتحقق منه مع حدود محاولات وتخزين HMAC.
- موجز منشورات عامة وإنشاء منشور وبلاغات.
- واجهات إدارة أولية للمستخدمين والبلاغات وسجل التدقيق وإعدادات البريد.
- أساس توقيع رفع ImageKit بعد التحقق من Firebase ID token.

## إنشاء أول مالك
لا توجد نقطة عامة لإنشاء مالك. يجب إنشاء حساب موثوق ثم ترقية دوره بإجراء تشغيل آمن بعد مراجعة الهوية والصلاحيات. لا تضف OWNER_EMAIL أو OWNER_PASSWORD ثابتين ولا تفتح مسار إنشاء مالك عاماً.

## ما يزال مطلوباً قبل الإنتاج
- تعيين `ZUNO_API_BASE_URL` إلى عنوان HTTPS المنشور في بناء Android؛ العميل يزامن جلسة Firebase عند تسجيل الدخول إذا كان العنوان مضبوطاً.
- إنشاء قاعدة Supabase مجانية وتشغيل `backend/database/supabase_setup.sql` مرة واحدة، ثم وضع عنوان Session Pooler في `DATABASE_URL` داخل أسرار استضافة الخادم فقط. خطة Supabase المجانية محدودة وقد توقف المشاريع قليلة النشاط.
- عميل Flutter لرفع ImageKit والتحقق من الملفات والملكية بعد الرفع والحذف.
- MFA للمالك، تدوير refresh tokens، ومراجعة أمنية مستقلة.
- اختبارات آلية واختبارات تكامل لقاعدة البيانات والبريد وFirebase Admin.
- مراقبة وتنبيهات ونسخ احتياطي واستعادة وحماية إضافية من إساءة الاستخدام.
- مراجعة الخصوصية والمتطلبات القانونية واختبار ميداني على أجهزة فعلية.


## Supabase Edge session endpoint
The current free deployment uses the Supabase Edge Function `zuno-session` at:
`https://txximsjxldrnepsfomur.supabase.co/functions/v1/zuno-session`

It validates Firebase ID tokens (project `sd-lite-911b9`, issuer, audience, RS256 signature, and verified email) before linking or creating the backend user row. The function uses the server-injected Supabase secret key; no secret is shipped in Android or committed to the repository.

All backend-owned public tables have RLS enabled and direct grants revoked for `PUBLIC`, `anon`, and `authenticated`. The Edge Function is the trusted server-side access path. The existing Express routes for social/admin/media/email workflows are not hosted by this Edge Function yet; Flutter's social features continue to use Firestore.
