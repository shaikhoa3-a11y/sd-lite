import 'dart:async';
import 'package:flutter/material.dart';
import 'package:firebase_core/firebase_core.dart';
import 'package:firebase_auth/firebase_auth.dart';
import 'package:cloud_firestore/cloud_firestore.dart';
import 'package:share_plus/share_plus.dart';
import 'config.dart';
import 'services/zuno_api.dart';
import 'package:flutter/services.dart';
import 'admin_management_page.dart';
import 'admin_users_page.dart';
import 'admin_audit_page.dart';

const navy = Color(0xFF1877F2);
const pageBg = Color(0xFFF0F2F5);

bool canRetryFriendRequest(String? status) =>
    status == null || status == 'rejected';

String relativeTime(dynamic value) {
  if (value is! Timestamp) return 'الآن';
  final d = DateTime.now().difference(value.toDate());
  if (d.inSeconds < 60) return 'الآن';
  if (d.inMinutes < 60) return 'منذ ${d.inMinutes} دقيقة';
  if (d.inHours < 24) return 'منذ ${d.inHours} ساعة';
  if (d.inDays < 7) return 'منذ ${d.inDays} يوم';
  final date = value.toDate();
  return '${date.day}/${date.month}/${date.year}';
}

const postReactions = <Map<String, String>>[
  {'id': 'zabet', 'label': 'ظابط', 'emoji': '🫶'},
  {'id': 'support', 'label': 'ادعمه', 'emoji': '🫂'},
  {'id': 'sad', 'label': 'احزنني', 'emoji': '😭'},
  {'id': 'angry', 'label': 'زعلتني', 'emoji': '😡'},
  {'id': 'cold', 'label': 'شتّت', 'emoji': '🥶'},
];
Future<void> main() async {
  WidgetsFlutterBinding.ensureInitialized();
  await Firebase.initializeApp();
  runApp(const SDLiteApp());
}

class SDLiteApp extends StatelessWidget {
  const SDLiteApp({super.key});
  @override
  Widget build(BuildContext context) => MaterialApp(
    title: 'ZUNO', debugShowCheckedModeBanner: false,
    theme: ThemeData(useMaterial3: true, scaffoldBackgroundColor: pageBg,
      colorScheme: ColorScheme.fromSeed(seedColor: navy),
      appBarTheme: const AppBarTheme(backgroundColor: Colors.white, foregroundColor: Colors.black)),
    home: const AuthGate(),
  );
}

class AuthGate extends StatefulWidget {
  const AuthGate({super.key});
  @override
  State<AuthGate> createState() => _AuthGateState();
}

class _AuthGateState extends State<AuthGate> {
  late Future<User?> _session;
  bool _accountSuspended = false;

  @override
  void initState() {
    super.initState();
    _session = _loadSession();
  }

  Future<User?> _loadSession() async {
    final auth = FirebaseAuth.instance;
    // Wait for Firebase to restore its persisted Android session before reading it.
    var user = await auth.authStateChanges().first;
    if (user == null) return null;
    await user.reload();
    user = auth.currentUser;
    if (user == null || !user.emailVerified) {
      await auth.signOut();
      return null;
    }
    final account = await FirebaseFirestore.instance.collection('users').doc(user.uid).get();
    if (account.data()?['isSuspended'] == true) {
      _accountSuspended = true;
      await auth.signOut();
      return null;
    }
    return user;
  }

  @override
  Widget build(BuildContext context) => FutureBuilder<User?>(
    future: _session,
    builder: (context, snapshot) {
      if (snapshot.connectionState != ConnectionState.done) {
        return const Scaffold(
          backgroundColor: Colors.white,
          body: Center(child: Column(mainAxisSize: MainAxisSize.min, children: [
            CircleAvatar(radius: 34, backgroundColor: navy, child: Icon(Icons.forum, color: Colors.white, size: 34)),
            SizedBox(height: 14),
            Text('ZUNO', style: TextStyle(fontSize: 27, fontWeight: FontWeight.w900, color: navy)),
            SizedBox(height: 4),
            Text('Developed by Shaikho | شيخو', style: TextStyle(fontSize: 12, color: Colors.black54)),
            SizedBox(height: 18),
            CircularProgressIndicator(),
          ])),
        );
      }
      final user = snapshot.data;
      if (user == null) return WelcomePage(initialMessage: _accountSuspended ? 'تم إيقاف هذا الحساب من إدارة ZUNO. إذا كنت ترى أن ذلك بالخطأ، تواصل مع الدعم.' : '');
      return MainPage(
        uid: user.uid,
        user: user.displayName?.isNotEmpty == true
            ? user.displayName!
            : user.email ?? 'مستخدم ZUNO',
      );
    },
  );
}

class WelcomePage extends StatelessWidget {
  const WelcomePage({super.key, this.initialMessage = ''});
  final String initialMessage;
  @override
  Widget build(BuildContext context) => Directionality(
    textDirection: TextDirection.rtl,
    child: Scaffold(
      backgroundColor: Colors.white,
      body: SafeArea(child: Center(child: SingleChildScrollView(
        padding: const EdgeInsets.all(28),
        child: ConstrainedBox(constraints: const BoxConstraints(maxWidth: 440),
          child: Column(mainAxisSize: MainAxisSize.min, crossAxisAlignment: CrossAxisAlignment.stretch, children: [
            const CircleAvatar(radius: 52, backgroundColor: navy, child: Icon(Icons.forum_rounded, color: Colors.white, size: 52)),
            const SizedBox(height: 22),
            const Text('ZUNO', textAlign: TextAlign.center, style: TextStyle(fontSize: 38, fontWeight: FontWeight.w900, color: navy, letterSpacing: 1)),
            const SizedBox(height: 8),
            const Text('مساحتك للتواصل والمشاركة', textAlign: TextAlign.center, style: TextStyle(fontSize: 17, color: Colors.black87)),
            const SizedBox(height: 8),
            const Text('اكتشف مجتمعك، شارك أفكارك، وابقَ على تواصل.', textAlign: TextAlign.center, style: TextStyle(color: Colors.black54, height: 1.6)),
            if (initialMessage.isNotEmpty) ...[const SizedBox(height: 16), Text(initialMessage, textAlign: TextAlign.center, style: const TextStyle(color: Colors.red, height: 1.5))],
            const SizedBox(height: 30),
            FilledButton.icon(
              style: FilledButton.styleFrom(backgroundColor: navy, padding: const EdgeInsets.all(17)),
              onPressed: () => Navigator.push(context, MaterialPageRoute(builder: (_) => LoginPage(initialMessage: initialMessage))),
              icon: const Icon(Icons.login), label: const Text('الدخول إلى ZUNO / إنشاء حساب'),
            ),
            const SizedBox(height: 18),
            const Text('Developed by Shaikho | شيخو', textAlign: TextAlign.center, style: TextStyle(color: Colors.black45, fontSize: 12)),
          ]),
        ),
      ))),
    ),
  );
}

class LoginPage extends StatefulWidget {
  const LoginPage({super.key, this.initialMessage = ''});
  final String initialMessage;
  @override
  State<LoginPage> createState() => _LoginPageState();
}
class _LoginPageState extends State<LoginPage> {
  final form = GlobalKey<FormState>();
  final name = TextEditingController(), email = TextEditingController(), password = TextEditingController();
  bool register = false, hide = true, busy = false;
  String message = '';

  @override
  void initState() {
    super.initState();
    message = widget.initialMessage;
  }

  @override
  void dispose() {
    name.dispose();
    email.dispose();
    password.dispose();
    super.dispose();
  }

  String authMessage(FirebaseAuthException e) {
    switch (e.code) {
      case 'email-already-in-use': return 'هذا البريد مسجل بالفعل.';
      case 'invalid-email': return 'البريد الإلكتروني غير صحيح.';
      case 'weak-password': return 'كلمة المرور ضعيفة؛ استخدم 6 أحرف على الأقل.';
      case 'user-not-found':
      case 'wrong-password':
      case 'invalid-credential': return 'البريد أو كلمة المرور غير صحيحة.';
      case 'network-request-failed': return 'تحقق من اتصال الإنترنت وحاول مجدداً.';
      case 'too-many-requests': return 'محاولات كثيرة. انتظر قليلاً ثم حاول.';
      default: return 'تعذر إكمال العملية. (' + e.code + ')';
    }
  }

  Future<void> submit() async {
    if (busy || !form.currentState!.validate()) return;
    setState(() { busy = true; message = ''; });
    try {
      final mail = email.text.trim();
      if (register) {
        final credential = await FirebaseAuth.instance.createUserWithEmailAndPassword(
          email: mail, password: password.text,
        );
        await credential.user?.updateDisplayName(name.text.trim());
        await credential.user?.sendEmailVerification();
        await FirebaseAuth.instance.signOut();
        if (mounted) setState(() {
          register = false;
          message = 'أنشأنا حسابك وأرسلنا رابط التحقق إلى بريدك. افتح الرسالة واضغط الرابط، ثم سجّل الدخول.';
        });
      } else {
        final credential = await FirebaseAuth.instance.signInWithEmailAndPassword(
          email: mail, password: password.text,
        );
        await credential.user?.reload();
        final user = FirebaseAuth.instance.currentUser;
        if (user == null || !user.emailVerified) {
          await user?.sendEmailVerification();
          await FirebaseAuth.instance.signOut();
          if (mounted) setState(() => message = 'يجب تأكيد بريدك أولاً. أرسلنا رابط تحقق جديداً إلى بريدك.');
          return;
        }
        final account = await FirebaseFirestore.instance.collection('users').doc(user.uid).get();
        if (account.data()?['isSuspended'] == true) {
          final reason = (account.data()?['suspensionReason'] ?? '').toString();
          await FirebaseAuth.instance.signOut();
          if (mounted) setState(() => message = reason.isEmpty
              ? 'تم إيقاف هذا الحساب من إدارة ZUNO. تواصل مع الدعم للمراجعة.'
              : 'تم إيقاف هذا الحساب. السبب: $reason');
          return;
        }
        // When the HTTPS backend URL is configured, establish the matching
        // server-side account before entering the app. Firebase remains the
        // source of authentication credentials.
        if (AppConfig.hasApiBaseUrl) {
          // Sync the optional server profile in the background. Firebase and
          // Firestore remain the active app path, so API latency/outages do not
          // delay or block a successful sign-in.
          unawaited(ZunoApi.syncFirebaseSession().then<void>(
            (_) {},
            onError: (Object error) {
              debugPrint('ZUNO backend session sync deferred: $error');
            },
          ));
        }
        if (mounted) {
          Navigator.pushReplacement(context, MaterialPageRoute(
            builder: (_) => MainPage(
              uid: user.uid,
              user: user.displayName?.isNotEmpty == true ? user.displayName! : user.email ?? 'مستخدم ZUNO',
            ),
          ));
        }
      }
    } on FirebaseAuthException catch (e) {
      if (mounted) setState(() => message = authMessage(e));
    } catch (_) {
      if (mounted) setState(() => message = 'حدث خطأ غير متوقع. تحقق من الإنترنت وحاول مرة أخرى.');
    } finally {
      if (mounted) setState(() => busy = false);
    }
  }

  Future<void> resetPassword() async {
    final mail = email.text.trim();
    if (!RegExp(r'^[^@\s]+@[^@\s]+\.[^@\s]+$').hasMatch(mail)) {
      setState(() => message = 'أدخل بريدك الإلكتروني الصحيح أولاً لإرسال رابط الاستعادة.');
      return;
    }
    if (busy) return;
    setState(() { busy = true; message = ''; });
    try {
      await FirebaseAuth.instance.sendPasswordResetEmail(email: mail);
      if (mounted) setState(() => message =
        'إذا كان البريد مسجلاً، فسيصلك رابط استعادة كلمة المرور. تحقق من صندوق الوارد والرسائل غير المرغوب فيها.');
    } on FirebaseAuthException catch (e) {
      if (mounted) setState(() => message = authMessage(e));
    } catch (_) {
      if (mounted) setState(() => message = 'تعذر إرسال رابط الاستعادة. تحقق من الإنترنت وحاول مجدداً.');
    } finally {
      if (mounted) setState(() => busy = false);
    }
  }

  @override
  Widget build(BuildContext context) => Directionality(
    textDirection: TextDirection.rtl,
    child: Scaffold(
      backgroundColor: Colors.white,
      body: SafeArea(child: Center(child: SingleChildScrollView(
        padding: const EdgeInsets.all(24),
        child: ConstrainedBox(
          constraints: const BoxConstraints(maxWidth: 440),
          child: Form(key: form, child: Column(
            crossAxisAlignment: CrossAxisAlignment.stretch,
            children: [
              const SizedBox(height: 30),
              const CircleAvatar(radius: 42, backgroundColor: navy,
                child: Icon(Icons.forum, color: Colors.white, size: 42)),
              const SizedBox(height: 18),
              const Text('ZUNO', textAlign: TextAlign.center,
                style: TextStyle(fontSize: 32, fontWeight: FontWeight.bold, color: navy)),
              const Text('تواصل يجمعنا', textAlign: TextAlign.center),
              const SizedBox(height: 5),
              const Text('Developed by Shaikho | شيخو', textAlign: TextAlign.center,
                style: TextStyle(fontSize: 12, color: Colors.black54, fontWeight: FontWeight.w600)),
              const SizedBox(height: 30),
              Text(register ? 'إنشاء حساب جديد' : 'مرحباً بعودتك',
                style: const TextStyle(fontSize: 23, fontWeight: FontWeight.bold)),
              if (register) ...[
                const SizedBox(height: 14),
                const Text('الاسم'),
                TextFormField(controller: name,
                  decoration: const InputDecoration(hintText: 'اكتب اسمك'),
                  validator: (v) => register && (v == null || v.trim().length < 2) ? 'اكتب اسمك' : null),
              ],
              const SizedBox(height: 14),
              const Text('البريد الإلكتروني'),
              TextFormField(controller: email, keyboardType: TextInputType.emailAddress,
                decoration: const InputDecoration(hintText: 'name@example.com'),
                validator: (v) => v == null || !RegExp(r'^[^@\s]+@[^@\s]+\.[^@\s]+$').hasMatch(v.trim())
                  ? 'أدخل بريداً صحيحاً' : null),
              const SizedBox(height: 14),
              const Text('كلمة المرور'),
              TextFormField(controller: password, obscureText: hide,
                decoration: InputDecoration(hintText: '6 أحرف على الأقل',
                  suffixIcon: IconButton(
                    onPressed: () => setState(() => hide = !hide),
                    icon: Icon(hide ? Icons.visibility : Icons.visibility_off))),
                validator: (v) => v == null || v.length < 6 ? 'كلمة المرور قصيرة' : null),
              const SizedBox(height: 18),
              if (message.isNotEmpty) Container(
                padding: const EdgeInsets.all(12),
                decoration: BoxDecoration(color: const Color(0xFFEAF3EE),
                  borderRadius: BorderRadius.circular(10)),
                child: Text(message, style: const TextStyle(height: 1.5))),
              const SizedBox(height: 12),
              FilledButton(
                style: FilledButton.styleFrom(backgroundColor: navy, padding: const EdgeInsets.all(16)),
                onPressed: busy ? null : submit,
                child: busy
                  ? const SizedBox(width: 20, height: 20,
                      child: CircularProgressIndicator(strokeWidth: 2, color: Colors.white))
                  : Text(register ? 'إنشاء الحساب وإرسال التحقق' : 'تسجيل الدخول')),
              if (!register)
                TextButton(onPressed: busy ? null : resetPassword,
                  child: const Text('نسيت كلمة المرور؟')),
              TextButton(
                onPressed: busy ? null : () => setState(() { register = !register; message = ''; }),
                child: Text(register ? 'لديك حساب؟ تسجيل الدخول' : 'ليس لديك حساب؟ أنشئ حساباً')),
              const Text('لن تتمكن من الدخول قبل تأكيد بريدك الإلكتروني.',
                textAlign: TextAlign.center, style: TextStyle(fontSize: 12, color: Colors.black54)),
            ],
          )),
        ),
      ))),
    ),
  );
}

Future<void> _createInAppNotification({
  required String actorId,
  required String actorName,
  required String recipientId,
  required String type,
  required String body,
}) async {
  if (actorId == recipientId || recipientId.isEmpty) return;
  try {
    await FirebaseFirestore.instance.collection('notifications').add({
      'actorId': actorId,
      'actorName': actorName,
      'recipientId': recipientId,
      'type': type,
      'body': body,
      'read': false,
      'createdAt': FieldValue.serverTimestamp(),
    });
  } catch (_) {
    // A notification failure must never undo a successfully sent message.
  }
}

class MainPage extends StatefulWidget {
  const MainPage({super.key, required this.user, required this.uid});
  final String user;
  final String uid;
  @override
  State<MainPage> createState() => _MainPageState();
}
class _MainPageState extends State<MainPage> with WidgetsBindingObserver {
  StreamSubscription<DocumentSnapshot<Map<String, dynamic>>>? _accountStatusSubscription;

  void _watchAccountStatus() {
    _accountStatusSubscription = FirebaseFirestore.instance.collection('users').doc(widget.uid).snapshots().listen((snapshot) async {
      final data = snapshot.data();
      if (data?['isSuspended'] == true) {
        final reason = (data?['suspensionReason'] ?? '').toString();
        await FirebaseAuth.instance.signOut();
        if (!mounted) return;
        Navigator.of(context).pushAndRemoveUntil(
          MaterialPageRoute(builder: (_) => LoginPage(initialMessage: reason.isEmpty
            ? 'تم إيقاف هذا الحساب من إدارة ZUNO. تواصل مع الدعم للمراجعة.'
            : 'تم إيقاف هذا الحساب. السبب: $reason')),
          (route) => false,
        );
      }
    });
  }

  @override
  void initState() {
    super.initState();
    WidgetsBinding.instance.addObserver(this);
    _ensureUserProfile();
    _watchAccountStatus();
  }

  Future<void> _ensureUserProfile() async {
    try {
      final ref = FirebaseFirestore.instance.collection('users').doc(widget.uid);
      final existing = await ref.get();
      final visible = existing.data()?['showOnlineStatus'] != false;
      final profile = {
        'uid': widget.uid,
        'displayName': (existing.data()?['displayName'] ?? widget.user).toString(),
        'nickname': (existing.data()?['nickname'] ?? '').toString(),
        'bio': (existing.data()?['bio'] ?? '').toString(),
        'hobbies': existing.data()?['hobbies'] ?? const <String>[],
        'avatarUrl': (existing.data()?['avatarUrl'] ?? '').toString(),
        'coverUrl': (existing.data()?['coverUrl'] ?? '').toString(),
        'profileVisibility': (existing.data()?['profileVisibility'] ?? 'public').toString(),
        'allowTagging': existing.data()?['allowTagging'] != false,
        'showOnlineStatus': visible,
        'isOnline': visible,
        'lastSeen': FieldValue.serverTimestamp(),
        'updatedAt': FieldValue.serverTimestamp(),
      };
      await ref.set(profile, SetOptions(merge: true));
      await FirebaseFirestore.instance.collection('publicProfiles').doc(widget.uid)
          .set(profile, SetOptions(merge: true));
    } catch (_) {
      // Profile sync can be retried on the next app launch.
    }
  }


  int tab = 0;

  Future<void> _markOffline() async {
    try {
      final batch = FirebaseFirestore.instance.batch();
      final offline = {'uid': widget.uid, 'displayName': widget.user, 'isOnline': false, 'lastSeen': FieldValue.serverTimestamp()};
      batch.set(FirebaseFirestore.instance.collection('users').doc(widget.uid), offline, SetOptions(merge: true));
      batch.set(FirebaseFirestore.instance.collection('publicProfiles').doc(widget.uid), offline, SetOptions(merge: true));
      await batch.commit();
    } catch (_) {}
  }

  Future<void> _updatePresence(bool enabled) async {
    try {
      final batch = FirebaseFirestore.instance.batch();
      final presence = {
        'uid': widget.uid, 'displayName': widget.user,
        'showOnlineStatus': enabled, 'isOnline': enabled,
        'lastSeen': FieldValue.serverTimestamp(),
      };
      batch.set(FirebaseFirestore.instance.collection('users').doc(widget.uid), presence, SetOptions(merge: true));
      batch.set(FirebaseFirestore.instance.collection('publicProfiles').doc(widget.uid), presence, SetOptions(merge: true));
      await batch.commit();
    } catch (_) {
      if (mounted) info('تعذر تحديث الإعداد', 'تحقق من اتصال الإنترنت ثم حاول مجدداً.');
    }
  }

  @override
  void didChangeAppLifecycleState(AppLifecycleState state) {
    if (state == AppLifecycleState.resumed) {
      FirebaseFirestore.instance.collection('users').doc(widget.uid).get().then((snap) {
        if (snap.data()?['showOnlineStatus'] != false) {
          final online = {'uid': widget.uid, 'displayName': widget.user, 'isOnline': true, 'lastSeen': FieldValue.serverTimestamp()};
          final batch = FirebaseFirestore.instance.batch();
          batch.set(FirebaseFirestore.instance.collection('users').doc(widget.uid), online, SetOptions(merge: true));
          batch.set(FirebaseFirestore.instance.collection('publicProfiles').doc(widget.uid), online, SetOptions(merge: true));
          batch.commit();
        }
      }).catchError((_) {});
    } else if (state == AppLifecycleState.paused || state == AppLifecycleState.inactive || state == AppLifecycleState.detached) {
      _markOffline();
    }
  }

  @override
  void dispose() {
    WidgetsBinding.instance.removeObserver(this);
    _accountStatusSubscription?.cancel();
    _markOffline();
    super.dispose();
  }

  final stories = ['قصتك','محمد','سارة','أحمد','مريم','خالد'];
  Future<void> addPost() async {
    final c = TextEditingController();
    String audience = 'public';
    final mentioned = <String, String>{};
    final value = await showDialog<Map<String, dynamic>>(context: context, builder: (ctx) => StatefulBuilder(
      builder: (ctx, refresh) => Directionality(textDirection: TextDirection.rtl, child: AlertDialog(
        title: const Text('إنشاء منشور'),
        content: Column(mainAxisSize: MainAxisSize.min, children: [
          TextField(controller: c, maxLines: 4, decoration: const InputDecoration(hintText: 'بماذا تفكر؟')),
          const SizedBox(height: 8),
          Align(alignment: Alignment.centerRight, child: TextButton.icon(
            icon: const Icon(Icons.alternate_email),
            label: Text(mentioned.isEmpty ? 'الإشارة إلى أصدقاء أو متابعين' : 'الإشارات: ' + mentioned.length.toString()),
            onPressed: () async {
              try {
                final people = await FirebaseFirestore.instance.collection('publicProfiles').get();
                final eligible = people.docs.where((d) => d.id != widget.uid && d.data()['allowTagging'] != false).toList();
                final selected = <String>{...mentioned.keys};
                final picked = await showDialog<Set<String>>(context: ctx, builder: (pickCtx) => StatefulBuilder(
                  builder: (pickCtx, pickRefresh) => Directionality(textDirection: TextDirection.rtl, child: AlertDialog(
                    title: const Text('اختر من تريد الإشارة إليهم'),
                    content: SizedBox(width: 360, height: 320, child: ListView(children: [
                      for (final person in eligible)
                        CheckboxListTile(
                          value: selected.contains(person.id),
                          title: Text((person.data()['displayName'] ?? 'مستخدم').toString()),
                          onChanged: (v) => pickRefresh(() {
                            if (v == true && selected.length < 10) selected.add(person.id);
                            if (v != true) selected.remove(person.id);
                          }),
                        ),
                    ])),
                    actions: [
                      TextButton(onPressed: () => Navigator.pop(pickCtx), child: const Text('إلغاء')),
                      FilledButton(onPressed: () => Navigator.pop(pickCtx, selected), child: const Text('تم')),
                    ],
                  )),
                ));
                if (picked != null) {
                  mentioned.clear();
                  for (final person in eligible.where((p) => picked.contains(p.id))) {
                    mentioned[person.id] = (person.data()['displayName'] ?? 'مستخدم').toString();
                  }
                  refresh(() {});
                }
              } catch (_) {
                if (ctx.mounted) ScaffoldMessenger.of(ctx).showSnackBar(const SnackBar(content: Text('تعذر تحميل قائمة الأشخاص.')));
              }
            },
          )),
          if (mentioned.isNotEmpty) Wrap(spacing: 5, runSpacing: 3, children: [
            for (final entry in mentioned.entries) Chip(avatar: const Icon(Icons.alternate_email, size: 15), label: Text(entry.value)),
          ]),
          const SizedBox(height: 8),
          DropdownButtonFormField<String>(
            value: audience,
            decoration: const InputDecoration(labelText: 'من يمكنه رؤية المنشور؟'),
            items: const [DropdownMenuItem(value: 'public', child: Text('عام')), DropdownMenuItem(value: 'onlyMe', child: Text('أنا فقط'))],
            onChanged: (v) => refresh(() => audience = v ?? 'public'),
          ),
        ]),
        actions: [
          TextButton(onPressed: () => Navigator.pop(ctx), child: const Text('إلغاء')),
          FilledButton(onPressed: () => Navigator.pop(ctx, {'body': c.text.trim(), 'audience': audience}), child: const Text('نشر')),
        ],
      )),
    ));
    c.dispose();
    if (value == null || (value['body'] ?? '').toString().isEmpty) return;
    try {
      final postRef = FirebaseFirestore.instance.collection('posts').doc();
      await postRef.set({
        'authorId': widget.uid,
        'authorName': widget.user,
        'body': (value['body'] ?? '').toString(),
        'audience': value['audience'] == 'onlyMe' ? 'onlyMe' : 'public',
        'mentions': mentioned.keys.toList(),
        'mentionNames': mentioned,
        'likes': 0,
        // Use a concrete Firestore Timestamp so the create rule receives the
        // exact required type on every client/SDK version.
        'createdAt': Timestamp.now(),
      });
      final savedPost = await postRef.get();
      if (!savedPost.exists) {
        throw StateError('Post write could not be verified.');
      }
      for (final recipient in mentioned.keys) {
        unawaited(_createInAppNotification(
          actorId: widget.uid, actorName: widget.user, recipientId: recipient,
          type: 'mention', body: 'أشار إليك في منشور.',
        ));
      }
      if (mounted) {
        setState(() => tab = 0);
        ScaffoldMessenger.of(context).showSnackBar(
          const SnackBar(content: Text('تم نشر منشورك وظهر في آخر المنشورات.')),
        );
      }
    } catch (error) {
      if (mounted) info('تعذر النشر', 'لم يتم حفظ المنشور. التفاصيل: $error');
    }
  }

