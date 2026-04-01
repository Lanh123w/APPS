import 'package:cloud_firestore/cloud_firestore.dart';

class FacilityService {
  static final FirebaseFirestore _db = FirebaseFirestore.instance;

  // ====== Thêm khu ======
  static Future<void> addArea(String name) async {
    await _db.collection("areas").doc(name).set({
      "name": name,
      "createdAt": DateTime.now().toIso8601String(),
    });
  }

  // ====== Xóa khu ======
  static Future<void> deleteArea(String areaId) async {
    await _db.collection("areas").doc(areaId).delete();
  }

  // ====== Thêm phòng ======
  static Future<void> addRoom(String areaId, String roomName) async {
    await _db
        .collection("areas")
        .doc(areaId)
        .collection("rooms")
        .doc(roomName)
        .set({
      "name": roomName,
      "createdAt": DateTime.now().toIso8601String(),
    });
  }

  // ====== Xóa phòng ======
  static Future<void> deleteRoom(String areaId, String roomId) async {
    await _db.collection("areas").doc(areaId).collection("rooms").doc(roomId).delete();
  }

  // ====== Thêm thiết bị ======
  static Future<void> addDevice(
    String areaId,
    String roomId,
    String name,
    String status,
    String checker,
  ) async {
    await _db
        .collection("areas")
        .doc(areaId)
        .collection("rooms")
        .doc(roomId)
        .collection("devices")
        .add({
      "name": name,
      "status": status,
      "checker": checker,
      "checkedAt": DateTime.now().toIso8601String(),
      "updatedAt": DateTime.now().toIso8601String(),
    });
  }

  // ====== Lấy danh sách thiết bị theo phòng ======
  static Stream<QuerySnapshot> getDevicesByRoom(String areaId, String roomId) {
    return _db
        .collection("areas")
        .doc(areaId)
        .collection("rooms")
        .doc(roomId)
        .collection("devices")
        .snapshots();
  }

  // ====== Cập nhật trạng thái thiết bị ======
  static Future<void> updateDeviceStatus(
    String areaId,
    String roomId,
    String deviceId,
    String status,
    String checker,
  ) async {
    await _db
        .collection("areas")
        .doc(areaId)
        .collection("rooms")
        .doc(roomId)
        .collection("devices")
        .doc(deviceId)
        .update({
      "status": status,
      "checker": checker,
      "updatedAt": DateTime.now().toIso8601String(),
    });
  }

  // ====== Xóa thiết bị ======
  static Future<void> deleteDevice(String areaId, String roomId, String deviceId) async {
    await _db
        .collection("areas")
        .doc(areaId)
        .collection("rooms")
        .doc(roomId)
        .collection("devices")
        .doc(deviceId)
        .delete();
  }
}
