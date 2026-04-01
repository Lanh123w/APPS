import 'package:flutter/material.dart';
import 'package:cloud_firestore/cloud_firestore.dart';
import 'app_footer.dart';

class ManageCampusPage extends StatefulWidget {
  final String username;
  const ManageCampusPage({super.key, required this.username});

  @override
  State<ManageCampusPage> createState() => _ManageCampusPageState();
}

class _ManageCampusPageState extends State<ManageCampusPage> {
  final areaCtrl = TextEditingController();
  final roomCtrl = TextEditingController();
  final deviceCtrl = TextEditingController();

  String? selectedArea, selectedRoom;
  String status = "Đang dùng";
  String? checkerName;

  final FirebaseFirestore _db = FirebaseFirestore.instance;

  @override
  void initState() {
    super.initState();
    _loadCheckerName();
  }

  Future<void> _loadCheckerName() async {
    final snapshot = await _db
        .collection("accounts")
        .where("username", isEqualTo: widget.username)
        .limit(1)
        .get();

    if (snapshot.docs.isNotEmpty) {
      final data = snapshot.docs.first.data();
      setState(() {
        checkerName = data["fullName"] ?? widget.username;
      });
    } else {
      setState(() {
        checkerName = widget.username;
      });
    }
  }

  Future<void> addArea() async {
    final area = areaCtrl.text.trim();
    if (area.isEmpty) return;
    await _db.collection("areas").doc(area).set({
      "createdAt": DateTime.now().toIso8601String(),
    });
    setState(() {
      selectedArea = area;
      selectedRoom = null;
    });
    areaCtrl.clear();
  }

  Future<void> deleteArea(String areaId) async {
    await _db.collection("areas").doc(areaId).delete();
    if (selectedArea == areaId) {
      setState(() {
        selectedArea = null;
        selectedRoom = null;
      });
    }
  }

  Future<void> addRoom() async {
    final room = roomCtrl.text.trim();
    if (selectedArea == null || room.isEmpty) return;
    await _db.collection("areas").doc(selectedArea!).collection("rooms").doc(room).set({
      "createdAt": DateTime.now().toIso8601String(),
    });
    setState(() {
      selectedRoom = room;
    });
    roomCtrl.clear();
  }

  Future<void> addDevice() async {
    final name = deviceCtrl.text.trim();
    if (selectedRoom == null || name.isEmpty) return;
    await _db
        .collection("areas")
        .doc(selectedArea!)
        .collection("rooms")
        .doc(selectedRoom!)
        .collection("devices")
        .add({
      "name": name,
      "status": status,
      "checker": checkerName ?? "Không rõ",
      "checkedAt": DateTime.now().toIso8601String(),
      "updatedAt": DateTime.now().toIso8601String(),
    });
    deviceCtrl.clear();
  }

  Future<void> deleteDevice(String id) async {
    await _db
        .collection("areas")
        .doc(selectedArea!)
        .collection("rooms")
        .doc(selectedRoom!)
        .collection("devices")
        .doc(id)
        .delete();
  }

  @override
  void dispose() {
    areaCtrl.dispose();
    roomCtrl.dispose();
    deviceCtrl.dispose();
    super.dispose();
  }

