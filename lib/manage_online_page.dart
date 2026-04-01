import 'package:flutter/material.dart';
import 'package:cloud_firestore/cloud_firestore.dart';
import 'app_footer.dart';
class ManageOnlinePage extends StatelessWidget {
  const ManageOnlinePage({super.key});

  String formatTimeAgo(DateTime lastSeen) {
    final diff = DateTime.now().difference(lastSeen);

    if (diff.inSeconds < 60) {
      return "${diff.inSeconds} giây trước";
    } else if (diff.inMinutes < 60) {
      return "${diff.inMinutes} phút trước";
    } else if (diff.inHours < 24) {
      return "${diff.inHours} giờ trước";
    } else {
      return "${diff.inDays} ngày trước";
    }
  }

  @override
  Widget build(BuildContext context) {
    final db = FirebaseFirestore.instance;

    return Scaffold(
      appBar: AppBar(title: const Text("Quản lý trạng thái online")),
      body: StreamBuilder<QuerySnapshot>(
        stream: db.collection("accounts").snapshots(),
        builder: (context, snapshot) {
          if (!snapshot.hasData) {
            return const Center(child: CircularProgressIndicator());
          }

          final accounts = snapshot.data!.docs;

          if (accounts.isEmpty) {
            return const Center(child: Text("Chưa có tài khoản nào"));
          }

          return ListView(
            children: accounts.map((acc) {
              final data = acc.data() as Map<String, dynamic>;
              final username = data['username'] ?? "unknown";
              final isOnline = data['isOnline'] == true;
              final lastSeen = data['lastSeen'] != null
                  ? (data['lastSeen'] as Timestamp).toDate()
                  : null;

              return Card(
                child: ListTile(
                  leading: CircleAvatar(
                    child: Text(username[0].toUpperCase()),
                  ),
                  title: Text(username),
                  subtitle: isOnline
                      ? const Text("Trạng thái: Online")
                      : Text(
                          "Trạng thái: Offline\n"
                          "Lần cuối: ${lastSeen != null ? formatTimeAgo(lastSeen) : "Không rõ"}",
                        ),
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
