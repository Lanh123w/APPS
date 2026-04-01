import 'package:cloud_firestore/cloud_firestore.dart';

class FirestoreHelper {
  static final FirebaseFirestore _db = FirebaseFirestore.instance;

  // ===== Accounts =====
  static Future<void> createDefaultSuperAdmin() async {
    final snapshot = await _db.collection("accounts")
        .where("username", isEqualTo: "superadmin")
        .get();

    if (snapshot.docs.isEmpty) {
      await _db.collection("accounts").add({
        "username": "superadmin",
        "password": "123456", // ⚠️ nên hash
        "role": "superadmin",
        "active": true,
        "createdAt": DateTime.now().toIso8601String(),
      });
    }
  }

  // ===== Areas =====
  static Future<void> addArea(String name) async {
    await _db.collection("areas").doc(name).set({
      "name": name,
      "createdAt": DateTime.now().toIso8601String(),
    });
  }

  // ===== Rooms =====
  static Future<void> addRoom(String areaId, String roomName) async {
    await _db.collection("areas").doc(areaId).collection("rooms").doc(roomName).set({
      "name": roomName,
      "createdAt": DateTime.now().toIso8601String(),
    });
  }

  // ===== Facilities =====
  static Future<void> addFacility(String areaId, String roomId, String type, String status, String checkerName) async {
    await _db.collection("areas").doc(areaId).collection("rooms").doc(roomId).collection("facilities").add({
      "type": type,
      "status": status,
      "checkerName": checkerName,
      "updatedAt": DateTime.now().toIso8601String(),
    });
  }
}
