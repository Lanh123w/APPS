import 'package:flutter/material.dart';
import 'package:cloud_firestore/cloud_firestore.dart';
import '../app_footer.dart';
import 'package:firebase_auth/firebase_auth.dart';
import '../main.dart';
import 'package:shared_preferences/shared_preferences.dart';

class DeviceFilterPage extends StatefulWidget {
  const DeviceFilterPage({super.key});

  @override
  State<DeviceFilterPage> createState() => _DeviceFilterPageState();
}

class _DeviceFilterPageState extends State<DeviceFilterPage> {
  final FirebaseFirestore _db = FirebaseFirestore.instance;
  final searchCtrl = TextEditingController();

  String filterStatus = "Tất cả";
  String? filterArea;
  String? filterRoom;

  Role? userRole;

  @override
  void initState() {
    super.initState();
    _loadUserRole();
  }

  Future<void> _loadUserRole() async {
    final prefs = await SharedPreferences.getInstance();
    final savedUsername = prefs.getString("account_username"); // đọc đúng key

    if (savedUsername == null) {
      setState(() {
        userRole = Role.user;
      });
      return;
    }

    final snapshot = await _db
        .collection("accounts")
        .where("username", isEqualTo: savedUsername)
        .limit(1)
        .get();

    if (snapshot.docs.isEmpty) {
      setState(() {
        userRole = Role.user;
      });
      return;
    }

    final roleStr = (snapshot.docs.first.data()['role'] ?? "user").toString().toLowerCase();
    setState(() {
      switch (roleStr) {
        case "superadmin":
          userRole = Role.superadmin;
          break;
        case "admin":
          userRole = Role.admin;
          break;
        case "checker":
          userRole = Role.checker;
          break;
        default:
          userRole = Role.user;
      }
    });
  }



  void _editDevice(DocumentSnapshot doc) async {
    final data = doc.data() as Map<String, dynamic>;
    final nameCtrl = TextEditingController(text: data['name'] ?? "");
    String status = data['status'] ?? "Đang dùng";

    // lấy khu/phòng hiện tại từ path
    final parentPath = doc.reference.parent.parent!.path.split('/');
    String currentArea = parentPath.length > 1 ? parentPath[1] : "";
    String currentRoom = parentPath.length > 3 ? parentPath[3] : "";

    String? newArea = currentArea;
    String? newRoom = currentRoom;

    showDialog(
      context: context,
      builder: (context) {
        return AlertDialog(
          title: const Text("Sửa thông tin thiết bị"),
          content: StatefulBuilder(
            builder: (context, setStateDialog) {
              return SingleChildScrollView(
                child: Column(
                  mainAxisSize: MainAxisSize.min,
                  children: [
                    TextField(
                      controller: nameCtrl,
                      decoration: const InputDecoration(labelText: "Tên thiết bị"),
                    ),
                    const SizedBox(height: 10),
                    DropdownButton<String>(
                      value: ["Đang dùng", "Hư", "Khác"].contains(status) ? status : null,
                      hint: const Text("Chọn trạng thái"),
                      isExpanded: true,
                      items: ["Đang dùng", "Hư", "Khác"]
                          .map((s) => DropdownMenuItem(value: s, child: Text(s)))
                          .toList(),
                      onChanged: (val) {
                        setStateDialog(() {
                          status = val!;
                        });
                      },
                    ),
                    const SizedBox(height: 10),
                    // chọn khu
                    StreamBuilder<QuerySnapshot>(
                      stream: _db.collection("areas").snapshots(),
                      builder: (context, snapshot) {
                        if (!snapshot.hasData) return const CircularProgressIndicator();
                        final areas = snapshot.data!.docs.map((d) => d.id).toList();
                        if (newArea != null && !areas.contains(newArea)) {
                          newArea = null;
                        }
                        return DropdownButton<String>(
                          value: newArea,
                          hint: const Text("Chọn khu"),
                          isExpanded: true,
                          items: areas.map((a) => DropdownMenuItem(value: a, child: Text(a))).toList(),
                          onChanged: (val) {
                            setStateDialog(() {
                              newArea = val;
                              newRoom = null;
                            });
                          },
                        );
                      },
                    ),
                    const SizedBox(height: 10),
                    // chọn phòng theo khu
                    if (newArea != null)
                      StreamBuilder<QuerySnapshot>(
                        stream: _db.collection("areas").doc(newArea).collection("rooms").snapshots(),
                        builder: (context, snapshot) {
                          if (!snapshot.hasData) return const CircularProgressIndicator();
                          final rooms = snapshot.data!.docs.map((d) => d.id).toList();
                          if (newRoom != null && !rooms.contains(newRoom)) {
                            newRoom = null;
                          }
                          return DropdownButton<String>(
                            value: newRoom,
                            hint: const Text("Chọn phòng"),
                            isExpanded: true,
                            items: rooms.map((r) => DropdownMenuItem(value: r, child: Text(r))).toList(),
                            onChanged: (val) {
                              setStateDialog(() {
                                newRoom = val;
                              });
                            },
                          );
                        },
                      ),
                  ],
                ),
              );
            },
          ),
          actions: [
            TextButton(
              child: const Text("Hủy"),
              onPressed: () => Navigator.pop(context),
            ),
            ElevatedButton(
              child: const Text("Lưu"),
              onPressed: () async {
                if (newArea == null || newRoom == null) {
                  ScaffoldMessenger.of(context).showSnackBar(
                    const SnackBar(content: Text("Vui lòng chọn khu và phòng")),
                  );
                  return;
                }

                // copy dữ liệu sang phòng mới
                final newRef = _db
                    .collection("areas")
                    .doc(newArea)
                    .collection("rooms")
                    .doc(newRoom)
                    .collection("devices")
                    .doc(doc.id);

                await newRef.set({
                  ...data,
                  'name': nameCtrl.text.trim(),
                  'status': status,
                  'updatedAt': Timestamp.now(),
                });

                // xóa thiết bị cũ
                await doc.reference.delete();

                Navigator.pop(context);
                ScaffoldMessenger.of(context).showSnackBar(
                  const SnackBar(content: Text("Đã cập nhật thiết bị")),
                );
              },
            ),
          ],
        );
      },
    );
  }