  Future<void> _editPost(String postId, Map<String, dynamic> data) async {
    final c = TextEditingController(text: (data['body'] ?? '').toString());
    String audience = data['audience'] == 'onlyMe' ? 'onlyMe' : 'public';
    final value = await showDialog<Map<String, String>>(context: context, builder: (ctx) => StatefulBuilder(
      builder: (ctx, refresh) => Directionality(textDirection: TextDirection.rtl, child: AlertDialog(
        title: const Text('تعديل المنشور'),
        content: Column(mainAxisSize: MainAxisSize.min, children: [
          TextField(controller: c, maxLines: 4, decoration: const InputDecoration(labelText: 'نص المنشور')),
          const SizedBox(height: 12),
          DropdownButtonFormField<String>(
            value: audience, decoration: const InputDecoration(labelText: 'الجمهور'),
            items: const [DropdownMenuItem(value: 'public', child: Text('عام')), DropdownMenuItem(value: 'onlyMe', child: Text('أنا فقط'))],
            onChanged: (v) => refresh(() => audience = v ?? 'public'),
          ),
        ]),
        actions: [
          TextButton(onPressed: () => Navigator.pop(ctx), child: const Text('إلغاء')),
          FilledButton(onPressed: () => Navigator.pop(ctx, {'body': c.text.trim(), 'audience': audience}), child: const Text('حفظ')),
        ],
      )),
    ));
    c.dispose();
    if (value == null || (value['body'] ?? '').isEmpty) return;
    try { await FirebaseFirestore.instance.collection('posts').doc(postId).update({'body': value['body'], 'audience': value['audience'], 'editedAt': FieldValue.serverTimestamp()}); }
    catch (_) { if (mounted) info('تعذر التعديل', 'لم نستطع حفظ التغييرات. تحقق من اتصال الإنترنت.'); }
  }

  Future<void> _deletePost(String postId) async {
    final ok = await showDialog<bool>(context: context, builder: (ctx) => Directionality(textDirection: TextDirection.rtl, child: AlertDialog(
      title: const Text('حذف المنشور؟'), content: const Text('لن يظهر هذا المنشور بعد حذفه.'),
      actions: [TextButton(onPressed: () => Navigator.pop(ctx, false), child: const Text('إلغاء')), FilledButton(onPressed: () => Navigator.pop(ctx, true), child: const Text('حذف'))],
    )));
    if (ok != true) return;
    try { await FirebaseFirestore.instance.collection('posts').doc(postId).delete(); }
    catch (_) { if (mounted) info('تعذر الحذف', 'حاول مرة أخرى.'); }
  }

  void info(String title, String body) => showDialog<void>(context: context, builder: (ctx) => Directionality(textDirection: TextDirection.rtl, child: AlertDialog(title: Text(title), content: Text(body), actions: [TextButton(onPressed: () => Navigator.pop(ctx), child: const Text('حسناً'))])));
  @override
  Widget build(BuildContext context) {
    final pages = [feed(), FriendsPage(uid: widget.uid, userName: widget.user), _messagesPage(), NotificationsPage(uid: widget.uid), profile()];
    return Directionality(textDirection: TextDirection.rtl, child: Scaffold(
      appBar: AppBar(elevation: 0, leadingWidth: 112, leading: Padding(padding: const EdgeInsetsDirectional.only(start: 8), child: StreamBuilder<DocumentSnapshot<Map<String,dynamic>>>(stream: FirebaseFirestore.instance.collection('publicProfiles').doc(widget.uid).snapshots(), builder: (context, snap) { final avatar=(snap.data?.data()?['avatarUrl'] ?? '').toString(); final name=(snap.data?.data()?['displayName'] ?? widget.user).toString(); return InkWell(borderRadius: BorderRadius.circular(24), onTap: () => setState(() => tab=4), child: Row(mainAxisSize: MainAxisSize.min, children: [CircleAvatar(radius: 19, backgroundColor: navy, backgroundImage: avatar.startsWith('https://') ? NetworkImage(avatar) : null, child: avatar.startsWith('https://') ? null : Text(name.isNotEmpty ? name.characters.first : 'ش', style: const TextStyle(color: Colors.white, fontWeight: FontWeight.bold))), const SizedBox(width: 5), Flexible(child: Text(name, maxLines: 1, overflow: TextOverflow.ellipsis, style: const TextStyle(fontSize: 12, fontWeight: FontWeight.w700)))])); })), titleSpacing: 8, title: const Text('ZUNO', style: TextStyle(color: navy, fontSize: 27, fontWeight: FontWeight.w900, letterSpacing: -.7)),
        actions: [
          _roundAction(Icons.menu, _openMenu),
          _roundAction(Icons.settings_outlined, _openSettings),
          _roundAction(Icons.search, _openSearch),
          _roundAction(Icons.chat_bubble_outline, () => setState(() => tab = 2)),
          const SizedBox(width: 8),
        ]),
      body: IndexedStack(index: tab, children: pages),
      bottomNavigationBar: NavigationBar(height: 66, backgroundColor: Colors.white, indicatorColor: navy.withOpacity(.10), selectedIndex: tab,
        onDestinationSelected: (v) => setState(() => tab = v),
        destinations: const [
          NavigationDestination(icon: Icon(Icons.home_outlined), selectedIcon: Icon(Icons.home, color: navy), label: 'الرئيسية'),
          NavigationDestination(icon: Icon(Icons.people_outline), selectedIcon: Icon(Icons.people, color: navy), label: 'الأصدقاء'),
          NavigationDestination(icon: Icon(Icons.chat_bubble_outline), selectedIcon: Icon(Icons.chat, color: navy), label: 'الرسائل'),
          NavigationDestination(icon: Icon(Icons.notifications_none), selectedIcon: Icon(Icons.notifications, color: navy), label: 'الإشعارات'),
          NavigationDestination(icon: Icon(Icons.account_circle_outlined), selectedIcon: Icon(Icons.account_circle, color: navy), label: 'حسابي'),
        ]),
    ));
  }
  Widget _roundAction(IconData icon, VoidCallback action) => Padding(padding: const EdgeInsetsDirectional.only(start: 3), child: IconButton(style: IconButton.styleFrom(backgroundColor: pageBg), onPressed: action, icon: Icon(icon, size: 22)));
  void _openSearch() {
    Navigator.push(context, MaterialPageRoute(
      builder: (_) => SearchPage(uid: widget.uid, userName: widget.user),
    ));
  }

  void _openMenu() {
    Navigator.push(context, MaterialPageRoute(builder: (_) => ZunoMenuPage(
      uid: widget.uid, userName: widget.user,
      onMessages: () => setState(() => tab = 2),
    )));
  }

  Future<void> _openSettings() async {
    try {
      final snapshot = await FirebaseFirestore.instance.collection('users').doc(widget.uid).get();
      if (!mounted) return;
      Navigator.push(context, MaterialPageRoute(builder: (_) => SettingsHomePage(
        uid: widget.uid, initial: snapshot.data() ?? <String, dynamic>{},
      )));
    } catch (_) {
      if (mounted) info('تعذر فتح الإعدادات', 'تحقق من اتصال الإنترنت ثم حاول مجدداً.');
    }
  }

  Future<void> _createGroup(List<QueryDocumentSnapshot<Map<String, dynamic>>> users) async {
    final selected = <String>{widget.uid};
    final name = TextEditingController();
    final group = await showDialog<Map<String, dynamic>>(context: context, builder: (ctx) => StatefulBuilder(
      builder: (ctx, refresh) => Directionality(textDirection: TextDirection.rtl, child: AlertDialog(
        title: const Text('إنشاء مجموعة'),
        content: SizedBox(width: 420, child: Column(mainAxisSize: MainAxisSize.min, children: [
          TextField(controller: name, onChanged: (_) => refresh(() {}), decoration: const InputDecoration(labelText: 'اسم المجموعة')),
          const SizedBox(height: 8),
          SizedBox(height: 260, child: ListView(children: [
            for (final person in users)
              CheckboxListTile(
                value: selected.contains(person.id),
                title: Text((person.data()['displayName'] ?? 'مستخدم').toString()),
                onChanged: (v) => refresh(() { if (v == true) { selected.add(person.id); } else { selected.remove(person.id); } }),
              ),
          ])),
        ])),
        actions: [
          TextButton(onPressed: () => Navigator.pop(ctx), child: const Text('إلغاء')),
          FilledButton(onPressed: selected.length < 2 || name.text.trim().isEmpty ? null : () => Navigator.pop(ctx, {'name': name.text.trim(), 'ids': selected.toList()}), child: const Text('إنشاء')),
        ],
      )),
    ));
    name.dispose();
    if (group == null) return;
    try {
      final ids = (group['ids'] as List).cast<String>();
      final names = <String, String>{widget.uid: widget.user};
      for (final person in users) {
        if (ids.contains(person.id)) names[person.id] = (person.data()['displayName'] ?? 'مستخدم').toString();
      }
      final ref = FirebaseFirestore.instance.collection('conversations').doc();
      await ref.set({
        'memberIds': ids, 'memberNames': names, 'isGroup': true,
        'groupName': group['name'], 'createdBy': widget.uid,
        'memberRoles': {for (final id in ids) id: id == widget.uid ? 'owner' : 'member'},
        'lastMessage': '', 'updatedAt': FieldValue.serverTimestamp(),
      });
      if (mounted) Navigator.push(context, MaterialPageRoute(builder: (_) => GroupChatPage(
        conversationId: ref.id, groupName: group['name'] as String,
        myUid: widget.uid, myName: widget.user,
      )));
    } catch (_) { if (mounted) info('تعذر إنشاء المجموعة', 'تحقق من قواعد Firestore وحاول مجدداً.'); }
  }

  Widget _messagesPage() => StreamBuilder<QuerySnapshot<Map<String, dynamic>>>(
    stream: FirebaseFirestore.instance.collection('publicProfiles').snapshots(),
    builder: (context, snapshot) {
      if (snapshot.hasError) return const Center(child: Text('تعذر تحميل قائمة المستخدمين.'));
      if (!snapshot.hasData) return const Center(child: CircularProgressIndicator());
      final users = snapshot.data!.docs.where((d) => d.id != widget.uid).toList();
      if (users.isEmpty) {
        return const Center(child: Padding(
          padding: EdgeInsets.all(28),
          child: Text('ستظهر هنا المحادثات عندما ينضم مستخدمون آخرون إلى ZUNO.', textAlign: TextAlign.center),
        ));
      }
      return ListView(
        children: [
          Padding(padding: const EdgeInsets.fromLTRB(16, 12, 16, 4), child: FilledButton.tonalIcon(
            onPressed: () => _createGroup(users), icon: const Icon(Icons.group_add),
            label: const Text('إنشاء محادثة جماعية'),
          )),
          StreamBuilder<QuerySnapshot<Map<String, dynamic>>>(
            stream: FirebaseFirestore.instance.collection('conversations').where('memberIds', arrayContains: widget.uid).snapshots(),
            builder: (context, groupSnap) {
              final groups = groupSnap.data?.docs.where((d) => d.data()['isGroup'] == true).toList() ?? [];
              if (groups.isEmpty) return const SizedBox.shrink();
              return Column(crossAxisAlignment: CrossAxisAlignment.stretch, children: [
                const Padding(padding: EdgeInsets.fromLTRB(16, 14, 16, 6), child: Text('مجموعاتي', style: TextStyle(fontSize: 19, fontWeight: FontWeight.bold))),
                for (final g in groups)
                  ListTile(
                    leading: const CircleAvatar(child: Icon(Icons.groups)),
                    title: Text((g.data()['groupName'] ?? 'مجموعة').toString()),
                    subtitle: Text((g.data()['lastMessage'] ?? 'محادثة جماعية').toString(), maxLines: 1, overflow: TextOverflow.ellipsis),
                    onTap: () => Navigator.push(context, MaterialPageRoute(builder: (_) => GroupChatPage(
                      conversationId: g.id, groupName: (g.data()['groupName'] ?? 'مجموعة').toString(),
                      myUid: widget.uid, myName: widget.user,
                    ))),
                  ),
              ]);
            },
          ),
          const Padding(
            padding: EdgeInsets.fromLTRB(16, 18, 16, 8),
            child: Text('الأشخاص على ZUNO', style: TextStyle(fontSize: 19, fontWeight: FontWeight.bold)),
          ),
          for (final person in users)
            ListTile(
              leading: const CircleAvatar(child: Icon(Icons.person)),
              title: Text((person.data()['displayName'] ?? 'مستخدم ZUNO').toString()),
              subtitle: Text(person.data()['showOnlineStatus'] == false
                  ? 'حالة الظهور مخفية'
                  : person.data()['isOnline'] == true
                      ? 'متصل الآن'
                      : 'آخر ظهور: ${relativeTime(person.data()['lastSeen'])}'),
              trailing: const Icon(Icons.chevron_left),
              onTap: () {
                Navigator.push(context, MaterialPageRoute(
                  builder: (_) => ChatPage(
                    myUid: widget.uid,
                    myName: widget.user,
                    otherUid: person.id,
                    otherName: (person.data()['displayName'] ?? 'مستخدم ZUNO').toString(),
                  ),
                ));
              },
            ),
        ],
      );
    },
  );

  Widget feed() => StreamBuilder<QuerySnapshot<Map<String, dynamic>>>(
    stream: FirebaseFirestore.instance.collection('posts').where('audience', isEqualTo: 'public').snapshots(),
    builder: (context, publicSnapshot) => StreamBuilder<QuerySnapshot<Map<String, dynamic>>>(
      // Firestore rules allow authors to read their own posts, including onlyMe posts.
      stream: FirebaseFirestore.instance.collection('posts').where('authorId', isEqualTo: widget.uid).snapshots(),
      builder: (context, ownSnapshot) {
        final byId = <String, QueryDocumentSnapshot<Map<String, dynamic>>>{};
        for (final doc in publicSnapshot.data?.docs ?? const []) { byId[doc.id] = doc; }
        for (final doc in ownSnapshot.data?.docs ?? const []) { byId[doc.id] = doc; }
        final docs = byId.values.toList();
        docs.sort((a, b) {
          final av = a.data()['createdAt'];
          final bv = b.data()['createdAt'];
          final at = av is Timestamp ? av.millisecondsSinceEpoch : 0;
          final bt = bv is Timestamp ? bv.millisecondsSinceEpoch : 0;
          return bt.compareTo(at);
        });
        final loading = publicSnapshot.connectionState == ConnectionState.waiting || ownSnapshot.connectionState == ConnectionState.waiting;
        final hasError = publicSnapshot.hasError || ownSnapshot.hasError;
        return ListView(padding: EdgeInsets.zero, children: [
          Container(color: Colors.white, padding: const EdgeInsets.fromLTRB(14, 4, 14, 14), child: Column(crossAxisAlignment: CrossAxisAlignment.start, children: [
            Row(children: [
              CircleAvatar(radius: 21, backgroundColor: navy, child: Text(widget.user.isNotEmpty ? widget.user.characters.first : 'ش', style: const TextStyle(color: Colors.white, fontWeight: FontWeight.bold))),
              const SizedBox(width: 10), Expanded(child: InkWell(onTap: addPost, borderRadius: BorderRadius.circular(24), child: Container(padding: const EdgeInsets.symmetric(horizontal: 16, vertical: 12), decoration: BoxDecoration(border: Border.all(color: Colors.black12), borderRadius: BorderRadius.circular(24)), child: const Text('بم تفكر؟', style: TextStyle(color: Colors.black54, fontSize: 15))))),
              IconButton(onPressed: addPost, icon: const Icon(Icons.edit_note, color: Colors.green)),
            ]),
            const Divider(height: 22),
            Row(mainAxisAlignment: MainAxisAlignment.spaceAround, children: [
              _quickAction(Icons.videocam, 'بث مباشر', Colors.red, () => info('بث مباشر','هذه الميزة ستضاف لاحقاً.')),
              _quickAction(Icons.edit, 'منشور', Colors.green, addPost),
              _quickAction(Icons.emoji_emotions, 'شعور', Colors.orange, () => info('شعور','هذه الميزة ستضاف لاحقاً.')),
            ]),
          ])),
          const SizedBox(height: 8),
          Container(color: Colors.white, padding: const EdgeInsets.only(top: 12, bottom: 12), child: Column(crossAxisAlignment: CrossAxisAlignment.start, children: [
            const Padding(padding: EdgeInsets.symmetric(horizontal: 14), child: Text('القصص', style: TextStyle(fontSize: 18, fontWeight: FontWeight.w800))),
            const SizedBox(height: 10), _storiesStrip(),
          ])),
          const SizedBox(height: 8),
          Container(color: Colors.white, padding: const EdgeInsets.fromLTRB(14, 13, 14, 8), child: const Text('آخر المنشورات', style: TextStyle(fontSize: 18, fontWeight: FontWeight.w800))),
          if (loading && docs.isEmpty)
            const Padding(padding: EdgeInsets.all(28), child: Center(child: CircularProgressIndicator()))
          else if (hasError)
            const Padding(padding: EdgeInsets.all(20), child: Text('تعذر تحميل المنشورات. راجع قواعد Firestore واتصال الإنترنت.', textAlign: TextAlign.center))
          else if (docs.isEmpty)
            const Padding(padding: EdgeInsets.all(24), child: Text('لا توجد منشورات بعد. كن أول من يشارك!', textAlign: TextAlign.center))
          else
            for (final doc in docs) _postCard(doc),
        ]);
      },
    ),
  );
  Widget _storiesStrip() => StreamBuilder<QuerySnapshot<Map<String, dynamic>>>(
    stream: FirebaseFirestore.instance.collection('stories').where('expiresAt', isGreaterThan: Timestamp.now()).orderBy('expiresAt').snapshots(),
    builder: (context, snapshot) {
      final docs = snapshot.data?.docs ?? [];
      return SizedBox(height: 112, child: ListView(scrollDirection: Axis.horizontal, padding: const EdgeInsets.symmetric(horizontal: 10), children: [
        InkWell(onTap: _addStory, child: _story('قصتك', true)),
        for (final d in docs) InkWell(onTap: () => _viewStory(d), child: _story(d.data()['authorId'] == widget.uid ? 'قصتك' : (d.data()['authorName'] ?? 'قصة').toString(), false)),
      ]));
    },
  );

  Future<void> _addStory() async {
    final c = TextEditingController();
    final body = await showDialog<String>(context: context, builder: (ctx) => Directionality(textDirection: TextDirection.rtl, child: AlertDialog(
      title: const Text('إضافة قصة نصية'),
      content: TextField(controller: c, maxLines: 4, maxLength: 500, decoration: const InputDecoration(hintText: 'اكتب قصتك...')),
      actions: [TextButton(onPressed: () => Navigator.pop(ctx), child: const Text('إلغاء')), FilledButton(onPressed: () => Navigator.pop(ctx, c.text.trim()), child: const Text('نشر القصة'))],
    )));
    c.dispose();
    if (body == null || body.isEmpty) return;
    try {
      await FirebaseFirestore.instance.collection('stories').add({
        'authorId': widget.uid, 'authorName': widget.user, 'body': body,
        'createdAt': FieldValue.serverTimestamp(),
        'expiresAt': Timestamp.fromDate(DateTime.now().add(const Duration(hours: 24))),
      });
    } catch (_) { if (mounted) info('تعذر نشر القصة', 'تحقق من قواعد Firestore واتصال الإنترنت.'); }
  }

  Future<void> _viewStory(QueryDocumentSnapshot<Map<String, dynamic>> story) async {
    final data = story.data();
    await showDialog<void>(context: context, builder: (ctx) => Directionality(textDirection: TextDirection.rtl, child: AlertDialog(
      title: Text((data['authorName'] ?? 'قصة').toString()),
      content: Text((data['body'] ?? '').toString(), style: const TextStyle(fontSize: 18, height: 1.5)),
      actions: [
        if (data['authorId'] == widget.uid) TextButton(onPressed: () async { await story.reference.delete(); if (ctx.mounted) Navigator.pop(ctx); }, child: const Text('حذف القصة')),
        TextButton(onPressed: () => Navigator.pop(ctx), child: const Text('إغلاق')),
      ],
    )));
  }

  Widget _quickAction(IconData icon, String label, Color color, VoidCallback action) => InkWell(onTap: action, child: Padding(padding: const EdgeInsets.symmetric(horizontal: 5), child: Row(children: [Icon(icon, color: color, size: 21), const SizedBox(width: 5), Text(label, style: const TextStyle(fontSize: 12, fontWeight: FontWeight.w600))])));
  Widget _story(String name, bool own) => Container(width: 76, margin: const EdgeInsets.symmetric(horizontal: 4), child: Column(children: [
    Stack(children: [
      Container(padding: const EdgeInsets.all(3), decoration: BoxDecoration(shape: BoxShape.circle, border: Border.all(color: own ? Colors.black12 : const Color(0xFF1877F2), width: 2.5)), child: CircleAvatar(radius: 29, backgroundColor: own ? const Color(0xFFE4E6EB) : const Color(0xFFDCE8E2), child: Icon(own ? Icons.add : Icons.person, color: own ? navy : const Color(0xFF536B60), size: 30))),
      if (own) const Positioned(bottom: 0, right: 0, child: CircleAvatar(radius: 10, backgroundColor: Color(0xFF1877F2), child: Icon(Icons.add, size: 14, color: Colors.white))),
    ]),
    const SizedBox(height: 6), Text(name, maxLines: 1, overflow: TextOverflow.ellipsis, style: const TextStyle(fontSize: 12, fontWeight: FontWeight.w600)),
  ]));
  Future<void> _notifyPostOwner(String postId, String type, String body) async {
    try {
      final post = await FirebaseFirestore.instance.collection('posts').doc(postId).get();
      final authorId = (post.data()?['authorId'] ?? '').toString();
      if (authorId.isEmpty || authorId == widget.uid) return;
      await FirebaseFirestore.instance.collection('notifications').add({
        'recipientId': authorId, 'actorId': widget.uid, 'actorName': widget.user,
        'type': type, 'body': body, 'read': false,
        'createdAt': FieldValue.serverTimestamp(),
      });
    } catch (_) {}
  }

  Future<void> _toggleLike(String postId, bool liked) async {
    final post = FirebaseFirestore.instance.collection('posts').doc(postId);
    final likeRef = post.collection('likes').doc(widget.uid);
    final reactionRef = post.collection('reactions').doc(widget.uid);
    try {
      // Like and reactions are one exclusive choice, like Facebook.
      await reactionRef.delete();
      if (liked) {
        await likeRef.delete();
      } else {
        await likeRef.set({'userId': widget.uid, 'createdAt': FieldValue.serverTimestamp()});
        await _notifyPostOwner(postId, 'post_reaction', 'أعجب بمنشورك.');
      }
    } catch (_) {
      if (mounted) info('تعذر تسجيل الإعجاب', 'تحقق من قواعد Firestore ثم حاول مجدداً.');
    }
  }


  Future<void> _chooseReaction(String postId, String? current) async {
    final selected = await showModalBottomSheet<String>(
      context: context,
      builder: (ctx) => Directionality(
        textDirection: TextDirection.rtl,
        child: SafeArea(child: Padding(
          padding: const EdgeInsets.symmetric(vertical: 12),
          child: Column(mainAxisSize: MainAxisSize.min, children: [
            const Text('اختر تفاعلك', style: TextStyle(fontSize: 17, fontWeight: FontWeight.bold)),
            const SizedBox(height: 8),
            for (final reaction in postReactions)
              ListTile(
                leading: Text(reaction['emoji']!, style: const TextStyle(fontSize: 27)),
                title: Text(reaction['label']!),
                trailing: current == reaction['id'] ? const Icon(Icons.check_circle, color: navy) : null,
                onTap: () => Navigator.pop(ctx, reaction['id']),
              ),
            if (current != null)
              TextButton.icon(onPressed: () => Navigator.pop(ctx, 'remove'), icon: const Icon(Icons.close), label: const Text('إزالة التفاعل')),
          ]),
        )),
      ),
    );
    if (selected == null) return;
    final post = FirebaseFirestore.instance.collection('posts').doc(postId);
    final ref = post.collection('reactions').doc(widget.uid);
    try {
      // Selecting a reaction clears the ordinary like so only one choice is active.
      await post.collection('likes').doc(widget.uid).delete();
      if (selected == 'remove') {
        await ref.delete();
      } else {
        final reaction = postReactions.firstWhere((r) => r['id'] == selected);
        await ref.set({
          'userId': widget.uid,
          'type': reaction['id'],
          'emoji': reaction['emoji'],
          'label': reaction['label'],
          'createdAt': FieldValue.serverTimestamp(),
        });
        await _notifyPostOwner(postId, 'post_reaction', 'تفاعل مع منشورك.');
      }
    } catch (_) {
      if (mounted) info('تعذر حفظ التفاعل', 'تحقق من نشر قواعد Firestore الجديدة ثم حاول مرة أخرى.');
    }
  }

  Future<void> _sharePost(String postId, String author, String body) async {
    try {
      await FirebaseFirestore.instance.collection('posts').doc(postId)
          .collection('shares').doc(widget.uid).set({
        'userId': widget.uid, 'createdAt': FieldValue.serverTimestamp(),
      });
      if (!mounted) return;
      showModalBottomSheet<void>(
        context: context,
        builder: (ctx) => Directionality(
          textDirection: TextDirection.rtl,
          child: SafeArea(child: Column(mainAxisSize: MainAxisSize.min, children: [
            const Padding(padding: EdgeInsets.all(16), child: Text('مشاركة المنشور', style: TextStyle(fontSize: 18, fontWeight: FontWeight.bold))),
            ListTile(
              leading: const Icon(Icons.share),
              title: const Text('مشاركة عبر التطبيقات'),
              subtitle: const Text('اختر Messenger أو أي تطبيق مشاركة متاح'),
              onTap: () {
                Navigator.pop(ctx);
                Share.share('$author على ZUNO:\\n$body', subject: 'منشور على ZUNO');
              },
            ),
            ListTile(
              leading: const Icon(Icons.copy),
              title: const Text('نسخ نص المنشور'),
              onTap: () async {
                await Clipboard.setData(ClipboardData(text: '$author على ZUNO:\\n$body'));
                if (ctx.mounted) Navigator.pop(ctx);
                if (mounted) ScaffoldMessenger.of(context).showSnackBar(const SnackBar(content: Text('تم نسخ نص المنشور')));
              },
            ),
            const ListTile(
              leading: Icon(Icons.link),
              title: Text('نسخ رابط المنشور'),
              subtitle: Text('يتطلب إعداد رابط ZUNO العام وربطه بفتح المنشور داخل التطبيق.'),
              enabled: false,
            ),
          ])),
        ),
      );
    } catch (_) {
      if (mounted) info('تعذرت المشاركة', 'حاول مرة أخرى بعد التحقق من اتصال الإنترنت.');
    }
  }

