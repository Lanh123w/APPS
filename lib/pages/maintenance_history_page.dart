import 'package:flutter/material.dart';
import 'package:cloud_firestore/cloud_firestore.dart';
import '../app_footer.dart';

class MaintenanceHistoryPage extends StatefulWidget {
  const MaintenanceHistoryPage({super.key});

  @override
  State<MaintenanceHistoryPage> createState() => _MaintenanceHistoryPageState();
}

class _MaintenanceHistoryPageState extends State<MaintenanceHistoryPage> {
  final FirebaseFirestore _db = FirebaseFirestore.instance;

  @override
  Widget build(BuildContext context) {
    return Scaffold(
      appBar: AppBar(title: const Text("Lịch sử bảo trì thiết bị")),
      body: StreamBuilder<QuerySnapshot>(
        stream: _db.collection("maintenance").orderBy("nextCheck").snapshots(),
        builder: (context, snapshot) {
          if (!snapshot.hasData) {
            return const Center(child: CircularProgressIndicator());
          }
          final schedules = snapshot.data!.docs;
          if (schedules.isEmpty) {
            return const Center(child: Text("Chưa có lịch bảo trì nào"));
          }

          return ListView(
            padding: const EdgeInsets.all(16),
            children: schedules.map((doc) {
              final data = doc.data() as Map<String, dynamic>;
              final deviceId = data['deviceId'] ?? "";
              final note = data['note'] ?? "";
              final nextCheck = data['nextCheck'] ?? "";
              final createdAt = data['createdAt'] ?? "";
              final updatedAt = data['updatedAt'] ?? "";

              // Xác định trạng thái: đã hoàn thành hay sắp tới
              String status;
              final nextDate = DateTime.tryParse(nextCheck);
              if (nextDate != null && nextDate.isBefore(DateTime.now())) {
                status = "Đã hoàn thành";
              } else {
                status = "Sắp tới";
              }

              return Card(
                child: ListTile(
                  leading: Icon(
                    status == "Đã hoàn thành"
                        ? Icons.check_circle
                        : Icons.schedule,
                    color: status == "Đã hoàn thành"
                        ? Colors.green
                        : Colors.orange,
                  ),
                  title: Text("Thiết bị: $deviceId"),
                  subtitle: Text(
                    "Ngày bảo trì: $nextCheck\n"
                    "Trạng thái: $status\n"
                    "Ghi chú: $note\n"
                    "Tạo lúc: $createdAt\n"
                    "${updatedAt.isNotEmpty ? "Cập nhật: $updatedAt" : ""}",
                  ),
                  isThreeLine: true,
                ),
              );
            }).toList(),
          );
        },
      ),
      bottomNavigationBar: const AppFooter(),
    );
  }
}
