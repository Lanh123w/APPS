import 'package:flutter/material.dart';
import 'package:cloud_firestore/cloud_firestore.dart';
import 'package:fl_chart/fl_chart.dart';
import 'app_footer.dart';
class DeviceStatsPage extends StatefulWidget {
  const DeviceStatsPage({super.key});

  @override
  State<DeviceStatsPage> createState() => _DeviceStatsPageState();
}

class _DeviceStatsPageState extends State<DeviceStatsPage> {
  final _db = FirebaseFirestore.instance;
  bool _loading = false;
  Map<String, int> _counts = {};

  String? selectedArea;
  String? selectedRoom;
  int selectedYear = DateTime.now().year;
  int selectedMonth = DateTime.now().month;

  // Future<void> _fetchStats() async {
  //   if (selectedArea == null || selectedRoom == null) return;
  //   setState(() => _loading = true);

  //   try {
  //     final counts = <String, int>{};

  //     final devicesSnap = await _db
  //         .collection('areas')
  //         .doc(selectedArea!)
  //         .collection('rooms')
  //         .doc(selectedRoom!)
  //         .collection('devices')
  //         .get();

  //     for (var deviceDoc in devicesSnap.docs) {
  //       final data = deviceDoc.data();
  //       final status = (data['status'] ?? 'khác').toString();
  //       final checkedAtStr = data['checkedAt'];
  //       if (checkedAtStr != null) {
  //         final checkedAt = DateTime.tryParse(checkedAtStr);
  //         if (checkedAt != null &&
  //             checkedAt.year == selectedYear &&
  //             checkedAt.month == selectedMonth) {
  //           counts[status] = (counts[status] ?? 0) + 1;
  //         }
  //       }
  //     }

  //     setState(() {
  //       _counts = counts;
  //       _loading = false;
  //     });
  //   } catch (e) {
  //     ScaffoldMessenger.of(context).showSnackBar(
  //       SnackBar(content: Text('Lỗi tải thống kê: $e')),
  //     );
  //     setState(() => _loading = false);
  //   }
  // }
Future<void> _fetchStats() async {
  if (selectedArea == null || selectedRoom == null) return;
  setState(() => _loading = true);

  try {
    final counts = <String, int>{};

    final devicesSnap = await _db
        .collection('areas')
        .doc(selectedArea!)
        .collection('rooms')
        .doc(selectedRoom!)
        .collection('devices')
        .get();

    for (var deviceDoc in devicesSnap.docs) {
      final data = deviceDoc.data();
      final status = (data['status'] ?? 'khác').toString();
      final checkedAtStr = data['checkedAt'];
      if (checkedAtStr != null) {
        final checkedAt = DateTime.tryParse(checkedAtStr);
        if (checkedAt != null &&
            checkedAt.year == selectedYear &&
            checkedAt.month == selectedMonth) {
          counts[status] = (counts[status] ?? 0) + 1;
        }
      }
    }

    if (!mounted) return; // đảm bảo widget chưa dispose
    setState(() {
      _counts = counts;
      _loading = false;
    });
  } catch (e) {
    if (!mounted) return; // check trước khi dùng context
    ScaffoldMessenger.of(context).showSnackBar(
      SnackBar(content: Text('Lỗi tải thống kê: $e')),
    );
    setState(() => _loading = false);
  }
}

  @override
  Widget build(BuildContext context) {
    final sections = _counts.entries.map((e) {
      return PieChartSectionData(
        title: '${e.key}\n${e.value}',
        value: e.value.toDouble(),
        radius: 60,
        color: _colorForStatus(e.key),
        titleStyle: const TextStyle(fontSize: 12, fontWeight: FontWeight.bold),
      );
    }).toList();

    return Scaffold(
      appBar: AppBar(title: const Text('Thống kê thiết bị')),
      body: Padding(
        padding: const EdgeInsets.all(16),
        child: Column(
          children: [
            // Dropdown chọn khu
            StreamBuilder<QuerySnapshot>(
              stream: _db.collection('areas').snapshots(),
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
                  onChanged: (val) {
                    setState(() {
                      selectedArea = val;
                      selectedRoom = null;
                      _counts.clear();
                    });
                  },
                );
              },
            ),
            const SizedBox(height: 12),

            // Dropdown chọn phòng
            if (selectedArea != null)
              StreamBuilder<QuerySnapshot>(
                stream: _db
                    .collection('areas')
                    .doc(selectedArea!)
                    .collection('rooms')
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
                    onChanged: (val) {
                      setState(() {
                        selectedRoom = val;
                        _counts.clear();
                      });
                      _fetchStats();
                    },
                  );
                },
              ),

            const SizedBox(height: 12),

            // Dropdown chọn năm và tháng
            Row(
              children: [
                Expanded(
                  child: DropdownButton<int>(
                    value: selectedYear,
                    isExpanded: true,
                    items: List.generate(5, (i) {
                      final year = DateTime.now().year - i;
                      return DropdownMenuItem(value: year, child: Text("Năm $year"));
                    }),
                    onChanged: (val) {
                      setState(() => selectedYear = val!);
                      _fetchStats();
                    },
                  ),
                ),
                const SizedBox(width: 12),
                Expanded(
                  child: DropdownButton<int>(
                    value: selectedMonth,
                    isExpanded: true,
                    items: List.generate(12, (i) {
                      final month = i + 1;
                      return DropdownMenuItem(value: month, child: Text("Tháng $month"));
                    }),
                    onChanged: (val) {
                      setState(() => selectedMonth = val!);
                      _fetchStats();
                    },
                  ),
                ),
              ],
            ),

            const SizedBox(height: 20),

            // Biểu đồ tròn
            Expanded(
              child: _loading
                  ? const Center(child: CircularProgressIndicator())
                  : _counts.isEmpty
                      ? const Center(child: Text("Chưa có dữ liệu"))
                      : Column(
                          children: [
                            Expanded(
                              child: PieChart(
                                PieChartData(
                                  sections: sections,
                                  centerSpaceRadius: 40,
                                  sectionsSpace: 2,
                                ),
                              ),
                            ),
                            const SizedBox(height: 20),
                            // Bảng số liệu chi tiết
                            Expanded(
                              child: SingleChildScrollView(
                                child: DataTable(
                                  columns: const [
                                    DataColumn(label: Text("Trạng thái")),
                                    DataColumn(label: Text("Số lượng")),
                                  ],
                                  rows: _counts.entries.map((e) {
                                    return DataRow(cells: [
                                      DataCell(Text(e.key)),
                                      DataCell(Text(e.value.toString())),
                                    ]);
                                  }).toList(),
                                ),
                              ),
                            ),
                          ],
                        ),
            ),
          ],
        ),
      ),
      bottomNavigationBar: const AppFooter(),
    );
  }

  // ====== Helper ======
  Color _colorForStatus(String status) {
    switch (status.toLowerCase()) {
      case 'đang dùng':
        return Colors.green;
      case 'hư':
        return Colors.red;
      case 'khác':
        return Colors.orange;
      default:
        return Colors.blue;
    }
  }
}
