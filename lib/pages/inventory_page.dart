import 'package:flutter/material.dart';
import 'package:cloud_firestore/cloud_firestore.dart';
import '../app_footer.dart';

class InventoryPage extends StatefulWidget {
  const InventoryPage({super.key});

  @override
  State<InventoryPage> createState() => _InventoryPageState();
}

class _InventoryPageState extends State<InventoryPage> {
  final FirebaseFirestore _db = FirebaseFirestore.instance;
  final typeCtrl = TextEditingController();
  final qtyCtrl = TextEditingController();
  String selectedStatus = "Đang dùng";

  // ====== Các hàm xử lý ======

  Future<void> addInventory() async {
    final type = typeCtrl.text.trim();
    final qty = int.tryParse(qtyCtrl.text.trim()) ?? 0;
    if (type.isEmpty || qty <= 0) return;

    await _db.collection("inventory").doc(type).set({
      "total": FieldValue.increment(qty),
      "status": selectedStatus,
      "updatedAt": DateTime.now().toIso8601String(),
    }, SetOptions(merge: true));

    // lưu lịch sử nhập kho
    await _db.collection("inventory").doc(type).collection("history").add({
      "action": "import",
      "qty": qty,
      "status": selectedStatus,
      "timestamp": DateTime.now().toIso8601String(),
    });

    typeCtrl.clear();
    qtyCtrl.clear();
    setState(() => selectedStatus = "Đang dùng");
  }

  Future<void> deleteInventory(String id) async {
    await _db.collection("inventory").doc(id).delete();
  }

  Future<void> updateInventory(String id, int newQty, String newStatus) async {
    await _db.collection("inventory").doc(id).update({
      "total": newQty,
      "status": newStatus,
      "updatedAt": DateTime.now().toIso8601String(),
    });

    await _db.collection("inventory").doc(id).collection("history").add({
      "action": "update",
      "qty": newQty,
      "status": newStatus,
      "timestamp": DateTime.now().toIso8601String(),
    });
  }

  Future<void> exportInventory(String id, int qty, String status) async {
    await _db.collection("inventory").doc(id).update({
      "total": FieldValue.increment(-qty),
      "status": status,
      "updatedAt": DateTime.now().toIso8601String(),
    });

    await _db.collection("inventory").doc(id).collection("history").add({
      "action": "export",
      "qty": qty,
      "status": status,
      "timestamp": DateTime.now().toIso8601String(),
    });
  }

  // ====== Giao diện ======

