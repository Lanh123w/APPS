import 'dart:io'; // Platform + File
import 'package:flutter/material.dart';
import 'package:cloud_firestore/cloud_firestore.dart';
import 'package:syncfusion_flutter_pdf/pdf.dart';
import 'package:flutter/services.dart' show rootBundle; // load font
import 'package:file_selector/file_selector.dart'; // save/open dialog
import 'package:excel/excel.dart'; // đọc Excel
import 'package:font_awesome_flutter/font_awesome_flutter.dart';

class ReportExportPage extends StatefulWidget {
  const ReportExportPage({super.key});

  @override
  State<ReportExportPage> createState() => _ReportExportPageState();
}

class _ReportExportPageState extends State<ReportExportPage> {
  final FirebaseFirestore _db = FirebaseFirestore.instance;

  String? selectedArea;
  String? selectedRoom;
  String selectedStatus = "Tất cả";

  @override
  Widget build(BuildContext context) {
    return Scaffold(
      appBar: AppBar(title: const Text("Xuất/Nhập báo cáo thống kê")),
      body: Padding(
        padding: const EdgeInsets.all(16),
        child: Column(
          children: [
            // Chọn khu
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
            const SizedBox(height: 12),

            // Chọn phòng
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
                    onChanged: (val) => setState(() => selectedRoom = val),
                  );
                },
              ),
            const SizedBox(height: 12),

            // Bộ lọc trạng thái thiết bị
            DropdownButton<String>(
              value: selectedStatus,
              isExpanded: true,
              items: ["Tất cả", "Đang dùng", "Hư", "Khác"]
                  .map((s) => DropdownMenuItem(value: s, child: Text("Lọc: $s")))
                  .toList(),
              onChanged: (val) => setState(() => selectedStatus = val!),
            ),
            const SizedBox(height: 20),

            // Nút xuất PDF
            ElevatedButton.icon(
              onPressed: _exportReportPdf,
              icon: const Icon(Icons.picture_as_pdf),
              label: const Text("Xuất báo cáo PDF"),
            ),
            const SizedBox(height: 12),

            ElevatedButton.icon(
              onPressed: _exportReportExcel,
              icon: const FaIcon(FontAwesomeIcons.fileExcel, color: Colors.green),
              label: const Text("Xuất báo cáo Excel"),
            ),
            const SizedBox(height: 12),


            // Nút nhập Excel
            ElevatedButton.icon(
              onPressed: _importFromExcel,
              icon: const Icon(Icons.upload_file),
              label: const Text("Nhập dữ liệu từ Excel"),
            ),
            const SizedBox(height: 12),

            // Nút nhập PDF
            ElevatedButton.icon(
              onPressed: _importFromPdf,
              icon: const Icon(Icons.picture_as_pdf),
              label: const Text("Nhập dữ liệu từ PDF"),
            ),
            const SizedBox(height: 20),

            // Hiển thị danh sách thiết bị
            Expanded(child: _buildDeviceList()),
          ],
        ),
      ),
    );
  }

  // Hiển thị danh sách thiết bị
  Widget _buildDeviceList() {
    if (selectedArea == null) {
      return const Text("Vui lòng chọn khu để xem thiết bị");
    }

    Stream<QuerySnapshot> deviceStream;

    if (selectedRoom != null) {
      deviceStream = _db
          .collection("areas")
          .doc(selectedArea)
          .collection("rooms")
          .doc(selectedRoom)
          .collection("devices")
          .snapshots();
    } else {
      deviceStream = _db
          .collection("areas")
          .doc(selectedArea)
          .collection("rooms")
          .snapshots();
    }

    return StreamBuilder<QuerySnapshot>(
      stream: deviceStream,
      builder: (context, snapshot) {
        if (!snapshot.hasData) return const CircularProgressIndicator();

        Future<List<QueryDocumentSnapshot>> loadDevices() async {
          if (selectedRoom != null) {
            return snapshot.data!.docs;
          } else {
            final List<QueryDocumentSnapshot> all = [];
            for (final room in snapshot.data!.docs) {
              final devs = await _db
                  .collection("areas")
                  .doc(selectedArea)
                  .collection("rooms")
                  .doc(room.id)
                  .collection("devices")
                  .get();
              all.addAll(devs.docs);
            }
            return all;
          }
        }

        return FutureBuilder<List<QueryDocumentSnapshot>>(
          future: loadDevices(),
          builder: (context, devSnap) {
            if (!devSnap.hasData) return const CircularProgressIndicator();
            final devices = devSnap.data!;

            final filtered = devices.where((doc) {
              final data = doc.data() as Map<String, dynamic>;
              final status = data['status'] ?? '';
              if (selectedStatus == "Tất cả") return true;
              return status == selectedStatus;
            }).toList();

            if (filtered.isEmpty) return const Text("Không có thiết bị nào phù hợp");

            return ListView(
              children: filtered.map((doc) {
                final data = doc.data() as Map<String, dynamic>;
                final roomId = doc.reference.parent.parent?.id ?? 'Không rõ';

                return ListTile(
                  leading: const Icon(Icons.devices),
                  title: Text(data['name'] ?? ''),
                  subtitle: Text(
                    "Phòng: $roomId\n"
                    "Trạng thái: ${data['status'] ?? ''}\n"
                    "Người thêm: ${data['checker'] ?? ''}\n"
                    "Thời gian kiểm tra: ${data['checkedAt'] ?? ''}",
                  ),
                  isThreeLine: true,
                );
              }).toList(),
            );
          },
        );
      },
    );
  }