  Future<void> _chooseCommentReaction(String postId, String commentId, String? current) async {
    final selected = await showModalBottomSheet<String>(
      context: context,
      builder: (ctx) => Directionality(
        textDirection: TextDirection.rtl,
        child: SafeArea(child: Padding(
          padding: const EdgeInsets.symmetric(vertical: 12),
          child: Column(mainAxisSize: MainAxisSize.min, children: [
            const Text('اختر تفاعلك مع التعليق', style: TextStyle(fontSize: 17, fontWeight: FontWeight.bold)),
            for (final reaction in postReactions)
              ListTile(
                leading: Text(reaction['emoji']!, style: const TextStyle(fontSize: 27)),
                title: Text(reaction['label']!),
                trailing: current == reaction['id'] ? const Icon(Icons.check_circle, color: navy) : null,
                onTap: () => Navigator.pop(ctx, reaction['id']),
              ),
            if (current != null)
              TextButton.icon(onPressed: () => Navigator.pop(ctx, 'remove'), icon: const Icon(Icons.close), label: const Text('إزالة التفاعل')),
          ]),
        )),
      ),
    );
    if (selected == null) return;
    final ref = FirebaseFirestore.instance.collection('posts').doc(postId)
        .collection('comments').doc(commentId).collection('reactions').doc(widget.uid);
    try {
      if (selected == 'remove') {
        await ref.delete();
      } else {
        final reaction = postReactions.firstWhere((r) => r['id'] == selected);
        await ref.set({
          'userId': widget.uid,
          'type': reaction['id'],
          'emoji': reaction['emoji'],
          'label': reaction['label'],
          'createdAt': FieldValue.serverTimestamp(),
        });
        final comment = await FirebaseFirestore.instance
            .collection('posts').doc(postId)
            .collection('comments').doc(commentId).get();
        final authorId = (comment.data()?['authorId'] ?? '').toString();
        if (authorId.isNotEmpty && authorId != widget.uid) {
          await _createInAppNotification(
            actorId: widget.uid,
            actorName: widget.user,
            recipientId: authorId,
            type: 'comment_reaction',
            body: 'تفاعل مع تعليقك.',
          );
        }
      }
    } catch (_) {
      if (mounted) info('تعذر حفظ التفاعل', 'تحقق من نشر قواعد Firestore الجديدة ثم حاول مرة أخرى.');
    }
  }

  Future<void> _replyToComment(String postId, String commentId) async {
    final c = TextEditingController();
    final body = await showDialog<String>(context: context, builder: (ctx) => Directionality(textDirection: TextDirection.rtl, child: AlertDialog(
      title: const Text('الرد على التعليق'),
      content: TextField(controller: c, autofocus: true, maxLines: 3, maxLength: 2000, decoration: const InputDecoration(hintText: 'اكتب ردك...')),
      actions: [TextButton(onPressed: () => Navigator.pop(ctx), child: const Text('إلغاء')), FilledButton(onPressed: () => Navigator.pop(ctx, c.text.trim()), child: const Text('إرسال'))],
    )));
    c.dispose();
    if (body == null || body.isEmpty) return;
    try {
      final commentRef = FirebaseFirestore.instance.collection('posts')
          .doc(postId).collection('comments').doc(commentId);
      final comment = await commentRef.get();
      if (!comment.exists) {
        if (mounted) info('تعذر إرسال الرد', 'هذا التعليق لم يعد متاحاً.');
        return;
      }
      // Save first with a concrete timestamp. Notification delivery is best-effort
      // and must never make a successfully saved reply look like a failed reply.
      await commentRef.collection('replies').add({
        'authorId': widget.uid, 'authorName': widget.user, 'body': body,
        'createdAt': Timestamp.now(),
      });
      if (mounted) info('تم إرسال الرد', 'تمت إضافة ردك إلى التعليق.');
      final commentAuthor = (comment.data()?['authorId'] ?? '').toString();
      if (commentAuthor.isNotEmpty && commentAuthor != widget.uid) {
        try {
          await _createInAppNotification(
            actorId: widget.uid, actorName: widget.user,
            recipientId: commentAuthor, type: 'comment_reply',
            body: 'رد على تعليقك.',
          );
        } catch (_) {}
      }
      try {
        final post = await FirebaseFirestore.instance.collection('posts').doc(postId).get();
        final postAuthor = (post.data()?['authorId'] ?? '').toString();
        if (postAuthor.isNotEmpty && postAuthor != widget.uid && postAuthor != commentAuthor) {
          await _createInAppNotification(
            actorId: widget.uid, actorName: widget.user,
            recipientId: postAuthor, type: 'post_comment',
            body: 'أضاف رداً في منشورك.',
          );
        }
      } catch (_) {}
    } on FirebaseException catch (error) {
      if (mounted) info('تعذر إرسال الرد', 'رمز الخطأ: ${error.code}\n${error.message ?? 'لا توجد تفاصيل إضافية.'}');
    } catch (error) {
      if (mounted) info('تعذر إرسال الرد', error.toString());
    }
  }

  Future<void> _showComments(String postId) async {
    final controller = TextEditingController();
    await showModalBottomSheet<void>(
      context: context,
      isScrollControlled: true,
      builder: (ctx) => Directionality(
        textDirection: TextDirection.rtl,
        child: Padding(
          padding: EdgeInsets.only(bottom: MediaQuery.of(ctx).viewInsets.bottom),
          child: SizedBox(
            height: MediaQuery.of(ctx).size.height * .72,
            child: Column(children: [
              const Padding(padding: EdgeInsets.all(16), child: Text('التعليقات', style: TextStyle(fontSize: 19, fontWeight: FontWeight.bold))),
              Expanded(child: StreamBuilder<QuerySnapshot<Map<String, dynamic>>>(
                stream: FirebaseFirestore.instance.collection('posts').doc(postId).collection('comments').orderBy('createdAt').snapshots(),
                builder: (context, snap) {
                  if (snap.hasError) return const Center(child: Text('تعذر تحميل التعليقات. راجع قواعد Firestore.'));
                  if (!snap.hasData) return const Center(child: CircularProgressIndicator());
                  final items = snap.data!.docs;
                  if (items.isEmpty) return const Center(child: Text('لا توجد تعليقات بعد.'));
                  return ListView.builder(itemCount: items.length, itemBuilder: (context, i) {
                    final c = items[i].data();
                    return StreamBuilder<QuerySnapshot<Map<String, dynamic>>>(
                      stream: FirebaseFirestore.instance.collection('posts').doc(postId)
                          .collection('comments').doc(items[i].id).collection('reactions').snapshots(),
                      builder: (context, reactionSnap) {
                        final reactionDocs = reactionSnap.data?.docs ?? [];
                        final mine = reactionDocs.where((d) => d.id == widget.uid);
                        final myReaction = mine.isEmpty ? null : (mine.first.data()['type'] ?? '').toString();
                        return Padding(
                          padding: const EdgeInsets.symmetric(horizontal: 8, vertical: 3),
                          child: Column(crossAxisAlignment: CrossAxisAlignment.stretch, children: [
                            ListTile(
                              leading: const CircleAvatar(child: Icon(Icons.person)),
                              title: Text((c['authorName'] ?? 'مستخدم').toString()),
                              subtitle: Text((c['body'] ?? '').toString()),
                              dense: true,
                              trailing: IconButton(tooltip: 'رد', icon: const Icon(Icons.reply, size: 19), onPressed: () => _replyToComment(postId, items[i].id)),
                            ),
                            StreamBuilder<QuerySnapshot<Map<String, dynamic>>>(
                              stream: FirebaseFirestore.instance.collection('posts').doc(postId).collection('comments').doc(items[i].id).collection('replies').orderBy('createdAt').snapshots(),
                              builder: (context, replySnap) {
                                final replies = replySnap.data?.docs ?? [];
                                return Padding(padding: const EdgeInsetsDirectional.only(start: 48), child: Column(crossAxisAlignment: CrossAxisAlignment.stretch, children: [
                                  for (final replyDoc in replies)
                                    Padding(padding: const EdgeInsets.symmetric(vertical: 3), child: Text('↳ ' + (replyDoc.data()['authorName'] ?? 'مستخدم').toString() + ': ' + (replyDoc.data()['body'] ?? '').toString(), style: const TextStyle(fontSize: 12, color: Colors.black87))),
                                ]));
                              },
                            ),
                            Row(children: [
                              TextButton(
                                onPressed: () => _chooseCommentReaction(postId, items[i].id, myReaction),
                                child: Text(
                                  myReaction == null ? 'تفاعل' : "${postReactions.firstWhere((r) => r['id'] == myReaction, orElse: () => postReactions.first)['emoji']} ${postReactions.firstWhere((r) => r['id'] == myReaction, orElse: () => postReactions.first)['label']}",
                                  style: TextStyle(color: myReaction == null ? Colors.black54 : navy, fontSize: 12),
                                ),
                              ),
                              if (reactionDocs.isNotEmpty)
                                Expanded(child: Wrap(spacing: 5, children: [
                                  for (final reaction in postReactions)
                                    if (reactionDocs.where((d) => d.data()['type'] == reaction['id']).isNotEmpty)
                                      Text("${reaction['emoji']} ${reactionDocs.where((d) => d.data()['type'] == reaction['id']).length}", style: const TextStyle(fontSize: 11)),
                                ])),
                            ]),
                            const Divider(height: 4),
                          ]),
                        );
                      },
                    );
                  });
                },
              )),
              Padding(padding: const EdgeInsets.all(12), child: Row(children: [
                Expanded(child: TextField(controller: controller, maxLines: 2, decoration: const InputDecoration(hintText: 'اكتب تعليقاً...', border: OutlineInputBorder()))),
                IconButton(
                  icon: const Icon(Icons.send, color: navy),
                  onPressed: () async {
                    final body = controller.text.trim();
                    if (body.isEmpty) return;
                    try {
                      await FirebaseFirestore.instance.collection('posts').doc(postId).collection('comments').add({
                        'authorId': widget.uid,
                        'authorName': widget.user,
                        'body': body,
                        'createdAt': FieldValue.serverTimestamp(),
                      });
                      await _notifyPostOwner(postId, 'post_comment', 'علّق على منشورك.');
                      controller.clear();
                    } catch (_) {
                      if (mounted) info('تعذر إرسال التعليق', 'قد تحتاج قواعد Firestore إلى التحديث. حاول لاحقاً.');
                    }
                  },
                ),
              ])),
            ]),
          ),
        ),
      ),
    );
    controller.dispose();
  }

  Future<void> _showPostEngagement(String postId) async {
    try {
      final post = FirebaseFirestore.instance.collection('posts').doc(postId);
      final results = await Future.wait([
        post.collection('likes').get(),
        post.collection('reactions').get(),
      ]);
      final ids = <String>{
        ...results[0].docs.map((d) => d.id),
        ...results[1].docs.map((d) => d.id),
      }.toList();
      if (!mounted) return;
      if (ids.isEmpty) {
        info('التفاعلات', 'لا توجد تفاعلات حتى الآن.');
        return;
      }
      final profiles = await Future.wait(ids.map((id) =>
          FirebaseFirestore.instance.collection('publicProfiles').doc(id).get()));
      if (!mounted) return;
      final names = <String, String>{
        for (var i = 0; i < ids.length; i++)
          ids[i]: (profiles[i].data()?['displayName'] ?? 'مستخدم ZUNO').toString(),
      };
      final reactionById = {
        for (final d in results[1].docs)
          d.id: (d.data()['emoji'] ?? '❤️').toString(),
      };
      await showModalBottomSheet<void>(
        context: context,
        isScrollControlled: true,
        builder: (ctx) => Directionality(
          textDirection: TextDirection.rtl,
          child: SafeArea(
            child: SizedBox(
              height: MediaQuery.of(ctx).size.height * .65,
              child: Column(children: [
                const Padding(
                  padding: EdgeInsets.all(16),
                  child: Text('الأشخاص الذين تفاعلوا',
                      style: TextStyle(fontSize: 18, fontWeight: FontWeight.bold)),
                ),
                Expanded(child: ListView(children: [
                  for (final id in ids)
                    ListTile(
                      leading: CircleAvatar(child: Text(
                        names[id]!.isNotEmpty ? names[id]!.characters.first : '؟')),
                      title: Text(names[id]!),
                      trailing: Text(reactionById[id] ?? '👍',
                          style: const TextStyle(fontSize: 20)),
                    ),
                ])),
              ]),
            ),
          ),
        ),
      );
    } catch (_) {
      if (mounted) info('تعذر تحميل التفاعلات',
          'تحقق من اتصال الإنترنت وصلاحيات قراءة المنشور.');
    }
  }

  Widget _postCard(QueryDocumentSnapshot<Map<String, dynamic>> doc) {
    final p = doc.data();
    final postId = doc.id;
    final author = (p['authorName'] ?? 'مستخدم ZUNO').toString();
    final body = (p['body'] ?? '').toString();
    final postTime = relativeTime(p['createdAt']);
    return StreamBuilder<QuerySnapshot<Map<String, dynamic>>>(
      stream: FirebaseFirestore.instance.collection('posts').doc(postId).collection('likes').snapshots(),
      builder: (context, likesSnapshot) {
        final likeDocs = likesSnapshot.data?.docs ?? [];
        final liked = likeDocs.any((d) => d.id == widget.uid);
        final likes = likeDocs.length.toString();
        return StreamBuilder<QuerySnapshot<Map<String, dynamic>>>(
          stream: FirebaseFirestore.instance.collection('posts').doc(postId).collection('reactions').snapshots(),
          builder: (context, reactionsSnapshot) {
            final reactionDocs = reactionsSnapshot.data?.docs ?? [];
            final mine = reactionDocs.where((d) => d.id == widget.uid);
            final myReaction = mine.isEmpty ? null : (mine.first.data()['type'] ?? '').toString();
            return Container(color: Colors.white, margin: const EdgeInsets.only(top: 8), padding: const EdgeInsets.fromLTRB(14, 13, 14, 7), child: Column(crossAxisAlignment: CrossAxisAlignment.stretch, children: [
      Row(children: [
        InkWell(
          borderRadius: BorderRadius.circular(24),
          onTap: () => p['authorId'] == widget.uid
              ? setState(() => tab = 4)
              : Navigator.push(context, MaterialPageRoute(builder: (_) => PublicProfilePage(
                  profileUid: (p['authorId'] ?? '').toString(),
                  viewerUid: widget.uid,
                  viewerName: widget.user,
                ))),
          child: CircleAvatar(radius: 21, backgroundColor: navy, child: Text(author.isNotEmpty ? author.characters.first : 'ش', style: const TextStyle(color: Colors.white, fontWeight: FontWeight.bold))),
        ),
        const SizedBox(width: 9),
        Expanded(child: InkWell(
          onTap: () => p['authorId'] == widget.uid
              ? setState(() => tab = 4)
              : Navigator.push(context, MaterialPageRoute(builder: (_) => PublicProfilePage(
                  profileUid: (p['authorId'] ?? '').toString(),
                  viewerUid: widget.uid,
                  viewerName: widget.user,
                ))),
          child: Column(crossAxisAlignment: CrossAxisAlignment.start, children: [
            Text(author, style: const TextStyle(fontWeight: FontWeight.w800, fontSize: 14)),
            const SizedBox(height: 2),
            Row(children: [
              Text(postTime, style: const TextStyle(color: Colors.black54, fontSize: 11)),
              const SizedBox(width: 5),
              Icon(p['audience'] == 'onlyMe' ? Icons.lock_outline : Icons.public, color: Colors.black45, size: 13),
              const SizedBox(width: 4),
              Text(p['audience'] == 'onlyMe' ? 'أنا فقط' : 'عام', style: const TextStyle(color: Colors.black54, fontSize: 11)),
            ]),
          ]),
        )),
        if (p['authorId'] == widget.uid)
          PopupMenuButton<String>(
            onSelected: (v) => v == 'edit' ? _editPost(postId, p) : _deletePost(postId),
            itemBuilder: (_) => const [
              PopupMenuItem(value: 'edit', child: Text('تعديل المنشور')),
              PopupMenuItem(value: 'delete', child: Text('حذف المنشور')),
            ],
          ),
      ]),
      const SizedBox(height: 12), Text(body, style: const TextStyle(fontSize: 15, height: 1.55)),
      if ((p['mentionNames'] is Map) && (p['mentionNames'] as Map).isNotEmpty)
        Padding(padding: const EdgeInsets.only(top: 7), child: Wrap(spacing: 5, runSpacing: 3, children: [
          const Text('مع:', style: TextStyle(color: Colors.black54, fontSize: 12)),
          for (final name in (p['mentionNames'] as Map).values) Chip(visualDensity: VisualDensity.compact, label: Text(name.toString(), style: const TextStyle(fontSize: 11))),
        ])),
      const SizedBox(height: 12),
      StreamBuilder<QuerySnapshot<Map<String, dynamic>>>(
        stream: FirebaseFirestore.instance.collection('posts').doc(postId).collection('comments').snapshots(),
        builder: (context, commentsSnap) => StreamBuilder<QuerySnapshot<Map<String, dynamic>>>(
          stream: FirebaseFirestore.instance.collection('posts').doc(postId).collection('shares').snapshots(),
          builder: (context, sharesSnap) => InkWell(
            onTap: () => _showPostEngagement(postId),
            borderRadius: BorderRadius.circular(8),
            child: Row(children: [
            const Icon(Icons.thumb_up, size: 16, color: Color(0xFF1877F2)), const SizedBox(width: 5),
            Text(likes, style: const TextStyle(color: Colors.black54, fontSize: 12)),
            if (reactionDocs.isNotEmpty) ...[
              const SizedBox(width: 8),
              Flexible(child: Wrap(spacing: 4, children: [
                for (final reaction in postReactions)
                  if (reactionDocs.where((d) => d.data()['type'] == reaction['id']).isNotEmpty)
                    Text("${reaction['emoji']} ${reactionDocs.where((d) => d.data()['type'] == reaction['id']).length}", style: const TextStyle(fontSize: 11)),
              ])),
            ],
            const Spacer(),
            Text('${commentsSnap.data?.docs.length ?? 0} تعليق', style: const TextStyle(color: Colors.black54, fontSize: 12)),
            const SizedBox(width: 12),
            Text('${sharesSnap.data?.docs.length ?? 0} مشاركة', style: const TextStyle(color: Colors.black54, fontSize: 12)),
          ]),
          ),
        ),
      ),
      const Divider(height: 18),
      Row(children: [
        Expanded(child: _unifiedLikeAction(
          liked: liked,
          reactionId: myReaction,
          onTap: () => _toggleLike(postId, liked),
          onLongPress: () => _chooseReaction(postId, myReaction),
        )),
        Expanded(child: _postAction(Icons.mode_comment_outlined, 'تعليق', Colors.black54, () => _showComments(postId))),
        Expanded(child: _postAction(Icons.send_rounded, 'مشاركة', Colors.black54, () => _sharePost(postId, author, body))),
      ]),
    ]));
          },
        );
      },
    );
  }
  Widget _unifiedLikeAction({required bool liked, required String? reactionId, required VoidCallback onTap, required VoidCallback onLongPress}) {
    final reaction = reactionId == null ? null : postReactions.firstWhere(
      (r) => r['id'] == reactionId,
      orElse: () => postReactions.first,
    );
    final active = reaction != null || liked;
    final icon = reaction?['emoji'] ?? (liked ? '👍' : '👍');
    final label = reaction?['label'] ?? (liked ? 'أعجبك' : 'إعجاب');
    final color = active ? const Color(0xFF1877F2) : Colors.black54;
    return InkWell(
      onTap: onTap,
      onLongPress: onLongPress,
      borderRadius: BorderRadius.circular(8),
      child: Padding(
        padding: const EdgeInsets.symmetric(vertical: 10, horizontal: 3),
        child: Row(
          mainAxisAlignment: MainAxisAlignment.center,
          children: [
            Text(icon, style: const TextStyle(fontSize: 18)),
            const SizedBox(width: 6),
            Flexible(child: Text(label, overflow: TextOverflow.ellipsis, style: TextStyle(color: color, fontSize: 12, fontWeight: FontWeight.w600))),
          ],
        ),
      ),
    );
  }

  Widget _postAction(IconData icon, String label, Color color, VoidCallback action) => TextButton.icon(onPressed: action, icon: Icon(icon, size: 19, color: color), label: Text(label, style: TextStyle(color: color, fontSize: 12)));
  Widget placeholder(IconData icon, String title, String body) => Center(child: Padding(padding: const EdgeInsets.all(28), child: Column(mainAxisSize: MainAxisSize.min, children: [Icon(icon, size: 58, color: navy), const SizedBox(height: 16), Text(title, style: const TextStyle(fontSize: 22, fontWeight: FontWeight.bold)), const SizedBox(height: 10), Text(body, textAlign: TextAlign.center, style: const TextStyle(color: Colors.black54, height: 1.5))])));
  static const _hobbyChoices = <String>['التصوير','القراءة','الكتابة','السفر','الرياضة','كرة القدم','الموسيقى','الرسم','التصميم','الطبخ','الألعاب','التقنية','البرمجة','صناعة المحتوى','التطوع','الطبيعة','الأفلام','الشعر','الأعمال','التاريخ'];
  Future<void> _editProfile(Map<String, dynamic> data) async {
    final fields = <String, TextEditingController>{
      'displayName': TextEditingController(text: (data['displayName'] ?? widget.user).toString()),
      'nickname': TextEditingController(text: (data['nickname'] ?? '').toString()),
      'bio': TextEditingController(text: (data['bio'] ?? '').toString()),
      'avatarUrl': TextEditingController(text: (data['avatarUrl'] ?? '').toString()),
      'coverUrl': TextEditingController(text: (data['coverUrl'] ?? '').toString()),
      'birthday': TextEditingController(text: (data['birthday'] ?? '').toString()),
      'alternateEmail': TextEditingController(text: (data['alternateEmail'] ?? '').toString()),
      'phone': TextEditingController(text: (data['phone'] ?? '').toString()),
      'education': TextEditingController(text: (data['education'] ?? '').toString()),
      'work': TextEditingController(text: (data['work'] ?? '').toString()),
      'location': TextEditingController(text: (data['location'] ?? '').toString()),
    };
    final selectedHobbies = <String>{...((data['hobbies'] is List) ? List<String>.from(data['hobbies']) : (data['hobbies'] ?? '').toString().split(',').map((e) => e.trim()).where((e) => e.isNotEmpty))};
    final labels = {'displayName':'الاسم','nickname':'الكنية','bio':'السيرة الذاتية','avatarUrl':'رابط صورة الملف الشخصي','coverUrl':'رابط صورة الغلاف','birthday':'تاريخ الميلاد','alternateEmail':'بريد إلكتروني إضافي','phone':'رقم الهاتف','education':'التعليم','work':'العمل','location':'المدينة أو الموقع'};
    final save = await showDialog<bool>(context: context, builder: (ctx) => StatefulBuilder(
      builder: (ctx, refresh) => Directionality(textDirection: TextDirection.rtl, child: AlertDialog(
        title: const Text('تعديل الملف الشخصي'),
        content: SizedBox(width: 440, child: SingleChildScrollView(child: Column(mainAxisSize: MainAxisSize.min, children: [
          for (final entry in fields.entries) Padding(padding: const EdgeInsets.only(bottom: 10), child: TextField(controller: entry.value,
            maxLines: entry.key == 'bio' ? 3 : 1,
            keyboardType: entry.key == 'alternateEmail' ? TextInputType.emailAddress : entry.key == 'phone' ? TextInputType.phone : entry.key.endsWith('Url') ? TextInputType.url : TextInputType.text,
            decoration: InputDecoration(labelText: labels[entry.key], border: const OutlineInputBorder()))),
          const Align(alignment: Alignment.centerRight, child: Text('اختر هواياتك', style: TextStyle(fontWeight: FontWeight.bold))),
          const SizedBox(height: 6),
          Wrap(spacing: 6, runSpacing: 2, children: [for (final hobby in _hobbyChoices) FilterChip(label: Text(hobby), selected: selectedHobbies.contains(hobby), onSelected: (v) => refresh(() { if (v) { selectedHobbies.add(hobby); } else { selectedHobbies.remove(hobby); } }))]),
        ]))),
        actions: [TextButton(onPressed: () => Navigator.pop(ctx, false), child: const Text('إلغاء')), FilledButton(onPressed: () => Navigator.pop(ctx, true), child: const Text('حفظ'))],
      )),
    ));
    if (save == true) {
      try {
        final updates = <String, dynamic>{for (final e in fields.entries) e.key: e.value.text.trim(), 'hobbies': selectedHobbies.toList(), 'updatedAt': FieldValue.serverTimestamp()};
        await FirebaseFirestore.instance.collection('users').doc(widget.uid).set(updates, SetOptions(merge: true));
        await FirebaseFirestore.instance.collection('publicProfiles').doc(widget.uid).set({for (final key in ['displayName','nickname','bio','hobbies','avatarUrl','coverUrl']) key: updates[key], 'updatedAt': FieldValue.serverTimestamp()}, SetOptions(merge: true));
        final newName = fields['displayName']!.text.trim();
        if (newName.length >= 2 && newName != widget.user) await FirebaseAuth.instance.currentUser?.updateDisplayName(newName);
        if (mounted) info('تم الحفظ', 'تم تحديث ملفك وهواياتك. الصور هنا تُعرض عبر رابط عام مباشر؛ رفع الصور من الجهاز يحتاج مزود وسائط خارجي.');
      } catch (_) { if (mounted) info('تعذر الحفظ', 'تحقق من اتصال الإنترنت وقواعد Firestore.'); }
    }
    for (final c in fields.values) { c.dispose(); }
  }

