# SD Lite Backend Foundation — v1.3

أساس خادم API مستقل باستخدام Node.js + Express + TypeScript + PostgreSQL.

## ما الموجود
- تسجيل مستخدم وتشفير كلمة المرور باستخدام bcrypt.
- تسجيل دخول يصدر Access Token قصير العمر (20 دقيقة).
- ملف المستخدم الحالي.
- موجز منشورات عامة وإنشاء منشور.
- إرسال بلاغ عن مستخدم/منشور/تعليق.
- نقاط إدارة لإحصاءات المنصة والمستخدمين والبلاغات وإعدادات التحقق وسجل التدقيق.
- RBAC مبدئي على الخادم، Helmet، CORS محدد، وحدود طلبات.

## تشغيل محلي
1. Node.js 20+ وDocker مطلوبان.
2. انسخ `.env.example` إلى `.env` وعدّل الأسرار وكلمة مرور قاعدة البيانات.
3. `docker compose up -d`
4. `npm install`
5. `npm run migrate`
6. `npm run dev`

اختبر `GET /health`.

## تنبيه بالغ الأهمية
هذه **قاعدة تطوير أولية وليست خدمة جاهزة للنشر العام**. تسجيل المستخدم ينشئ الحساب بحالة `pending` ولا يرسل رمزاً بعد. تسجيل الدخول يرفض الحساب غير المفعّل. يجب دمج خدمة البريد v1.1 مع تدفق التسجيل والتحقق بشكل صحيح قبل فتح التسجيل العام. لا يوجد حالياً رفع صور/فيديو، تخزين وسائط، رسائل خاصة، قصص، بث مباشر، إشعارات دفع، أو تطبيق Android متصل بهذا الخادم.

## إنشاء أول مالك
لا توجد نقطة عامة لإنشاء مالك. أنشئه عبر إجراء تشغيل آمن بعد مراجعة البيئة، ثم عيّن `role='owner'` و`status='active'` و`email_verified_at=now()` لحساب موثوق. لا تترك بيانات اعتماد افتراضية ولا تنشئ endpoint عام لترقية الدور.

## نقاط API الأساسية
- `POST /api/auth/register`
- `POST /api/auth/login`
- `GET /api/auth/me`
- `GET /api/social/feed`
- `POST /api/social/posts`
- `POST /api/social/reports`
- `GET /api/admin/overview`
- `GET /api/admin/users?query=`
- `PATCH /api/admin/users/:id/status`
- `GET /api/admin/reports?status=open`
- `POST /api/admin/reports/:id/review`
- `GET/PATCH /api/admin/settings/email-verification`
- `GET /api/admin/audit-logs`

كل المسارات الإدارية تتطلب Access Token ودور admin أو owner.

## نواقص ما قبل الإنتاج
- دمج خدمة تحقق البريد v1.1 مع إرسال/إعادة إرسال/تأكيد الرمز، وربطها بقاعدة البيانات بمعاملة ذرية واختبارات.
- MFA للمالك، تدوير refresh tokens، جلسات آمنة، وإبطال الجلسات عند الإيقاف.
- اختبارات آلية، migrations versioned، مراقبة وتنبيهات، نسخ احتياطي واستعادة.
- حماية من إساءة الاستخدام، moderation policy، مراجعة خصوصية وقانونية.
- اختبارات أمنية مستقلة. لا تضع JWT_SECRET أو DATABASE_URL أو SMTP secrets في تطبيق Android أو لوحة الويب.