// Xuất báo cáo PDF
Future<void> _exportReportPdf() async {
  if (!(Platform.isWindows || Platform.isLinux || Platform.isMacOS)) {
    ScaffoldMessenger.of(context).showSnackBar(
      const SnackBar(content: Text("Chức năng xuất báo cáo chỉ hỗ trợ trên desktop")),
    );
    return;
  }

  try {
    List<QueryDocumentSnapshot> allDevices = [];

    if (selectedArea != null && selectedRoom != null) {
      final devicesSnapshot = await _db
          .collection("areas")
          .doc(selectedArea)
          .collection("rooms")
          .doc(selectedRoom)
          .collection("devices")
          .get();
      allDevices = devicesSnapshot.docs;
    } else if (selectedArea != null) {
      final rooms = await _db.collection("areas").doc(selectedArea).collection("rooms").get();
      for (var room in rooms.docs) {
        final devs = await _db
            .collection("areas")
            .doc(selectedArea)
            .collection("rooms")
            .doc(room.id)
            .collection("devices")
            .get();
        allDevices.addAll(devs.docs);
      }
    } else {
      final devicesSnapshot = await _db.collectionGroup("devices").get();
      allDevices = devicesSnapshot.docs;
    }

    final filteredDevices = allDevices.where((doc) {
      final data = doc.data() as Map<String, dynamic>;
      final status = data['status'] ?? '';
      if (selectedStatus == "Tất cả") return true;
      return status == selectedStatus;
    }).toList();

    final fontData = await rootBundle.load("assets/fonts/SVN-Times New Roman.ttf");
    final fontTitle = PdfTrueTypeFont(fontData.buffer.asUint8List(), 18);
    final fontHeader = PdfTrueTypeFont(fontData.buffer.asUint8List(), 12);
    final fontContent = PdfTrueTypeFont(fontData.buffer.asUint8List(), 12);

    final PdfDocument document = PdfDocument();
    final PdfPage page = document.pages.add();

    final Size pageSize = page.getClientSize();
    final String titleText = "BÁO CÁO THIẾT BỊ";
    final double textWidth = fontTitle.measureString(titleText).width;
    final double centerX = (pageSize.width - textWidth) / 2;

    page.graphics.drawString(
      titleText,
      fontTitle,
      bounds: Rect.fromLTWH(centerX, 0, textWidth, 30),
    );

    final PdfGrid grid = PdfGrid();
    grid.columns.add(count: 7); // thêm 1 cột cho Khu vực
    grid.headers.add(1);

    final PdfGridRow header = grid.headers[0];
    header.cells[0].value = 'STT';
    header.cells[1].value = 'Tên thiết bị';
    header.cells[2].value = 'Trạng thái';
    header.cells[3].value = 'Người kiểm tra';
    header.cells[4].value = 'Thời gian kiểm tra';
    header.cells[5].value = 'Phòng';
    header.cells[6].value = 'Khu vực'; // thêm cột khu vực

    header.style = PdfGridRowStyle(
      backgroundBrush: PdfBrushes.lightGray,
      textPen: PdfPens.black,
      font: fontHeader,
    );

    for (int i = 0; i < filteredDevices.length; i++) {
      final doc = filteredDevices[i];
      final data = doc.data() as Map<String, dynamic>;
      final row = grid.rows.add();

      row.cells[0].value = '${i + 1}';
      row.cells[1].value = data['name'] ?? '';
      row.cells[2].value = data['status'] ?? '';
      row.cells[3].value = data['checker'] ?? '';
      row.cells[4].value = data['checkedAt'] ?? '';
      row.cells[5].value = doc.reference.parent.parent?.id ?? ''; // phòng
      row.cells[6].value = doc.reference.parent.parent?.parent?.parent?.id ?? ''; // khu vực
    }

    grid.style = PdfGridStyle(
      font: fontContent,
      cellPadding: PdfPaddings(left: 6, right: 6, top: 4, bottom: 4),
    );

    grid.draw(page: page, bounds: const Rect.fromLTWH(0, 40, 0, 0));

    final List<int> bytes = await document.save();
    document.dispose();

    final FileSaveLocation? saveLocation = await getSaveLocation(
      acceptedTypeGroups: [const XTypeGroup(label: 'pdf', extensions: ['pdf'])],
      suggestedName: _suggestedFileNamePdf(),
    );
    if (saveLocation == null) return;

    final file = File(saveLocation.path);
    await file.writeAsBytes(bytes, flush: true);

    ScaffoldMessenger.of(context).showSnackBar(
      SnackBar(content: Text("Đã xuất báo cáo PDF: ${file.path}")),
    );
  } catch (e) {
    ScaffoldMessenger.of(context).showSnackBar(
      SnackBar(content: Text("Lỗi xuất PDF: $e")),
    );
  }
}