  Widget profile() => StreamBuilder<DocumentSnapshot<Map<String, dynamic>>>(
    stream: FirebaseFirestore.instance.collection('users').doc(widget.uid).snapshots(),
    builder: (context, snapshot) {
      final data = snapshot.data?.data() ?? <String, dynamic>{};
      final show = data['showOnlineStatus'] != false;
      final displayName = (data['displayName'] ?? widget.user).toString();
      final avatar = (data['avatarUrl'] ?? '').toString();
      final cover = (data['coverUrl'] ?? '').toString();
      final hobbies = data['hobbies'] is List ? List<String>.from(data['hobbies']) : (data['hobbies'] ?? '').toString().split(',').where((e) => e.trim().isNotEmpty).toList();
      return ListView(padding: const EdgeInsets.only(bottom: 24), children: [
        Stack(clipBehavior: Clip.none, alignment: Alignment.bottomCenter, children: [
          Container(height: 190, width: double.infinity, color: const Color(0xFFDCE5E1), child: cover.startsWith('https://') ? Image.network(cover, fit: BoxFit.cover, errorBuilder: (_,__,___)=>const Center(child: Icon(Icons.image_outlined,size:48))) : const Center(child: Icon(Icons.photo_camera_back_outlined,size:48,color: navy))),
          Positioned(top: 10, left: 10, child: Material(
            color: Colors.white.withOpacity(.94), shape: const CircleBorder(),
            child: IconButton(
              tooltip: 'تغيير صورة الغلاف',
              onPressed: () => _editProfile(data),
              icon: const Icon(Icons.camera_alt_outlined, color: navy),
            ),
          )),
          Positioned(bottom: -48, child: Stack(clipBehavior: Clip.none, children: [
            CircleAvatar(radius: 53, backgroundColor: Colors.white, child: CircleAvatar(radius: 48, backgroundColor: navy, backgroundImage: avatar.startsWith('https://') ? NetworkImage(avatar) : null, child: avatar.startsWith('https://') ? null : Text(displayName.isNotEmpty ? displayName.characters.first : 'ش', style: const TextStyle(fontSize: 38,color: Colors.white,fontWeight: FontWeight.bold)))),
            Positioned(bottom: 0, right: 0, child: Material(
              color: Colors.white, shape: const CircleBorder(),
              child: IconButton(
                tooltip: 'تغيير الصورة الشخصية',
                onPressed: () => _editProfile(data),
                icon: const Icon(Icons.camera_alt, size: 19, color: navy),
              ),
            )),
          ])),
        ]),
        const SizedBox(height: 58),
        Text(displayName,textAlign:TextAlign.center,style:const TextStyle(fontSize:23,fontWeight:FontWeight.bold)),
        if ((data['nickname'] ?? '').toString().isNotEmpty) Text((data['nickname']).toString(),textAlign:TextAlign.center,style:const TextStyle(color:Colors.black54)),
        if ((data['bio'] ?? '').toString().isNotEmpty) Padding(padding:const EdgeInsets.fromLTRB(22,8,22,0),child:Text(data['bio'].toString(),textAlign:TextAlign.center)),
        if (hobbies.isNotEmpty) Padding(padding:const EdgeInsets.symmetric(horizontal:16,vertical:8),child:Wrap(alignment:WrapAlignment.center,spacing:6,runSpacing:4,children:[for(final h in hobbies) Chip(label:Text(h),visualDensity:VisualDensity.compact)])),
        Card(
          color: Colors.white,
          margin: const EdgeInsets.fromLTRB(14, 10, 14, 8),
          child: Padding(
            padding: const EdgeInsets.symmetric(vertical: 12, horizontal: 4),
            child: Row(
              mainAxisAlignment: MainAxisAlignment.spaceEvenly,
              children: [
                _profileCount('المنشورات', FirebaseFirestore.instance.collection('posts').where('authorId', isEqualTo: widget.uid)),
                _profileCount('الأصدقاء', FirebaseFirestore.instance.collection('friendships').where('members', arrayContains: widget.uid), onTap: () => setState(() => tab = 1)),
                _profileCount('المتابعون', FirebaseFirestore.instance.collection('follows').where('followingId', isEqualTo: widget.uid), onTap: () => Navigator.push(context, MaterialPageRoute(builder: (_) => FollowListsPage(uid: widget.uid)))),
                _profileCount('يتابع', FirebaseFirestore.instance.collection('follows').where('followerId', isEqualTo: widget.uid), onTap: () => Navigator.push(context, MaterialPageRoute(builder: (_) => FollowListsPage(uid: widget.uid)))),
              ],
            ),
          ),
        ),
        Padding(padding:const EdgeInsets.symmetric(horizontal:16),child:Row(children:[
          Expanded(child:FilledButton.icon(onPressed:()=>_editProfile(data),icon:const Icon(Icons.edit),label:const Text('تعديل الملف الشخصي'))),
          const SizedBox(width:8),
          Expanded(child:OutlinedButton.icon(onPressed:_addStory,icon:const Icon(Icons.add_circle_outline),label:const Text('إضافة قصة'))),
        ])),
        Card(color:Colors.white,margin:const EdgeInsets.fromLTRB(14,12,14,4),child:Padding(padding:const EdgeInsets.all(14),child:Column(crossAxisAlignment:CrossAxisAlignment.stretch,children:[
          const Text('التفاصيل الشخصية',style:TextStyle(fontSize:18,fontWeight:FontWeight.w800)),
          const SizedBox(height:8),
          if ((data['bio']??'').toString().isNotEmpty) _profileDetail(Icons.info_outline,'نبذة',(data['bio']).toString()),
          if ((data['birthday']??'').toString().isNotEmpty) _profileDetail(Icons.cake_outlined,'تاريخ الميلاد',(data['birthday']).toString()),
          if ((data['education']??'').toString().isNotEmpty) _profileDetail(Icons.school_outlined,'التعليم',(data['education']).toString()),
          if ((data['work']??'').toString().isNotEmpty) _profileDetail(Icons.work_outline,'العمل',(data['work']).toString()),
          if ((data['location']??'').toString().isNotEmpty) _profileDetail(Icons.location_on_outlined,'الموقع',(data['location']).toString()),
          if ((data['phone']??'').toString().isNotEmpty) _profileDetail(Icons.phone_outlined,'الهاتف',(data['phone']).toString()),
          if ((data['alternateEmail']??'').toString().isNotEmpty) _profileDetail(Icons.alternate_email,'البريد الإضافي',(data['alternateEmail']).toString()),
          if (hobbies.isNotEmpty) _profileDetail(Icons.interests_outlined,'الهوايات',hobbies.join(' · ')),
          Align(alignment:Alignment.centerRight,child:TextButton.icon(onPressed:()=>_editProfile(data),icon:const Icon(Icons.edit_outlined),label:const Text('تعديل التفاصيل'))),
        ]))),
        Card(color:Colors.white,margin:const EdgeInsets.fromLTRB(14,6,14,4),child:Column(children:[
          ListTile(title:const Text('الأصدقاء',style:TextStyle(fontWeight:FontWeight.w800,fontSize:18)),trailing:TextButton(onPressed:()=>setState(()=>tab=1),child:const Text('عرض الكل'))),
          StreamBuilder<QuerySnapshot<Map<String,dynamic>>>(stream:FirebaseFirestore.instance.collection('friendships').where('members',arrayContains:widget.uid).limit(8).snapshots(),builder:(context,friendSnap){
            if(friendSnap.hasError)return const Padding(padding:EdgeInsets.all(12),child:Text('تعذر تحميل الأصدقاء.'));
            if(!friendSnap.hasData)return const Padding(padding:EdgeInsets.all(12),child:CircularProgressIndicator());
            final ids=<String>{};
            for(final f in friendSnap.data!.docs){for(final id in List<String>.from(f.data()['members']??const [])){if(id!=widget.uid)ids.add(id);}}
            if(ids.isEmpty)return const Padding(padding:EdgeInsets.all(16),child:Text('لم تضف أصدقاء بعد. ابحث عن أشخاص وأرسل طلب صداقة.',textAlign:TextAlign.center));
            return StreamBuilder<QuerySnapshot<Map<String,dynamic>>>(stream:FirebaseFirestore.instance.collection('publicProfiles').where(FieldPath.documentId,whereIn:ids.take(10).toList()).snapshots(),builder:(context,profiles){
              if(!profiles.hasData)return const Padding(padding:EdgeInsets.all(10),child:CircularProgressIndicator());
              return SizedBox(
                height: 112,
                child: ListView(
                  scrollDirection: Axis.horizontal,
                  children: profiles.data!.docs.map((person) {
                    final personData = person.data();
                    final avatar = (personData['avatarUrl'] ?? '').toString();
                    return SizedBox(
                      width: 100,
                      child: InkWell(
                        onTap: () {
                          Navigator.push(context, MaterialPageRoute(
                            builder: (_) => PublicProfilePage(
                              profileUid: person.id,
                              viewerUid: widget.uid,
                              viewerName: widget.user,
                            ),
                          ));
                        },
                        child: Column(
                          children: [
                            CircleAvatar(
                              radius: 30,
                              backgroundImage: avatar.startsWith('https://') ? NetworkImage(avatar) : null,
                              child: avatar.startsWith('https://') ? null : const Icon(Icons.person),
                            ),
                            const SizedBox(height: 5),
                            Text(
                              (personData['displayName'] ?? 'مستخدم').toString(),
                              maxLines: 2,
                              overflow: TextOverflow.ellipsis,
                              textAlign: TextAlign.center,
                            ),
                          ],
                        ),
                      ),
                    );
                  }).toList(),
                ),
              );
            });
          }),
        ])),
        const SizedBox(height: 10),
        Padding(
          padding: const EdgeInsets.symmetric(horizontal: 16),
          child: Row(
            children: [
              const Expanded(child: Text('منشوراتي', style: TextStyle(fontSize: 19, fontWeight: FontWeight.w800))),
              TextButton.icon(
                onPressed: addPost,
                icon: const Icon(Icons.add),
                label: const Text('منشور جديد'),
              ),
            ],
          ),
        ),
        StreamBuilder<QuerySnapshot<Map<String, dynamic>>>(
          stream: FirebaseFirestore.instance.collection('posts')
              .where('authorId', isEqualTo: widget.uid).snapshots(),
          builder: (context, postsSnapshot) {
            if (postsSnapshot.hasError) {
              return const Padding(
                padding: EdgeInsets.all(18),
                child: Text('تعذر تحميل منشوراتك. تحقق من اتصال الإنترنت وصلاحيات Firestore.'),
              );
            }
            if (!postsSnapshot.hasData) {
              return const Padding(
                padding: EdgeInsets.all(18),
                child: Center(child: CircularProgressIndicator()),
              );
            }
            final ownPosts = [...postsSnapshot.data!.docs]..sort((a, b) {
              final av = a.data()['createdAt'];
              final bv = b.data()['createdAt'];
              final at = av is Timestamp ? av.millisecondsSinceEpoch : 0;
              final bt = bv is Timestamp ? bv.millisecondsSinceEpoch : 0;
              return bt.compareTo(at);
            });
            if (ownPosts.isEmpty) {
              return Card(
                color: Colors.white,
                margin: const EdgeInsets.symmetric(horizontal: 14, vertical: 6),
                child: Padding(
                  padding: const EdgeInsets.all(20),
                  child: Column(children: [
                    const Icon(Icons.post_add_outlined, size: 36, color: navy),
                    const SizedBox(height: 8),
                    const Text('لم تنشر شيئاً بعد.'),
                    const SizedBox(height: 8),
                    OutlinedButton.icon(
                      onPressed: addPost,
                      icon: const Icon(Icons.edit_outlined),
                      label: const Text('ابدأ أول منشور'),
                    ),
                  ]),
                ),
              );
            }
            return Column(children: [for (final post in ownPosts) _postCard(post)]);
          },
        ),
        Card(color:Colors.white,margin:const EdgeInsets.all(14),child:Column(children:[
          ListTile(leading:const Icon(Icons.settings_outlined),title:const Text('الإعدادات'),subtitle:const Text('الحساب والخصوصية والأمان والوضع الاحترافي'),onTap:()=>Navigator.push(context,MaterialPageRoute(builder:(_)=>SettingsHomePage(uid:widget.uid,initial:data)))),
           const Divider(height:1),
           ListTile(leading:const Icon(Icons.lock_outline),title:const Text('الخصوصية'),subtitle:const Text('من يمكنه رؤية ملفك ومنشوراتك والإشارة إليك'),onTap:()=>Navigator.push(context,MaterialPageRoute(builder:(_)=>PrivacySettingsPage(uid:widget.uid,initial:data)))),
          const Divider(height:1),
          SwitchListTile(secondary:const Icon(Icons.visibility_outlined),title:const Text('إظهار حالة الظهور'),subtitle:Text(show?'يمكن للآخرين معرفة أنك متصل وآخر ظهورك':'حالة ظهورك مخفية'),value:show,onChanged:_updatePresence),
          ListTile(leading:const Icon(Icons.people_outline),title:const Text('المتابعون والمتابَعون'),onTap:()=>Navigator.push(context,MaterialPageRoute(builder:(_)=>FollowListsPage(uid:widget.uid)))),
          ListTile(leading:const Icon(Icons.block_outlined),title:const Text('المستخدمون المحظورون'),onTap:()=>Navigator.push(context,MaterialPageRoute(builder:(_)=>BlockedUsersPage(uid:widget.uid)))),
          ListTile(leading:const Icon(Icons.support_agent_outlined),title:const Text('مركز المساعدة والإبلاغ عن مشكلة'),subtitle:const Text('أرسل مشكلة وتابع حالة طلبك'),onTap:()=>Navigator.push(context,MaterialPageRoute(builder:(_)=>SupportCenterPage(uid:widget.uid)))),
          ListTile(leading:const Icon(Icons.info_outline),title:const Text('حول تطبيق ZUNO'),onTap:()=>Navigator.push(context,MaterialPageRoute(builder:(_)=>const AboutZunoPage()))),
          ListTile(leading:const Icon(Icons.badge_outlined),title:const Text('معرّف حسابك'),subtitle:Text(widget.uid,maxLines:1,overflow:TextOverflow.ellipsis),onTap:()async{await Clipboard.setData(ClipboardData(text:widget.uid));if(context.mounted)ScaffoldMessenger.of(context).showSnackBar(const SnackBar(content:Text('تم نسخ معرّف الحساب.')));}),
          StreamBuilder<DocumentSnapshot<Map<String,dynamic>>>(
            stream: FirebaseFirestore.instance.collection('admins').doc(widget.uid).snapshots(),
            builder: (context, adminSnapshot) {
              if (adminSnapshot.hasError) {
                return ListTile(
                  leading: const Icon(Icons.warning_amber_rounded, color: Colors.deepOrange),
                  title: const Text('تعذر التحقق من صلاحية المالك'),
                  subtitle: Text('خطأ قراءة الصلاحيات: ${adminSnapshot.error}. تحقق من اتصال Firestore.'),
                );
              }
              if (adminSnapshot.connectionState == ConnectionState.waiting) {
                return const ListTile(
                  leading: Icon(Icons.admin_panel_settings_outlined),
                  title: Text('جارٍ التحقق من صلاحية الإدارة...'),
                );
              }
              if (adminSnapshot.data?.exists == true) {
                final role = (adminSnapshot.data!.data()?['role'] ?? 'admin').toString();
                return ListTile(
                  leading: const Icon(Icons.admin_panel_settings_outlined, color: navy),
                  title: const Text('لوحة إدارة ZUNO'),
                  subtitle: Text(role == 'super_admin' ? 'تم التعرف على حساب مالك التطبيق' : 'حساب مشرف'),
                  onTap: () => Navigator.push(context, MaterialPageRoute(
                    builder: (_) => AdminDashboardPage(uid: widget.uid),
                  )),
                );
              }
              return ListTile(
                leading: const Icon(Icons.admin_panel_settings_outlined),
                title: const Text('صلاحية المالك غير موجودة لهذا الحساب'),
                subtitle: const Text('افتح «معرّف حسابك» وقارنه بالمعرّف الذي استُخدم عند تهيئة المالك.'),
                onTap: () async {
                  await Clipboard.setData(ClipboardData(text: widget.uid));
                  if (context.mounted) {
                    ScaffoldMessenger.of(context).showSnackBar(
                      const SnackBar(content: Text('تم نسخ UID الحالي للحساب.')),
                    );
                  }
                },
              );
            },
          ),
          ListTile(leading:const Icon(Icons.logout),title:const Text('تسجيل الخروج'),onTap:()async{await _markOffline();await FirebaseAuth.instance.signOut();if(context.mounted)Navigator.pushAndRemoveUntil(context,MaterialPageRoute(builder:(_)=>const WelcomePage()),(r)=>false);}),
        ])),
      ]);
    },
  );

  Widget _profileDetail(IconData icon,String label,String value)=>Padding(padding:const EdgeInsets.symmetric(vertical:5),child:Row(crossAxisAlignment:CrossAxisAlignment.start,children:[Icon(icon,size:19,color:Colors.black54),const SizedBox(width:9),Text('$label: ',style:const TextStyle(fontWeight:FontWeight.w700)),Expanded(child:Text(value))]));
  Widget _profileCount(String label, Query<Map<String,dynamic>> query, {VoidCallback? onTap}) =>
      StreamBuilder<QuerySnapshot<Map<String,dynamic>>>(
        stream: query.snapshots(),
        builder: (context, s) => InkWell(
          onTap: onTap,
          borderRadius: BorderRadius.circular(10),
          child: Padding(
            padding: const EdgeInsets.symmetric(horizontal: 8, vertical: 5),
            child: Column(children: [
              Text('${s.data?.docs.length ?? 0}',
                  style: const TextStyle(fontSize: 18, fontWeight: FontWeight.bold)),
              Text(label, style: const TextStyle(color: Colors.black54, fontSize: 12)),
            ]),
          ),
        ),
      );
}

class PrivacySettingsPage extends StatefulWidget {
  const PrivacySettingsPage({super.key,required this.uid,required this.initial});
  final String uid; final Map<String,dynamic> initial;
  @override State<PrivacySettingsPage> createState()=>_PrivacySettingsPageState();
}
class _PrivacySettingsPageState extends State<PrivacySettingsPage>{
  late String profileVisibility,defaultAudience,friendRequests;
  bool allowTags=true, saving=false;
  @override void initState(){
    super.initState();
    // Keep unsupported privacy modes unavailable until their queries and rules are enforced.
    profileVisibility='public';
    defaultAudience=widget.initial['defaultPostAudience']=='onlyMe'?'onlyMe':'public';
    friendRequests='everyone';
    allowTags=widget.initial['allowTagging']!=false;
  }
  Future<void> save()async{
    if(saving)return;
    setState(()=>saving=true);
    final timestamp=FieldValue.serverTimestamp();
    final db=FirebaseFirestore.instance;
    final batch=db.batch();
    batch.set(db.collection('users').doc(widget.uid),{
      'profileVisibility':profileVisibility,
      'defaultPostAudience':defaultAudience,
      'friendRequestPrivacy':friendRequests,
      'allowTagging':allowTags,
      'updatedAt':timestamp,
    },SetOptions(merge:true));
    batch.set(db.collection('publicProfiles').doc(widget.uid),{
      'profileVisibility':profileVisibility,
      'allowTagging':allowTags,
      'updatedAt':timestamp,
    },SetOptions(merge:true));
    try{
      await batch.commit();
      if(mounted)ScaffoldMessenger.of(context).showSnackBar(const SnackBar(content:Text('تم حفظ إعدادات الخصوصية.')));
    }catch(_){
      if(mounted)ScaffoldMessenger.of(context).showSnackBar(const SnackBar(content:Text('تعذر حفظ الإعدادات. لم يتم تطبيق أي تغيير.')));
    }finally{
      if(mounted)setState(()=>saving=false);
    }
  }
  @override Widget build(BuildContext context)=>Directionality(textDirection:TextDirection.rtl,child:Scaffold(appBar:AppBar(title:const Text('الإعدادات والخصوصية')),body:ListView(padding:const EdgeInsets.all(16),children:[
    const Text('خصوصية الملف الشخصي',style:TextStyle(fontWeight:FontWeight.bold,fontSize:17)),
    RadioListTile<String>(value:'public',groupValue:profileVisibility,title:const Text('عام'),subtitle:const Text('يمكن للمستخدمين المسجلين مشاهدة ملفك العام'),onChanged:saving?null:(v)=>setState(()=>profileVisibility=v!)),
    RadioListTile<String>(value:'friends',groupValue:profileVisibility,title:const Text('الأصدقاء فقط (قريباً)'),subtitle:const Text('سيُتاح هذا الخيار بعد استكمال واختبار صلاحيات الأصدقاء.'),onChanged:null),
    const Divider(),const Text('الجمهور الافتراضي للمنشورات',style:TextStyle(fontWeight:FontWeight.bold,fontSize:17)),
    RadioListTile<String>(value:'public',groupValue:defaultAudience,title:const Text('عام'),onChanged:saving?null:(v)=>setState(()=>defaultAudience=v!)),
    RadioListTile<String>(value:'friends',groupValue:defaultAudience,title:const Text('الأصدقاء (قريباً)'),subtitle:const Text('هذا الجمهور غير متاح حالياً حتى تكتمل قواعده.'),onChanged:null),
    RadioListTile<String>(value:'onlyMe',groupValue:defaultAudience,title:const Text('أنا فقط'),onChanged:saving?null:(v)=>setState(()=>defaultAudience=v!)),
    const Divider(),const Text('طلبات الصداقة',style:TextStyle(fontWeight:FontWeight.bold,fontSize:17)),
    RadioListTile<String>(value:'everyone',groupValue:friendRequests,title:const Text('الجميع'),onChanged:saving?null:(v)=>setState(()=>friendRequests=v!)),
    RadioListTile<String>(value:'friendsOfFriends',groupValue:friendRequests,title:const Text('أصدقاء الأصدقاء (قريباً)'),subtitle:const Text('سيُتاح بعد إضافة تحقق موثوق من شبكة الصداقة.'),onChanged:null),
    SwitchListTile(value:allowTags,title:const Text('السماح بالإشارة إليّ'),onChanged:saving?null:(v)=>setState(()=>allowTags=v)),
    const SizedBox(height:12),FilledButton(onPressed:saving?null:save,child:saving?const SizedBox(width:18,height:18,child:CircularProgressIndicator(strokeWidth:2)):const Text('حفظ الإعدادات')),
  ])));
}

class SettingsHomePage extends StatefulWidget {
  const SettingsHomePage({super.key, required this.uid, required this.initial});
  final String uid;
  final Map<String, dynamic> initial;
  @override
  State<SettingsHomePage> createState() => _SettingsHomePageState();
}

class _SettingsHomePageState extends State<SettingsHomePage> {
  late bool professionalMode;
  bool saving = false;
  @override
  void initState() { super.initState(); professionalMode = widget.initial['professionalMode'] == true; }

  Future<void> _saveProfessional(bool value) async {
    if (saving) return;
    setState(() { saving = true; professionalMode = value; });
    try {
      await FirebaseFirestore.instance.collection('users').doc(widget.uid).set({
        'professionalMode': value, 'updatedAt': FieldValue.serverTimestamp(),
      }, SetOptions(merge: true));
      final confirmed = await FirebaseFirestore.instance.collection('users').doc(widget.uid).get();
      if (confirmed.data()?['professionalMode'] != value) {
        throw StateError('لم يتم تأكيد حفظ إعداد الوضع الاحترافي.');
      }
      if (mounted) ScaffoldMessenger.of(context).showSnackBar(SnackBar(content: Text(value ? 'تم تفعيل الوضع الاحترافي وحفظه.' : 'تم إيقاف الوضع الاحترافي وحفظه.')));
    } catch (error) {
      if (mounted) { setState(() => professionalMode = !value); ScaffoldMessenger.of(context).showSnackBar(SnackBar(content: Text('تعذر حفظ الوضع الاحترافي: $error'))); }
    } finally { if (mounted) setState(() => saving = false); }
  }

  @override
  Widget build(BuildContext context) => Directionality(textDirection: TextDirection.rtl, child: Scaffold(
    backgroundColor: pageBg,
    appBar: AppBar(title: const Text('الإعدادات')),
    body: ListView(padding: const EdgeInsets.all(14), children: [
      const Text('الحساب', style: TextStyle(fontSize: 15, fontWeight: FontWeight.bold, color: navy)),
      Card(child: Column(children: [
        ListTile(
          leading: const Icon(Icons.person_outline),
          title: const Text('معلومات الملف الشخصي'),
          subtitle: const Text('تعديل الاسم والصورة والسيرة الذاتية والهوايات'),
          onTap: () => Navigator.push(context, MaterialPageRoute(
            builder: (_) => EditProfilePage(uid: widget.uid, initial: widget.initial),
          )),
        ),
        const Divider(height: 1),
        ListTile(leading: const Icon(Icons.lock_reset), title: const Text('تغيير كلمة المرور'), subtitle: const Text('تأكيد كلمة المرور الحالية ثم تعيين كلمة جديدة'), onTap: () => Navigator.push(context, MaterialPageRoute(builder: (_) => ChangePasswordPage()))),
      ])),
      const SizedBox(height: 12),
      const Text('الخصوصية والأمان', style: TextStyle(fontSize: 15, fontWeight: FontWeight.bold, color: navy)),
      Card(child: Column(children: [
        ListTile(leading: const Icon(Icons.shield_outlined), title: const Text('الخصوصية'), subtitle: const Text('إعدادات ظهور الملف والجمهور والإشارات'), onTap: () => Navigator.push(context, MaterialPageRoute(builder: (_) => PrivacySettingsPage(uid: widget.uid, initial: widget.initial)))),
        const Divider(height: 1),
        ListTile(leading: const Icon(Icons.block_outlined), title: const Text('المستخدمون المحظورون'), onTap: () => Navigator.push(context, MaterialPageRoute(builder: (_) => BlockedUsersPage(uid: widget.uid)))),
        const Divider(height: 1),
        ListTile(leading: const Icon(Icons.support_agent_outlined), title: const Text('مركز المساعدة'), onTap: () => Navigator.push(context, MaterialPageRoute(builder: (_) => SupportCenterPage(uid: widget.uid)))),
      ])),
      const SizedBox(height: 12),
      const Text('أدوات صانع المحتوى', style: TextStyle(fontSize: 15, fontWeight: FontWeight.bold, color: navy)),
      Card(child: Column(children: [
        SwitchListTile(value: professionalMode, onChanged: saving ? null : _saveProfessional, secondary: const Icon(Icons.insights_outlined), title: const Text('الوضع الاحترافي'), subtitle: const Text('فعّل أدوات صانع المحتوى وإحصاءات حسابك')),
        const Divider(height: 1),
        ListTile(enabled: professionalMode, leading: const Icon(Icons.query_stats), title: const Text('لوحة المحترفين'), subtitle: const Text('ملخص المنشورات والمتابعين والتفاعل'), onTap: professionalMode ? () => Navigator.push(context, MaterialPageRoute(builder: (_) => CreatorDashboardPage(uid: widget.uid))) : null),
      ])),
      const SizedBox(height: 12),
      const Text('معلومات التطبيق', style: TextStyle(fontSize: 15, fontWeight: FontWeight.bold, color: navy)),
      Card(child: ListTile(leading: const Icon(Icons.info_outline), title: const Text('حول ZUNO'), onTap: () => Navigator.push(context, MaterialPageRoute(builder: (_) => const AboutZunoPage())))),
      const SizedBox(height: 12),
      Card(child: ListTile(leading: const Icon(Icons.logout, color: Colors.red), title: const Text('تسجيل الخروج'), onTap: () async { await FirebaseAuth.instance.signOut(); if (context.mounted) Navigator.of(context).pushAndRemoveUntil(MaterialPageRoute(builder: (_) => const WelcomePage()), (route) => false); })),
    ]),
  ));
}

