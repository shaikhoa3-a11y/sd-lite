import 'package:cloud_firestore/cloud_firestore.dart';
import 'package:flutter/material.dart';

const _adminNavy = Color(0xFF123E31);

class AdminManagementPage extends StatefulWidget {
  const AdminManagementPage({super.key, required this.actorId});
  final String actorId;

  @override
  State<AdminManagementPage> createState() => _AdminManagementPageState();
}

class _AdminManagementPageState extends State<AdminManagementPage> {
  final _uidController = TextEditingController();
  bool _saving = false;

  @override
  void dispose() {
    _uidController.dispose();
    super.dispose();
  }

  Future<void> _addAdmin() async {
    final targetId = _uidController.text.trim();
    if (_saving || targetId.isEmpty || targetId == widget.actorId) return;
    setState(() => _saving = true);
    final db = FirebaseFirestore.instance;
    final adminRef = db.collection('admins').doc(targetId);
    final auditRef = db.collection('adminAudit').doc();
    try {
      final existing = await adminRef.get();
      if (existing.exists) {
        if (mounted) _message('هذا الحساب لديه صلاحية إدارية بالفعل.');
        return;
      }
      final batch = db.batch();
      batch.set(adminRef, {
        'uid': targetId,
        'role': 'admin',
        'createdAt': FieldValue.serverTimestamp(),
        'createdBy': widget.actorId,
      });
      batch.set(auditRef, {
        'actorId': widget.actorId,
        'targetId': targetId,
        'action': 'admin_created',
        'createdAt': FieldValue.serverTimestamp(),
      });
      await batch.commit();
      _uidController.clear();
      if (mounted) _message('تمت إضافة المشرف وتسجيل العملية.');
    } catch (_) {
      if (mounted) _message('تعذرت الإضافة. تأكد من أنك المالك الأول وأن قواعد Firestore المنشورة تسمح بذلك.');
    } finally {
      if (mounted) setState(() => _saving = false);
    }
  }

  Future<void> _removeAdmin(QueryDocumentSnapshot<Map<String, dynamic>> doc) async {
    final data = doc.data();
    if (_saving || data['role'] == 'super_admin') return;
    final confirmed = await showDialog<bool>(
      context: context,
      builder: (dialogContext) => Directionality(
        textDirection: TextDirection.rtl,
        child: AlertDialog(
          title: const Text('إزالة صلاحية المشرف؟'),
          content: Text('سيتم إزالة صلاحية الحساب ${doc.id}. لا يمكن التراجع عن ذلك من داخل التطبيق.'),
          actions: [
            TextButton(onPressed: () => Navigator.pop(dialogContext, false), child: const Text('إلغاء')),
            FilledButton(onPressed: () => Navigator.pop(dialogContext, true), child: const Text('إزالة الصلاحية')),
          ],
        ),
      ),
    );
    if (confirmed != true || !mounted) return;
    setState(() => _saving = true);
    final db = FirebaseFirestore.instance;
    final auditRef = db.collection('adminAudit').doc();
    try {
      final batch = db.batch();
      batch.set(auditRef, {
        'actorId': widget.actorId,
        'targetId': doc.id,
        'action': 'admin_removed',
        'createdAt': FieldValue.serverTimestamp(),
      });
      batch.delete(doc.reference);
      await batch.commit();
      if (mounted) _message('تمت إزالة صلاحية المشرف وتسجيل العملية.');
    } catch (_) {
      if (mounted) _message('تعذرت إزالة الصلاحية. تحقق من صلاحيات المالك وقواعد Firestore.');
    } finally {
      if (mounted) setState(() => _saving = false);
    }
  }

  void _message(String value) {
    ScaffoldMessenger.of(context).showSnackBar(SnackBar(content: Text(value)));
  }

  @override
  Widget build(BuildContext context) => Directionality(
    textDirection: TextDirection.rtl,
    child: Scaffold(
      backgroundColor: const Color(0xFFF0F2F5),
      appBar: AppBar(title: const Text('إدارة المشرفين')),
      body: ListView(
        padding: const EdgeInsets.all(16),
        children: [
          const Card(
            child: Padding(
              padding: EdgeInsets.all(14),
              child: Text(
                'هذه الصفحة متاحة للمالك فقط. أضف معرّف UID لحساب موجود، ولا تطلب أو تشارك كلمة مرور أي مستخدم.',
                style: TextStyle(height: 1.5),
              ),
            ),
          ),
          TextField(
            controller: _uidController,
            textDirection: TextDirection.ltr,
            decoration: const InputDecoration(
              labelText: 'UID حساب المستخدم',
              hintText: 'الصق معرّف Firebase Authentication',
              border: OutlineInputBorder(),
            ),
          ),
          const SizedBox(height: 10),
          FilledButton.icon(
            onPressed: _saving ? null : _addAdmin,
            icon: const Icon(Icons.person_add_alt_1),
            label: Text(_saving ? 'جارٍ الحفظ...' : 'إضافة مشرف'),
          ),
          const SizedBox(height: 20),
          const Text('المشرفون الحاليون', style: TextStyle(fontSize: 18, fontWeight: FontWeight.bold)),
          const SizedBox(height: 8),
          StreamBuilder<QuerySnapshot<Map<String, dynamic>>>(
            stream: FirebaseFirestore.instance.collection('admins').snapshots(),
            builder: (context, snapshot) {
              if (snapshot.hasError) return const Text('تعذر تحميل قائمة المشرفين. تأكد من نشر قواعد المالك.');
              if (!snapshot.hasData) return const Center(child: CircularProgressIndicator());
              final docs = [...snapshot.data!.docs]..sort((a, b) => a.id.compareTo(b.id));
              if (docs.isEmpty) return const Text('لا يوجد مشرفون مسجلون.');
              return Column(
                children: [
                  for (final doc in docs)
                    Card(
                      child: ListTile(
                        leading: Icon(
                          doc.data()['role'] == 'super_admin' ? Icons.verified_user : Icons.admin_panel_settings,
                          color: _adminNavy,
                        ),
                        title: Text(doc.data()['role'] == 'super_admin' ? 'مالك التطبيق' : 'مشرف'),
                        subtitle: SelectableText(doc.id, textDirection: TextDirection.ltr),
                        trailing: doc.data()['role'] == 'super_admin'
                          ? const Chip(label: Text('محمي'))
                          : IconButton(
                              tooltip: 'إزالة صلاحية المشرف',
                              onPressed: _saving ? null : () => _removeAdmin(doc),
                              icon: const Icon(Icons.person_remove_alt_1, color: Colors.red),
                            ),
                      ),
                    ),
                ],
              );
            },
          ),
        ],
      ),
    ),
  );
}
