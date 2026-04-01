import 'package:flutter/material.dart';
import 'package:cloud_firestore/cloud_firestore.dart';
import 'app_footer.dart';


class ManageFacilitiesPage extends StatefulWidget {
  final String areaId; // truyền areaId vào
  final String roomId; // truyền roomId vào
  const ManageFacilitiesPage({super.key, required this.areaId, required this.roomId});

  @override
  State<ManageFacilitiesPage> createState() => _ManageFacilitiesPageState();
}

class _ManageFacilitiesPageState extends State<ManageFacilitiesPage> {
  final nameController = TextEditingController();
  String selectedStatus = "Đang dùng";
  final checkerController = TextEditingController();

  final FirebaseFirestore _db = FirebaseFirestore.instance;

  Future<void> addDevice() async {
    if (nameController.text.isEmpty) return;

    await _db
        .collection("areas")
        .doc(widget.areaId)
        .collection("rooms")
        .doc(widget.roomId)
        .collection("devices")
        .add({
      "name": nameController.text.trim(),
      "status": selectedStatus,
      "checker": checkerController.text.trim(),
      "checkedAt": DateTime.now().toIso8601String(),
      "updatedAt": DateTime.now().toIso8601String(),
    });

    nameController.clear();
    checkerController.clear();
    setState(() {
      selectedStatus = "Đang dùng";
    });
  }

  Future<void> deleteDevice(String id) async {
    await _db
        .collection("areas")
        .doc(widget.areaId)
        .collection("rooms")
        .doc(widget.roomId)
        .collection("devices")
        .doc(id)
        .delete();
  }

  @override
  void dispose() {
    nameController.dispose();
    checkerController.dispose();
    super.dispose();
  }

  @override
  Widget build(BuildContext context) {
    return Scaffold(
      appBar: AppBar(title: Text("Quản lý thiết bị - ${widget.roomId}")),
      body: Padding(
        padding: const EdgeInsets.all(16),
        child: Column(
          children: [
            // Form nhập thiết bị
            Card(
              elevation: 3,
              child: Padding(
                padding: const EdgeInsets.all(12),
                child: Column(
                  children: [
                    TextField(
                      controller: nameController,
                      decoration: const InputDecoration(
                        labelText: "Tên thiết bị",
                        prefixIcon: Icon(Icons.devices),
                      ),
                    ),
                    DropdownButton<String>(
                      value: selectedStatus,
                      isExpanded: true,
                      items: const [
                        DropdownMenuItem(value: "Đang dùng", child: Text("Đang dùng")),
                        DropdownMenuItem(value: "Hư", child: Text("Hư")),
                        DropdownMenuItem(value: "Khác", child: Text("Khác")),
                      ],
                      onChanged: (val) => setState(() => selectedStatus = val!),
                    ),
                    TextField(
                      controller: checkerController,
                      decoration: const InputDecoration(
                        labelText: "Người kiểm tra",
                        prefixIcon: Icon(Icons.person),
                      ),
                    ),
                    const SizedBox(height: 10),
                    ElevatedButton.icon(
                      onPressed: addDevice,
                      icon: const Icon(Icons.add),
                      label: const Text("Thêm thiết bị"),
                      style: ElevatedButton.styleFrom(
                        backgroundColor: Colors.blue,
                        foregroundColor: Colors.white,
                      ),
                    ),
                  ],
                ),
              ),
            ),
            const SizedBox(height: 10),

            // Danh sách thiết bị
            Expanded(
              child: StreamBuilder<QuerySnapshot>(
                stream: _db
                    .collection("areas")
                    .doc(widget.areaId)
                    .collection("rooms")
                    .doc(widget.roomId)
                    .collection("devices")
                    .orderBy("updatedAt", descending: true)
                    .snapshots(),
                builder: (context, snapshot) {
                  if (snapshot.hasError) {
                    return const Center(child: Text("Lỗi khi tải dữ liệu"));
                  }

                  if (snapshot.connectionState == ConnectionState.waiting) {
                    return const Center(child: CircularProgressIndicator());
                  }

                  final devices = snapshot.data?.docs ?? [];

                  if (devices.isEmpty) {
                    return const Center(child: Text("Chưa có thiết bị nào"));
                  }

                  return ListView.builder(
                    itemCount: devices.length,
                    itemBuilder: (context, index) {
                      final d = devices[index];
                      final data = d.data() as Map<String, dynamic>;

                      Color statusColor;
                      switch (data['status']) {
                        case "Đang dùng":
                          statusColor = Colors.green;
                          break;
                        case "Hư":
                          statusColor = Colors.red;
                          break;
                        default:
                          statusColor = Colors.orange;
                      }

                      return Card(
                        child: ListTile(
                          leading: Icon(Icons.devices, color: statusColor),
                          title: Text(data['name'] ?? ""),
                          subtitle: Text(
                            "Trạng thái: ${data['status'] ?? ''}\n"
                            "Người kiểm tra: ${data['checker'] ?? ''}\n"
                            "Ngày kiểm tra: ${data['checkedAt'] ?? ''}",
                          ),
                          isThreeLine: true,
                          trailing: IconButton(
                            icon: const Icon(Icons.delete, color: Colors.grey),
                            onPressed: () => deleteDevice(d.id),
                          ),
                        ),
                      );
                    },
                  );
                },
              ),
            ),
          ],
        ),
      ),
      bottomNavigationBar: const AppFooter(),
    );
  }
}