class EditProfilePage extends StatefulWidget {
  const EditProfilePage({super.key, required this.uid, required this.initial});
  final String uid;
  final Map<String, dynamic> initial;
  @override
  State<EditProfilePage> createState() => _EditProfilePageState();
}

class _EditProfilePageState extends State<EditProfilePage> {
  late final TextEditingController _name;
  late final TextEditingController _nickname;
  late final TextEditingController _bio;
  late final TextEditingController _avatar;
  late final TextEditingController _cover;
  late final TextEditingController _hobbies;
  bool _saving = false;

  @override
  void initState() {
    super.initState();
    _name = TextEditingController(text: (widget.initial['displayName'] ?? '').toString());
    _nickname = TextEditingController(text: (widget.initial['nickname'] ?? '').toString());
    _bio = TextEditingController(text: (widget.initial['bio'] ?? '').toString());
    _avatar = TextEditingController(text: (widget.initial['avatarUrl'] ?? '').toString());
    _cover = TextEditingController(text: (widget.initial['coverUrl'] ?? '').toString());
    final hobbies = widget.initial['hobbies'];
    _hobbies = TextEditingController(
      text: hobbies is List ? hobbies.join(', ') : (hobbies ?? '').toString(),
    );
  }

  @override
  void dispose() {
    _name.dispose();
    _nickname.dispose();
    _bio.dispose();
    _avatar.dispose();
    _cover.dispose();
    _hobbies.dispose();
    super.dispose();
  }

  Future<void> _save() async {
    final displayName = _name.text.trim();
    if (displayName.length < 2 || displayName.length > 80) {
      ScaffoldMessenger.of(context).showSnackBar(
        const SnackBar(content: Text('اكتب اسماً من حرفين إلى 80 حرفاً.')),
      );
      return;
    }
    if (_saving) return;
    setState(() => _saving = true);
    final hobbies = _hobbies.text.split(',').map((v) => v.trim())
        .where((v) => v.isNotEmpty).take(20).toList();
    final profile = <String, dynamic>{
      'uid': widget.uid,
      'displayName': displayName,
      'nickname': _nickname.text.trim(),
      'bio': _bio.text.trim(),
      'avatarUrl': _avatar.text.trim(),
      'coverUrl': _cover.text.trim(),
      'hobbies': hobbies,
      'updatedAt': FieldValue.serverTimestamp(),
    };
    try {
      final db = FirebaseFirestore.instance;
      final batch = db.batch();
      batch.set(db.collection('users').doc(widget.uid), profile, SetOptions(merge: true));
      batch.set(db.collection('publicProfiles').doc(widget.uid), profile, SetOptions(merge: true));
      await batch.commit();
      try {
        await FirebaseAuth.instance.currentUser?.updateDisplayName(displayName);
      } catch (_) {
        // Firestore profile is saved; Firebase Auth display name can be refreshed later.
      }
      if (mounted) {
        ScaffoldMessenger.of(context).showSnackBar(
          const SnackBar(content: Text('تم تحديث الملف الشخصي.')),
        );
        Navigator.pop(context, true);
      }
    } catch (error) {
      if (mounted) ScaffoldMessenger.of(context).showSnackBar(
        SnackBar(content: Text('تعذر حفظ الملف الشخصي: $error')),
      );
    } finally {
      if (mounted) setState(() => _saving = false);
    }
  }

  Widget _field(String label, TextEditingController controller, {
    int lines = 1, TextInputType keyboard = TextInputType.text,
  }) => Padding(
    padding: const EdgeInsets.only(bottom: 12),
    child: TextField(
      controller: controller,
      maxLines: lines,
      keyboardType: keyboard,
      decoration: InputDecoration(
        labelText: label,
        border: const OutlineInputBorder(),
        filled: true,
        fillColor: Colors.white,
      ),
    ),
  );

  @override
  Widget build(BuildContext context) => Directionality(
    textDirection: TextDirection.rtl,
    child: Scaffold(
      backgroundColor: pageBg,
      appBar: AppBar(title: const Text('تعديل الملف الشخصي')),
      body: ListView(
        padding: const EdgeInsets.all(16),
        children: [
          _field('الاسم الظاهر', _name),
          _field('الكنية أو اسم المستخدم', _nickname),
          _field('نبذة عنك', _bio, lines: 4),
          _field('رابط صورة الملف الشخصي (https)', _avatar, keyboard: TextInputType.url),
          _field('رابط صورة الغلاف (https)', _cover, keyboard: TextInputType.url),
          _field('الهوايات (افصل بينها بفواصل)', _hobbies, lines: 2),
          const Text(
            'ملاحظة: روابط الصور يجب أن تكون روابط HTTPS عامة. رفع الصور مباشرة من الجهاز يحتاج خدمة وسائط لم تُفعّل بعد.',
            style: TextStyle(color: Colors.black54, height: 1.5),
          ),
          const SizedBox(height: 18),
          FilledButton.icon(
            onPressed: _saving ? null : _save,
            icon: _saving
                ? const SizedBox(width: 18, height: 18,
                    child: CircularProgressIndicator(strokeWidth: 2))
                : const Icon(Icons.save_outlined),
            label: const Text('حفظ التعديلات'),
          ),
        ],
      ),
    ),
  );
}

class ChangePasswordPage extends StatefulWidget {
  const ChangePasswordPage({super.key});
  @override
  State<ChangePasswordPage> createState() => _ChangePasswordPageState();
}
class _ChangePasswordPageState extends State<ChangePasswordPage> {
  final current = TextEditingController(), next = TextEditingController(), confirm = TextEditingController();
  bool busy = false, hideCurrent = true, hideNext = true;
  @override
  void dispose() { current.dispose(); next.dispose(); confirm.dispose(); super.dispose(); }
  Future<void> _change() async {
    final user = FirebaseAuth.instance.currentUser;
    if (user == null || user.email == null) return;
    if (next.text.length < 6 || next.text != confirm.text) {
      ScaffoldMessenger.of(context).showSnackBar(const SnackBar(content: Text('تأكد من أن كلمة المرور الجديدة 6 أحرف على الأقل وأن التأكيد مطابق.'))); return;
    }
    setState(() => busy = true);
    try {
      final credential = EmailAuthProvider.credential(email: user.email!, password: current.text);
      await user.reauthenticateWithCredential(credential);
      await user.updatePassword(next.text);
      if (mounted) { ScaffoldMessenger.of(context).showSnackBar(const SnackBar(content: Text('تم تغيير كلمة المرور بنجاح.'))); Navigator.pop(context); }
    } on FirebaseAuthException catch (e) {
      final message = e.code == 'wrong-password' || e.code == 'invalid-credential' ? 'كلمة المرور الحالية غير صحيحة.' : e.code == 'requires-recent-login' ? 'سجّل الدخول مجدداً ثم حاول.' : 'تعذر تغيير كلمة المرور: ${e.code}';
      if (mounted) ScaffoldMessenger.of(context).showSnackBar(SnackBar(content: Text(message)));
    } catch (_) { if (mounted) ScaffoldMessenger.of(context).showSnackBar(const SnackBar(content: Text('تعذر تغيير كلمة المرور. تحقق من الاتصال.'))); }
    finally { if (mounted) setState(() => busy = false); }
  }
  @override
  Widget build(BuildContext context) => Directionality(textDirection: TextDirection.rtl, child: Scaffold(
    appBar: AppBar(title: const Text('تغيير كلمة المرور')),
    body: ListView(padding: const EdgeInsets.all(18), children: [
      const Text('لأمان حسابك، أدخل كلمة المرور الحالية أولاً.', style: TextStyle(height: 1.5)),
      const SizedBox(height: 18),
      TextField(controller: current, obscureText: hideCurrent, decoration: InputDecoration(labelText: 'كلمة المرور الحالية', border: const OutlineInputBorder(), suffixIcon: IconButton(onPressed: () => setState(() => hideCurrent = !hideCurrent), icon: Icon(hideCurrent ? Icons.visibility : Icons.visibility_off)))),
      const SizedBox(height: 12),
      TextField(controller: next, obscureText: hideNext, decoration: InputDecoration(labelText: 'كلمة المرور الجديدة', border: const OutlineInputBorder(), suffixIcon: IconButton(onPressed: () => setState(() => hideNext = !hideNext), icon: Icon(hideNext ? Icons.visibility : Icons.visibility_off)))),
      const SizedBox(height: 12),
      TextField(controller: confirm, obscureText: hideNext, decoration: const InputDecoration(labelText: 'تأكيد كلمة المرور الجديدة', border: OutlineInputBorder())),
      const SizedBox(height: 18),
      FilledButton(onPressed: busy ? null : _change, child: busy ? const CircularProgressIndicator() : const Text('حفظ كلمة المرور الجديدة')),
    ]),
  ));
}

class CreatorDashboardPage extends StatelessWidget {
  const CreatorDashboardPage({super.key, required this.uid});
  final String uid;
  @override
  Widget build(BuildContext context) => Directionality(textDirection: TextDirection.rtl, child: Scaffold(
    backgroundColor: pageBg, appBar: AppBar(title: const Text('لوحة المحترفين')),
    body: StreamBuilder<QuerySnapshot<Map<String,dynamic>>>(
      stream: FirebaseFirestore.instance.collection('posts').where('authorId', isEqualTo: uid).snapshots(),
      builder: (context, posts) => StreamBuilder<QuerySnapshot<Map<String,dynamic>>>(
        stream: FirebaseFirestore.instance.collection('follows').where('followingId', isEqualTo: uid).snapshots(),
        builder: (context, followers) {
          final docs = posts.data?.docs ?? [];
          final reactions = docs.fold<int>(0, (sum, doc) => sum + ((doc.data()['likes'] as num?)?.toInt() ?? 0));
          return ListView(padding: const EdgeInsets.all(16), children: [
            const Text('نظرة عامة على حسابك', style: TextStyle(fontSize: 20, fontWeight: FontWeight.bold)),
            const SizedBox(height: 6),
            const Text('إحصاءات مباشرة من بيانات ZUNO المتاحة. لا تمثل هذه الأرقام أرباحاً أو وصولاً إعلانياً.', style: TextStyle(color: Colors.black54, height: 1.5)),
            const SizedBox(height: 14),
            Wrap(spacing: 10, runSpacing: 10, children: [
              _metric('المنشورات', docs.length, Icons.article_outlined),
              _metric('المتابعون', followers.data?.docs.length ?? 0, Icons.people_outline),
              _metric('إجمالي الإعجابات', reactions, Icons.favorite_border),
            ]),
          ]);
        },
      ),
    ),
  ));
  Widget _metric(String label, int value, IconData icon) => SizedBox(width: 155, child: Card(child: Padding(padding: const EdgeInsets.all(16), child: Column(children: [Icon(icon, color: navy, size: 28), const SizedBox(height: 8), Text('$value', style: const TextStyle(fontSize: 25, fontWeight: FontWeight.bold)), Text(label, style: const TextStyle(color: Colors.black54))]))));
}

class AboutZunoPage extends StatelessWidget {
  const AboutZunoPage({super.key});

  @override
  Widget build(BuildContext context) => Directionality(
    textDirection: TextDirection.rtl,
    child: Scaffold(
      backgroundColor: pageBg,
      appBar: AppBar(title: const Text('حول ZUNO'), backgroundColor: Colors.white),
      body: ListView(
        padding: const EdgeInsets.all(20),
        children: [
          const SizedBox(height: 24),
          const CircleAvatar(
            radius: 42,
            backgroundColor: navy,
            child: Icon(Icons.forum, color: Colors.white, size: 42),
          ),
          const SizedBox(height: 14),
          const Text('ZUNO', textAlign: TextAlign.center,
            style: TextStyle(fontSize: 30, fontWeight: FontWeight.w900, color: navy)),
          const SizedBox(height: 6),
          const Text('تواصل يجمعنا', textAlign: TextAlign.center),
          const SizedBox(height: 12),
          const Text('Developed by Shaikho | شيخو', textAlign: TextAlign.center,
            style: TextStyle(fontWeight: FontWeight.w700, color: navy)),
          const SizedBox(height: 24),
          Card(
            color: Colors.white,
            child: const Padding(
              padding: EdgeInsets.all(16),
              child: Column(crossAxisAlignment: CrossAxisAlignment.start, children: [
                Text('حقوق التطوير', style: TextStyle(fontWeight: FontWeight.bold, fontSize: 17)),
                SizedBox(height: 8),
                Text('ZUNO تطبيق اجتماعي من تطوير Shaikho (شيخو). جميع الحقوق محفوظة لصاحب المشروع.',
                  style: TextStyle(height: 1.6)),
                SizedBox(height: 18),
                Text('الخصوصية', style: TextStyle(fontWeight: FontWeight.bold, fontSize: 17)),
                SizedBox(height: 8),
                Text('يعالج التطبيق بيانات الحساب والمحتوى الذي ينشئه المستخدم، مثل المنشورات والرسائل والتعليقات والإشعارات، لتقديم وظائفه. لا تشارك كلمة مرورك أو رموز التحقق مع أي شخص.',
                  style: TextStyle(height: 1.6)),
                SizedBox(height: 8),
                Text('قبل الإطلاق العام يجب نشر سياسة خصوصية تفصيلية، وتحديد وسيلة تواصل وطلب حذف الحساب والبيانات، ومراجعة إعدادات جمع البيانات ومشاركتها.',
                  style: TextStyle(height: 1.6)),
              ]),
            ),
          ),
          const SizedBox(height: 12),
          const Text('ZUNO — Developed by Shaikho',
            textAlign: TextAlign.center, style: TextStyle(color: Colors.black54, fontSize: 12)),
        ],
      ),
    ),
  );
}

class ZunoMenuPage extends StatelessWidget {
  const ZunoMenuPage({super.key,required this.uid,required this.userName,required this.onMessages});
  final String uid;
  final String userName;
  final VoidCallback onMessages;
  void _open(BuildContext context,Widget page)=>Navigator.push(context,MaterialPageRoute(builder:(_)=>page));
  @override
  Widget build(BuildContext context)=>Directionality(textDirection:TextDirection.rtl,child:Scaffold(
    backgroundColor:pageBg,
    appBar:AppBar(
      backgroundColor: pageBg,
      elevation: 0,
      title: const Text('القائمة', style: TextStyle(fontWeight: FontWeight.w900, fontSize: 26)),
      actions: [
        IconButton(
          tooltip: 'البحث عن أشخاص',
          icon: const Icon(Icons.search, size: 25),
          onPressed: () => _open(context, SearchPage(uid: uid, userName: userName)),
        ),
        const SizedBox(width: 6),
      ],
    ),
    body:ListView(padding:const EdgeInsets.fromLTRB(14,8,14,24),children:[
      Card(color:Colors.white,child:ListTile(
        leading:StreamBuilder<DocumentSnapshot<Map<String,dynamic>>>(stream:FirebaseFirestore.instance.collection('publicProfiles').doc(uid).snapshots(),builder:(context,s){final d=s.data?.data()??{};final url=(d['avatarUrl']??'').toString();return CircleAvatar(backgroundImage:url.startsWith('https://')?NetworkImage(url):null,child:url.startsWith('https://')?null:const Icon(Icons.person));}),
        title:Text(userName,style:const TextStyle(fontWeight:FontWeight.bold)),subtitle:const Text('عرض ملفك الشخصي'),trailing:const Icon(Icons.chevron_left),onTap:()=>Navigator.pop(context),
      )),
      const SizedBox(height:10),
      Card(color:Colors.white,child:ListTile(leading:const Icon(Icons.person_add_alt_1,color:navy),title:const Text('دعوة الأصدقاء'),subtitle:const Text('شارك رابط دعوة ZUNO'),onTap:()=>Share.share('انضم إليّ على ZUNO، مساحة للتواصل والمشاركة.'))),
      const SizedBox(height:10),
      GridView.count(shrinkWrap:true,physics:const NeverScrollableScrollPhysics(),crossAxisCount:2,childAspectRatio:1.55,crossAxisSpacing:10,mainAxisSpacing:10,children:[
        _tile(Icons.people_alt_outlined,'الأصدقاء',()=>_open(context,FriendsPage(uid:uid,userName:userName))),
        _tile(Icons.chat_bubble_outline,'الرسائل',(){Navigator.pop(context);onMessages();}),
        _tile(Icons.notifications_none,'الإشعارات',()=>_open(context,NotificationsPage(uid:uid))),
        _tile(Icons.people_outline,'المتابعون والمتابَعون',()=>_open(context,FollowListsPage(uid:uid))),
        _tile(Icons.settings_outlined,'الإعدادات',()async{final snap=await FirebaseFirestore.instance.collection('users').doc(uid).get();if(context.mounted)_open(context,SettingsHomePage(uid:uid,initial:snap.data()??{}));}),
        _tile(Icons.block_outlined,'المحظورون',()=>_open(context,BlockedUsersPage(uid:uid))),
        _tile(Icons.support_agent_outlined,'مركز المساعدة',()=>_open(context,SupportCenterPage(uid:uid))),
        _tile(Icons.info_outline,'حول ZUNO',()=>_open(context,const AboutZunoPage())),
      ]),
      const Padding(padding:EdgeInsets.only(top:14),child:Text('أقسام Marketplace وReels والصفحات والذكريات الظاهرة في مرجع فيسبوك ليست وظائف متاحة بعد في ZUNO؛ لذلك لم أضع لها أزراراً شكلية.',style:TextStyle(color:Colors.black54,height:1.5))),
    ]),
  ));
  Widget _tile(IconData icon,String label,VoidCallback action)=>Material(color:Colors.white,borderRadius:BorderRadius.circular(14),child:InkWell(borderRadius:BorderRadius.circular(14),onTap:action,child:Container(padding:const EdgeInsets.all(14),decoration:BoxDecoration(border:Border.all(color:const Color(0xFFE1E4E8)),borderRadius:BorderRadius.circular(14)),child:Column(crossAxisAlignment:CrossAxisAlignment.start,mainAxisAlignment:MainAxisAlignment.center,children:[Icon(icon,color:navy,size:28),const SizedBox(height:9),Text(label,style:const TextStyle(fontWeight:FontWeight.w700))]))));
}

class FriendsPage extends StatefulWidget {
  const FriendsPage({super.key, required this.uid, required this.userName});
  final String uid, userName;
  @override
  State<FriendsPage> createState() => _FriendsPageState();
}
class _FriendsPageState extends State<FriendsPage> {
  CollectionReference<Map<String, dynamic>> get _requests => FirebaseFirestore.instance.collection('friendRequests');
  String _pair(String a, String b) { final ids = [a, b]..sort(); return '${ids[0]}_${ids[1]}'; }
  Future<void> _notify(String recipient, String type, String body) async {
    if (recipient == widget.uid) return;
    try {
      await FirebaseFirestore.instance.collection('notifications').add({
        'recipientId': recipient, 'actorId': widget.uid, 'actorName': widget.userName,
        'type': type, 'body': body, 'read': false, 'createdAt': FieldValue.serverTimestamp(),
      });
    } catch (_) {
      // A notification failure must not turn a successful friendship action into a failure.
    }
  }
  Future<void> _sendRequest(String target, String targetName) async {
    final ref = _requests.doc('${widget.uid}_$target');
    try {
      final existing = await ref.get();
      if (existing.exists) {
        final status = (existing.data()?['status'] ?? '').toString();
        if (!canRetryFriendRequest(status)) return;
        // A rejected request may be removed by its original sender and sent again.
        await ref.delete();
      }
      await ref.set({'fromUid':widget.uid,'fromName':widget.userName,'toUid':target,'toName':targetName,'status':'pending','createdAt':FieldValue.serverTimestamp()});
      await _notify(target,'friend_request','أرسل إليك طلب صداقة.');
      if (mounted) ScaffoldMessenger.of(context).showSnackBar(const SnackBar(content:Text('تم إرسال طلب الصداقة.')));
    } catch (_) { if(mounted) ScaffoldMessenger.of(context).showSnackBar(const SnackBar(content:Text('تعذر إرسال الطلب. راجع قواعد Firestore.'))); }
  }
  Future<void> _respond(QueryDocumentSnapshot<Map<String,dynamic>> request,bool accept) async {
    final data=request.data();
    try {
      await request.reference.update({'status':accept?'accepted':'rejected','respondedAt':FieldValue.serverTimestamp()});
      if(accept) {
        await FirebaseFirestore.instance.collection('friendships').doc(_pair(widget.uid,data['fromUid'].toString())).set({
          'members':[widget.uid,data['fromUid']], 'requestId':request.id,'createdAt':FieldValue.serverTimestamp(),
        });
        await _notify(data['fromUid'].toString(),'friend_accepted','تم قبول طلب صداقتك.');
      }
    } catch (_) { if(mounted) ScaffoldMessenger.of(context).showSnackBar(const SnackBar(content:Text('تعذر تنفيذ الطلب. تحقق من قواعد Firestore.'))); }
  }
  Future<void> _removeFriend(String otherUid) async {
    final ids=[widget.uid,otherUid]..sort();
    try {
      final db = FirebaseFirestore.instance;
      // Remove the friendship and both possible request documents atomically.
      // Deleting a missing request document is safe in Firestore, so no extra reads are needed.
      final batch = db.batch();
      batch.delete(db.collection('friendships').doc('${ids[0]}_${ids[1]}'));
      batch.delete(_requests.doc('${widget.uid}_$otherUid'));
      batch.delete(_requests.doc('${otherUid}_${widget.uid}'));
      await batch.commit();
      if(mounted) ScaffoldMessenger.of(context).showSnackBar(const SnackBar(content:Text('تم حذف الصديق، ويمكن إرسال طلب جديد لاحقاً.')));
    } catch (_) { if(mounted) ScaffoldMessenger.of(context).showSnackBar(const SnackBar(content:Text('تمت إزالة الصداقة أو تعذر تنظيف الطلب القديم. حاول تحديث الصفحة.'))); }
  }
  Future<void> _toggleFollow(String target,String targetName,bool following) async {
    final ref=FirebaseFirestore.instance.collection('follows').doc('${widget.uid}_$target');
    try {
      if(following) { await ref.delete(); }
      else { await ref.set({'followerId':widget.uid,'followingId':target,'createdAt':FieldValue.serverTimestamp()}); await _notify(target,'follow','بدأ بمتابعتك.'); }
    } catch (_) { if(mounted) ScaffoldMessenger.of(context).showSnackBar(const SnackBar(content:Text('تعذرت إدارة المتابعة.'))); }
  }
  @override
  Widget build(BuildContext context)=>StreamBuilder<QuerySnapshot<Map<String,dynamic>>>(
    stream:_requests.where('toUid',isEqualTo:widget.uid).snapshots(),
    builder:(context,incoming)=>StreamBuilder<QuerySnapshot<Map<String,dynamic>>>(
      stream:FirebaseFirestore.instance.collection('friendships').where('members',arrayContains:widget.uid).snapshots(),
      builder:(context,friends)=>StreamBuilder<QuerySnapshot<Map<String,dynamic>>>(
        stream:FirebaseFirestore.instance.collection('publicProfiles').snapshots(),
        builder:(context,people) {
          if(incoming.hasError||friends.hasError||people.hasError) return const Center(child:Text('تعذر تحميل الأصدقاء. راجع قواعد Firestore.'));
          if(!incoming.hasData||!friends.hasData||!people.hasData) return const Center(child:CircularProgressIndicator());
          final users=people.data!.docs.where((d)=>d.id!=widget.uid).toList();
          final friendIds=<String>{};
          for(final f in friends.data!.docs) { for(final id in List<String>.from(f.data()['members']??const [])) { if(id!=widget.uid) friendIds.add(id); } }
          return ListView(padding:const EdgeInsets.only(bottom:20),children:[
            const Padding(padding:EdgeInsets.fromLTRB(16,16,16,8),child:Text('طلبات الصداقة الواردة',style:TextStyle(fontSize:18,fontWeight:FontWeight.bold))),
            if(incoming.data!.docs.isEmpty) const Padding(padding:EdgeInsets.symmetric(horizontal:16,vertical:8),child:Text('لا توجد طلبات جديدة.',style:TextStyle(color:Colors.black54))),
            for(final req in incoming.data!.docs.where((d)=>d.data()['status']=='pending')) Card(color:Colors.white,margin:const EdgeInsets.symmetric(horizontal:12,vertical:4),child:ListTile(
              leading:const CircleAvatar(child:Icon(Icons.person_add_alt_1)),title:Text((req.data()['fromName']??'مستخدم').toString()),
              subtitle:const Text('يريد إضافتك إلى قائمة أصدقائه'),
              trailing:Wrap(spacing:0,children:[
                IconButton(tooltip:'قبول',onPressed:()=>_respond(req,true),icon:const Icon(Icons.check_circle,color:navy)),
                IconButton(tooltip:'رفض',onPressed:()=>_respond(req,false),icon:const Icon(Icons.close,color:Colors.red)),
              ]),
            )),
            const Padding(padding:EdgeInsets.fromLTRB(16,18,16,8),child:Text('أصدقائي',style:TextStyle(fontSize:18,fontWeight:FontWeight.bold))),
            if(friendIds.isEmpty) const Padding(padding:EdgeInsets.symmetric(horizontal:16,vertical:6),child:Text('لم تضف أصدقاء بعد.')),
            for(final p in users.where((u)=>friendIds.contains(u.id))) ListTile(leading:const CircleAvatar(child:Icon(Icons.person)),title:Text((p.data()['displayName']??'مستخدم').toString()),subtitle:const Text('صديق'),trailing:IconButton(tooltip:'إزالة الصديق',icon:const Icon(Icons.person_remove_alt_1),onPressed:()=>_removeFriend(p.id))),
            const Padding(padding:EdgeInsets.fromLTRB(16,18,16,8),child:Text('اكتشف أشخاصاً',style:TextStyle(fontSize:18,fontWeight:FontWeight.bold))),
            for(final p in users.where((u)=>!friendIds.contains(u.id)))
              StreamBuilder<DocumentSnapshot<Map<String,dynamic>>>(
                stream:_requests.doc('${widget.uid}_${p.id}').snapshots(),
                builder:(context,reqSnap) {
                  final sent=reqSnap.data?.exists==true&&reqSnap.data?.data()?['status']=='pending';
                  return StreamBuilder<DocumentSnapshot<Map<String,dynamic>>>(
                    stream:FirebaseFirestore.instance.collection('follows').doc('${widget.uid}_${p.id}').snapshots(),
                    builder:(context,followSnap) {
                      final following=followSnap.data?.exists==true;
                      final name=(p.data()['displayName']??'مستخدم').toString();
                      return ListTile(
                        leading:const CircleAvatar(child:Icon(Icons.person_outline)),title:Text(name),
                        subtitle:Text(p.data()['showOnlineStatus']==false?'حالة الظهور مخفية':p.data()['isOnline']==true?'متصل الآن':'عضو في ZUNO'),
                        trailing:Wrap(spacing:0,children:[
                          IconButton(tooltip:sent?'تم إرسال الطلب':'إضافة صديق',onPressed:sent?null:()=>_sendRequest(p.id,name),icon:Icon(sent?Icons.hourglass_top:Icons.person_add_alt_1,color:navy)),
                          IconButton(tooltip:following?'إلغاء المتابعة':'متابعة',onPressed:()=>_toggleFollow(p.id,name,following),icon:Icon(following?Icons.person_remove_alt_1:Icons.add_circle_outline,color:following?Colors.grey:navy)),
                        ]),
                      );
                    },
                  );
                },
              ),
          ]);
        },
      ),
    ),
  );
}


