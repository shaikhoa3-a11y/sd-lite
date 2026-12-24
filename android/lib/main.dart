import 'package:flutter/material.dart';

const green = Color(0xFF123E31);
void main() => runApp(const SDLiteApp());

class SDLiteApp extends StatelessWidget {
  const SDLiteApp({super.key});
  @override
  Widget build(BuildContext context) => MaterialApp(
    title: 'SD Lite', debugShowCheckedModeBanner: false,
    theme: ThemeData(useMaterial3: true, colorScheme: ColorScheme.fromSeed(seedColor: green), scaffoldBackgroundColor: const Color(0xFFF5F3ED)),
    home: const LoginPage(),
  );
}

class LoginPage extends StatefulWidget {
  const LoginPage({super.key});
  @override
  State<LoginPage> createState() => _LoginPageState();
}
class _LoginPageState extends State<LoginPage> {
  final form = GlobalKey<FormState>();
  final name = TextEditingController(), email = TextEditingController(), password = TextEditingController();
  bool register = false, hide = true;
  @override
  void dispose() { name.dispose(); email.dispose(); password.dispose(); super.dispose(); }
  @override
  Widget build(BuildContext context) => Directionality(textDirection: TextDirection.rtl, child: Scaffold(
    body: SafeArea(child: Center(child: SingleChildScrollView(padding: const EdgeInsets.all(24), child: ConstrainedBox(
      constraints: const BoxConstraints(maxWidth: 440), child: Form(key: form, child: Column(crossAxisAlignment: CrossAxisAlignment.stretch, children: [
        const SizedBox(height: 30), const CircleAvatar(radius: 42, backgroundColor: green, child: Icon(Icons.forum, color: Colors.white, size: 42)),
        const SizedBox(height: 18), const Text('SD Lite', textAlign: TextAlign.center, style: TextStyle(fontSize: 32, fontWeight: FontWeight.bold, color: green)),
        const Text('تواصل يجمعنا', textAlign: TextAlign.center), const SizedBox(height: 30),
        Text(register ? 'إنشاء حساب جديد' : 'مرحباً بعودتك', style: const TextStyle(fontSize: 23, fontWeight: FontWeight.bold)),
        if (register) ...[const SizedBox(height: 14), const Text('الاسم'), TextFormField(controller: name, decoration: const InputDecoration(hintText: 'اكتب اسمك'), validator: (v) => register && (v == null || v.trim().length < 2) ? 'اكتب اسمك' : null)],
        const SizedBox(height: 14), const Text('البريد الإلكتروني'),
        TextFormField(controller: email, keyboardType: TextInputType.emailAddress, decoration: const InputDecoration(hintText: 'name@example.com'), validator: (v) => v == null || !RegExp(r'^[^@\s]+@[^@\s]+\.[^@\s]+$').hasMatch(v.trim()) ? 'أدخل بريداً صحيحاً' : null),
        const SizedBox(height: 14), const Text('كلمة المرور'),
        TextFormField(controller: password, obscureText: hide, decoration: InputDecoration(hintText: '6 أحرف على الأقل', suffixIcon: IconButton(onPressed: () => setState(() => hide = !hide), icon: Icon(hide ? Icons.visibility : Icons.visibility_off))), validator: (v) => v == null || v.length < 6 ? 'كلمة المرور قصيرة' : null),
        const SizedBox(height: 22), FilledButton(style: FilledButton.styleFrom(backgroundColor: green, padding: const EdgeInsets.all(16)), onPressed: () {
          if (form.currentState!.validate()) Navigator.pushReplacement(context, MaterialPageRoute(builder: (_) => MainPage(user: register && name.text.trim().isNotEmpty ? name.text.trim() : 'مستخدم SD Lite')));
        }, child: Text(register ? 'متابعة إلى التطبيق التجريبي' : 'دخول إلى التطبيق التجريبي')),
        TextButton(onPressed: () => setState(() => register = !register), child: Text(register ? 'لديك حساب؟ تسجيل الدخول' : 'ليس لديك حساب؟ أنشئ حساباً')),
        const Text('نسخة معاينة: الحسابات والبريد الإلكتروني الحقيقيان يحتاجان إلى ربط الخادم.', textAlign: TextAlign.center, style: TextStyle(fontSize: 12, color: Colors.black54)),
      ])))))),
  ));
}