  @override
  Widget build(BuildContext context) {
      if (userRole == null) {
    return const Scaffold(
      body: Center(child: CircularProgressIndicator()),
    );
  }

  // Khi đã có role thì render giao diện đầy đủ
    return Scaffold(
      appBar: AppBar(title: const Text("Tìm kiếm & lọc thiết bị")),
      body: Padding(
        padding: const EdgeInsets.all(16),
        child: Column(
          children: [
            // Ô tìm kiếm
            Row(
              children: [
                Expanded(
                  child: TextField(
                    controller: searchCtrl,
                    decoration: InputDecoration(
                      labelText: "Tìm kiếm thiết bị theo tên",
                      prefixIcon: const Icon(Icons.search),
                      suffixIcon: searchCtrl.text.isNotEmpty
                          ? IconButton(
                              icon: const Icon(Icons.clear),
                              onPressed: () {
                                setState(() {
                                  searchCtrl.clear();
                                });
                              },
                            )
                          : null,
                    ),
                    onChanged: (_) => setState(() {}),
                  ),
                ),
                IconButton(
                  icon: const Icon(Icons.search),
                  onPressed: () => setState(() {}),
                ),
              ],
            ),

            const SizedBox(height: 10),

            // Dropdown lọc trạng thái
            DropdownButton<String>(
              value: filterStatus,
              isExpanded: true,
              items: ["Tất cả", "Đang dùng", "Hư", "Khác"]
                  .map((s) => DropdownMenuItem(value: s, child: Text(s)))
                  .toList(),
              onChanged: (val) => setState(() => filterStatus = val!),
            ),
            const SizedBox(height: 10),

            // Dropdown chọn khu
            StreamBuilder<QuerySnapshot>(
              stream: _db.collection("areas").snapshots(),
              builder: (context, snapshot) {
                if (!snapshot.hasData) return const CircularProgressIndicator();
                final areas = snapshot.data!.docs.map((d) => d.id).toList();
                return DropdownButton<String>(
                  value: filterArea,
                  hint: const Text("Chọn khu"),
                  isExpanded: true,
                  items: areas.map((a) => DropdownMenuItem(value: a, child: Text(a))).toList(),
                  onChanged: (val) {
                    setState(() {
                      filterArea = val;
                      filterRoom = null;
                    });
                  },
                );
              },
            ),
            const SizedBox(height: 10),

            // Dropdown chọn phòng
            if (filterArea != null)
              StreamBuilder<QuerySnapshot>(
                stream: _db.collection("areas").doc(filterArea).collection("rooms").snapshots(),
                builder: (context, snapshot) {
                  if (!snapshot.hasData) return const CircularProgressIndicator();
                  final rooms = snapshot.data!.docs.map((d) => d.id).toList();
                  return DropdownButton<String>(
                    value: filterRoom,
                    hint: const Text("Chọn phòng"),
                    isExpanded: true,
                    items: rooms.map((r) => DropdownMenuItem(value: r, child: Text(r))).toList(),
                    onChanged: (val) => setState(() => filterRoom = val),
                  );
                },
              ),
            const SizedBox(height: 20),

            // Danh sách thiết bị
            Expanded(
              child: StreamBuilder<QuerySnapshot>(
                stream: _db.collectionGroup("devices").snapshots(),
                builder: (context, snapshot) {
                  if (!snapshot.hasData) {
                    return const Center(child: CircularProgressIndicator());
                  }
                  final docs = snapshot.data!.docs.where((d) {
                    final data = d.data() as Map<String, dynamic>;
                    final name = (data['name'] ?? "").toString().toLowerCase();
                    final status = (data['status'] ?? "").toString();

                    final matchName = searchCtrl.text.isEmpty
                        ? true
                        : name.contains(searchCtrl.text.toLowerCase());
                    final matchStatus = (filterStatus == "Tất cả" || status == filterStatus);

                                        return matchName && matchStatus;
                  }).toList();

                  if (docs.isEmpty) {
                    return const Center(child: Text("Không tìm thấy thiết bị nào"));
                  }

                  return ListView(
                    children: docs.map((d) {
                      final data = d.data() as Map<String, dynamic>;
                      final parentPath = d.reference.parent.parent!.path.split('/');
                      final areaId = parentPath.length > 1 ? parentPath[1] : "";
                      final roomId = parentPath.length > 3 ? parentPath[3] : "";
                      return Card(
                        child: ListTile(
                          leading: const Icon(Icons.devices),
                          title: Text(data['name'] ?? ""),
                          subtitle: Text(
                            "Khu: $areaId | Phòng: $roomId\n"
                            "Trạng thái: ${data['status'] ?? ''}\n"
                            "Người kiểm tra: ${data['checker'] ?? ''}\n"
                            "Ngày kiểm tra: ${data['checkedAt'] ?? ''}",
                          ),
                          isThreeLine: true,
                          // 🔑 Phân quyền: chỉ admin/superadmin/checker mới có nút sửa
                          trailing: (userRole == Role.superadmin ||
                            userRole == Role.admin ||
                            userRole == Role.checker)
                      ? IconButton(
                          icon: const Icon(Icons.edit, color: Colors.blue),
                          onPressed: () => _editDevice(d),
                        )
                      : null,


                        ),
                      );
                    }).toList(),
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