class FriendsDirectoryPage extends StatelessWidget {
  const FriendsDirectoryPage({super.key, required this.uid, required this.viewerUid, required this.viewerName});
  final String uid, viewerUid, viewerName;

  @override
  Widget build(BuildContext context) => Directionality(
    textDirection: TextDirection.rtl,
    child: Scaffold(
      backgroundColor: pageBg,
      appBar: AppBar(backgroundColor: Colors.white, title: const Text('الأصدقاء')),
      body: StreamBuilder<QuerySnapshot<Map<String, dynamic>>>(
        stream: FirebaseFirestore.instance.collection('friendships').where('members', arrayContains: uid).snapshots(),
        builder: (context, friendships) {
          if (friendships.hasError) return const Center(child: Text('تعذر تحميل قائمة الأصدقاء.'));
          if (!friendships.hasData) return const Center(child: CircularProgressIndicator());
          final ids = <String>{};
          for (final friendship in friendships.data!.docs) {
            for (final member in List<String>.from(friendship.data()['members'] ?? const [])) {
              if (member != uid) ids.add(member);
            }
          }
          if (ids.isEmpty) return const Center(child: Text('لا توجد صداقات ظاهرة حتى الآن.'));
          return StreamBuilder<QuerySnapshot<Map<String, dynamic>>>(
            stream: FirebaseFirestore.instance.collection('publicProfiles').snapshots(),
            builder: (context, profiles) {
              if (profiles.hasError) return const Center(child: Text('تعذر تحميل بيانات الأصدقاء.'));
              if (!profiles.hasData) return const Center(child: CircularProgressIndicator());
              final byId = {for (final profile in profiles.data!.docs) profile.id: profile};
              final visibleIds = ids.where((id) => byId.containsKey(id)).toList()
                ..sort((a, b) => (byId[a]!.data()['displayName'] ?? '').toString()
                    .compareTo((byId[b]!.data()['displayName'] ?? '').toString()));
              return ListView(
                children: [
                  Padding(
                    padding: const EdgeInsets.all(14),
                    child: Text('الأصدقاء (${visibleIds.length})',
                      style: const TextStyle(fontSize: 18, fontWeight: FontWeight.bold)),
                  ),
                  for (final id in visibleIds)
                    ListTile(
                      leading: CircleAvatar(
                        backgroundImage: (byId[id]!.data()['avatarUrl'] ?? '').toString().startsWith('https://')
                            ? NetworkImage((byId[id]!.data()['avatarUrl']).toString()) : null,
                        child: (byId[id]!.data()['avatarUrl'] ?? '').toString().startsWith('https://')
                            ? null : const Icon(Icons.person),
                      ),
                      title: Text((byId[id]!.data()['displayName'] ?? 'مستخدم ZUNO').toString()),
                      onTap: id == viewerUid ? null : () => Navigator.push(context, MaterialPageRoute(
                        builder: (_) => PublicProfilePage(profileUid: id, viewerUid: viewerUid, viewerName: viewerName),
                      )),
                    ),
                ],
              );
            },
          );
        },
      ),
    ),
  );
}

class FollowListsPage extends StatelessWidget {
  const FollowListsPage({super.key,required this.uid});
  final String uid;
  @override
  Widget build(BuildContext context)=>Directionality(textDirection:TextDirection.rtl,child:Scaffold(
    backgroundColor:pageBg,appBar:AppBar(backgroundColor:Colors.white,title:const Text('المتابعون والمتابَعون')),
    body:StreamBuilder<QuerySnapshot<Map<String,dynamic>>>(
      stream:FirebaseFirestore.instance.collection('follows').where('followerId',isEqualTo:uid).snapshots(),
      builder:(context,following)=>StreamBuilder<QuerySnapshot<Map<String,dynamic>>>(
        stream:FirebaseFirestore.instance.collection('follows').where('followingId',isEqualTo:uid).snapshots(),
        builder:(context,followers)=>StreamBuilder<QuerySnapshot<Map<String,dynamic>>>(
          stream:FirebaseFirestore.instance.collection('publicProfiles').snapshots(),
          builder:(context,users){
            if(following.hasError||followers.hasError||users.hasError)return const Center(child:Text('تعذر تحميل قوائم المتابعة.'));
            if(!following.hasData||!followers.hasData||!users.hasData)return const Center(child:CircularProgressIndicator());
            final people={for(final p in users.data!.docs)p.id:p};
            final followingIds=following.data!.docs.map((d)=>(d.data()['followingId']??'').toString()).toSet();
            final followerIds=followers.data!.docs.map((d)=>(d.data()['followerId']??'').toString()).toSet();
            return ListView(children:[
              Padding(padding:const EdgeInsets.all(14),child:Text('أتابع (${followingIds.length})',style:const TextStyle(fontWeight:FontWeight.bold,fontSize:18))),
              for(final id in followingIds) if(people[id]!=null) ListTile(leading:const CircleAvatar(child:Icon(Icons.person)),title:Text((people[id]!.data()['displayName']??'مستخدم').toString()),subtitle:const Text('أتابعه')),
              const Divider(),
              Padding(padding:const EdgeInsets.all(14),child:Text('يتابعونني (${followerIds.length})',style:const TextStyle(fontWeight:FontWeight.bold,fontSize:18))),
              for(final id in followerIds) if(people[id]!=null) ListTile(leading:const CircleAvatar(child:Icon(Icons.person_outline)),title:Text((people[id]!.data()['displayName']??'مستخدم').toString()),subtitle:const Text('يتابعني')),
            ]);
          },
        ),
      ),
    ),
  ));
}


class BlockedUsersPage extends StatelessWidget {
  const BlockedUsersPage({super.key, required this.uid});
  final String uid;
  @override
  Widget build(BuildContext context) => Directionality(
    textDirection: TextDirection.rtl,
    child: Scaffold(
      backgroundColor: pageBg,
      appBar: AppBar(backgroundColor: Colors.white, title: const Text('المستخدمون المحظورون')),
      body: StreamBuilder<QuerySnapshot<Map<String, dynamic>>>(
        stream: FirebaseFirestore.instance.collection('blocks').where('blockerId', isEqualTo: uid).snapshots(),
        builder: (context, blocks) {
          if (blocks.hasError) return const Center(child: Text('تعذر تحميل قائمة الحظر.'));
          if (!blocks.hasData) return const Center(child: CircularProgressIndicator());
          final ids = blocks.data!.docs.map((d) => (d.data()['blockedId'] ?? '').toString()).where((id) => id.isNotEmpty).toList();
          if (ids.isEmpty) return const Center(child: Text('لا يوجد مستخدمون محظورون.'));
          return StreamBuilder<QuerySnapshot<Map<String, dynamic>>>(
            stream: FirebaseFirestore.instance.collection('publicProfiles').snapshots(),
            builder: (context, users) {
              if (users.hasError) return const Center(child: Text('تعذر تحميل بيانات المستخدمين.'));
              if (!users.hasData) return const Center(child: CircularProgressIndicator());
              final byId = {for (final user in users.data!.docs) user.id: user};
              return ListView(children: [
                for (final id in ids)
                  ListTile(
                    leading: const CircleAvatar(child: Icon(Icons.person_off_outlined)),
                    title: Text((byId[id]?.data()['displayName'] ?? 'مستخدم').toString()),
                    subtitle: const Text('محظور من حسابك'),
                    trailing: TextButton(
                      onPressed: () async {
                        try {
                          await FirebaseFirestore.instance.collection('blocks').doc('${uid}_$id').delete();
                          if (context.mounted) ScaffoldMessenger.of(context).showSnackBar(const SnackBar(content: Text('تم إلغاء الحظر.')));
                        } catch (_) {
                          if (context.mounted) ScaffoldMessenger.of(context).showSnackBar(const SnackBar(content: Text('تعذر إلغاء الحظر. حاول مجدداً.')));
                        }
                      },
                      child: const Text('إلغاء الحظر'),
                    ),
                  ),
              ]);
            },
          );
        },
      ),
    ),
  );
}

class SupportCenterPage extends StatefulWidget {
  const SupportCenterPage({super.key, required this.uid});
  final String uid;
  @override
  State<SupportCenterPage> createState() => _SupportCenterPageState();
}
class _SupportCenterPageState extends State<SupportCenterPage> {
  final subject = TextEditingController();
  final details = TextEditingController();
  String category = 'technical';
  bool sending = false;
  @override
  void dispose() { subject.dispose(); details.dispose(); super.dispose(); }
  Future<void> submit() async {
    if (sending || subject.text.trim().length < 4 || details.text.trim().length < 10) {
      ScaffoldMessenger.of(context).showSnackBar(const SnackBar(content: Text('اكتب عنواناً واضحاً وتفاصيل لا تقل عن 10 أحرف.')));
      return;
    }
    setState(() => sending = true);
    try {
      await FirebaseFirestore.instance.collection('supportTickets').add({
        'userId': widget.uid, 'subject': subject.text.trim(), 'details': details.text.trim(),
        'category': category, 'status': 'open', 'createdAt': FieldValue.serverTimestamp(),
        'updatedAt': FieldValue.serverTimestamp(),
      });
      subject.clear(); details.clear();
      if (mounted) ScaffoldMessenger.of(context).showSnackBar(const SnackBar(content: Text('تم إرسال طلبك. يمكنك متابعة حالته هنا.')));
    } catch (_) {
      if (mounted) ScaffoldMessenger.of(context).showSnackBar(const SnackBar(content: Text('تعذر إرسال الطلب. حاول مجدداً.')));
    } finally { if (mounted) setState(() => sending = false); }
  }
  String statusLabel(String value) => switch (value) {
    'in_progress' => 'قيد المعالجة', 'resolved' => 'تم الحل', 'closed' => 'مغلق', _ => 'مفتوح'
  };
  @override
  Widget build(BuildContext context) => Directionality(
    textDirection: TextDirection.rtl,
    child: Scaffold(appBar: AppBar(title: const Text('مركز المساعدة')),
      body: ListView(padding: const EdgeInsets.all(16), children: [
        const Text('إرسال مشكلة أو اقتراح', style: TextStyle(fontSize: 18, fontWeight: FontWeight.bold)),
        const SizedBox(height: 8),
        DropdownButtonFormField<String>(value: category, decoration: const InputDecoration(labelText: 'نوع الطلب'),
          items: const [DropdownMenuItem(value: 'technical', child: Text('مشكلة تقنية')), DropdownMenuItem(value: 'account', child: Text('مشكلة حساب')), DropdownMenuItem(value: 'suggestion', child: Text('اقتراح أو تحسين'))],
          onChanged: sending ? null : (v) { if (v != null) setState(() => category = v); }),
        TextField(controller: subject, maxLength: 100, decoration: const InputDecoration(labelText: 'عنوان المشكلة')),
        TextField(controller: details, minLines: 3, maxLines: 6, maxLength: 2000, decoration: const InputDecoration(labelText: 'اشرح المشكلة أو الاقتراح')),
        FilledButton(onPressed: sending ? null : submit, child: sending ? const CircularProgressIndicator() : const Text('إرسال الطلب')),
        const Divider(height: 32),
        const Text('طلباتي السابقة', style: TextStyle(fontSize: 18, fontWeight: FontWeight.bold)),
        StreamBuilder<QuerySnapshot<Map<String, dynamic>>>(
          stream: FirebaseFirestore.instance.collection('supportTickets').where('userId', isEqualTo: widget.uid).snapshots(),
          builder: (context, snapshot) {
            if (snapshot.hasError) return const Text('تعذر تحميل طلباتك حالياً.');
            if (!snapshot.hasData) return const Center(child: CircularProgressIndicator());
            final docs = [...snapshot.data!.docs]..sort((a,b) {
              final av=a.data()['createdAt'], bv=b.data()['createdAt'];
              if (av is Timestamp && bv is Timestamp) return bv.compareTo(av);
              return 0;
            });
            if (docs.isEmpty) return const Padding(padding: EdgeInsets.all(12), child: Text('لم ترسل أي طلبات بعد.'));
            return Column(children: [for (final doc in docs) Card(child: ListTile(
              title: Text((doc.data()['subject'] ?? 'طلب مساعدة').toString()),
              subtitle: Text((doc.data()['adminReply'] ?? doc.data()['details'] ?? '').toString(), maxLines: 3, overflow: TextOverflow.ellipsis),
              trailing: Chip(label: Text(statusLabel((doc.data()['status'] ?? 'open').toString()))),
            ))]);
          },
        ),
      ]),
    ),
  );
}

class _AdminTicketCard extends StatefulWidget {
  const _AdminTicketCard({required this.ticket});
  final QueryDocumentSnapshot<Map<String, dynamic>> ticket;

  @override
  State<_AdminTicketCard> createState() => _AdminTicketCardState();
}

class _AdminTicketCardState extends State<_AdminTicketCard> {
  late final TextEditingController reply;
  bool saving = false;

  @override
  void initState() {
    super.initState();
    reply = TextEditingController(
      text: (widget.ticket.data()['adminReply'] ?? '').toString(),
    );
  }

  @override
  void dispose() {
    reply.dispose();
    super.dispose();
  }

  Future<void> _update({String? status, bool saveReply = false}) async {
    if (saving) return;
    setState(() => saving = true);
    try {
      final updates = <String, dynamic>{
        'updatedAt': FieldValue.serverTimestamp(),
      };
      if (status != null) updates['status'] = status;
      if (saveReply) updates['adminReply'] = reply.text.trim();
      await widget.ticket.reference.update(updates);
      if (mounted) {
        ScaffoldMessenger.of(context).showSnackBar(
          SnackBar(content: Text(saveReply ? 'تم حفظ رد الإدارة.' : 'تم تحديث حالة الطلب.')),
        );
      }
    } catch (_) {
      if (mounted) {
        ScaffoldMessenger.of(context).showSnackBar(
          const SnackBar(content: Text('تعذر حفظ التغيير. تحقق من صلاحيات الإدارة وقواعد Firestore.')),
        );
      }
    } finally {
      if (mounted) setState(() => saving = false);
    }
  }

  @override
  Widget build(BuildContext context) {
    final data = widget.ticket.data();
    final status = (data['status'] ?? 'open').toString();
    final statusText = switch (status) {
      'in_progress' => 'قيد المعالجة',
      'resolved' => 'تم الحل',
      'closed' => 'مغلق',
      _ => 'مفتوح',
    };
    return Card(
      color: Colors.white,
      child: Padding(
        padding: const EdgeInsets.all(12),
        child: Column(
          crossAxisAlignment: CrossAxisAlignment.stretch,
          children: [
            Row(
              children: [
                Expanded(
                  child: Text(
                    (data['subject'] ?? 'طلب مساعدة').toString(),
                    style: const TextStyle(fontWeight: FontWeight.bold),
                  ),
                ),
                Chip(label: Text(statusText)),
              ],
            ),
            Text('التصنيف: ${data['category'] ?? 'غير محدد'}'),
            const SizedBox(height: 6),
            Text((data['details'] ?? '').toString()),
            const SizedBox(height: 6),
            SelectableText(
              'المستخدم: ${data['userId'] ?? ''}',
              style: const TextStyle(fontSize: 11, color: Colors.black54),
            ),
            const SizedBox(height: 10),
            TextField(
              controller: reply,
              minLines: 2,
              maxLines: 4,
              maxLength: 1000,
              decoration: const InputDecoration(
                labelText: 'رد الإدارة للمستخدم',
                border: OutlineInputBorder(),
              ),
            ),
            Align(
              alignment: Alignment.centerLeft,
              child: FilledButton.tonal(
                onPressed: saving ? null : () => _update(saveReply: true),
                child: const Text('حفظ الرد'),
              ),
            ),
            Wrap(
              spacing: 8,
              children: [
                OutlinedButton(
                  onPressed: saving || status == 'in_progress'
                      ? null
                      : () => _update(status: 'in_progress'),
                  child: const Text('قيد المعالجة'),
                ),
                FilledButton(
                  onPressed: saving || status == 'resolved'
                      ? null
                      : () => _update(status: 'resolved'),
                  child: const Text('تم الحل'),
                ),
                TextButton(
                  onPressed: saving || status == 'closed'
                      ? null
                      : () => _update(status: 'closed'),
                  child: const Text('إغلاق الطلب'),
                ),
              ],
            ),
          ],
        ),
      ),
    );
  }
}

class AdminDashboardPage extends StatelessWidget {
  const AdminDashboardPage({super.key, required this.uid});
  final String uid;
  Future<void> _review(BuildContext context, QueryDocumentSnapshot<Map<String, dynamic>> report, String status, {bool hidePost = false}) async {
    final data = report.data();
    try {
      if (hidePost && data['targetType'] == 'post') {
        await FirebaseFirestore.instance.collection('posts').doc(data['targetId'].toString()).update({
          'moderationStatus': 'hidden', 'audience': 'onlyMe',
          'moderatedAt': FieldValue.serverTimestamp(), 'moderatedBy': uid,
        });
      }
      await report.reference.update({
        'status': status, 'reviewedAt': FieldValue.serverTimestamp(), 'reviewedBy': uid,
        'action': hidePost ? 'post_hidden' : 'reviewed',
      });
      if (context.mounted) ScaffoldMessenger.of(context).showSnackBar(const SnackBar(content: Text('تم تحديث حالة البلاغ.')));
    } catch (_) {
      if (context.mounted) ScaffoldMessenger.of(context).showSnackBar(const SnackBar(content: Text('تعذر تنفيذ الإجراء. تحقق من صلاحيات المشرف وقواعد Firestore.')));
    }
  }
  @override
  Widget build(BuildContext context) => Directionality(
    textDirection: TextDirection.rtl,
    child: Scaffold(
      backgroundColor: pageBg,
      appBar: AppBar(backgroundColor: Colors.white, title: const Text('لوحة إدارة ZUNO')),
      body: StreamBuilder<DocumentSnapshot<Map<String, dynamic>>>(
        stream: FirebaseFirestore.instance.collection('admins').doc(uid).snapshots(),
        builder: (context, access) {
          if (access.hasError) {
            return Center(child: Padding(
              padding: const EdgeInsets.all(24),
              child: Text('تعذر التحقق من صلاحية الإدارة من Firestore. التفاصيل: ${access.error}',
                textAlign: TextAlign.center),
            ));
          }
          if (!access.hasData) return const Center(child: CircularProgressIndicator());
          if (!access.data!.exists) return Center(child: Padding(
            padding: const EdgeInsets.all(24),
            child: Column(mainAxisSize: MainAxisSize.min, children: [
              const Icon(Icons.lock_outline, size: 42, color: Colors.deepOrange),
              const SizedBox(height: 12),
              const Text('هذا الحساب لا يملك عضوية إدارية في Firestore.',
                textAlign: TextAlign.center, style: TextStyle(fontWeight: FontWeight.bold)),
              const SizedBox(height: 8),
              SelectableText('UID: $uid', textDirection: TextDirection.ltr),
              const SizedBox(height: 8),
              const Text('تحقق من أنك دخلت بالحساب نفسه الذي استُخدم لإنشاء مالك ZUNO.',
                textAlign: TextAlign.center),
            ]),
          ));
          return StreamBuilder<QuerySnapshot<Map<String, dynamic>>>(
            stream: FirebaseFirestore.instance.collection('reports').where('status', isEqualTo: 'open').snapshots(),
            builder: (context, reports) {
              if (reports.hasError) return const Center(child: Text('تعذر تحميل البلاغات. راجع قواعد Firestore.'));
              if (!reports.hasData) return const Center(child: CircularProgressIndicator());
              final items = [...reports.data!.docs]..sort((a, b) {
                final av = a.data()['createdAt'], bv = b.data()['createdAt'];
                if (av is Timestamp && bv is Timestamp) return bv.compareTo(av);
                return 0;
              });
              return ListView(padding: const EdgeInsets.all(12), children: [
                if (access.data!.data()?['role'] == 'super_admin')
                  Card(
                    color: Colors.white,
                    child: ListTile(
                      leading: const Icon(Icons.admin_panel_settings, color: navy),
                      title: const Text('إدارة المشرفين'),
                      subtitle: const Text('إضافة المشرفين وإزالة صلاحياتهم مع سجل تدقيق'),
                      trailing: const Icon(Icons.chevron_left),
                      onTap: () => Navigator.push(context, MaterialPageRoute(
                        builder: (_) => AdminManagementPage(actorId: uid),
                      )),
                    ),
                  ),
                if (access.data!.data()?['role'] == 'super_admin')
                  Card(
                    color: Colors.white,
                    child: ListTile(
                      leading: const Icon(Icons.history, color: navy),
                      title: const Text('سجل الإجراءات الإدارية'),
                      subtitle: const Text('عرض آخر 100 إجراء إداري مسجل'),
                      trailing: const Icon(Icons.chevron_left),
                      onTap: () => Navigator.push(context, MaterialPageRoute(
                        builder: (_) => const AdminAuditPage(),
                      )),
                    ),
                  ),
                Card(
                  color: Colors.white,
                  child: ListTile(
                    leading: const Icon(Icons.people_alt_outlined, color: navy),
                    title: const Text('إدارة المستخدمين'),
                    subtitle: const Text('مراجعة الحسابات وإيقافها أو إعادة تفعيلها مع سجل تدقيق'),
                    trailing: const Icon(Icons.chevron_left),
                    onTap: () => Navigator.push(context, MaterialPageRoute(
                      builder: (_) => AdminUsersPage(actorId: uid),
                    )),
                  ),
                ),
                Padding(padding: const EdgeInsets.all(6), child: Text('البلاغات المفتوحة: ${items.length}', style: const TextStyle(fontSize: 18, fontWeight: FontWeight.bold))),
                if (items.isEmpty)
                  const Padding(padding: EdgeInsets.all(8), child: Text('لا توجد بلاغات مفتوحة حالياً.')),
                for (final report in items)
                  Card(color: Colors.white, child: Padding(padding: const EdgeInsets.all(12), child: Column(crossAxisAlignment: CrossAxisAlignment.stretch, children: [
                    Text(report.data()['targetType'] == 'post' ? 'بلاغ عن منشور' : 'بلاغ عن مستخدم', style: const TextStyle(fontWeight: FontWeight.bold)),
                    const SizedBox(height: 6),
                    Text('السبب: ${(report.data()['reason'] ?? 'لم يذكر').toString()}'),
                    const SizedBox(height: 4),
                    SelectableText('المعرّف: ${(report.data()['targetId'] ?? '').toString()}', style: const TextStyle(fontSize: 11, color: Colors.black54)),
                    const SizedBox(height: 8),
                    Wrap(spacing: 8, children: [
                      if (report.data()['targetType'] == 'post')
                        FilledButton.tonal(onPressed: () => _review(context, report, 'action_taken', hidePost: true), child: const Text('إخفاء المنشور وإغلاق البلاغ')),
                      OutlinedButton(onPressed: () => _review(context, report, 'reviewed'), child: const Text('تمت المراجعة')),
                      TextButton(onPressed: () => _review(context, report, 'dismissed'), child: const Text('رفض البلاغ')),
                    ]),
                  ]))),
                const Padding(padding: EdgeInsets.fromLTRB(6, 20, 6, 6), child: Text('مشاكل وطلبات المستخدمين', style: TextStyle(fontSize: 18, fontWeight: FontWeight.bold))),
                StreamBuilder<QuerySnapshot<Map<String, dynamic>>>(
                  stream: FirebaseFirestore.instance.collection('supportTickets').snapshots(),
                  builder: (context, tickets) {
                    if (tickets.hasError) return const Text('تعذر تحميل طلبات الدعم.');
                    if (!tickets.hasData) return const Center(child: CircularProgressIndicator());
                    if (tickets.data!.docs.isEmpty) return const Padding(padding: EdgeInsets.all(8), child: Text('لا توجد طلبات دعم مفتوحة.'));
                    final ticketDocs = [...tickets.data!.docs]..sort((a, b) {
                      final av = a.data()['createdAt'], bv = b.data()['createdAt'];
                      if (av is Timestamp && bv is Timestamp) return bv.compareTo(av);
                      return 0;
                    });
                    return Column(
                      children: [
                        for (final ticket in ticketDocs)
                          _AdminTicketCard(ticket: ticket),
                      ],
                    );
                  },
                ),
              ]);
            },
          );
        },
      ),
    ),
  );
}