String _suggestedFileNamePdf() {
  final ts = DateTime.now().millisecondsSinceEpoch;
  if (selectedArea != null && selectedRoom != null) {
    return "report_${selectedArea}_${selectedRoom}_$ts.pdf";
  } else if (selectedArea != null) {
    return "report_${selectedArea}_$ts.pdf";
  } else {
    return "report_all_$ts.pdf";
  }
}

Future<void> _exportReportExcel() async {
  if (!(Platform.isWindows || Platform.isLinux || Platform.isMacOS)) {
    ScaffoldMessenger.of(context).showSnackBar(
      const SnackBar(content: Text("Chức năng xuất báo cáo chỉ hỗ trợ trên desktop")),
    );
    return;
  }

  try {
    List<QueryDocumentSnapshot> allDevices = [];

    if (selectedArea != null && selectedRoom != null) {
      final devicesSnapshot = await _db
          .collection("areas")
          .doc(selectedArea)
          .collection("rooms")
          .doc(selectedRoom)
          .collection("devices")
          .get();
      allDevices = devicesSnapshot.docs;
    } else if (selectedArea != null) {
      final rooms = await _db.collection("areas").doc(selectedArea).collection("rooms").get();
      for (var room in rooms.docs) {
        final devs = await _db
            .collection("areas")
            .doc(selectedArea)
            .collection("rooms")
            .doc(room.id)
            .collection("devices")
            .get();
        allDevices.addAll(devs.docs);
      }
    } else {
      final devicesSnapshot = await _db.collectionGroup("devices").get();
      allDevices = devicesSnapshot.docs;
    }

    final filteredDevices = allDevices.where((doc) {
      final data = doc.data() as Map<String, dynamic>;
      final status = data['status'] ?? '';
      if (selectedStatus == "Tất cả") return true;
      return status == selectedStatus;
    }).toList();

    // Tạo workbook Excel
    final excel = Excel.createExcel();
    final sheet = excel['BÁO CÁO THIẾT BỊ'];

    // Header
    sheet.appendRow([
      TextCellValue('STT'),
      TextCellValue('Tên thiết bị'),
      TextCellValue('Trạng thái'),
      TextCellValue('Người kiểm tra'),
      TextCellValue('Thời gian kiểm tra'),
      TextCellValue('Phòng'),
      TextCellValue('Khu vực'), // thêm cột khu vực
    ]);

    // Dữ liệu
    for (int i = 0; i < filteredDevices.length; i++) {
      final doc = filteredDevices[i];
      final data = doc.data() as Map<String, dynamic>;

      sheet.appendRow([
        IntCellValue(i + 1), // STT
        TextCellValue(data['name']?.toString() ?? ''),
        TextCellValue(data['status']?.toString() ?? ''),
        TextCellValue(data['checker']?.toString() ?? ''),
        TextCellValue(data['checkedAt']?.toString() ?? ''),
        TextCellValue(doc.reference.parent.parent?.id ?? ''), // phòng
        TextCellValue(doc.reference.parent.parent?.parent?.parent?.id ?? ''), // khu vực
      ]);
    }

    // Lưu file
    final List<int>? bytes = excel.encode();
    if (bytes == null) return;

    final FileSaveLocation? saveLocation = await getSaveLocation(
      acceptedTypeGroups: [const XTypeGroup(label: 'excel', extensions: ['xlsx'])],
      suggestedName: _suggestedFileNameExcel(),
    );
    if (saveLocation == null) return;

    final file = File(saveLocation.path);
    await file.writeAsBytes(bytes, flush: true);

    ScaffoldMessenger.of(context).showSnackBar(
      SnackBar(content: Text("Đã xuất báo cáo Excel: ${file.path}")),
    );
  } catch (e) {
    ScaffoldMessenger.of(context).showSnackBar(
      SnackBar(content: Text("Lỗi xuất Excel: $e")),
    );
  }
}