class MainPage extends StatefulWidget {
  const MainPage({super.key, required this.user});
  final String user;
  @override
  State<MainPage> createState() => _MainPageState();
}
class _MainPageState extends State<MainPage> {
  int tab = 0;
  final posts = <Map<String, dynamic>>[
    {'author':'فريق SD Lite','body':'مرحباً بك في SD Lite! شارك أفكارك وتواصل مع مجتمعك.','likes':3,'liked':false},
    {'author':'أحمد','body':'البدايات الصغيرة تصنع فرقاً كبيراً مع الاستمرار.','likes':8,'liked':false},
  ];
  Future<void> addPost() async {
    final c = TextEditingController();
    final value = await showDialog<String>(context: context, builder: (ctx) => Directionality(textDirection: TextDirection.rtl, child: AlertDialog(
      title: const Text('منشور جديد'), content: TextField(controller: c, maxLines: 4, decoration: const InputDecoration(hintText: 'بماذا تفكر؟')),
      actions: [TextButton(onPressed: () => Navigator.pop(ctx), child: const Text('إلغاء')), FilledButton(onPressed: () => Navigator.pop(ctx, c.text.trim()), child: const Text('نشر'))],
    )));
    c.dispose();
    if (value != null && value.isNotEmpty) setState(() { posts.insert(0, {'author':widget.user,'body':value,'likes':0,'liked':false}); tab = 0; });
  }
  void info(String title, String body) => showDialog<void>(context: context, builder: (ctx) => Directionality(textDirection: TextDirection.rtl, child: AlertDialog(title: Text(title), content: Text(body), actions: [TextButton(onPressed: () => Navigator.pop(ctx), child: const Text('حسناً'))])));
  @override
  Widget build(BuildContext context) {
    final pages = [feed(), placeholder(Icons.chat, 'الرسائل', 'واجهة المحادثات جاهزة مبدئياً. إرسال واستقبال الرسائل يحتاج إلى تشغيل الخادم.'), placeholder(Icons.notifications, 'الإشعارات', 'ستظهر هنا إشعارات المتابعة والإعجابات والتعليقات بعد ربط الخادم.'), profile()];
    return Directionality(textDirection: TextDirection.rtl, child: Scaffold(
      appBar: AppBar(title: const Text('SD Lite', style: TextStyle(fontWeight: FontWeight.bold)), actions: [IconButton(onPressed: () => info('البحث','سيتم تفعيل البحث عند ربط الخادم.'), icon: const Icon(Icons.search)), IconButton(onPressed: () => info('الإعدادات','إعدادات الحساب ستُربط بالخادم.'), icon: const Icon(Icons.settings_outlined))]),
      body: IndexedStack(index: tab, children: pages),
      floatingActionButton: tab == 0 ? FloatingActionButton(backgroundColor: green, foregroundColor: Colors.white, onPressed: addPost, child: const Icon(Icons.add)) : null,
      bottomNavigationBar: NavigationBar(selectedIndex: tab, onDestinationSelected: (v) => setState(() => tab = v), destinations: const [
        NavigationDestination(icon: Icon(Icons.home_outlined), selectedIcon: Icon(Icons.home), label: 'الرئيسية'),
        NavigationDestination(icon: Icon(Icons.chat_bubble_outline), selectedIcon: Icon(Icons.chat), label: 'الرسائل'),
        NavigationDestination(icon: Icon(Icons.notifications_none), selectedIcon: Icon(Icons.notifications), label: 'الإشعارات'),
        NavigationDestination(icon: Icon(Icons.person_outline), selectedIcon: Icon(Icons.person), label: 'حسابي'),
      ]),
    ));
  }
  Widget feed() => ListView(padding: const EdgeInsets.all(14), children: [
    Card(child: ListTile(leading: const CircleAvatar(backgroundColor: green, child: Icon(Icons.person, color: Colors.white)), title: const Text('مرحباً بك'), subtitle: Text(widget.user), trailing: IconButton(onPressed: addPost, icon: const Icon(Icons.edit)))),
    const Padding(padding: EdgeInsets.symmetric(vertical: 14), child: Text('آخر المنشورات', style: TextStyle(fontSize: 20, fontWeight: FontWeight.bold))),
    for (int i = 0; i < posts.length; i++) Card(margin: const EdgeInsets.only(bottom: 12), child: Padding(padding: const EdgeInsets.all(14), child: Column(crossAxisAlignment: CrossAxisAlignment.stretch, children: [
      Text(posts[i]['author'] as String, style: const TextStyle(fontWeight: FontWeight.bold)), const SizedBox(height: 12), Text(posts[i]['body'] as String, style: const TextStyle(fontSize: 16, height: 1.5)), const Divider(),
      Row(children: [TextButton.icon(onPressed: () => setState(() { final liked = !(posts[i]['liked'] as bool); posts[i]['liked'] = liked; posts[i]['likes'] = (posts[i]['likes'] as int) + (liked ? 1 : -1); }), icon: Icon((posts[i]['liked'] as bool) ? Icons.favorite : Icons.favorite_border, color: (posts[i]['liked'] as bool) ? Colors.red : null), label: Text('إعجاب ' + posts[i]['likes'].toString())), const Spacer(), TextButton.icon(onPressed: () => info('التعليقات','التعليقات المتزامنة تحتاج إلى ربط الخادم.'), icon: const Icon(Icons.comment_outlined), label: const Text('تعليق')), IconButton(onPressed: () => info('مشاركة','المشاركة ستتوفر بعد ربط الخدمات.'), icon: const Icon(Icons.share_outlined))])
    ]))),
    const Card(child: Padding(padding: EdgeInsets.all(14), child: Text('المنشورات هنا تجريبية ومحفوظة مؤقتاً على الهاتف، وليست منشورة على الإنترنت.', style: TextStyle(fontSize: 12, color: Colors.black54)))),
  ]);
  Widget placeholder(IconData icon, String title, String body) => Center(child: Padding(padding: const EdgeInsets.all(28), child: Column(mainAxisSize: MainAxisSize.min, children: [Icon(icon, size: 58, color: green), const SizedBox(height: 16), Text(title, style: const TextStyle(fontSize: 22, fontWeight: FontWeight.bold)), const SizedBox(height: 10), Text(body, textAlign: TextAlign.center, style: const TextStyle(color: Colors.black54, height: 1.5))])));
  Widget profile() => ListView(padding: const EdgeInsets.all(20), children: [
    const SizedBox(height: 24), const CircleAvatar(radius: 46, backgroundColor: green, child: Icon(Icons.person, size: 48, color: Colors.white)), const SizedBox(height: 14),
    Text(widget.user, textAlign: TextAlign.center, style: const TextStyle(fontSize: 22, fontWeight: FontWeight.bold)), const Text('عضو في SD Lite', textAlign: TextAlign.center),
    const SizedBox(height: 24), Card(child: Column(children: [
      ListTile(leading: const Icon(Icons.edit), title: const Text('تعديل الملف الشخصي'), onTap: () => info('الملف الشخصي','تعديل البيانات يحتاج إلى ربط الحساب بالخادم.')),
      const Divider(height: 1), ListTile(leading: const Icon(Icons.people_outline), title: const Text('المتابعون والمتابَعون'), onTap: () => info('المتابعة','ستتوفر هذه القائمة عند ربط الخادم.')),
      const Divider(height: 1), ListTile(leading: const Icon(Icons.logout), title: const Text('تسجيل الخروج'), onTap: () => Navigator.pushAndRemoveUntil(context, MaterialPageRoute(builder: (_) => const LoginPage()), (r) => false)),
    ]))
  ]);
}