  @override
  Widget build(BuildContext context) {
    return Scaffold(
      appBar: AppBar(title: const Text("Quản lý khu/phòng/thiết bị")),
      body: SingleChildScrollView(
        padding: const EdgeInsets.all(16),
        child: Column(crossAxisAlignment: CrossAxisAlignment.start, children: [
          _buildAddSection("Thêm khu", areaCtrl, addArea),
          const SizedBox(height: 20),

          // Danh sách khu + dropdown chọn khu
          StreamBuilder<QuerySnapshot>(
            stream: _db.collection("areas").snapshots(),
            builder: (context, snapshot) {
              if (!snapshot.hasData) return const CircularProgressIndicator();
              final areas = snapshot.data!.docs.map((d) => d.id).toList();

              // đảm bảo selectedArea hợp lệ
              if (selectedArea != null && !areas.contains(selectedArea)) {
                WidgetsBinding.instance.addPostFrameCallback((_) {
                  setState(() {
                    selectedArea = areas.isNotEmpty ? areas.first : null;
                    selectedRoom = null;
                  });
                });
              }

              if (selectedArea == null && areas.isNotEmpty) {
                WidgetsBinding.instance.addPostFrameCallback((_) {
                  setState(() {
                    selectedArea = areas.first;
                  });
                });
              }

              return Column(
                children: [
                  ...areas.map((areaId) => ListTile(
                        title: Text("Khu: $areaId"),
                        trailing: IconButton(
                          icon: const Icon(Icons.delete, color: Colors.red),
                          onPressed: () => deleteArea(areaId),
                        ),
                      )),
                  _buildDropdownSection("Thêm phòng", selectedArea, areas, (val) {
                    setState(() {
                      selectedArea = val;
                      selectedRoom = null;
                    });
                  }, roomCtrl, addRoom),
                ],
              );
            },
          ),
          const SizedBox(height: 20),

          // Dropdown chọn phòng
          if (selectedArea != null)
            StreamBuilder<QuerySnapshot>(
              stream: _db.collection("areas").doc(selectedArea).collection("rooms").snapshots(),
              builder: (context, snapshot) {
                if (!snapshot.hasData) return const CircularProgressIndicator();
                final rooms = snapshot.data!.docs.map((d) => d.id).toList();

                if (selectedRoom != null && !rooms.contains(selectedRoom)) {
                  WidgetsBinding.instance.addPostFrameCallback((_) {
                    setState(() {
                      selectedRoom = rooms.isNotEmpty ? rooms.first : null;
                    });
                  });
                }

                if (selectedRoom == null && rooms.isNotEmpty) {
                  WidgetsBinding.instance.addPostFrameCallback((_) {
                    setState(() {
                      selectedRoom = rooms.first;
                    });
                  });
                }

                return _buildDropdownSection("Thêm thiết bị", selectedRoom, rooms, (val) {
                  setState(() => selectedRoom = val);
                }, deviceCtrl, addDevice, extra: [
                  DropdownButton<String>(
                    value: status,
                    isExpanded: true,
                    items: ["Đang dùng", "Hư", "Khác"]
                        .map((s) => DropdownMenuItem(value: s, child: Text(s)))
                        .toList(),
                    onChanged: (val) => setState(() => status = val!),
                  ),
                  Text("Người kiểm tra: ${checkerName ?? ''}"),
                ]);
              },
            ),

          const SizedBox(height: 20),

          // Danh sách thiết bị
          if (selectedArea != null && selectedRoom != null)
            StreamBuilder<QuerySnapshot>(
              stream: _db
                  .collection("areas")
                  .doc(selectedArea)
                  .collection("rooms")
                  .doc(selectedRoom)
                  .collection("devices")
                  .snapshots(),
              builder: (context, snapshot) {
                if (!snapshot.hasData) return const CircularProgressIndicator();
                final devices = snapshot.data!.docs;
                if (devices.isEmpty) return const Text("Chưa có thiết bị nào");
                return Column(
                  crossAxisAlignment: CrossAxisAlignment.start,
                  children: [
                    Text("Danh sách thiết bị trong phòng $selectedRoom:",
                        style: const TextStyle(fontWeight: FontWeight.bold)),
                    ...devices.map((d) {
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
                          title: Text("${data['name']}"),
                          subtitle: Text(
                            "Trạng thái: ${data['status']}\n"
                            "Kiểm tra: ${data['checker']}\n"
                            "Ngày kiểm tra: ${data['checkedAt'] ?? ''}",
                          ),
                          isThreeLine: true,
                          trailing: IconButton(
                            icon: const Icon(Icons.delete, color: Colors.grey),
                            onPressed: () => deleteDevice(d.id),
                          ),
                        ),
                      );
                    }),
                  ],
                );
              },
            ),
        ]),
      ),
      bottomNavigationBar: const AppFooter(),
    );
  }

  // ====== Widgets tái sử dụng ======
  Widget _buildAddSection(String title, TextEditingController ctrl, VoidCallback onAdd) {
    return Card(
      elevation: 3,
      child: Padding(
        padding: const EdgeInsets.all(12),
        child: Row(
          children: [
            Expanded(
              child: TextField(
                controller: ctrl,
                decoration: InputDecoration(labelText: "Tên ${title.split(" ").last}"),
              ),
            ),
            const SizedBox(width: 10),
            ElevatedButton(onPressed: onAdd, child: const Text("Thêm")),
          ],
        ),
      ),
    );
  }

    Widget _buildDropdownSection(
    String title,
    String? selected,
    List<String> items,
    void Function(String?) onChanged,
    TextEditingController ctrl,
    VoidCallback onAdd, {
    List<Widget> extra = const [],
  }) {
    return Card(
      elevation: 3,
      child: Padding(
        padding: const EdgeInsets.all(12),
        child: Column(
          crossAxisAlignment: CrossAxisAlignment.start,
          children: [
            Text(title, style: const TextStyle(fontWeight: FontWeight.bold)),
            DropdownButton<String>(
              value: (selected != null && items.contains(selected)) ? selected : null,
              hint: Text("Chọn ${title.split(" ").last}"),
              isExpanded: true,
              items: items
                  .map((i) => DropdownMenuItem(value: i, child: Text(i)))
                  .toList(),
              onChanged: onChanged,
            ),
            Row(
              children: [
                Expanded(
                  child: TextField(
                    controller: ctrl,
                    decoration: InputDecoration(
                      labelText: "Tên ${title.split(" ").last}",
                    ),
                  ),
                ),
                const SizedBox(width: 10),
                ElevatedButton(
                  onPressed: onAdd,
                  child: const Text("Thêm"),
                ),
              ],
            ),
            ...extra,
          ],
        ),
      ),
    );
  }
}
