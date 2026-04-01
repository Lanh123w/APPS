import 'package:flutter/material.dart';
import 'package:cloud_firestore/cloud_firestore.dart';
import 'app_footer.dart';
class BorrowManagementPage extends StatefulWidget {
  final String role;
  final String username; // truyền username từ HomePage
  const BorrowManagementPage({super.key, required this.role, required this.username});

  @override
  State<BorrowManagementPage> createState() => _BorrowManagementPageState();
}


class _BorrowManagementPageState extends State<BorrowManagementPage> {
  final _db = FirebaseFirestore.instance;

  final _classNameCtrl = TextEditingController();
  final _deviceNameCtrl = TextEditingController();

  String? selectedArea;
  String? selectedRoom;

  bool _submitting = false;
  String fullName = '';


  bool get isAdmin => widget.role == "admin" || widget.role == "superadmin";
  bool get isChecker => widget.role == "checker";
  bool get isUser => widget.role == "user";

  @override
  void initState() {
    super.initState();
    _loadUserInfo();
  }

Future<void> _loadUserInfo() async {
  final snapshot = await _db.collection('accounts')
      .where('username', isEqualTo: widget.username)
      .limit(1)
      .get();

  if (snapshot.docs.isNotEmpty) {
    final data = snapshot.docs.first.data();
    setState(() {
      fullName = data['fullName'] ?? widget.username;
    });
  }
}


Future<void> _submitBorrow() async {
  if (_submitting) return;

  final className = _classNameCtrl.text.trim();
  final deviceName = _deviceNameCtrl.text.trim();

  if (fullName.isEmpty ||
      className.isEmpty ||
      deviceName.isEmpty ||
      selectedArea == null ||
      selectedRoom == null) {
    ScaffoldMessenger.of(context).showSnackBar(
      const SnackBar(content: Text('Vui lòng nhập đầy đủ thông tin')),
    );
    return;
  }

  setState(() => _submitting = true);
  try {
    // Kiểm tra xem thiết bị này đã được mượn mà chưa trả chưa
    final existingBorrow = await _db
        .collection('borrows')
        .where('deviceName', isEqualTo: deviceName)
        .where('isReturned', isEqualTo: false)
        .get();

    if (existingBorrow.docs.isNotEmpty) {
      ScaffoldMessenger.of(context).showSnackBar(
        SnackBar(content: Text('Thiết bị "$deviceName" hiện đang được mượn, chưa thể mượn tiếp')),
      );
      setState(() => _submitting = false);
      return;
    }

    final now = DateTime.now();
    await _db.collection('borrows').add({
      'fullName': fullName,
      'username': widget.username,
      'className': className,
      'areaId': selectedArea,
      'roomId': selectedRoom,
      'deviceName': deviceName,
      'handoverAt': Timestamp.fromDate(now),
      'isReturned': false,
      'createdAt': Timestamp.fromDate(now),
      'updatedAt': Timestamp.fromDate(now),
    });

    _classNameCtrl.clear();
    _deviceNameCtrl.clear();
    setState(() {
      selectedArea = null;
      selectedRoom = null;
    });

    ScaffoldMessenger.of(context).showSnackBar(
      const SnackBar(content: Text('Đã lưu phiếu mượn')),
    );
  } catch (e) {
    ScaffoldMessenger.of(context).showSnackBar(
      SnackBar(content: Text('Lỗi lưu phiếu mượn: $e')),
    );
  } finally {
    setState(() => _submitting = false);
  }
}


  Future<void> _reportBrokenDevice() async {
  final noteCtrl = TextEditingController();

  await showDialog(
    context: context,
    builder: (_) => AlertDialog(
      title: const Text("Báo hỏng thiết bị"),
      content: SingleChildScrollView(
        child: Column(
          mainAxisSize: MainAxisSize.min,
          crossAxisAlignment: CrossAxisAlignment.start,
          children: [
            Text("Thiết bị: ${_deviceNameCtrl.text.trim()}"),
            Text("Người báo: $fullName"),
            Text("Lớp: ${_classNameCtrl.text.trim()}"),
            const SizedBox(height: 8),
            TextField(
              controller: noteCtrl,
              decoration: const InputDecoration(
                labelText: "Ghi chú tình trạng hỏng",
              ),
              maxLines: 3,
            ),
          ],
        ),
      ),
      actions: [
        TextButton(
          onPressed: () => Navigator.pop(context),
          child: const Text("Huỷ"),
        ),
        ElevatedButton(
          onPressed: () async {
            final now = DateTime.now();
            final deviceName = _deviceNameCtrl.text.trim();
            final className = _classNameCtrl.text.trim();
            final note = noteCtrl.text.trim();

            if (deviceName.isEmpty || fullName.isEmpty || className.isEmpty) {
              ScaffoldMessenger.of(context).showSnackBar(
                const SnackBar(content: Text("Thiếu thông tin báo hỏng")),
              );
              return;
            }

            await _db.collection("reports").add({
              "deviceName": deviceName,
              "reporterName": fullName,
              "className": className,
              "description": note,
              "status": "pending",
              "createdAt": Timestamp.fromDate(now),
              "updatedAt": Timestamp.fromDate(now),
            });

            Navigator.pop(context);
            ScaffoldMessenger.of(context).showSnackBar(
              const SnackBar(content: Text("Đã gửi báo cáo hỏng")),
            );
          },
          child: const Text("Gửi"),
        ),
      ],
    ),
  );
}


