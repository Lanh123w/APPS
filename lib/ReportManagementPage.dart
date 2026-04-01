import 'package:flutter/material.dart';
import 'package:cloud_firestore/cloud_firestore.dart';
import 'app_footer.dart';
class ReportManagementPage extends StatefulWidget {
  final String role;
  const ReportManagementPage({super.key, required this.role});

  @override
  State<ReportManagementPage> createState() => _ReportManagementPageState();
}

class _ReportManagementPageState extends State<ReportManagementPage> {
  final _db = FirebaseFirestore.instance;

  bool get isAdmin => widget.role == "admin" || widget.role == "superadmin";
  bool get isChecker => widget.role == "checker";

  Future<void> _updateStatus(String id, String newStatus) async {
    try {
      await _db.collection("reports").doc(id).update({
        "status": newStatus,
        "updatedAt": Timestamp.fromDate(DateTime.now()),
      });
      ScaffoldMessenger.of(context).showSnackBar(
        SnackBar(content: Text("Đã cập nhật trạng thái: $newStatus")),
      );
    } catch (e) {
      ScaffoldMessenger.of(context).showSnackBar(
        SnackBar(content: Text("Lỗi cập nhật: $e")),
      );
    }
  }

  Future<void> _editReport(DocumentSnapshot doc) async {
    final data = doc.data() as Map<String, dynamic>;
    final descCtrl = TextEditingController(text: data['description'] ?? '');
    final reporterId = data['reporterId'] ?? '';

    await showDialog(
      context: context,
      builder: (_) => AlertDialog(
        title: const Text("Sửa báo cáo hỏng"),
        content: TextField(
          controller: descCtrl,
          decoration: const InputDecoration(labelText: "Mô tả tình trạng hỏng"),
        ),
        actions: [
          TextButton(onPressed: () => Navigator.pop(context), child: const Text("Huỷ")),
          ElevatedButton(
            onPressed: () async {
              // Lấy tên từ hồ sơ trong collection 'accounts'
              String fullName = '';
              if (reporterId != '') {
                final userDoc = await _db.collection('accounts').doc(reporterId).get();
                final userData = userDoc.data();
                fullName = userData?['fullName'] ?? '';
              }

              await _db.collection("reports").doc(doc.id).update({
                "description": descCtrl.text.trim(),
                "reporterName": fullName,
                "updatedAt": Timestamp.fromDate(DateTime.now()),
              });

              Navigator.pop(context);
              ScaffoldMessenger.of(context).showSnackBar(
                const SnackBar(content: Text("Đã cập nhật báo cáo")),
              );
            },
            child: const Text("Lưu"),
          ),
        ],
      ),
    );
  }

  Future<void> _deleteReport(DocumentSnapshot doc) async {
    final ok = await showDialog<bool>(
      context: context,
      builder: (_) => AlertDialog(
        title: const Text("Xác nhận xoá"),
        content: const Text("Bạn có chắc muốn xoá báo cáo này?"),
        actions: [
          TextButton(onPressed: () => Navigator.pop(context, false), child: const Text("Huỷ")),
          TextButton(onPressed: () => Navigator.pop(context, true), child: const Text("Xoá")),
        ],
      ),
    );
    if (ok == true) {
      await _db.collection("reports").doc(doc.id).delete();
      ScaffoldMessenger.of(context).showSnackBar(
        const SnackBar(content: Text("Đã xoá báo cáo")),
      );
    }
  }

  @override
  Widget build(BuildContext context) {
    if (widget.role == "user") {
      return const Scaffold(
        body: Center(child: Text("Bạn không có quyền truy cập trang này")),
      );
    }

    return Scaffold(
      appBar: AppBar(title: const Text("Quản lý báo hỏng thiết bị")),
      body: StreamBuilder<QuerySnapshot>(
        stream: _db.collection("reports").orderBy("createdAt", descending: true).snapshots(),
        builder: (context, snapshot) {
          if (snapshot.hasError) return Center(child: Text("Lỗi: ${snapshot.error}"));
          if (!snapshot.hasData) return const Center(child: CircularProgressIndicator());

          final reports = snapshot.data!.docs;
          if (reports.isEmpty) {
            return const Center(child: Text("Chưa có báo cáo hỏng nào"));
          }

          return ListView.builder(
            itemCount: reports.length,
            itemBuilder: (context, i) {
              final doc = reports[i];
              final data = doc.data() as Map<String, dynamic>;

              return Card(
                margin: const EdgeInsets.all(8),
                elevation: 3,
                child: Padding(
                  padding: const EdgeInsets.all(12),
                  child: Column(
                    crossAxisAlignment: CrossAxisAlignment.start,
                    children: [
                      Text("Thiết bị: ${data['deviceName'] ?? '-'}",
                          style: const TextStyle(fontWeight: FontWeight.bold)),
                      Text("Người báo: ${data['reporterName']} "),
                      Text("Mô tả: ${data['description']}"),
                      Text("Trạng thái: ${data['status']}"),
                      Text("Ngày báo: ${(data['createdAt'] as Timestamp).toDate()}"),
                      const SizedBox(height: 8),
                      Row(
                        children: [
                          ElevatedButton(
                            onPressed: () => _updateStatus(doc.id, "checking"),
                            child: const Text("Đang kiểm tra"),
                          ),
                          const SizedBox(width: 8),
                          ElevatedButton(
                            onPressed: () => _updateStatus(doc.id, "resolved"),
                            style: ElevatedButton.styleFrom(backgroundColor: Colors.green),
                            child: const Text("Đã xử lý"),
                          ),
                          if (isAdmin) ...[
                            const SizedBox(width: 8),
                            ElevatedButton.icon(
                              icon: const Icon(Icons.edit),
                              label: const Text("Sửa"),
                              onPressed: () => _editReport(doc),
                            ),
                            const SizedBox(width: 8),
                            ElevatedButton.icon(
                              icon: const Icon(Icons.delete),
                              label: const Text("Xoá"),
                              style: ElevatedButton.styleFrom(backgroundColor: Colors.red),
                              onPressed: () => _deleteReport(doc),
                            ),
                          ],
                        ],
                      ),
                    ],
                  ),
                ),
              );
            },
          );
        },
      ),
      bottomNavigationBar: const AppFooter(),
    );
  }
}