String _suggestedFileNameExcel() {
  final ts = DateTime.now().millisecondsSinceEpoch;
  if (selectedArea != null && selectedRoom != null) {
    return "report_${selectedArea}_${selectedRoom}_$ts.xlsx";
  } else if (selectedArea != null) {
    return "report_${selectedArea}_$ts.xlsx";
  } else {
    return "report_all_$ts.xlsx";
  }
}
Future<void> _importFromExcel() async {
  final XFile? file = await openFile(
    acceptedTypeGroups: [const XTypeGroup(label: 'excel', extensions: ['xlsx'])],
  );
  if (file == null) return;

  try {
    final bytes = await File(file.path).readAsBytes();
    final excel = Excel.decodeBytes(bytes);

    for (var table in excel.tables.keys) {
      final sheet = excel.tables[table];
      if (sheet == null || sheet.rows.isEmpty) continue;

      // Lấy header (hàng đầu tiên)
      final headers = sheet.rows.first.map((cell) => cell?.value?.toString()).toList();
      final headerMap = {
        for (int i = 0; i < headers.length; i++) headers[i]!: i,
      };

      // Duyệt dữ liệu (bỏ qua header)
      for (var row in sheet.rows.skip(1)) {
        final name = row[headerMap["Tên thiết bị"]!]?.value?.toString();
        final status = row[headerMap["Trạng thái"]!]?.value?.toString();
        final checker = row[headerMap["Người kiểm tra"]!]?.value?.toString();
        final checkedAt = row[headerMap["Thời gian kiểm tra"]!]?.value?.toString();
        final room = row[headerMap["Phòng"]!]?.value?.toString();
        final area = row[headerMap["Khu vực"]!]?.value?.toString();

        // Kiểm tra null/empty
        if (name == null || name.isEmpty || room == null || room.isEmpty || area == null || area.isEmpty) {
          continue; // bỏ qua dòng lỗi
        }

        final areaRef = _db.collection("areas").doc(area);

        // Nếu khu vực chưa có thì tạo document khu vực
        final areaDoc = await areaRef.get();
        if (!areaDoc.exists) {
          await areaRef.set({"name": area});
        }

        final roomRef = areaRef.collection("rooms").doc(room);

        // Nếu phòng chưa có thì tạo document phòng
        final roomDoc = await roomRef.get();
        if (!roomDoc.exists) {
          await roomRef.set({"name": room});
        }

        // Thêm thiết bị vào phòng
        await roomRef.collection("devices").add({
          "name": name,
          "status": status ?? "Khác",
          "checker": checker ?? "",
          "checkedAt": checkedAt ?? "",
        });
      }
    }

    ScaffoldMessenger.of(context).showSnackBar(
      const SnackBar(content: Text("Đã nhập dữ liệu từ Excel")),
    );
  } catch (e) {
    ScaffoldMessenger.of(context).showSnackBar(
      SnackBar(content: Text("Lỗi nhập Excel: $e")),
    );
  }
}
Future<void> _importFromPdf() async {
  final XFile? file = await openFile(
    acceptedTypeGroups: [const XTypeGroup(label: 'pdf', extensions: ['pdf'])],
  );
  if (file == null) return;

  try {
    final bytes = await File(file.path).readAsBytes();
    final PdfDocument document = PdfDocument(inputBytes: bytes);

    String allText = '';
    for (int i = 0; i < document.pages.count; i++) {
      allText += PdfTextExtractor(document).extractText(startPageIndex: i);
    }
    document.dispose();

    final lines = allText.split('\n');
    for (var line in lines.skip(1)) { // bỏ qua header
      final parts = line.split('|');
      if (parts.length >= 7) { // có cả cột Khu vực
        final name = parts[1];
        final status = parts[2];
        final checker = parts[3];
        final checkedAt = parts[4];
        final room = parts[5];
        final area = parts[6];

        // Kiểm tra null/empty
        if (name.isEmpty || room.isEmpty || area.isEmpty) {
          continue; // bỏ qua dòng lỗi
        }

        final areaRef = _db.collection("areas").doc(area);

        // Nếu khu vực chưa có thì tạo document khu vực
        final areaDoc = await areaRef.get();
        if (!areaDoc.exists) {
          await areaRef.set({"name": area});
        }

        final roomRef = areaRef.collection("rooms").doc(room);

        // Nếu phòng chưa có thì tạo document phòng
        final roomDoc = await roomRef.get();
        if (!roomDoc.exists) {
          await roomRef.set({"name": room});
        }

        // Thêm thiết bị vào phòng
        await roomRef.collection("devices").add({
          "name": name,
          "status": status,
          "checker": checker,
          "checkedAt": checkedAt,
        });
      }
    }

    ScaffoldMessenger.of(context).showSnackBar(
      const SnackBar(content: Text("Đã nhập dữ liệu từ PDF")),
    );
  } catch (e) {
    ScaffoldMessenger.of(context).showSnackBar(
      SnackBar(content: Text("Lỗi nhập PDF: $e")),
    );
  }
}

}
