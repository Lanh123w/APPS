import 'package:cloud_firestore/cloud_firestore.dart';
import 'dart:convert';
import 'package:crypto/crypto.dart';

class AccountService {
  static final FirebaseFirestore _db = FirebaseFirestore.instance;

  // ===== Hash mật khẩu bằng SHA-256 =====
  static String hashPassword(String password) {
    final bytes = utf8.encode(password);
    final digest = sha256.convert(bytes);
    return digest.toString();
  }

  // ===== Tạo tài khoản =====
  static Future<void> createAccount(String username, String password, String role) async {
    final hashedPassword = hashPassword(password);

    await _db.collection("accounts").add({
      "username": username,
      "password": hashedPassword,
      "role": role,
      "active": true,
      "createdAt": DateTime.now().toIso8601String(),
      "fullName": "",
      "dob": "",
      "avatarUrl": "", // vẫn giữ trường này để dùng ảnh mặc định
    });
  }

  // ===== Lấy danh sách tài khoản =====
  static Future<List<Map<String, dynamic>>> getAccounts() async {
    final snapshot = await _db.collection("accounts").get();
    return snapshot.docs.map((doc) {
      final data = doc.data();
      return {
        "id": doc.id,
        "username": data["username"],
        "role": data["role"],
        "active": data["active"],
        "createdAt": data["createdAt"],
        "fullName": data["fullName"] ?? "",
        "dob": data["dob"] ?? "",
        "avatarUrl": "", // luôn trả về rỗng để dùng ảnh mặc định
      };
    }).toList();
  }

  // ===== Vô hiệu hóa tài khoản =====
  static Future<void> deactivateAccount(String id) async {
    await _db.collection("accounts").doc(id).update({"active": false});
  }

  // ===== Kích hoạt tài khoản =====
  static Future<void> activateAccount(String id) async {
    await _db.collection("accounts").doc(id).update({"active": true});
  }

  // ===== Đăng nhập =====
  static Future<Map<String, dynamic>?> login(String username, String password) async {
    final hashedPassword = hashPassword(password);

    final snapshot = await _db
        .collection("accounts")
        .where("username", isEqualTo: username)
        .limit(1)
        .get();

    if (snapshot.docs.isEmpty) return null;

    final doc = snapshot.docs.first;
    final data = doc.data();

    if (data["password"] == hashedPassword && (data["active"] ?? false) == true){
      return {
        "id": doc.id,
        "username": data["username"],
        "role": data["role"],
        "active": data["active"],
        "fullName": data["fullName"] ?? "",
        "dob": data["dob"] ?? "",
        "avatarUrl": "", // luôn dùng ảnh mặc định
      };
    } else {
      return null;
    }
  }

  // ===== Cập nhật thông tin cá nhân =====
  static Future<void> updateProfile(
    String username, {
    String? fullName,
    String? dob,
  }) async {
    final snapshot = await _db.collection("accounts")
        .where("username", isEqualTo: username)
        .limit(1)
        .get();

    if (snapshot.docs.isNotEmpty) {
      final docId = snapshot.docs.first.id;
      final data = <String, dynamic>{};
      if (fullName != null) data['fullName'] = fullName;
      if (dob != null) data['dob'] = dob;

      await _db.collection("accounts").doc(docId).update(data);
    }
  }
}
