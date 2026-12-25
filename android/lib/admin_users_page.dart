import 'package:cloud_firestore/cloud_firestore.dart';
import 'package:flutter/material.dart';

class AdminUsersPage extends StatefulWidget {
  const AdminUsersPage({super.key, required this.actorId});
  final String actorId;
  @override
  State<AdminUsersPage> createState() => _AdminUsersPageState();
}

class _AdminUsersPageState extends State<AdminUsersPage> {
  final _search = TextEditingController();
  bool _saving = false;
  @override
  void dispose() { _search.dispose(); super.dispose(); }

  Future<void> _setSuspended(QueryDocumentSnapshot<Map<String, dynamic>> user, bool suspend) async {
    if (_saving || user.id == widget.actorId) return;
    if (suspend) {
      final reasonController = TextEditingController();
      final reason = await showDialog<String>(
        context: context,
        builder: (dialogContext) => Directionality(
          textDirection: TextDirection.rtl,
          child: AlertDialog(
            title: const Text('إيقاف الحساب'),
            content: TextField(controller: reasonController, autofocus: true, maxLength: 300, maxLines: 3,
              decoration: const InputDecoration(labelText: 'سبب الإيقاف')),
            actions: [
              TextButton(onPressed: () => Navigator.pop(dialogContext), child: const Text('إلغاء')),
              FilledButton(onPressed: () {
                final value = reasonController.text.trim();
                if (value.isNotEmpty) Navigator.pop(dialogContext, value);
              }, child: const Text('إيقاف الحساب')),
            ],
          ),
        ),
      );
      reasonController.dispose();
      if (reason == null || !mounted) return;
      await _saveStatus(user, true, reason);
    } else {
      final confirmed = await showDialog<bool>(
        context: context,
        builder: (dialogContext) => Directionality(
          textDirection: TextDirection.rtl,
          child: AlertDialog(
            title: const Text('إعادة تفعيل الحساب'),
            content: Text('هل تريد إعادة تفعيل الحساب ${user.id}؟'),
            actions: [
              TextButton(onPressed: () => Navigator.pop(dialogContext, false), child: const Text('إلغاء')),
              FilledButton(onPressed: () => Navigator.pop(dialogContext, true), child: const Text('إعادة التفعيل')),
            ],
          ),
        ),
      );
      if (confirmed == true && mounted) await _saveStatus(user, false, '');
    }
  }

  Future<void> _saveStatus(QueryDocumentSnapshot<Map<String, dynamic>> user, bool suspended, String reason) async {
    setState(() => _saving = true);
    final db = FirebaseFirestore.instance;
    final audit = db.collection('adminAudit').doc();
    final batch = db.batch();
    batch.update(user.reference, {
      'isSuspended': suspended,
      'suspensionReason': reason,
      'suspendedAt': suspended ? FieldValue.serverTimestamp() : null,
      'suspendedBy': widget.actorId,
      'updatedAt': FieldValue.serverTimestamp(),
    });
    batch.set(audit, {
      'actorId': widget.actorId,
      'targetId': user.id,
      'action': suspended ? 'user_suspended' : 'user_reactivated',
      'createdAt': FieldValue.serverTimestamp(),
    });
    try {
      await batch.commit();
      if (mounted) ScaffoldMessenger.of(context).showSnackBar(SnackBar(
        content: Text(suspended ? 'تم إيقاف الحساب وتسجيل العملية.' : 'تمت إعادة تفعيل الحساب.'),
      ));
    } catch (_) {
      if (mounted) ScaffoldMessenger.of(context).showSnackBar(
        const SnackBar(content: Text('تعذر تحديث الحساب. تأكد من نشر قواعد Firestore الجديدة.')),
      );
    } finally {
      if (mounted) setState(() => _saving = false);
    }
  }

  @override
  Widget build(BuildContext context) => Directionality(
    textDirection: TextDirection.rtl,
    child: Scaffold(
      backgroundColor: const Color(0xFFF0F2F5),
      appBar: AppBar(title: const Text('إدارة المستخدمين')),
      body: Column(children: [
        Padding(padding: const EdgeInsets.all(12), child: TextField(
          controller: _search, onChanged: (_) => setState(() {}),
          decoration: const InputDecoration(prefixIcon: Icon(Icons.search), hintText: 'ابحث بالاسم أو UID',
            border: OutlineInputBorder(), filled: true, fillColor: Colors.white),
        )),
        Expanded(child: StreamBuilder<QuerySnapshot<Map<String, dynamic>>>(
          stream: FirebaseFirestore.instance.collection('users').limit(300).snapshots(),
          builder: (context, snapshot) {
            if (snapshot.hasError) return const Center(child: Text('تعذر تحميل المستخدمين. تحقق من قواعد Firestore.'));
            if (!snapshot.hasData) return const Center(child: CircularProgressIndicator());
            final term = _search.text.trim().toLowerCase();
            final users = snapshot.data!.docs.where((doc) {
              final data = doc.data();
              final name = (data['displayName'] ?? data['nickname'] ?? '').toString().toLowerCase();
              return term.isEmpty || name.contains(term) || doc.id.toLowerCase().contains(term);
            }).toList()..sort((a, b) => (a.data()['displayName'] ?? '').toString().compareTo((b.data()['displayName'] ?? '').toString()));
            if (users.isEmpty) return const Center(child: Text('لا توجد حسابات مطابقة.'));
            return ListView.builder(
              padding: const EdgeInsets.fromLTRB(12, 0, 12, 16), itemCount: users.length,
              itemBuilder: (context, index) {
                final user = users[index], data = user.data();
                final suspended = data['isSuspended'] == true;
                final name = (data['displayName'] ?? data['nickname'] ?? 'مستخدم ZUNO').toString();
                return Card(color: Colors.white, child: ListTile(
                  leading: CircleAvatar(
                    backgroundColor: suspended ? Colors.red.shade100 : const Color(0xFFE2EEE8),
                    child: Icon(suspended ? Icons.person_off_outlined : Icons.person_outline,
                      color: suspended ? Colors.red : const Color(0xFF123E31)),
                  ),
                  title: Text(name, maxLines: 1, overflow: TextOverflow.ellipsis),
                  subtitle: SelectableText(user.id, textDirection: TextDirection.ltr),
                  trailing: user.id == widget.actorId ? const Chip(label: Text('حسابك')) :
                    TextButton(onPressed: _saving ? null : () => _setSuspended(user, !suspended),
                      child: Text(suspended ? 'إعادة التفعيل' : 'إيقاف')),
                ));
              },
            );
          },
        )),
      ]),
    ),
  );
}
