import 'package:flutter/material.dart';
import 'account_service.dart';
import 'package:cloud_firestore/cloud_firestore.dart';
import 'app_footer.dart';
import 'pages/login_page.dart';
class ProfilePage extends StatefulWidget {
  final String username;
  const ProfilePage({super.key, required this.username});

  @override
  State<ProfilePage> createState() => _ProfilePageState();
}

class _ProfilePageState extends State<ProfilePage> {
  final nameCtrl = TextEditingController();
  final dobCtrl = TextEditingController();
  final oldPassCtrl = TextEditingController();
  final newPassCtrl = TextEditingController();

  @override
  void initState() {
    super.initState();
    _loadProfile();
  }

  Future<void> _loadProfile() async {
    final snapshot = await FirebaseFirestore.instance
        .collection("accounts")
        .where("username", isEqualTo: widget.username)
        .limit(1)
        .get();

    if (snapshot.docs.isNotEmpty) {
      final data = snapshot.docs.first.data();
      setState(() {
        nameCtrl.text = data["fullName"] ?? "";
        dobCtrl.text = data["dob"] ?? "";
      });
    }
  }

  Future<void> saveProfile() async {
    try {
      await AccountService.updateProfile(
        widget.username,
        fullName: nameCtrl.text.trim(),
        dob: dobCtrl.text.trim(),
      );

      ScaffoldMessenger.of(context).showSnackBar(
        const SnackBar(content: Text("Cập nhật hồ sơ thành công")),
      );
    } catch (e) {
      ScaffoldMessenger.of(context).showSnackBar(
        SnackBar(content: Text("Lỗi khi lưu hồ sơ: $e")),
      );
    }
  }

  Future<void> changePassword() async {
    try {
      final oldPass = oldPassCtrl.text.trim();
      final newPass = newPassCtrl.text.trim();

      if (oldPass.isEmpty || newPass.isEmpty) {
        ScaffoldMessenger.of(context).showSnackBar(
          const SnackBar(content: Text("Vui lòng nhập đủ mật khẩu cũ và mới")),
        );
        return;
      }

      final userData = await AccountService.login(widget.username, oldPass);
      if (userData == null) {
        ScaffoldMessenger.of(context).showSnackBar(
          const SnackBar(content: Text("Mật khẩu cũ không đúng")),
        );
        return;
      }

      final hashedNew = AccountService.hashPassword(newPass);
      final snapshot = await FirebaseFirestore.instance
          .collection("accounts")
          .where("username", isEqualTo: widget.username)
          .limit(1)
          .get();

      if (snapshot.docs.isNotEmpty) {
        final docId = snapshot.docs.first.id;
        await FirebaseFirestore.instance
            .collection("accounts")
            .doc(docId)
            .update({"password": hashedNew});
      }

      oldPassCtrl.clear();
      newPassCtrl.clear();

      ScaffoldMessenger.of(context).showSnackBar(
        const SnackBar(content: Text("Đổi mật khẩu thành công")),
      );
    } catch (e) {
      ScaffoldMessenger.of(context).showSnackBar(
        SnackBar(content: Text("Lỗi khi đổi mật khẩu: $e")),
      );
    }
  }

  void logout() {
    Navigator.pushAndRemoveUntil(
      context,
      MaterialPageRoute(builder: (_) => const LoginPage()),
      (route) => false,
    );
  }

  @override
  Widget build(BuildContext context) {
    // Luôn dùng ảnh mặc định
    ImageProvider avatarImage = const AssetImage('assets/default_avatar.png');

    return Scaffold(
      appBar: AppBar(
        title: const Text("Hồ sơ cá nhân"),
        actions: [
          IconButton(
            icon: const Icon(Icons.logout),
            tooltip: "Đăng xuất",
            onPressed: logout,
          ),
        ],
      ),
      body: SingleChildScrollView(
        padding: const EdgeInsets.all(16),
        child: Column(children: [
          CircleAvatar(
            radius: 40,
            backgroundImage: avatarImage,
            child: const Icon(Icons.person, size: 40, color: Colors.white),
          ),
          const SizedBox(height: 20),
          TextField(
              controller: nameCtrl,
              decoration: const InputDecoration(labelText: "Họ và tên")),
          TextField(
              controller: dobCtrl,
              decoration:
                  const InputDecoration(labelText: "Ngày sinh (YYYY-MM-DD)")),
          const SizedBox(height: 20),
          ElevatedButton(onPressed: saveProfile, child: const Text("Lưu hồ sơ")),
          const SizedBox(height: 20),
          TextField(
            controller: oldPassCtrl,
            decoration: const InputDecoration(labelText: "Mật khẩu cũ"),
            obscureText: true,
          ),
          TextField(
            controller: newPassCtrl,
            decoration: const InputDecoration(labelText: "Mật khẩu mới"),
            obscureText: true,
          ),
          const SizedBox(height: 20),
          ElevatedButton(
            onPressed: changePassword,
            style: ElevatedButton.styleFrom(backgroundColor: Colors.blue),
            child: const Text("Đổi mật khẩu"),
          ),
          const SizedBox(height: 20),
          ElevatedButton(
            onPressed: logout,
            style: ElevatedButton.styleFrom(backgroundColor: Colors.red),
            child: const Text("Đăng xuất"),
          ),
        ]),
      ),
      bottomNavigationBar: const AppFooter(),
    );
  }
}
