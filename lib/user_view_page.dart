import 'package:flutter/material.dart';
import 'package:cloud_firestore/cloud_firestore.dart';
import 'app_footer.dart';

class UserViewPage extends StatefulWidget {
  const UserViewPage({super.key});

  @override
  State<UserViewPage> createState() => _UserViewPageState();
}

class _UserViewPageState extends State<UserViewPage> {
  final FirebaseFirestore _db = FirebaseFirestore.instance;

  String? selectedArea;
  String? selectedRoom;

  final nameController = TextEditingController();
  String status = "Đang dùng";
  final checkerController = TextEditingController();

  // Giả sử role được lấy từ Firestore/Auth
  String role = "user"; // thay bằng giá trị thực tế: "user", "checker", "admin", "superadmin"

  Future<void> addDevice() async {
    if (selectedArea == null || selectedRoom == null) return;
    final name = nameController.text.trim();
    final checker = checkerController.text.trim();

    if (name.isEmpty) return;

    await _db
        .collection("areas")
        .doc(selectedArea)
        .collection("rooms")
        .doc(selectedRoom)
        .collection("devices")
        .add({
      "name": name,
      "status": status,
      "checker": checker,
      "checkedAt": DateTime.now().toIso8601String(),
      "updatedAt": DateTime.now().toIso8601String(),
    });

    nameController.clear();
    checkerController.clear();
    setState(() {
      status = "Đang dùng";
    });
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
      appBar: AppBar(title: const Text("Xem số lượng thiết bị")),
      body: Padding(
        padding: const EdgeInsets.all(16),
        child: Column(
          children: [
            // Dropdown chọn khu
            StreamBuilder<QuerySnapshot>(
              stream: _db.collection("areas").snapshots(),
              builder: (context, snapshot) {
                if (!snapshot.hasData) return const CircularProgressIndicator();
                final areas = snapshot.data!.docs.map((d) => d.id).toList();
                return DropdownButton<String>(
                  value: selectedArea,
                  hint: const Text("Chọn khu"),
                  isExpanded: true,
                  items: areas.map((a) => DropdownMenuItem(value: a, child: Text(a))).toList(),
                  onChanged: (val) => setState(() {
                    selectedArea = val;
                    selectedRoom = null;
                  }),
                );
              },
            ),
            const SizedBox(height: 16),

            // Dropdown chọn phòng
            if (selectedArea != null)
              StreamBuilder<QuerySnapshot>(
                stream: _db.collection("areas").doc(selectedArea).collection("rooms").snapshots(),
                builder: (context, snapshot) {
                  if (!snapshot.hasData) return const CircularProgressIndicator();
                  final rooms = snapshot.data!.docs.map((d) => d.id).toList();
                  return DropdownButton<String>(
                    value: selectedRoom,
                    hint: const Text("Chọn phòng"),
                    isExpanded: true,
                    items: rooms.map((r) => DropdownMenuItem(value: r, child: Text(r))).toList(),
                    onChanged: (val) => setState(() {
                      selectedRoom = val;
                    }),
                  );
                },
              ),
            const SizedBox(height: 16),

            // Danh sách thiết bị
            if (selectedArea != null && selectedRoom != null)
              Expanded(
                child: StreamBuilder<QuerySnapshot>(
                  stream: _db
                      .collection("areas")
                      .doc(selectedArea)
                      .collection("rooms")
                      .doc(selectedRoom)
                      .collection("devices")
                      .snapshots(),
                  builder: (context, snapshot) {
                    if (!snapshot.hasData) return const CircularProgressIndicator();
                    final devices = snapshot.data!.docs.map((d) => d.data() as Map<String, dynamic>).toList();

                    final total = devices.length;
                    final using = devices.where((d) => d['status'] == "Đang dùng").length;
                    final broken = devices.where((d) => d['status'] == "Hư").length;
                    final other = devices.where((d) => d['status'] == "Khác").length;

                    return ListView(
                      children: [
                        Card(
                          child: ListTile(
                            title: Text("Phòng $selectedRoom"),
                            subtitle: Column(
                              crossAxisAlignment: CrossAxisAlignment.start,
                              children: [
                                Text("Tổng số thiết bị: $total"),
                                Text("Đang dùng: $using"),
                                Text("Hư: $broken"),
                                Text("Khác: $other"),
                              ],
                            ),
                          ),
                        ),
                        ...devices.map((d) => Card(
                              child: ListTile(
                                leading: const Icon(Icons.devices),
                                title: Text(d['name'] ?? ""),
                                subtitle: Text("Người kiểm tra: ${d['checker'] ?? ''}"),
                                trailing: Text(
                                  d['status'] ?? "",
                                  style: TextStyle(
                                    color: d['status'] == "Đang dùng"
                                        ? Colors.green
                                        : d['status'] == "Hư"
                                            ? Colors.red
                                            : Colors.orange,
                                  ),
                                ),
                              ),
                            )),
                      ],
                    );
                  },
                ),
              ),
          ],
        ),
      ),

      // Chỉ hiển thị nút thêm thiết bị cho checker/admin/superadmin
      floatingActionButton: 
        (role == "checker" || role == "admin" || role == "superadmin")
          ? FloatingActionButton(
              onPressed: (selectedArea == null || selectedRoom == null)
                  ? null
                  : () {
                      showDialog(
                        context: context,
                        builder: (_) => AlertDialog(
                          title: const Text("Thêm thiết bị mới"),
                          content: SingleChildScrollView(
                            child: Column(
                              children: [
                                TextField(
                                  controller: nameController,
                                  decoration: const InputDecoration(labelText: "Tên thiết bị"),
                                ),
                                DropdownButton<String>(
                                  value: status,
                                  isExpanded: true,
                                  items: ["Đang dùng", "Hư", "Khác"]
                                      .map((s) => DropdownMenuItem(value: s, child: Text(s)))
                                      .toList(),
                                  onChanged: (val) => setState(() => status = val!),
                                ),
                                TextField(
                                  controller: checkerController,
                                  decoration: const InputDecoration(labelText: "Người kiểm tra"),
                                ),
                              ],
                            ),
                          ),
                          actions: [
                            TextButton(
                              onPressed: () => Navigator.pop(context),
                              child: const Text("Hủy"),
                            ),
                            ElevatedButton(
                              onPressed: () async {
                                await addDevice();
                                Navigator.pop(context);
                              },
                              child: const Text("Lưu"),
                            ),
                          ],
                        ),
                      );
                    },
              child: const Icon(Icons.add),
            )
          : null, // user thường không thấy nút
      bottomNavigationBar: const AppFooter(),
    );
  }
}
