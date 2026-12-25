import 'package:cloud_firestore/cloud_firestore.dart';
import 'package:flutter/material.dart';

const _auditNavy = Color(0xFF123E31);

class AdminAuditPage extends StatelessWidget {
  const AdminAuditPage({super.key});

  String _actionLabel(String action) => switch (action) {
    'admin_created' => 'إضافة مشرف',
    'admin_updated' => 'تحديث صلاحية مشرف',
    'admin_removed' => 'إزالة مشرف',
    'user_suspended' => 'إيقاف حساب',
    'user_reactivated' => 'إعادة تفعيل حساب',
    _ => action,
  };

  String _date(dynamic value) {
    if (value is! Timestamp) return 'وقت غير متاح';
    final d = value.toDate().toLocal();
    return '${d.day}/${d.month}/${d.year}  ${d.hour.toString().padLeft(2, '0')}:${d.minute.toString().padLeft(2, '0')}';
  }

  @override
  Widget build(BuildContext context) => Directionality(
    textDirection: TextDirection.rtl,
    child: Scaffold(
      backgroundColor: const Color(0xFFF0F2F5),
      appBar: AppBar(title: const Text('سجل الإجراءات الإدارية')),
      body: StreamBuilder<QuerySnapshot<Map<String, dynamic>>>(
        stream: FirebaseFirestore.instance
            .collection('adminAudit')
            .orderBy('createdAt', descending: true)
            .limit(100)
            .snapshots(),
        builder: (context, snapshot) {
          if (snapshot.hasError) {
            return const Center(child: Padding(
              padding: EdgeInsets.all(24),
              child: Text('تعذر تحميل السجل. هذه الصفحة متاحة لمالك التطبيق فقط، وتحتاج إلى نشر قواعد Firestore الحالية.'),
            ));
          }
          if (!snapshot.hasData) return const Center(child: CircularProgressIndicator());
          final events = snapshot.data!.docs;
          if (events.isEmpty) return const Center(child: Text('لا توجد إجراءات إدارية مسجلة بعد.'));
          return ListView.separated(
            padding: const EdgeInsets.all(12),
            itemCount: events.length,
            separatorBuilder: (_, __) => const SizedBox(height: 6),
            itemBuilder: (context, index) {
              final data = events[index].data();
              final action = (data['action'] ?? 'unknown').toString();
              return Card(
                color: Colors.white,
                child: ListTile(
                  leading: const CircleAvatar(
                    backgroundColor: Color(0xFFE5EFEA),
                    child: Icon(Icons.history, color: _auditNavy),
                  ),
                  title: Text(_actionLabel(action), style: const TextStyle(fontWeight: FontWeight.w700)),
                  subtitle: Padding(
                    padding: const EdgeInsets.only(top: 6),
                    child: Column(
                      crossAxisAlignment: CrossAxisAlignment.start,
                      children: [
                        Text('المنفّذ: ${data['actorId'] ?? 'غير معروف'}'),
                        if ((data['targetId'] ?? '').toString().isNotEmpty)
                          Text('الحساب المستهدف: ${data['targetId']}'),
                        Text(_date(data['createdAt'])),
                      ],
                    ),
                  ),
                  isThreeLine: true,
                ),
              );
            },
          );
        },
      ),
    ),
  );
}