  Future<void> _markReturned(DocumentSnapshot doc) async {
    try {
      final now = DateTime.now();
      await _db.collection('borrows').doc(doc.id).update({
        'isReturned': true,
        'returnedAt': Timestamp.fromDate(now),
        'updatedAt': Timestamp.fromDate(now),
      });
      ScaffoldMessenger.of(context).showSnackBar(
        const SnackBar(content: Text('Đã cập nhật trạng thái: ĐÃ TRẢ')),
      );
    } catch (e) {
      ScaffoldMessenger.of(context).showSnackBar(
        SnackBar(content: Text('Lỗi cập nhật: $e')),
      );
    }
  }

  Future<void> _editBorrow(DocumentSnapshot doc) async {
    final data = doc.data() as Map<String, dynamic>;
    _classNameCtrl.text = data['className'] ?? '';
    _deviceNameCtrl.text = data['deviceName'] ?? '';

    await showModalBottomSheet(
      context: context,
      isScrollControlled: true,
      builder: (_) => Padding(
        padding: EdgeInsets.only(
          bottom: MediaQuery.of(context).viewInsets.bottom,
          left: 16,
          right: 16,
          top: 16,
        ),
        child: Column(
          mainAxisSize: MainAxisSize.min,
          children: [
            const Text("Sửa phiếu mượn", style: TextStyle(fontSize: 18, fontWeight: FontWeight.bold)),
            TextField(controller: _classNameCtrl, decoration: const InputDecoration(labelText: 'Lớp')),
            TextField(controller: _deviceNameCtrl, decoration: const InputDecoration(labelText: 'Thiết bị')),
            const SizedBox(height: 12),
            ElevatedButton(
              onPressed: () async {
                await _db.collection('borrows').doc(doc.id).update({
                  'className': _classNameCtrl.text.trim(),
                  'deviceName': _deviceNameCtrl.text.trim(),
                  'updatedAt': Timestamp.fromDate(DateTime.now()),
                });

                if (!mounted) return; // đảm bảo widget chưa dispose
                Navigator.pop(context);
                ScaffoldMessenger.of(context).showSnackBar(
                  const SnackBar(content: Text("Đã cập nhật phiếu")),
                );
              },
              child: const Text("Lưu thay đổi"),
            ),

          ],
        ),
      ),
    );
  }

  Future<void> _deleteBorrow(DocumentSnapshot doc) async {
    final ok = await showDialog<bool>(
      context: context,
      builder: (_) => AlertDialog(
        title: const Text("Xác nhận xoá"),
        content: const Text("Bạn có chắc muốn xoá phiếu này?"),
        actions: [
          TextButton(onPressed: () => Navigator.pop(context, false), child: const Text("Huỷ")),
          TextButton(onPressed: () => Navigator.pop(context, true), child: const Text("Xoá")),
        ],
      ),
    );
    if (ok == true) {
      await _db.collection('borrows').doc(doc.id).delete();
      ScaffoldMessenger.of(context).showSnackBar(
        const SnackBar(content: Text("Đã xoá phiếu")),
      );
    }
  }

  String _formatDateTime(DateTime dt) {
    return "${dt.day}/${dt.month}/${dt.year} ${dt.hour}:${dt.minute}";
  }

