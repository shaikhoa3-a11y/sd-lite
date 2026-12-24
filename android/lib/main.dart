import 'package:flutter/material.dart';

void main() => runApp(const SDLiteApp());

class SDLiteApp extends StatelessWidget {
  const SDLiteApp({super.key});

  @override
  Widget build(BuildContext context) {
    const green = Color(0xFF123E31);
    return MaterialApp(
      title: 'SD Lite',
      debugShowCheckedModeBanner: false,
      theme: ThemeData(
        useMaterial3: true,
        colorScheme: ColorScheme.fromSeed(seedColor: green),
        scaffoldBackgroundColor: const Color(0xFFF5F3ED),
        inputDecorationTheme: InputDecorationTheme(
          filled: true,
          fillColor: Colors.white,
          border: OutlineInputBorder(borderRadius: BorderRadius.circular(14), borderSide: BorderSide.none),
          contentPadding: const EdgeInsets.symmetric(horizontal: 16, vertical: 16),
        ),
      ),
      home: const AuthPage(),
    );
  }
}

class AuthPage extends StatefulWidget {
  const AuthPage({super.key});
  @override
  State<AuthPage> createState() => _AuthPageState();
}

class _AuthPageState extends State<AuthPage> {
  final _formKey = GlobalKey<FormState>();
  final _name = TextEditingController();
  final _email = TextEditingController();
  final _password = TextEditingController();
  bool _register = false;
  bool _hidePassword = true;

  @override
  void dispose() {
    _name.dispose();
    _email.dispose();
    _password.dispose();
    super.dispose();
  }

  void _submit() {
    if (!_formKey.currentState!.validate()) return;
    ScaffoldMessenger.of(context).showSnackBar(
      const SnackBar(content: Text('تم التحقق من البيانات. ربط البريد والخادم مطلوب لتفعيل الحساب.')),
    );
  }

  @override
  Widget build(BuildContext context) {
    const green = Color(0xFF123E31);
    return Directionality(
      textDirection: TextDirection.rtl,
      child: Scaffold(
        body: SafeArea(
          child: Center(
            child: SingleChildScrollView(
              padding: const EdgeInsets.all(24),
              child: ConstrainedBox(
                constraints: const BoxConstraints(maxWidth: 440),
                child: Form(
                  key: _formKey,
                  child: Column(
                    crossAxisAlignment: CrossAxisAlignment.stretch,
                    children: [
                      const SizedBox(height: 24),
                      const CircleAvatar(
                        radius: 42,
                        backgroundColor: green,
                        child: Icon(Icons.forum_rounded, color: Colors.white, size: 42),
                      ),
                      const SizedBox(height: 18),
                      const Text('SD Lite', textAlign: TextAlign.center,
                        style: TextStyle(fontSize: 32, fontWeight: FontWeight.bold, color: green)),
                      const SizedBox(height: 6),
                      const Text('تواصل يجمعنا', textAlign: TextAlign.center,
                        style: TextStyle(fontSize: 16, color: Colors.black54)),
                      const SizedBox(height: 34),
                      Text(_register ? 'إنشاء حساب جديد' : 'مرحباً بعودتك',
                        style: const TextStyle(fontSize: 23, fontWeight: FontWeight.bold)),
                      const SizedBox(height: 8),
                      Text(_register ? 'أنشئ حسابك وابدأ التواصل مع مجتمعك' : 'سجّل الدخول للمتابعة إلى SD Lite',
                        style: const TextStyle(color: Colors.black54)),
                      const SizedBox(height: 24),
                      if (_register) ...[
                        const Text('الاسم'),
                        const SizedBox(height: 8),
                        TextFormField(
                          controller: _name,
                          textInputAction: TextInputAction.next,
                          decoration: const InputDecoration(hintText: 'اكتب اسمك'),
                          validator: (v) => _register && (v == null || v.trim().isEmpty) ? 'اكتب اسمك' : null,
                        ),
                        const SizedBox(height: 16),
                      ],
                      const Text('البريد الإلكتروني'),
                      const SizedBox(height: 8),
                      TextFormField(
                        controller: _email,
                        keyboardType: TextInputType.emailAddress,
                        textInputAction: TextInputAction.next,
                        decoration: const InputDecoration(hintText: 'name@example.com', prefixIcon: Icon(Icons.email_outlined)),
                        validator: (v) {
                          if (v == null || !RegExp(r'^[^@\\s]+@[^@\\s]+\\.[^@\\s]+$').hasMatch(v.trim())) return 'أدخل بريداً إلكترونياً صحيحاً';
                          return null;
                        },
                      ),
                      const SizedBox(height: 16),
                      const Text('كلمة المرور'),
                      const SizedBox(height: 8),
                      TextFormField(
                        controller: _password,
                        obscureText: _hidePassword,
                        decoration: InputDecoration(
                          hintText: '6 أحرف على الأقل',
                          prefixIcon: const Icon(Icons.lock_outline),
                          suffixIcon: IconButton(
                            onPressed: () => setState(() => _hidePassword = !_hidePassword),
                            icon: Icon(_hidePassword ? Icons.visibility_outlined : Icons.visibility_off_outlined),
                          ),
                        ),
                        validator: (v) => (v == null || v.length < 6) ? 'كلمة المرور يجب أن تكون 6 أحرف على الأقل' : null,
                      ),
                      const SizedBox(height: 24),
                      SizedBox(
                        height: 52,
                        child: FilledButton(
                          style: FilledButton.styleFrom(backgroundColor: green, shape: RoundedRectangleBorder(borderRadius: BorderRadius.circular(14))),
                          onPressed: _submit,
                          child: Text(_register ? 'إنشاء الحساب' : 'تسجيل الدخول', style: const TextStyle(fontSize: 16, fontWeight: FontWeight.bold)),
                        ),
                      ),
                      const SizedBox(height: 18),
                      Center(
                        child: TextButton(
                          onPressed: () => setState(() { _register = !_register; _formKey.currentState?.reset(); }),
                          child: Text(_register ? 'لديك حساب؟ تسجيل الدخول' : 'ليس لديك حساب؟ أنشئ حساباً'),
                        ),
                      ),
                      const SizedBox(height: 20),
                      const Text('نسخة تجريبية: الحسابات والبريد الإلكتروني لم يتم ربطهما بالخادم بعد.',
                        textAlign: TextAlign.center, style: TextStyle(fontSize: 12, color: Colors.black45)),
                    ],
                  ),
                ),
              ),
            ),
          ),
        ),
      ),
    );
  }
}