class NotificationsPage extends StatelessWidget {
  const NotificationsPage({super.key, required this.uid});
  final String uid;

  Future<void> _markRead(DocumentSnapshot<Map<String, dynamic>> doc) async {
    if (doc.data()?['read'] == true) return;
    try {
      await doc.reference.update({'read': true, 'readAt': FieldValue.serverTimestamp()});
    } catch (_) {}
  }

  Future<void> _markAllRead(
    BuildContext context,
    List<QueryDocumentSnapshot<Map<String, dynamic>>> docs,
  ) async {
    final unread = docs.where((doc) => doc.data()['read'] != true).toList();
    if (unread.isEmpty) return;
    try {
      // Firestore batches are limited to 500 writes; keep a safety margin.
      for (var offset = 0; offset < unread.length; offset += 450) {
        final batch = FirebaseFirestore.instance.batch();
        final end = (offset + 450 < unread.length) ? offset + 450 : unread.length;
        for (final doc in unread.sublist(offset, end)) {
          batch.update(doc.reference, {
            'read': true,
            'readAt': FieldValue.serverTimestamp(),
          });
        }
        await batch.commit();
      }
      if (context.mounted) {
        ScaffoldMessenger.of(context).showSnackBar(
          const SnackBar(content: Text('تم تحديد جميع الإشعارات كمقروءة.')),
        );
      }
    } catch (_) {
      if (context.mounted) {
        ScaffoldMessenger.of(context).showSnackBar(
          const SnackBar(content: Text('تعذر تحديث الإشعارات. حاول مرة أخرى.')),
        );
      }
    }
  }

  @override
  Widget build(BuildContext context) =>
      StreamBuilder<QuerySnapshot<Map<String, dynamic>>>(
    stream: FirebaseFirestore.instance
        .collection('notifications')
        .where('recipientId', isEqualTo: uid)
        .snapshots(),
    builder: (context, snapshot) {
      if (snapshot.hasError) {
        return const Center(child: Text('تعذر تحميل الإشعارات.'));
      }
      if (!snapshot.hasData) {
        return const Center(child: CircularProgressIndicator());
      }
      final docs = [...snapshot.data!.docs]..sort((a, b) {
        final av = a.data()['createdAt'];
        final bv = b.data()['createdAt'];
        if (av is Timestamp && bv is Timestamp) return bv.compareTo(av);
        return 0;
      });
      final unreadCount = docs.where((doc) => doc.data()['read'] != true).length;
      return Column(
        children: [
          if (docs.isNotEmpty)
            Padding(
              padding: const EdgeInsetsDirectional.fromSTEB(16, 10, 16, 4),
              child: Row(
                children: [
                  Expanded(
                    child: Text(
                      unreadCount == 0
                          ? 'كل الإشعارات مقروءة'
                          : 'إشعارات غير مقروءة: $unreadCount',
                      style: const TextStyle(fontWeight: FontWeight.w600),
                    ),
                  ),
                  TextButton(
                    onPressed: unreadCount == 0
                        ? null
                        : () => _markAllRead(context, docs),
                    child: const Text('تحديد الكل كمقروء'),
                  ),
                ],
              ),
            ),
          Expanded(
            child: docs.isEmpty
                ? const Center(child: Text('لا توجد إشعارات حتى الآن.'))
                : ListView.builder(
                    itemCount: docs.length,
                    itemBuilder: (context, i) {
                      final doc = docs[i];
                      final data = doc.data();
                      final read = data['read'] == true;
                      final type = (data['type'] ?? '').toString();
                      final icon = type.startsWith('friend')
                          ? Icons.people_alt_outlined
                          : type == 'follow'
                              ? Icons.person_add_alt_1
                              : type == 'message'
                                  ? Icons.chat_bubble_outline
                                  : type == 'post_reaction' || type == 'comment_reaction'
                                      ? Icons.favorite_border
                                      : type == 'post_comment' || type == 'comment_reply'
                                          ? Icons.mode_comment_outlined
                                          : Icons.notifications_none;
                      return ListTile(
                        tileColor: read ? null : Colors.white,
                        leading: CircleAvatar(
                          backgroundColor:
                              read ? pageBg : const Color(0xFFDCEBE4),
                          child: Icon(icon, color: navy),
                        ),
                        title: Text(
                          (data['actorName'] ?? 'مستخدم ZUNO').toString(),
                          style: TextStyle(
                            fontWeight:
                                read ? FontWeight.normal : FontWeight.bold,
                          ),
                        ),
                        subtitle: Text(
                          (data['body'] ?? 'إشعار جديد').toString(),
                        ),
                        trailing: read
                            ? null
                            : const Icon(Icons.circle, size: 9, color: navy),
                        onTap: () => _markRead(doc),
                      );
                    },
                  ),
          ),
        ],
      );
    },
  );
}

Future<String?> _askReportReason(BuildContext context) async {
  final controller = TextEditingController();
  final reason = await showDialog<String>(
    context: context,
    builder: (ctx) => Directionality(textDirection: TextDirection.rtl, child: AlertDialog(
      title: const Text('سبب البلاغ'),
      content: TextField(controller: controller, autofocus: true, maxLines: 3, maxLength: 500,
        decoration: const InputDecoration(hintText: 'اكتب سبب الإبلاغ...')),
      actions: [
        TextButton(onPressed: () => Navigator.pop(ctx), child: const Text('إلغاء')),
        FilledButton(onPressed: () { final value = controller.text.trim(); if (value.isNotEmpty) Navigator.pop(ctx, value); }, child: const Text('إرسال')),
      ],
    )),
  );
  controller.dispose();
  return reason;
}

class PostPreviewPage extends StatelessWidget {
  const PostPreviewPage({super.key, required this.postId});
  final String postId;
  @override
  Widget build(BuildContext context) => Directionality(textDirection: TextDirection.rtl, child: Scaffold(
    backgroundColor: pageBg, appBar: AppBar(title: const Text('المنشور'), backgroundColor: Colors.white),
    body: StreamBuilder<DocumentSnapshot<Map<String, dynamic>>>(
      stream: FirebaseFirestore.instance.collection('posts').doc(postId).snapshots(),
      builder: (context, snap) {
        if (snap.hasError) return const Center(child: Text('تعذر تحميل المنشور.'));
        if (!snap.hasData) return const Center(child: CircularProgressIndicator());
        if (!snap.data!.exists) return const Center(child: Text('هذا المنشور لم يعد متاحاً.'));
        final data = snap.data!.data()!;
        return ListView(padding: const EdgeInsets.all(14), children: [
          Card(color: Colors.white, child: Padding(padding: const EdgeInsets.all(16), child: Column(
            crossAxisAlignment: CrossAxisAlignment.start, children: [
              Text((data['authorName'] ?? 'مستخدم ZUNO').toString(), style: const TextStyle(fontWeight: FontWeight.bold, fontSize: 17)),
              const SizedBox(height: 6),
              Text(relativeTime(data['createdAt']), style: const TextStyle(color: Colors.black54, fontSize: 12)),
              const Divider(height: 24),
              SelectableText((data['body'] ?? '').toString(), style: const TextStyle(fontSize: 17, height: 1.6)),
            ],
          ))),
        ]);
      },
    ),
  ));
}

class SearchPage extends StatefulWidget {
  const SearchPage({super.key, required this.uid, required this.userName});
  final String uid;
  final String userName;
  @override
  State<SearchPage> createState() => _SearchPageState();
}

class _SearchPageState extends State<SearchPage> {
  final TextEditingController _query = TextEditingController();
  @override
  void dispose() { _query.dispose(); super.dispose(); }
  String get _term => _query.text.trim().toLowerCase();

  @override
  Widget build(BuildContext context) => Directionality(
    textDirection: TextDirection.rtl,
    child: Scaffold(
      backgroundColor: pageBg,
      appBar: AppBar(title: const Text('البحث في ZUNO'), backgroundColor: Colors.white),
      body: Column(children: [
        Padding(
          padding: const EdgeInsets.all(14),
          child: TextField(
            controller: _query,
            autofocus: true,
            onChanged: (_) => setState(() {}),
            decoration: InputDecoration(
              hintText: 'ابحث عن أشخاص أو منشورات...',
              prefixIcon: const Icon(Icons.search),
              suffixIcon: _query.text.isEmpty ? null : IconButton(
                icon: const Icon(Icons.close),
                onPressed: () { _query.clear(); setState(() {}); },
              ),
              filled: true, fillColor: Colors.white,
              border: OutlineInputBorder(borderRadius: BorderRadius.circular(28), borderSide: BorderSide.none),
            ),
          ),
        ),
        Expanded(
          child: StreamBuilder<QuerySnapshot<Map<String, dynamic>>>(
            stream: FirebaseFirestore.instance.collection('publicProfiles').snapshots(),
            builder: (context, userSnap) => StreamBuilder<QuerySnapshot<Map<String, dynamic>>>(
              stream: FirebaseFirestore.instance.collection('posts').where('audience', isEqualTo: 'public').snapshots(),
              builder: (context, postSnap) {
                if (userSnap.hasError || postSnap.hasError) return const Center(child: Text('تعذر تنفيذ البحث. تحقق من اتصال الإنترنت وقواعد Firestore.'));
                if (!userSnap.hasData || !postSnap.hasData) return const Center(child: CircularProgressIndicator());
                final term = _term;
                final people = userSnap.data!.docs.where((d) {
                  final name = (d.data()['displayName'] ?? '').toString().toLowerCase();
                  return d.id != widget.uid && term.isNotEmpty && name.contains(term);
                }).toList();
                final posts = postSnap.data!.docs.where((d) {
                  final data = d.data();
                  final body = (data['body'] ?? '').toString().toLowerCase();
                  final author = (data['authorName'] ?? '').toString().toLowerCase();
                  return term.isNotEmpty && (body.contains(term) || author.contains(term));
                }).toList();
                if (term.isEmpty) return const Center(child: Text('اكتب كلمة للبحث عن الأشخاص والمنشورات.', style: TextStyle(color: Colors.black54)));
                if (people.isEmpty && posts.isEmpty) return const Center(child: Text('لا توجد نتائج مطابقة.'));
                return ListView(padding: const EdgeInsets.only(bottom: 20), children: [
                  if (people.isNotEmpty) ...[
                    const Padding(padding: EdgeInsets.fromLTRB(16, 8, 16, 6), child: Text('الأشخاص', style: TextStyle(fontSize: 17, fontWeight: FontWeight.bold))),
                    for (final person in people)
                      ListTile(
                        leading: CircleAvatar(
                          backgroundImage: (person.data()['avatarUrl'] ?? '').toString().startsWith('https://')
                              ? NetworkImage((person.data()['avatarUrl']).toString()) : null,
                          child: (person.data()['avatarUrl'] ?? '').toString().startsWith('https://')
                              ? null : const Icon(Icons.person),
                        ),
                        title: Text((person.data()['displayName'] ?? 'مستخدم ZUNO').toString()),
                        subtitle: Text(person.data()['showOnlineStatus'] == false ? 'حالة الظهور مخفية' : person.data()['isOnline'] == true ? 'متصل الآن' : 'عضو في ZUNO'),
                        onTap: () => Navigator.push(context, MaterialPageRoute(
                          builder: (_) => PublicProfilePage(
                            profileUid: person.id,
                            viewerUid: widget.uid,
                            viewerName: widget.userName,
                          ),
                        )),
                        trailing: PopupMenuButton<String>(
                          tooltip: 'خيارات المستخدم',
                          onSelected: (action) async {
                            if (action == 'chat') {
                              Navigator.push(context, MaterialPageRoute(builder: (_) => ChatPage(
                                myUid: widget.uid, myName: widget.userName, otherUid: person.id,
                                otherName: (person.data()['displayName'] ?? 'مستخدم ZUNO').toString(),
                              )));
                            } else if (action == 'block') {
                              try {
                                await FirebaseFirestore.instance.collection('blocks').doc('${widget.uid}_${person.id}').set({
                                  'blockerId': widget.uid, 'blockedId': person.id,
                                  'createdAt': FieldValue.serverTimestamp(),
                                });
                                if (context.mounted) ScaffoldMessenger.of(context).showSnackBar(const SnackBar(content: Text('تم حظر المستخدم.')));
                              } catch (_) {
                                if (context.mounted) ScaffoldMessenger.of(context).showSnackBar(const SnackBar(content: Text('تعذر حظر المستخدم. حاول مجدداً.')));
                              }
                            } else {
                              final reason = await _askReportReason(context);
                              if (reason == null) return;
                              try {
                                await FirebaseFirestore.instance.collection('reports').add({
                                  'reporterId': widget.uid, 'targetType': 'user',
                                  'targetId': person.id, 'targetOwnerId': person.id,
                                  'reason': reason, 'status': 'open',
                                  'createdAt': FieldValue.serverTimestamp(),
                                });
                                if (context.mounted) ScaffoldMessenger.of(context).showSnackBar(const SnackBar(content: Text('تم إرسال البلاغ للمراجعة.')));
                              } catch (_) {
                                if (context.mounted) ScaffoldMessenger.of(context).showSnackBar(const SnackBar(content: Text('تعذر إرسال البلاغ. حاول مجدداً.')));
                              }
                            }
                          },
                          itemBuilder: (_) => const [
                            PopupMenuItem(value: 'chat', child: Text('مراسلة')),
                            PopupMenuItem(value: 'block', child: Text('حظر المستخدم')),
                            PopupMenuItem(value: 'report', child: Text('الإبلاغ عن المستخدم')),
                          ],
                        ),
                      ),
                  ],
                  if (posts.isNotEmpty) ...[
                    const Divider(),
                    const Padding(padding: EdgeInsets.fromLTRB(16, 8, 16, 6), child: Text('المنشورات', style: TextStyle(fontSize: 17, fontWeight: FontWeight.bold))),
                    for (final post in posts)
                      Card(color: Colors.white, margin: const EdgeInsets.symmetric(horizontal: 12, vertical: 5),
                        child: ListTile(
                          leading: const CircleAvatar(child: Icon(Icons.article_outlined)),
                          title: Text((post.data()['authorName'] ?? 'مستخدم ZUNO').toString()),
                          subtitle: Text((post.data()['body'] ?? '').toString(), maxLines: 3, overflow: TextOverflow.ellipsis),
                          trailing: PopupMenuButton<String>(
                            onSelected: (action) async {
                              final reason = await _askReportReason(context);
                              if (reason == null) return;
                              try {
                                await FirebaseFirestore.instance.collection('reports').add({
                                  'reporterId': widget.uid, 'targetType': 'post',
                                  'targetId': post.id, 'targetOwnerId': (post.data()['authorId'] ?? '').toString(),
                                  'reason': reason, 'status': 'open',
                                  'createdAt': FieldValue.serverTimestamp(),
                                });
                                if (context.mounted) ScaffoldMessenger.of(context).showSnackBar(const SnackBar(content: Text('تم إرسال البلاغ للمراجعة.')));
                              } catch (_) {
                                if (context.mounted) ScaffoldMessenger.of(context).showSnackBar(const SnackBar(content: Text('تعذر إرسال البلاغ. حاول مجدداً.')));
                              }
                            },
                            itemBuilder: (_) => const [PopupMenuItem(value: 'report', child: Text('الإبلاغ عن المنشور'))],
                          ),
                          onTap: () => Navigator.push(context, MaterialPageRoute(builder: (_) => PostPreviewPage(postId: post.id))),
                        )),
                  ],
                ]);
              },
            ),
          ),
        ),
      ]),
    ),
  );
}



class PublicProfilePage extends StatelessWidget {
  const PublicProfilePage({
    super.key,
    required this.profileUid,
    required this.viewerUid,
    required this.viewerName,
  });
  final String profileUid;
  final String viewerUid;
  final String viewerName;

  Future<void> _sendFriendRequest(BuildContext context, String targetName) async {
    final db = FirebaseFirestore.instance;
    final requestRef = db.collection('friendRequests').doc('${viewerUid}_${profileUid}');
    try {
      final existing = await requestRef.get();
      if (existing.exists) {
        final status = (existing.data()?['status'] ?? '').toString();
        if (status == 'pending' || status == 'accepted') return;
        await requestRef.delete();
      }
      await requestRef.set({
        'fromUid': viewerUid, 'fromName': viewerName,
        'toUid': profileUid, 'toName': targetName,
        'status': 'pending', 'createdAt': Timestamp.now(),
      });
      try {
        await db.collection('notifications').add({
          'recipientId': profileUid, 'actorId': viewerUid, 'actorName': viewerName,
          'type': 'friend_request', 'body': 'أرسل إليك طلب صداقة.',
          'read': false, 'createdAt': Timestamp.now(),
        });
      } catch (_) {}
      if (context.mounted) ScaffoldMessenger.of(context).showSnackBar(const SnackBar(content: Text('تم إرسال طلب الصداقة.')));
    } on FirebaseException catch (error) {
      if (context.mounted) ScaffoldMessenger.of(context).showSnackBar(SnackBar(content: Text('تعذر إرسال طلب الصداقة: ${error.code}')));
    }
  }

  Future<void> _respondFriendRequest(BuildContext context, DocumentSnapshot<Map<String, dynamic>> request, bool accept) async {
    final data = request.data() ?? <String, dynamic>{};
    try {
      await request.reference.update({'status': accept ? 'accepted' : 'rejected', 'respondedAt': Timestamp.now()});
      if (accept) {
        final ids = [viewerUid, profileUid]..sort();
        await FirebaseFirestore.instance.collection('friendships').doc('${ids[0]}_${ids[1]}').set({
          'members': [viewerUid, profileUid], 'requestId': request.id, 'createdAt': Timestamp.now(),
        });
        try {
          await FirebaseFirestore.instance.collection('notifications').add({
            'recipientId': profileUid, 'actorId': viewerUid, 'actorName': viewerName,
            'type': 'friend_accepted', 'body': 'قبل طلب صداقتك.',
            'read': false, 'createdAt': Timestamp.now(),
          });
        } catch (_) {}
      }
      if (context.mounted) ScaffoldMessenger.of(context).showSnackBar(SnackBar(content: Text(accept ? 'أصبحتما صديقين.' : 'تم رفض طلب الصداقة.')));
    } on FirebaseException catch (error) {
      if (context.mounted) ScaffoldMessenger.of(context).showSnackBar(SnackBar(content: Text('تعذر تنفيذ طلب الصداقة: ${error.code}')));
    }
  }

  Future<void> _toggleFollow(BuildContext context, bool following, String targetName) async {
    final ref = FirebaseFirestore.instance.collection('follows').doc('${viewerUid}_${profileUid}');
    try {
      if (following) {
        await ref.delete();
      } else {
        await ref.set({
          'followerId': viewerUid,
          'followingId': profileUid,
          'createdAt': Timestamp.now(),
        });
        unawaited(_createInAppNotification(
          actorId: viewerUid,
          actorName: viewerName,
          recipientId: profileUid,
          type: 'follow',
          body: 'بدأ بمتابعتك.',
        ));
      }
      if (context.mounted) {
        ScaffoldMessenger.of(context).showSnackBar(SnackBar(
          content: Text(following ? 'ألغيت المتابعة.' : 'أصبحت تتابع $targetName.'),
        ));
      }
    } catch (error) {
      if (context.mounted) {
        ScaffoldMessenger.of(context).showSnackBar(
          SnackBar(content: Text('تعذرت المتابعة: $error')),
        );
      }
    }
  }

  @override
  Widget build(BuildContext context) => Directionality(
    textDirection: TextDirection.rtl,
    child: Scaffold(
      backgroundColor: pageBg,
      appBar: AppBar(backgroundColor: Colors.white, title: const Text('الملف الشخصي')),
      body: StreamBuilder<DocumentSnapshot<Map<String, dynamic>>>(
        stream: FirebaseFirestore.instance.collection('publicProfiles').doc(profileUid).snapshots(),
        builder: (context, profile) {
          if (profile.hasError) return const Center(child: Text('تعذر تحميل الملف الشخصي.'));
          if (!profile.hasData) return const Center(child: CircularProgressIndicator());
          if (!profile.data!.exists) return const Center(child: Text('هذا الملف الشخصي غير متاح.'));
          final data = profile.data!.data() ?? <String, dynamic>{};
          final name = (data['displayName'] ?? 'مستخدم ZUNO').toString();
          final avatar = (data['avatarUrl'] ?? '').toString();
          final cover = (data['coverUrl'] ?? '').toString();
          final hobbies = data['hobbies'] is List
              ? List<String>.from(data['hobbies'])
              : (data['hobbies'] ?? '').toString().split(',').where((v) => v.trim().isNotEmpty).toList();
          return StreamBuilder<DocumentSnapshot<Map<String, dynamic>>>(
            stream: FirebaseFirestore.instance.collection('follows').doc('${viewerUid}_${profileUid}').snapshots(),
            builder: (context, follow) {
              final following = follow.data?.exists == true;
              return ListView(padding: const EdgeInsets.only(bottom: 24), children: [
                SizedBox(
                  height: 210,
                  child: Stack(clipBehavior: Clip.none, alignment: Alignment.bottomCenter, children: [
                    Positioned.fill(
                      child: cover.startsWith('https://')
                          ? Image.network(cover, fit: BoxFit.cover,
                              errorBuilder: (_, __, ___) => Container(color: const Color(0xFFDCE5E1)))
                          : Container(color: const Color(0xFFDCE5E1),
                              child: const Icon(Icons.photo_camera_back_outlined, size: 48, color: navy)),
                    ),
                    Positioned(bottom: -45, child: CircleAvatar(
                      radius: 52, backgroundColor: Colors.white,
                      child: CircleAvatar(
                        radius: 47, backgroundColor: navy,
                        backgroundImage: avatar.startsWith('https://') ? NetworkImage(avatar) : null,
                        child: avatar.startsWith('https://') ? null : Text(
                          name.isEmpty ? 'ش' : name.characters.first,
                          style: const TextStyle(color: Colors.white, fontSize: 34, fontWeight: FontWeight.bold),
                        ),
                      ),
                    )),
                  ]),
                ),
                const SizedBox(height: 56),
                Padding(
                  padding: const EdgeInsets.symmetric(horizontal: 16),
                  child: Text(name, textAlign: TextAlign.center,
                    style: const TextStyle(fontSize: 23, fontWeight: FontWeight.w900)),
                ),
                if ((data['nickname'] ?? '').toString().isNotEmpty)
                  Text((data['nickname']).toString(), textAlign: TextAlign.center,
                    style: const TextStyle(color: Colors.black54)),
                if ((data['bio'] ?? '').toString().isNotEmpty)
                  Padding(padding: const EdgeInsets.all(14),
                    child: Text(data['bio'].toString(), textAlign: TextAlign.center)),
                if (hobbies.isNotEmpty)
                  Padding(padding: const EdgeInsets.symmetric(horizontal: 14),
                    child: Wrap(alignment: WrapAlignment.center, spacing: 6,
                      children: [for (final hobby in hobbies) Chip(label: Text(hobby))])),
                Padding(
                  padding: const EdgeInsets.fromLTRB(14, 10, 14, 6),
                  child: StreamBuilder<DocumentSnapshot<Map<String, dynamic>>>(
                    stream: FirebaseFirestore.instance.collection('friendRequests').doc('${viewerUid}_${profileUid}').snapshots(),
                    builder: (context, outgoing) => StreamBuilder<DocumentSnapshot<Map<String, dynamic>>>(
                      stream: FirebaseFirestore.instance.collection('friendRequests').doc('${profileUid}_${viewerUid}').snapshots(),
                      builder: (context, incoming) => StreamBuilder<DocumentSnapshot<Map<String, dynamic>>>(
                        stream: FirebaseFirestore.instance.collection('friendships').doc(([viewerUid, profileUid]..sort()).join('_')).snapshots(),
                        builder: (context, friendship) {
                          final outgoingStatus = (outgoing.data?.data()?['status'] ?? '').toString();
                          final incomingStatus = (incoming.data?.data()?['status'] ?? '').toString();
                          final isFriend = friendship.data?.exists == true;
                          Widget friendAction;
                          if (isFriend) {
                            friendAction = OutlinedButton.icon(
                              onPressed: null, icon: const Icon(Icons.people_alt),
                              label: const Text('صديقان'),
                            );
                          } else if (incomingStatus == 'pending' && incoming.data?.exists == true) {
                            friendAction = FilledButton.icon(
                              onPressed: () => _respondFriendRequest(context, incoming.data!, true),
                              icon: const Icon(Icons.person_add_alt_1), label: const Text('قبول طلب الصداقة'),
                            );
                          } else if (outgoingStatus == 'pending') {
                            friendAction = OutlinedButton.icon(
                              onPressed: null, icon: const Icon(Icons.hourglass_top),
                              label: const Text('تم إرسال الطلب'),
                            );
                          } else {
                            friendAction = FilledButton.icon(
                              onPressed: () => _sendFriendRequest(context, name),
                              icon: const Icon(Icons.person_add_alt_1), label: const Text('إضافة صديق'),
                            );
                          }
                          return Column(children: [
                            Row(children: [
                              Expanded(child: friendAction),
                              const SizedBox(width: 8),
                              Expanded(child: OutlinedButton.icon(
                                onPressed: () => _toggleFollow(context, following, name),
                                icon: Icon(following ? Icons.person_remove_alt_1 : Icons.add_circle_outline),
                                label: Text(following ? 'إلغاء المتابعة' : 'متابعة'),
                              )),
                            ]),
                            if (incomingStatus == 'pending' && incoming.data?.exists == true && !isFriend)
                              Align(alignment: Alignment.centerRight, child: TextButton.icon(
                                onPressed: () => _respondFriendRequest(context, incoming.data!, false),
                                icon: const Icon(Icons.close), label: const Text('رفض الطلب'),
                              )),
                            const SizedBox(height: 4),
                            SizedBox(width: double.infinity, child: OutlinedButton.icon(
                              onPressed: () => Navigator.push(context, MaterialPageRoute(builder: (_) => ChatPage(
                                myUid: viewerUid, myName: viewerName, otherUid: profileUid, otherName: name,
                              ))),
                              icon: const Icon(Icons.chat_bubble_outline), label: const Text('مراسلة'),
                            )),
                          ]);
                        },
                      ),
                    ),
                  ),
                ),
                Padding(
                  padding: const EdgeInsets.symmetric(horizontal: 16, vertical: 4),
                  child: StreamBuilder<QuerySnapshot<Map<String, dynamic>>>(
                    stream: FirebaseFirestore.instance.collection('follows')
                        .where('followingId', isEqualTo: profileUid).snapshots(),
                    builder: (context, followers) => StreamBuilder<QuerySnapshot<Map<String, dynamic>>>(
                      stream: FirebaseFirestore.instance.collection('follows')
                          .where('followerId', isEqualTo: profileUid).snapshots(),
                      builder: (context, followingCount) => StreamBuilder<QuerySnapshot<Map<String, dynamic>>>(
                        stream: FirebaseFirestore.instance.collection('friendships')
                            .where('members', arrayContains: profileUid).snapshots(),
                        builder: (context, friends) => Row(
                          mainAxisAlignment: MainAxisAlignment.spaceEvenly,
                          children: [
                            InkWell(
                              onTap: () => Navigator.push(context, MaterialPageRoute(builder: (_) => FollowListsPage(uid: profileUid))),
                              child: _profileMetric('المتابعون', followers.data?.docs.length ?? 0),
                            ),
                            InkWell(
                              onTap: () => Navigator.push(context, MaterialPageRoute(builder: (_) => FollowListsPage(uid: profileUid))),
                              child: _profileMetric('يتابع', followingCount.data?.docs.length ?? 0),
                            ),
                            InkWell(
                              onTap: () => Navigator.push(context, MaterialPageRoute(builder: (_) => FriendsDirectoryPage(
                                uid: profileUid, viewerUid: viewerUid, viewerName: viewerName,
                              ))),
                              child: _profileMetric('الأصدقاء', friends.data?.docs.length ?? 0),
                            ),
                          ],
                        ),
                      ),
                    ),
                  ),
                ),
                Card(
                  color: Colors.white,
                  margin: const EdgeInsets.fromLTRB(14, 8, 14, 4),
                  child: ListTile(
                    leading: const Icon(Icons.people_alt_outlined, color: navy),
                    title: const Text('قائمة الأصدقاء'),
                    subtitle: const Text('عرض الأشخاص المرتبطين بهذا الحساب'),
                    trailing: const Icon(Icons.chevron_left),
                    onTap: () => Navigator.push(context, MaterialPageRoute(builder: (_) => FriendsDirectoryPage(
                      uid: profileUid, viewerUid: viewerUid, viewerName: viewerName,
                    ))),
                  ),
                ),
                const Divider(height: 18),
                const Padding(
                  padding: EdgeInsets.symmetric(horizontal: 16, vertical: 8),
                  child: Text('المنشورات', style: TextStyle(fontSize: 19, fontWeight: FontWeight.w800)),
                ),
                StreamBuilder<QuerySnapshot<Map<String, dynamic>>>(
                  stream: FirebaseFirestore.instance.collection('posts')
                      .where('authorId', isEqualTo: profileUid)
                      .where('audience', isEqualTo: 'public').snapshots(),
                  builder: (context, posts) {
                    if (posts.hasError) return const Padding(
                      padding: EdgeInsets.all(18), child: Text('تعذر تحميل منشورات هذا المستخدم.'),
                    );
                    if (!posts.hasData) return const Center(child: CircularProgressIndicator());
                    final docs = [...posts.data!.docs]..sort((a, b) {
                      final av = a.data()['createdAt'];
                      final bv = b.data()['createdAt'];
                      final at = av is Timestamp ? av.millisecondsSinceEpoch : 0;
                      final bt = bv is Timestamp ? bv.millisecondsSinceEpoch : 0;
                      return bt.compareTo(at);
                    });
                    if (docs.isEmpty) return const Padding(
                      padding: EdgeInsets.all(20), child: Text('لا توجد منشورات عامة بعد.', textAlign: TextAlign.center),
                    );
                    return Column(children: [
                      for (final post in docs)
                        Card(
                          color: Colors.white,
                          margin: const EdgeInsets.symmetric(horizontal: 12, vertical: 5),
                          child: Padding(
                            padding: const EdgeInsets.all(14),
                            child: Column(crossAxisAlignment: CrossAxisAlignment.stretch, children: [
                              Row(children: [
                                CircleAvatar(
                                  backgroundImage: avatar.startsWith('https://') ? NetworkImage(avatar) : null,
                                  child: avatar.startsWith('https://') ? null : const Icon(Icons.person),
                                ),
                                const SizedBox(width: 8),
                                Expanded(child: Text(name, style: const TextStyle(fontWeight: FontWeight.bold))),
                                Text(relativeTime(post.data()['createdAt']),
                                  style: const TextStyle(color: Colors.black54, fontSize: 11)),
                              ]),
                              const SizedBox(height: 10),
                              Text((post.data()['body'] ?? '').toString(),
                                style: const TextStyle(fontSize: 15, height: 1.5)),
                            ]),
                          ),
                        ),
                    ]);
                  },
                ),
              ]);
            },
          );
        },
      ),
    ),
  );