  @override
  Widget build(BuildContext context) {
    return Scaffold(
      appBar: AppBar(title: const Text('Quản lý thiết bị cho mượn')),
      body: Padding(
        padding: const EdgeInsets.all(16),
        child: Column(
          children: [
            Card(
              elevation: 2,
              child: Padding(
                padding: const EdgeInsets.all(12),
                child: Column(
                  children: [
                    Text("Người dùng: $fullName"),
                    TextField(
                      controller: _classNameCtrl,
                      decoration: const InputDecoration(labelText: 'Lớp'),
                    ),

                    // Dropdown chọn thiết bị muốn mượn
                    StreamBuilder<QuerySnapshot>(
                      stream: _db.collectionGroup('devices').snapshots(),
                      builder: (context, snapshot) {
                        if (!snapshot.hasData) return const CircularProgressIndicator();

                        final deviceNames = snapshot.data!.docs
                            .map((d) => (d.data() as Map<String, dynamic>)['name']?.toString() ?? "")
                            .where((name) => name.isNotEmpty)
                            .toSet() // loại bỏ trùng lặp
                            .toList();

                        return DropdownButton<String>(
                          value: _deviceNameCtrl.text.isEmpty ? null : _deviceNameCtrl.text,
                          hint: const Text("Chọn thiết bị muốn mượn"),
                          isExpanded: true,
                          items: deviceNames
                              .map((dev) => DropdownMenuItem(value: dev, child: Text(dev)))
                              .toList(),
                          onChanged: (val) {
                            setState(() {
                              _deviceNameCtrl.text = val ?? "";
                            });
                          },
                        );
                      },
                    ),

                    const SizedBox(height: 8),
                    StreamBuilder<QuerySnapshot>(
                      stream: _db.collection('areas').snapshots(),
                      builder: (context, snapshot) {
                        if (!snapshot.hasData) return const CircularProgressIndicator();
                        final areas = snapshot.data!.docs.map((d) => d.id).toList();
                        return DropdownButton<String>(
                          value: selectedArea,
                          hint: const Text("Chọn khu"),
                          isExpanded: true,
                          items: areas.map((a) => DropdownMenuItem(value: a, child: Text(a))).toList(),
                          onChanged: (val) {
                            setState(() {
                              selectedArea = val;
                              selectedRoom = null;
                            });
                          },
                        );
                      },
                    ),

                    const SizedBox(height: 8),
                    if (selectedArea != null)
                      StreamBuilder<QuerySnapshot>(
                        stream: _db.collection('areas').doc(selectedArea!).collection('rooms').snapshots(),
                        builder: (context, snapshot) {
                          if (!snapshot.hasData) return const CircularProgressIndicator();
                          final rooms = snapshot.data!.docs.map((d) => d.id).toList();
                          return DropdownButton<String>(
                            value: selectedRoom,
                            hint: const Text("Chọn phòng"),
                            isExpanded: true,
                            items: rooms.map((r) => DropdownMenuItem(value: r, child: Text(r))).toList(),
                            onChanged: (val) {
                              setState(() => selectedRoom = val);
                            },
                          );
                        },
                      ),

                    const SizedBox(height: 12),
                    ElevatedButton.icon(
                      icon: const Icon(Icons.save),
                      label: Text(_submitting ? 'Đang lưu...' : 'Lưu phiếu mượn'),
                      onPressed: _submitting ? null : _submitBorrow,
                    ),

                    const SizedBox(height: 8),
                    ElevatedButton.icon(
                      icon: const Icon(Icons.report_problem, color: Colors.red),
                      label: const Text("Báo hỏng"),
                      style: ElevatedButton.styleFrom(backgroundColor: Colors.red.shade100),
                      onPressed: _reportBrokenDevice,
                    ),
                  ],
                ),
              ),
            ),

            const SizedBox(height: 16),

            if (!isUser)
              Expanded(
                child: StreamBuilder<QuerySnapshot>(
                  stream: _db.collection('borrows').orderBy('createdAt', descending: true).snapshots(),
                  builder: (context, snapshot) {
                    if (snapshot.hasError) return Text('Lỗi: ${snapshot.error}');
                    if (!snapshot.hasData) return const Center(child: CircularProgressIndicator());
                    final docs = snapshot.data!.docs;
                    if (docs.isEmpty) return const Center(child: Text('Chưa có phiếu mượn'));
                    return ListView.builder(
                      itemCount: docs.length,
                      itemBuilder: (context, i) {
                        final doc = docs[i];
                        final data = doc.data() as Map<String, dynamic>;
                        final isReturned = data['isReturned'] ?? false;
                        final handoverAt = (data['handoverAt'] as Timestamp).toDate();
                        final returnedAt = data['returnedAt'] != null ? (data['returnedAt'] as Timestamp).toDate() : null;

                        return Card(
                          elevation: 2,
                          margin: const EdgeInsets.symmetric(vertical: 6),
                          child: Padding(
                            padding: const EdgeInsets.all(12),
                            child: Column(
                              crossAxisAlignment: CrossAxisAlignment.start,
                              children: [
                                Text("${data['fullName']}",
                                    style: const TextStyle(fontWeight: FontWeight.bold)),
                                Text("Lớp: ${data['className']}"),
                                Text("Khu: ${data['areaId']} | Phòng: ${data['roomId']}"),
                                Text("Thiết bị: ${data['deviceName']}"),
                                Text("Bàn giao: ${_formatDateTime(handoverAt)}"),
                                Text("Đã trả: ${returnedAt != null ? _formatDateTime(returnedAt) : '-'}"),
                                const SizedBox(height: 8),
                                Row(
                                  children: [
                                    if (!isReturned)
                                      ElevatedButton(
                                        onPressed: () => _markReturned(doc),
                                        child: const Text("Đã trả"),
                                      ),
                                    if (isAdmin) ...[
                                      const SizedBox(width: 8),
                                      ElevatedButton.icon(
                                        icon: const Icon(Icons.edit),
                                        label: const Text("Sửa"),
                                        onPressed: () => _editBorrow(doc),
                                      ),
                                      const SizedBox(width: 8),
                                      ElevatedButton.icon(
                                        icon: const Icon(Icons.delete),
                                        label: const Text("Xoá"),
                                        style: ElevatedButton.styleFrom(backgroundColor: Colors.red),
                                        onPressed: () => _deleteBorrow(doc),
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
              ),
          ],
        ),
      ),
      bottomNavigationBar: const AppFooter(),
    );
  }
}