  @override
  Widget build(BuildContext context) {
    return Scaffold(
      appBar: AppBar(title: const Text("Quản lý tồn kho thiết bị")),
      body: Padding(
        padding: const EdgeInsets.all(16),
        child: Column(children: [
          TextField(
            controller: typeCtrl,
            decoration: const InputDecoration(labelText: "Loại thiết bị"),
          ),
          TextField(
            controller: qtyCtrl,
            decoration: const InputDecoration(labelText: "Số lượng"),
            keyboardType: TextInputType.number,
          ),
          DropdownButton<String>(
            value: selectedStatus,
            isExpanded: true,
            items: ["Đang dùng","Mới", "Đã qua sử dụng", "Hư", "Khác"]
                .map((s) => DropdownMenuItem(value: s, child: Text(s)))
                .toList(),
            onChanged: (val) => setState(() => selectedStatus = val!),
          ),
          const SizedBox(height: 12),
          ElevatedButton(
              onPressed: addInventory, child: const Text("Thêm vào kho")),
          const SizedBox(height: 20),
          Expanded(
            child: StreamBuilder<QuerySnapshot>(
              stream: _db.collection("inventory").snapshots(),
              builder: (context, snapshot) {
                if (!snapshot.hasData) {
                  return const Center(child: CircularProgressIndicator());
                }
                final docs = snapshot.data!.docs;
                if (docs.isEmpty) {
                  return const Center(child: Text("Chưa có thiết bị nào trong kho"));
                }
                return ListView(
                  children: docs.map((d) {
                    final data = d.data() as Map<String, dynamic>;
                    final currentQty = data['total'] ?? 0;
                    final status = data['status'] ?? "Chưa rõ";
                    final updatedAt = data['updatedAt'] ?? "";

                    return Card(
                      child: ExpansionTile(
                        title: Text(d.id),
                        subtitle: Text(
                            "Số lượng: $currentQty\nTrạng thái: $status\nCập nhật: $updatedAt"),
                        trailing: PopupMenuButton<String>(
                          onSelected: (value) async {
                            if (value == "delete") {
                              await deleteInventory(d.id);
                            } else if (value == "edit") {
                              final editCtrl =
                                  TextEditingController(text: "$currentQty");
                              String editStatus = status;
                              await showDialog(
                                context: context,
                                builder: (_) => AlertDialog(
                                  title: Text("Sửa thông tin: ${d.id}"),
                                  content: Column(
                                    mainAxisSize: MainAxisSize.min,
                                    children: [
                                      TextField(
                                        controller: editCtrl,
                                        keyboardType: TextInputType.number,
                                        decoration: const InputDecoration(
                                            labelText: "Số lượng mới"),
                                      ),
                                      DropdownButton<String>(
                                        value: editStatus,
                                        isExpanded: true,
                                        items: ["Đang dùng","Mới", "Đã qua sử dụng", "Hư", "Khác"]
                                            .map((s) => DropdownMenuItem(
                                                value: s, child: Text(s)))
                                            .toList(),
                                        onChanged: (val) =>
                                            editStatus = val ?? editStatus,
                                      ),
                                    ],
                                  ),
                                  actions: [
                                    TextButton(
                                        onPressed: () =>
                                            Navigator.pop(context),
                                        child: const Text("Huỷ")),
                                    ElevatedButton(
                                      onPressed: () async {
                                        final newQty = int.tryParse(
                                                editCtrl.text.trim()) ??
                                            currentQty;
                                        await updateInventory(
                                            d.id, newQty, editStatus);
                                        Navigator.pop(context);
                                      },
                                      child: const Text("Lưu"),
                                    ),
                                  ],
                                ),
                              );
                            } else if (value == "export") {
                              final exportCtrl = TextEditingController();
                              String exportStatus = status;
                              await showDialog(
                                context: context,
                                builder: (_) => AlertDialog(
                                  title: Text("Xuất kho: ${d.id}"),
                                  content: Column(
                                    mainAxisSize: MainAxisSize.min,
                                    children: [
                                      TextField(
                                        controller: exportCtrl,
                                        keyboardType: TextInputType.number,
                                        decoration: const InputDecoration(
                                            labelText: "Số lượng xuất"),
                                      ),
                                      DropdownButton<String>(
                                        value: exportStatus,
                                        isExpanded: true,
                                        items: ["Đang dùng","Mới", "Đã qua sử dụng", "Hư", "Khác"]
                                            .map((s) => DropdownMenuItem(
                                                value: s, child: Text(s)))
                                            .toList(),
                                        onChanged: (val) =>
                                            exportStatus = val ?? exportStatus,
                                      ),
                                    ],
                                  ),
                                  actions: [
                                    TextButton(
                                        onPressed: () =>
                                            Navigator.pop(context),
                                        child: const Text("Huỷ")),
                                    ElevatedButton(
                                      onPressed: () async {
                                        final qty = int.tryParse(
                                                exportCtrl.text.trim()) ??
                                            0;
                                        if (qty > 0 && qty <= currentQty) {
                                          await exportInventory(
                                              d.id, qty, exportStatus);
                                        }
                                        Navigator.pop(context);
                                      },
                                      child: const Text("Xuất"),
                                    ),
                                  ],
                                ),
                              );
                            }
                          },
                          itemBuilder: (_) => [
                            const PopupMenuItem(
                                value: "edit", child: Text("Sửa")),
                            const PopupMenuItem(
                                value: "export", child: Text("Xuất kho")),
                            const PopupMenuItem(
                                value: "delete", child: Text("Xoá")),
                          ],
                        ),
                        children: [
                          StreamBuilder<QuerySnapshot>(
                            stream: _db
                                .collection("inventory")
                                .doc(d.id)
                                .collection("history")
                                .orderBy("timestamp", descending: true)
                                .snapshots(),
                            builder: (context, historySnap) {
                              if (!historySnap.hasData) {
                                return const Padding(
                                  padding: EdgeInsets.all(8),
                                  child: Text("Đang tải lịch sử..."),
                                );
                              }
                              final historyDocs = historySnap.data!.docs;
                              if (historyDocs.isEmpty) {
                                return const Padding(
                                  padding: EdgeInsets.all(8),
                                  child: Text("Chưa có lịch sử nhập/xuất"),
                                );
                              }
                              return Column(
                                children: historyDocs.map((h) {
                                  final hdata =
                                      h.data() as Map<String, dynamic>;
                                                                    return ListTile(
                                    title: Text(
                                        "Hành động: ${hdata['action']} - SL: ${hdata['qty']} - Trạng thái: ${hdata['status']}"),
                                    subtitle: Text(
                                        "Thời gian: ${hdata['timestamp']}"),
                                  );
                                }).toList(),
                              );
                            },
                          ),
                        ],
                      ),
                    );
                  }).toList(),
                );
              },
            ),
          ),
        ]),
      ),
      bottomNavigationBar: const AppFooter(),
    );
  }
}
