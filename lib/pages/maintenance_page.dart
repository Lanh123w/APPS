import 'package:flutter/material.dart';
import 'package:cloud_firestore/cloud_firestore.dart';
import '../app_footer.dart';
import 'maintenance_history_page.dart';

class MaintenancePage extends StatefulWidget {
  const MaintenancePage({super.key});

  @override
  State<MaintenancePage> createState() => _MaintenancePageState();
}

class _MaintenancePageState extends State<MaintenancePage> {
  final FirebaseFirestore _db = FirebaseFirestore.instance;
  final noteCtrl = TextEditingController();
  DateTime? nextDate;

  String? selectedArea;
  String? selectedRoom;

  Future<void> addSchedule(String deviceId) async {
    if (nextDate == null || selectedArea == null || selectedRoom == null) return;
    await _db.collection("maintenance").add({
      "deviceId": deviceId,
      "note": noteCtrl.text.trim(),
      "area": selectedArea ?? "",
      "room": selectedRoom ?? "",
      "nextCheck": nextDate!.toIso8601String(),
      "createdAt": DateTime.now().toIso8601String(),
    });
    noteCtrl.clear();
    setState(() {
      nextDate = null;
      selectedArea = null;
      selectedRoom = null;
    });
  }

  Future<void> deleteSchedule(String id) async {
    await _db.collection("maintenance").doc(id).delete();
  }

  Future<void> updateSchedule(
      String id, String note, DateTime nextCheck, String area, String room) async {
    await _db.collection("maintenance").doc(id).update({
      "note": note,
      "area": area,
      "room": room,
      "nextCheck": nextCheck.toIso8601String(),
      "updatedAt": DateTime.now().toIso8601String(),
    });
  }