  Widget _profileMetric(String label, int count) => Column(children: [
    Text('$count', style: const TextStyle(fontSize: 19, fontWeight: FontWeight.bold)),
    Text(label, style: const TextStyle(color: Colors.black54)),
  ]);
}

Future<void> _showMessageActions(
  BuildContext context,
  DocumentSnapshot<Map<String, dynamic>> message,
  String currentUid, {
  bool canModerate = false,
}) async {
  final isOwnMessage = message.data()?['senderId'] == currentUid;
  if (!isOwnMessage && !canModerate) return;
  final action = await showModalBottomSheet<String>(
    context: context,
    builder: (ctx) => Directionality(
      textDirection: TextDirection.rtl,
      child: SafeArea(child: Column(mainAxisSize: MainAxisSize.min, children: [
        if (isOwnMessage)
          ListTile(leading: const Icon(Icons.edit_outlined), title: const Text('تعديل الرسالة'), onTap: () => Navigator.pop(ctx, 'edit')),
        ListTile(leading: const Icon(Icons.delete_outline, color: Colors.red), title: Text(isOwnMessage ? 'حذف الرسالة' : 'حذف الرسالة كمشرف'), onTap: () => Navigator.pop(ctx, 'delete')),
      ])),
    ),
  );
  if (action == 'edit') {
    if (!isOwnMessage) return;
    final controller = TextEditingController(text: (message.data()?['body'] ?? '').toString());
    final updated = await showDialog<String>(
      context: context,
      builder: (ctx) => Directionality(
        textDirection: TextDirection.rtl,
        child: AlertDialog(
          title: const Text('تعديل الرسالة'),
          content: TextField(controller: controller, autofocus: true, maxLines: 4, maxLength: 5000),
          actions: [
            TextButton(onPressed: () => Navigator.pop(ctx), child: const Text('إلغاء')),
            FilledButton(onPressed: () => Navigator.pop(ctx, controller.text.trim()), child: const Text('حفظ')),
          ],
        ),
      ),
    );
    controller.dispose();
    if (updated == null || updated.isEmpty) return;
    try {
      await message.reference.update({'body': updated, 'editedAt': FieldValue.serverTimestamp()});
    } catch (_) {
      if (context.mounted) ScaffoldMessenger.of(context).showSnackBar(const SnackBar(content: Text('تعذر تعديل الرسالة. تحقق من قواعد Firestore.')));
    }
  } else if (action == 'delete') {
    final confirm = await showDialog<bool>(
      context: context,
      builder: (ctx) => Directionality(
        textDirection: TextDirection.rtl,
        child: AlertDialog(
          title: const Text('حذف الرسالة؟'),
          content: const Text('سيتم حذف الرسالة من المحادثة.'),
          actions: [
            TextButton(onPressed: () => Navigator.pop(ctx, false), child: const Text('إلغاء')),
            FilledButton(onPressed: () => Navigator.pop(ctx, true), child: const Text('حذف')),
          ],
        ),
      ),
    );
    if (confirm != true) return;
    try {
      await message.reference.delete();
    } catch (_) {
      if (context.mounted) ScaffoldMessenger.of(context).showSnackBar(const SnackBar(content: Text('تعذر حذف الرسالة. تحقق من قواعد Firestore.')));
    }
  }
}

class GroupChatPage extends StatefulWidget {
  const GroupChatPage({super.key, required this.conversationId, required this.groupName, required this.myUid, required this.myName});
  final String conversationId, groupName, myUid, myName;
  @override
  State<GroupChatPage> createState() => _GroupChatPageState();
}

class _GroupChatPageState extends State<GroupChatPage> {
  final controller = TextEditingController();
  bool sending = false;
  late String currentGroupName;
  bool canModerate = false;
  @override
  void initState() {
    super.initState();
    currentGroupName = widget.groupName;
    _loadGroupPermissions();
  }
  DocumentReference<Map<String, dynamic>> get ref => FirebaseFirestore.instance.collection('conversations').doc(widget.conversationId);

  Future<void> _loadGroupPermissions() async {
    try {
      final snap = await ref.get();
      final data = snap.data() ?? <String, dynamic>{};
      final roles = Map<String, dynamic>.from(data['memberRoles'] ?? const <String, dynamic>{});
      final allowed = data['createdBy'] == widget.myUid || roles[widget.myUid] == 'owner' || roles[widget.myUid] == 'moderator';
      if (mounted) setState(() => canModerate = allowed);
    } catch (_) {}
  }


  Future<void> _manageGroup() async {
    try {
      final groupSnap = await ref.get();
      final groupData = groupSnap.data() ?? <String, dynamic>{};
      final currentRoles = Map<String, dynamic>.from(groupData['memberRoles'] ?? const <String, dynamic>{});
      final isOwner = groupData['createdBy'] == widget.myUid || currentRoles[widget.myUid] == 'owner';
      final isModerator = currentRoles[widget.myUid] == 'moderator';
      if (!isOwner && !isModerator) {
        if (mounted) ScaffoldMessenger.of(context).showSnackBar(const SnackBar(content: Text('إدارة المجموعة متاحة للمالك والمشرفين فقط.')));
        return;
      }
      final usersSnap = await FirebaseFirestore.instance.collection('publicProfiles').get();
      final people = usersSnap.docs;
      final selected = <String>{...List<String>.from(groupData['memberIds'] ?? const [])};
      final roles = currentRoles;
      final moderators = <String>{for (final entry in roles.entries) if (entry.value == 'moderator') entry.key};
      final nameController = TextEditingController(text: (groupData['groupName'] ?? currentGroupName).toString());
      final save = await showDialog<bool>(context: context, builder: (ctx) => StatefulBuilder(
        builder: (ctx, refresh) => Directionality(textDirection: TextDirection.rtl, child: AlertDialog(
          title: const Text('إدارة المجموعة'),
          content: SizedBox(width: 420, child: Column(mainAxisSize: MainAxisSize.min, children: [
            TextField(controller: nameController, enabled: isOwner,
              decoration: const InputDecoration(labelText: 'اسم المجموعة')),
            const SizedBox(height: 10),
            const Align(alignment: Alignment.centerRight, child: Text('الأعضاء')),
            SizedBox(height: 300, child: ListView(children: [
              for (final person in people)
                Column(children: [
                  CheckboxListTile(
                    value: selected.contains(person.id),
                    title: Text((person.data()['displayName'] ?? 'مستخدم').toString()),
                    onChanged: (person.id == widget.myUid || person.id == groupData['createdBy'] ||
                        (isModerator && roles[person.id] == 'moderator'))
                        ? null : (v) => refresh(() {
                      if (v == true) { selected.add(person.id); } else { selected.remove(person.id); moderators.remove(person.id); }
                    }),
                  ),
                  if (isOwner && selected.contains(person.id) && person.id != widget.myUid)
                    SwitchListTile(
                      dense: true,
                      contentPadding: const EdgeInsetsDirectional.only(start: 30, end: 8),
                      title: const Text('منح صلاحية مشرف'),
                      value: moderators.contains(person.id),
                      onChanged: (v) => refresh(() { if (v) { moderators.add(person.id); } else { moderators.remove(person.id); } }),
                    ),
                ]),
            ])),
          ])),
          actions: [
            TextButton(onPressed: () => Navigator.pop(ctx, false), child: const Text('إلغاء')),
            FilledButton(onPressed: selected.length < 2 || nameController.text.trim().isEmpty ? null : () => Navigator.pop(ctx, true), child: const Text('حفظ')),
          ],
        )),
      ));
      if (save != true) { nameController.dispose(); return; }
      final memberNames = <String, String>{};
      for (final person in people) {
        if (selected.contains(person.id)) memberNames[person.id] = (person.data()['displayName'] ?? 'مستخدم').toString();
      }
      memberNames[widget.myUid] = widget.myName;
      final updatedRoles = isOwner
          ? {for (final id in selected) id: id == widget.myUid ? 'owner' : moderators.contains(id) ? 'moderator' : 'member'}
          : roles;
      await ref.update({
        'groupName': isOwner ? nameController.text.trim() : currentGroupName,
        'memberIds': selected.toList(),
        'memberNames': memberNames,
        'memberRoles': updatedRoles,
        'updatedAt': FieldValue.serverTimestamp(),
      });
      if (isOwner && mounted) setState(() => currentGroupName = nameController.text.trim());
      nameController.dispose();
      if (mounted) ScaffoldMessenger.of(context).showSnackBar(const SnackBar(content: Text('تم تحديث المجموعة.')));
    } catch (_) {
      if (mounted) ScaffoldMessenger.of(context).showSnackBar(const SnackBar(content: Text('تعذرت إدارة المجموعة. تأكد من نشر قواعد Firestore المحدّثة.')));
    }
  }

  Future<void> send() async {
    final body = controller.text.trim();
    if (body.isEmpty || sending) return;
    setState(() => sending = true);
    controller.clear();
    try {
      final batch = FirebaseFirestore.instance.batch();
      final messageRef = ref.collection('messages').doc();
      batch.set(messageRef, {
        'senderId': widget.myUid, 'senderName': widget.myName,
        'body': body, 'createdAt': FieldValue.serverTimestamp(),
        'readBy': [widget.myUid], 'deliveredTo': [widget.myUid],
      });
      batch.update(ref, {'lastMessage': body, 'lastSenderId': widget.myUid, 'updatedAt': FieldValue.serverTimestamp()});
      await batch.commit();
      final groupData = (await ref.get()).data() ?? <String, dynamic>{};
      final members = List<String>.from(groupData['memberIds'] ?? const []);
      for (final recipient in members.where((id) => id != widget.myUid)) {
        await _createInAppNotification(
          actorId: widget.myUid, actorName: widget.myName,
          recipientId: recipient, type: 'message',
          body: 'أرسل رسالة في مجموعة ${currentGroupName}.',
        );
      }
    } catch (_) {
      controller.text = body;
      if (mounted) ScaffoldMessenger.of(context).showSnackBar(const SnackBar(content: Text('تعذر إرسال الرسالة. راجع قواعد Firestore.')));
    } finally { if (mounted) setState(() => sending = false); }
  }

  @override
  void dispose() { controller.dispose(); super.dispose(); }

  @override
  Widget build(BuildContext context) => Directionality(textDirection: TextDirection.rtl, child: Scaffold(
    backgroundColor: pageBg,
    appBar: AppBar(backgroundColor: Colors.white, title: Text(currentGroupName), actions: [IconButton(tooltip: 'إدارة المجموعة', onPressed: _manageGroup, icon: const Icon(Icons.group_add_outlined))]),
    body: Column(children: [
      Expanded(child: StreamBuilder<QuerySnapshot<Map<String, dynamic>>>(
        stream: ref.collection('messages').orderBy('createdAt').snapshots(),
        builder: (context, snap) {
          if (snap.hasError) return const Center(child: Text('تعذر تحميل رسائل المجموعة.'));
          if (!snap.hasData) return const Center(child: CircularProgressIndicator());
          final docs = snap.data!.docs;
          for (final d in docs) {
            final data = d.data();
            final readBy = List<String>.from(data['readBy'] ?? const []);
            if (data['senderId'] != widget.myUid && !readBy.contains(widget.myUid)) {
              d.reference.update({'readBy': FieldValue.arrayUnion([widget.myUid]), 'deliveredTo': FieldValue.arrayUnion([widget.myUid])}).catchError((_) {});
            }
          }
          if (docs.isEmpty) return const Center(child: Text('ابدأوا المحادثة برسالة 👋'));
          return ListView(padding: const EdgeInsets.all(12), children: [
            for (final d in docs)
              Align(
                alignment: d.data()['senderId'] == widget.myUid ? Alignment.centerRight : Alignment.centerLeft,
                child: GestureDetector(
                  onLongPress: (d.data()['senderId'] == widget.myUid || canModerate)
                      ? () => _showMessageActions(context, d, widget.myUid, canModerate: canModerate) : null,
                  child: Container(
                    constraints: BoxConstraints(maxWidth: MediaQuery.of(context).size.width * .78),
                    margin: const EdgeInsets.symmetric(vertical: 4), padding: const EdgeInsets.all(11),
                    decoration: BoxDecoration(color: d.data()['senderId'] == widget.myUid ? const Color(0xFFD9FDD3) : Colors.white, borderRadius: BorderRadius.circular(14)),
                    child: Column(crossAxisAlignment: CrossAxisAlignment.start, children: [
                      if (d.data()['senderId'] != widget.myUid) Text((d.data()['senderName'] ?? 'عضو').toString(), style: const TextStyle(fontSize: 11, fontWeight: FontWeight.bold, color: navy)),
                      Text((d.data()['body'] ?? '').toString()),
                      if (d.data()['editedAt'] != null) const Text('تم التعديل', style: TextStyle(fontSize: 10, color: Colors.black45)),
                      if (d.data()['senderId'] == widget.myUid)
                        Builder(builder: (context) {
                          final readCount = List<String>.from(d.data()['readBy'] ?? const []).where((id) => id != widget.myUid).length;
                          final deliveredCount = List<String>.from(d.data()['deliveredTo'] ?? const []).where((id) => id != widget.myUid).length;
                          return Text(
                            readCount > 0 ? 'قُرئت من $readCount' : deliveredCount > 0 ? 'وصلت إلى $deliveredCount' : 'تم الإرسال',
                            style: const TextStyle(fontSize: 10, color: Colors.black54),
                          );
                        }),
                    ]),
                  ),
                ),
              ),
          ]);
        },
      )),
      SafeArea(top: false, child: Container(color: Colors.white, padding: const EdgeInsets.all(8), child: Row(children: [
        Expanded(child: TextField(controller: controller, minLines: 1, maxLines: 4, decoration: const InputDecoration(hintText: 'اكتب رسالة...', border: OutlineInputBorder()))),
        IconButton(onPressed: sending ? null : send, icon: sending ? const CircularProgressIndicator() : const Icon(Icons.send, color: navy)),
      ]))),
    ]),
  ));
}

class ChatPage extends StatefulWidget {
  const ChatPage({
    super.key,
    required this.myUid,
    required this.myName,
    required this.otherUid,
    required this.otherName,
  });

  final String myUid;
  final String myName;
  final String otherUid;
  final String otherName;

  @override
  State<ChatPage> createState() => _ChatPageState();
}

class _ChatPageState extends State<ChatPage> {
  final TextEditingController _messageController = TextEditingController();
  bool _sending = false;
  late final String _conversationId;
  late final DocumentReference<Map<String, dynamic>> _conversationRef;

  @override
  void initState() {
    super.initState();
    final ids = [widget.myUid, widget.otherUid]..sort();
    _conversationId = ids.join('_');
    _conversationRef = FirebaseFirestore.instance
        .collection('conversations').doc(_conversationId);
    _ensureConversation();
  }

  Future<void> _ensureConversation() async {
    try {
      await _conversationRef.set({
        'memberIds': [widget.myUid, widget.otherUid]..sort(),
        'memberNames': {
          widget.myUid: widget.myName,
          widget.otherUid: widget.otherName,
        },
        'updatedAt': FieldValue.serverTimestamp(),
      }, SetOptions(merge: true));
    } catch (_) {
      if (mounted) {
        ScaffoldMessenger.of(context).showSnackBar(
          const SnackBar(content: Text('تعذر فتح المحادثة. تحقق من قواعد Firestore.')),
        );
      }
    }
  }

  Future<void> _sendMessage() async {
    final body = _messageController.text.trim();
    if (body.isEmpty || _sending) return;
    setState(() => _sending = true);
    _messageController.clear();
    try {
      final batch = FirebaseFirestore.instance.batch();
      batch.set(_conversationRef, {
        'memberIds': [widget.myUid, widget.otherUid]..sort(),
        'memberNames': {
          widget.myUid: widget.myName,
          widget.otherUid: widget.otherName,
        },
        'lastMessage': body,
        'lastSenderId': widget.myUid,
        'updatedAt': FieldValue.serverTimestamp(),
      }, SetOptions(merge: true));
      final messageRef = _conversationRef.collection('messages').doc();
      batch.set(messageRef, {
        'senderId': widget.myUid,
        'senderName': widget.myName,
        'body': body,
        'createdAt': FieldValue.serverTimestamp(),
        'readBy': [widget.myUid],
        'deliveredTo': [widget.myUid],
      });
      await batch.commit();
      await _createInAppNotification(
        actorId: widget.myUid, actorName: widget.myName,
        recipientId: widget.otherUid, type: 'message',
        body: 'أرسل إليك رسالة جديدة.',
      );
    } catch (_) {
      _messageController.text = body;
      if (mounted) {
        ScaffoldMessenger.of(context).showSnackBar(
          const SnackBar(content: Text('لم تُرسل الرسالة. تحقق من اتصال الإنترنت وقواعد Firestore.')),
        );
      }
    } finally {
      if (mounted) setState(() => _sending = false);
    }
  }

  @override
  void dispose() {
    _messageController.dispose();
    super.dispose();
  }

  @override
  Widget build(BuildContext context) {
    return Directionality(
      textDirection: TextDirection.rtl,
      child: Scaffold(
        backgroundColor: pageBg,
        appBar: AppBar(
          backgroundColor: Colors.white,
          title: Row(children: [
            const CircleAvatar(child: Icon(Icons.person)),
            const SizedBox(width: 10),
            Expanded(child: Text(widget.otherName,
                style: const TextStyle(fontSize: 17, fontWeight: FontWeight.bold))),
          ]),
        ),
        body: Column(children: [
          Expanded(
            child: StreamBuilder<QuerySnapshot<Map<String, dynamic>>>(
              stream: _conversationRef.collection('messages')
                  .orderBy('createdAt').snapshots(),
              builder: (context, snapshot) {
                if (snapshot.hasError) {
                  return const Center(child: Text('تعذر تحميل الرسائل. راجع قواعد Firestore.'));
                }
                if (!snapshot.hasData) {
                  return const Center(child: CircularProgressIndicator());
                }
                final messages = snapshot.data!.docs;
                for (final message in messages) {
                  final data = message.data();
                  final readBy = List<String>.from(data['readBy'] ?? const []);
                  if (data['senderId'] != widget.myUid && !readBy.contains(widget.myUid)) {
                    message.reference.update({
                      'readBy': FieldValue.arrayUnion([widget.myUid]),
                      'deliveredTo': FieldValue.arrayUnion([widget.myUid]),
                    }).catchError((_) {});
                  }
                }
                if (messages.isEmpty) {
                  return const Center(child: Text('ابدأ المحادثة برسالة ترحيب 👋'));
                }
                return ListView.builder(
                  padding: const EdgeInsets.all(12),
                  itemCount: messages.length,
                  itemBuilder: (context, index) {
                    final data = messages[index].data();
                    final mine = data['senderId'] == widget.myUid;
                    return Align(
                      alignment: mine ? Alignment.centerRight : Alignment.centerLeft,
                      child: GestureDetector(
                        onLongPress: mine ? () => _showMessageActions(context, messages[index], widget.myUid) : null,
                        child: Container(
                          constraints: BoxConstraints(
                            maxWidth: MediaQuery.of(context).size.width * .78,
                          ),
                          margin: const EdgeInsets.symmetric(vertical: 4),
                          padding: const EdgeInsets.symmetric(horizontal: 13, vertical: 9),
                          decoration: BoxDecoration(
                            color: mine ? const Color(0xFFD9FDD3) : Colors.white,
                            borderRadius: BorderRadius.circular(16),
                          ),
                          child: Column(crossAxisAlignment: CrossAxisAlignment.end, mainAxisSize: MainAxisSize.min, children: [
                            Text((data['body'] ?? '').toString(), style: const TextStyle(fontSize: 15, height: 1.4)),
                            if (data['editedAt'] != null) const Text('تم التعديل', style: TextStyle(fontSize: 10, color: Colors.black45)),
                            if (mine) Padding(
                              padding: const EdgeInsets.only(top: 3),
                              child: Text(
                                List<String>.from(data['readBy'] ?? const []).contains(widget.otherUid)
                                    ? 'قُرئت'
                                    : (List<String>.from(data['deliveredTo'] ?? const []).contains(widget.otherUid) ? 'تم الوصول' : 'تم الإرسال'),
                                style: const TextStyle(fontSize: 10, color: Colors.black54),
                              ),
                            ),
                          ]),
                        ),
                      ),
                    );
                  },
                );
              },
            ),
          ),
          SafeArea(
            top: false,
            child: Container(
              color: Colors.white,
              padding: const EdgeInsets.fromLTRB(10, 8, 10, 8),
              child: Row(children: [
                Expanded(
                  child: TextField(
                    controller: _messageController,
                    minLines: 1,
                    maxLines: 5,
                    textInputAction: TextInputAction.newline,
                    decoration: InputDecoration(
                      hintText: 'اكتب رسالة...',
                      filled: true,
                      fillColor: pageBg,
                      contentPadding: const EdgeInsets.symmetric(horizontal: 15, vertical: 10),
                      border: OutlineInputBorder(
                        borderRadius: BorderRadius.circular(24),
                        borderSide: BorderSide.none,
                      ),
                    ),
                  ),
                ),
                const SizedBox(width: 6),
                IconButton(
                  onPressed: _sending ? null : _sendMessage,
                  icon: _sending
                      ? const SizedBox(width: 20, height: 20,
                          child: CircularProgressIndicator(strokeWidth: 2))
                      : const Icon(Icons.send, color: navy),
                ),
              ]),
            ),
          ),
        ]),
      ),
    );
  }
}
