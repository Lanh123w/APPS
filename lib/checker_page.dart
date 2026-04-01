import 'package:flutter/material.dart';
import 'package:cloud_firestore/cloud_firestore.dart';
import 'app_footer.dart';

PreferredSizeWidget _buildAppBar(String titleText) {
  return AppBar(
    title: Row(
      mainAxisAlignment: MainAxisAlignment.spaceBetween,
      children: [
        Image.asset('assets/Logo.jpeg', height: 60),
        Text(
          "",
          style: const TextStyle(fontSize: 20, fontWeight: FontWeight.bold),
        ),
      ],
    ),
    centerTitle: false,
  );
}

class CheckerPage extends StatefulWidget {
  final String username; // ✅ truyền username từ HomePage
  const CheckerPage({super.key, required this.username});

  @override
  State<CheckerPage> createState() => _CheckerPageState();
}

class _CheckerPageState extends State<CheckerPage> {
  String? selectedArea;
  String? selectedRoom;
  String? selectedDeviceId;
  String selectedStatus = "Đang dùng";
  final checkerController = TextEditingController();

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
      checkerController.text = data["fullName"] ?? widget.username;
    } else {
      checkerController.text = widget.username;
    }
  }

  Future<void> updateDevice() async {
    if (selectedArea == null || selectedRoom == null || selectedDeviceId == null) return;

    final now = DateTime.now().toIso8601String();

    await _db
        .collection("areas")
        .doc(selectedArea)
        .collection("rooms")
        .doc(selectedRoom)
        .collection("devices")
        .doc(selectedDeviceId)
        .update({
      "status": selectedStatus,
      "checker": checkerController.text.trim(),
      "checkedAt": now,   // ✅ thêm để khớp với báo cáo
      "updatedAt": now,
    });

    if (!mounted) return;
    ScaffoldMessenger.of(context).showSnackBar(
      const SnackBar(content: Text("Cập nhật thiết bị thành công")),
    );
  }

  @override
  void dispose() {
    checkerController.dispose();
    super.dispose();
  }

  @override
  Widget build(BuildContext context) {
    return Scaffold(
      appBar: _buildAppBar("Cập nhật tình trạng thiết bị"),
      body: SingleChildScrollView(
        padding: const EdgeInsets.all(16),
        child: Column(crossAxisAlignment: CrossAxisAlignment.start, children: [
          // Chọn khu
          Card(
            elevation: 3,
            child: Padding(
              padding: const EdgeInsets.all(12),
              child: Column(
                crossAxisAlignment: CrossAxisAlignment.start,
                children: [
                  const Text("Chọn khu", style: TextStyle(fontWeight: FontWeight.bold)),
                  StreamBuilder<QuerySnapshot>(
                    stream: _db.collection("areas").snapshots(),
                    builder: (context, snapshot) {
                      if (!snapshot.hasData) return const CircularProgressIndicator();
                      final areas = snapshot.data!.docs.map((d) => d.id).toList();
                      return DropdownButton<String>(
                        value: (selectedArea != null && areas.contains(selectedArea)) ? selectedArea : null,
                        hint: const Text("Chọn khu"),
                        isExpanded: true,
                        items: areas.map((a) => DropdownMenuItem(value: a, child: Text(a))).toList(),
                        onChanged: (val) => setState(() {
                          selectedArea = val;
                          selectedRoom = null;
                          selectedDeviceId = null;
                        }),
                      );
                    },
                  ),
                ],
              ),
            ),
          ),
          const SizedBox(height: 20),

          // Chọn phòng
          if (selectedArea != null)
            Card(
              elevation: 3,
              child: Padding(
                padding: const EdgeInsets.all(12),
                child: Column(
                  crossAxisAlignment: CrossAxisAlignment.start,
                  children: [
                    const Text("Chọn phòng", style: TextStyle(fontWeight: FontWeight.bold)),
                    StreamBuilder<QuerySnapshot>(
                      stream: _db.collection("areas").doc(selectedArea).collection("rooms").snapshots(),
                      builder: (context, snapshot) {
                        if (!snapshot.hasData) return const CircularProgressIndicator();
                        final rooms = snapshot.data!.docs.map((d) => d.id).toList();
                        return DropdownButton<String>(
                          value: (selectedRoom != null && rooms.contains(selectedRoom)) ? selectedRoom : null,
                          hint: const Text("Chọn phòng"),
                          isExpanded: true,
                          items: rooms.map((r) => DropdownMenuItem(value: r, child: Text(r))).toList(),
                          onChanged: (val) => setState(() {
                            selectedRoom = val;
                            selectedDeviceId = null;
                          }),
                        );
                      },
                    ),
                  ],
                ),
              ),
            ),
          const SizedBox(height: 20),

          // Chọn thiết bị
          if (selectedRoom != null)
            Card(
              elevation: 3,
              child: Padding(
                padding: const EdgeInsets.all(12),
                child: Column(
                  crossAxisAlignment: CrossAxisAlignment.start,
                  children: [
                    const Text("Chọn thiết bị", style: TextStyle(fontWeight: FontWeight.bold)),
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
                        return DropdownButton<String>(
                          value: (selectedDeviceId != null &&
                                  devices.any((d) => d.id == selectedDeviceId))
                              ? selectedDeviceId
                              : null,
                          hint: const Text("Chọn thiết bị"),
                          isExpanded: true,
                          items: devices
                              .map((d) => DropdownMenuItem(value: d.id, child: Text(d['name'])))
                              .toList(),
                          onChanged: (val) => setState(() => selectedDeviceId = val),
                        );
                      },
                    ),
                  ],
                ),
              ),
            ),
          const SizedBox(height: 20),

          // Cập nhật trạng thái
          if (selectedDeviceId != null)
            Card(
              elevation: 3,
              child: Padding(
                padding: const EdgeInsets.all(12),
                child: Column(
                  crossAxisAlignment: CrossAxisAlignment.start,
                  children: [
                    const Text("Cập nhật trạng thái", style: TextStyle(fontWeight: FontWeight.bold)),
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
                      readOnly: true, // ✅ tự động lấy từ profile, không cho sửa tay
                      decoration: const InputDecoration(labelText: "Tên người kiểm tra"),
                    ),
                    const SizedBox(height: 10),
                    ElevatedButton(onPressed: updateDevice, child: const Text("Cập nhật")),
                    const SizedBox(height: 20),

                    // Hiển thị thông tin thiết bị sau khi cập nhật
                    StreamBuilder<DocumentSnapshot>(
                      stream: _db
                          .collection("areas")
                          .doc(selectedArea)
                          .collection("rooms")
                          .doc(selectedRoom)
                          .collection("devices")
                          .doc(selectedDeviceId)
                          .snapshots(),
                      builder: (context, snapshot) {
                        if (!snapshot.hasData) return const SizedBox.shrink();
                        final data = snapshot.data!.data() as Map<String, dynamic>;
                        return Column(
                          crossAxisAlignment: CrossAxisAlignment.start,
                          children: [
                            Text("Thông tin thiết bị:", style: const TextStyle(fontWeight: FontWeight.bold)),
                            Text("Tên: ${data['name']}"),
                            Text("Trạng thái: ${data['status']}"),
                            Text("Người kiểm tra: ${data['checker']}"),
                            Text("Ngày kiểm tra: ${data['checkedAt']}"), // ✅ khớp với báo cáo
                          ],
                        );
                      },
                    ),
                  ],
                ),
              ),
            ),
        ]),
      ),
      bottomNavigationBar: const AppFooter(),
    );
  }
}