  @override
  Widget build(BuildContext context) {
    return Scaffold(
      appBar: AppBar(title: const Text("Lịch bảo trì thiết bị")),
      body: Padding(
        padding: const EdgeInsets.all(16),
        child: Column(children: [
          TextField(
            controller: noteCtrl,
            decoration: const InputDecoration(labelText: "Ghi chú bảo trì"),
          ),
          const SizedBox(height: 12),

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
                items: areas
                    .map((a) => DropdownMenuItem(value: a, child: Text(a)))
                    .toList(),
                onChanged: (val) => setState(() {
                  selectedArea = val;
                  selectedRoom = null;
                }),
              );
            },
          ),
          const SizedBox(height: 12),

          // Dropdown chọn phòng theo khu
          if (selectedArea != null)
            StreamBuilder<QuerySnapshot>(
              stream: _db
                  .collection("areas")
                  .doc(selectedArea)
                  .collection("rooms")
                  .snapshots(),
              builder: (context, snapshot) {
                if (!snapshot.hasData) return const CircularProgressIndicator();
                final rooms = snapshot.data!.docs.map((d) => d.id).toList();
                return DropdownButton<String>(
                  value: selectedRoom,
                  hint: const Text("Chọn phòng"),
                  isExpanded: true,
                  items: rooms
                      .map((r) => DropdownMenuItem(value: r, child: Text(r)))
                      .toList(),
                  onChanged: (val) => setState(() => selectedRoom = val),
                );
              },
            ),
          const SizedBox(height: 12),

          ElevatedButton(
            onPressed: () async {
              final picked = await showDatePicker(
                context: context,
                initialDate: DateTime.now().add(const Duration(days: 30)),
                firstDate: DateTime.now(),
                lastDate: DateTime.now().add(const Duration(days: 365)),
              );
              if (picked != null) setState(() => nextDate = picked);
            },
            child: Text(nextDate == null
                ? "Chọn ngày bảo trì"
                : "Ngày đã chọn: ${nextDate!.toLocal()}"),
          ),
          const SizedBox(height: 12),
          ElevatedButton(
            onPressed: () => addSchedule("demoDeviceId"),
            child: const Text("Lên lịch"),
          ),
          const SizedBox(height: 20),
          ElevatedButton(
            onPressed: () {
              Navigator.push(
                context,
                MaterialPageRoute(
                    builder: (_) => const MaintenanceHistoryPage()),
              );
            },
            child: const Text("Xem lịch sử bảo trì"),
          ),
          const SizedBox(height: 20),

          // Danh sách lịch bảo trì
          Expanded(
            child: StreamBuilder<QuerySnapshot>(
              stream:
                  _db.collection("maintenance").orderBy("nextCheck").snapshots(),
              builder: (context, snapshot) {
                if (!snapshot.hasData) {
                  return const Center(child: CircularProgressIndicator());
                }
                final schedules = snapshot.data!.docs;
                if (schedules.isEmpty) {
                  return const Center(child: Text("Chưa có lịch bảo trì nào"));
                }
                return ListView(
                  children: schedules.map((doc) {
                    final data = doc.data() as Map<String, dynamic>;
                    final note = data['note'] ?? "";
                    final nextCheck = data['nextCheck'] ?? "";
                    final deviceId = data['deviceId'] ?? "";
                    final area = data['area'] ?? "";
                    final room = data['room'] ?? "";

                    return Card(
                      child: ListTile(
                        title: Text("Thiết bị: $deviceId"),
                        subtitle: Text(
                            "Khu: $area\nPhòng: $room\nNgày bảo trì: $nextCheck\nGhi chú: $note"),
                        isThreeLine: true,
                        trailing: PopupMenuButton<String>(
                          onSelected: (value) async {
                            if (value == "delete") {
                              await deleteSchedule(doc.id);
                            } else if (value == "edit") {
                              final editNoteCtrl =
                                  TextEditingController(text: note);
                              DateTime? editDate =
                                  DateTime.tryParse(nextCheck);
                              String? editArea = area.isEmpty ? null : area;
                              String? editRoom = room.isEmpty ? null : room;
                              await showDialog(
                                context: context,
                                builder: (_) => AlertDialog(
                                  title: const Text("Sửa lịch bảo trì"),
                                  content: Column(
                                    mainAxisSize: MainAxisSize.min,
                                    children: [
                                      TextField(
                                        controller: editNoteCtrl,
                                        decoration: const InputDecoration(
                                            labelText: "Ghi chú"),
                                      ),
                                      const SizedBox(height: 12),
                                      ElevatedButton(
                                        onPressed: () async {
                                          final picked = await showDatePicker(
                                            context: context,
                                            initialDate:
                                                editDate ?? DateTime.now(),
                                            firstDate: DateTime.now(),
                                            lastDate: DateTime.now()
                                                .add(const Duration(days: 365)),
                                          );
                                          if (picked != null) {
                                            editDate = picked;
                                          }
                                        },
                                        child: Text(editDate == null
                                            ? "Chọn ngày"
                                            : "Ngày: ${editDate!.toLocal()}"),
                                      ),
                                      const SizedBox(height: 12),
                                      // Dropdown chọn khu
                                      StreamBuilder<QuerySnapshot>(
                                        stream:
                                            _db.collection("areas").snapshots(),
                                        builder: (context, snapshot) {
                                          if (!snapshot.hasData) {
                                            return const CircularProgressIndicator();
                                          }
                                          final areas = snapshot.data!.docs
                                              .map((d) => d.id)
                                              .toList();
                                          return DropdownButton<String>(
                                            value: editArea,
                                            hint: const Text("Chọn khu"),
                                            isExpanded: true,
                                            items: areas
                                                .map((a) => DropdownMenuItem(
                                                    value: a, child: Text(a)))
                                                .toList(),
                                            onChanged: (val) {
                                              editArea = val;
                                              editRoom = null;
                                              setState(() {});
                                            },
                                          );
                                        },
                                      ),
                                      const SizedBox(height: 12),
                                      // Dropdown chọn phòng theo khu
                                      if (editArea != null)
                                        StreamBuilder<QuerySnapshot>(
                                          stream: _db
                                              .collection("areas")
                                              .doc(editArea)
                                              .collection("rooms")
                                              .snapshots(),
                                          builder: (context, snapshot) {
                                            if (!snapshot.hasData) {
                                              return const CircularProgressIndicator();
                                            }
                                            final rooms = snapshot.data!.docs
                                                .map((d) => d.id)
                                                .toList();
                                            return DropdownButton<String>(
                                              value: editRoom,
                                              hint: const Text("Chọn phòng"),
                                              isExpanded: true,
                                              items: rooms
                                                  .map((r) => DropdownMenuItem(
                                                      value: r,
                                                      child: Text(r)))
                                                  .toList(),
                                                                                            onChanged: (val) {
                                                editRoom = val;
                                                setState(() {});
                                              },
                                            );
                                          },
                                        ),
                                    ],
                                  ),
                                  actions: [
                                    TextButton(
                                      onPressed: () => Navigator.pop(context),
                                      child: const Text("Huỷ"),
                                    ),
                                    ElevatedButton(
                                      onPressed: () async {
                                        if (editDate != null &&
                                            (editArea ?? "").isNotEmpty &&
                                            (editRoom ?? "").isNotEmpty) {
                                          await updateSchedule(
                                            doc.id,
                                            editNoteCtrl.text.trim(),
                                            editDate!,
                                            editArea!,
                                            editRoom!,
                                          );
                                        }
                                        Navigator.pop(context);
                                      },
                                      child: const Text("Lưu"),
                                    ),
                                  ],
                                ),
                              );
                            }
                          },
                          itemBuilder: (_) => [
                            const PopupMenuItem(value: "edit", child: Text("Sửa")),
                            const PopupMenuItem(value: "delete", child: Text("Xoá")),
                          ],
                        ),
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
