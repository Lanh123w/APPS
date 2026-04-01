import 'package:flutter/material.dart';
import 'package:cloud_firestore/cloud_firestore.dart';
import 'dart:convert';
import 'package:crypto/crypto.dart';
import 'app_footer.dart';
class ManageAccountsPage extends StatefulWidget {
  const ManageAccountsPage({super.key});

  @override
  State<ManageAccountsPage> createState() => _ManageAccountsPageState();
}

class _ManageAccountsPageState extends State<ManageAccountsPage> {
  final usernameController = TextEditingController();
  final passwordController = TextEditingController();
  String selectedRole = "user";

  final FirebaseFirestore _db = FirebaseFirestore.instance;

  String hashPassword(String password) {
    final bytes = utf8.encode(password);
    final digest = sha256.convert(bytes);
    return digest.toString();
  }

  Future<void> createAccount() async {
    final username = usernameController.text.trim();
    final password = passwordController.text.trim();
    if (username.isEmpty || password.isEmpty) return;

    final hashedPassword = hashPassword(password);

    await _db.collection("accounts").add({
      "username": username,
      "password": hashedPassword,
      "role": selectedRole,
      "active": true,
      "createdAt": DateTime.now().toIso8601String(),
    });

    usernameController.clear();
    passwordController.clear();
  }

  Future<void> toggleAccount(String id, bool active, String role) async {
    // Không cho admin vô hiệu hóa superadmin
    if (role == "superadmin") {
      ScaffoldMessenger.of(context).showSnackBar(
        const SnackBar(content: Text("Không thể vô hiệu hóa Superadmin")),
      );
      return;
    }
    await _db.collection("accounts").doc(id).update({"active": !active});
  }

  Future<void> updateRole(String id, String newRole, String currentRole) async {
    // Không cho admin thay đổi role của superadmin
    if (currentRole == "superadmin") {
      ScaffoldMessenger.of(context).showSnackBar(
        const SnackBar(content: Text("Không thể thay đổi quyền của Superadmin")),
      );
      return;
    }
    await _db.collection("accounts").doc(id).update({"role": newRole});
  }

  Future<void> deleteAccount(String id, String role) async {
    // Không cho admin xoá superadmin
    if (role == "superadmin") {
      ScaffoldMessenger.of(context).showSnackBar(
        const SnackBar(content: Text("Không thể xoá Superadmin")),
      );
      return;
    }
    await _db.collection("accounts").doc(id).delete();
  }

  Future<void> resetPassword(String id, String username, String role) async {
    // Không cho admin đặt lại mật khẩu của superadmin
    if (role == "superadmin") {
      ScaffoldMessenger.of(context).showSnackBar(
        const SnackBar(content: Text("Không thể đặt lại mật khẩu Superadmin")),
      );
      return;
    }

    final newPassController = TextEditingController();

    await showDialog(
      context: context,
      builder: (ctx) {
        return AlertDialog(
          title: Text("Đặt lại mật khẩu cho $username"),
          content: TextField(
            controller: newPassController,
            decoration: const InputDecoration(labelText: "Mật khẩu mới"),
            obscureText: true,
          ),
          actions: [
            TextButton(
              onPressed: () => Navigator.pop(ctx),
              child: const Text("Hủy"),
            ),
            ElevatedButton(
              onPressed: () async {
                final newPass = newPassController.text.trim();
                if (newPass.isEmpty) return;

                final hashed = hashPassword(newPass);
                await _db.collection("accounts").doc(id).update({
                  "password": hashed,
                });

                Navigator.pop(ctx);
                ScaffoldMessenger.of(context).showSnackBar(
                  const SnackBar(content: Text("Đặt lại mật khẩu thành công")),
                );
              },
              child: const Text("Xác nhận"),
            ),
          ],
        );
      },
    );
  }

  @override
  void dispose() {
    usernameController.dispose();
    passwordController.dispose();
    super.dispose();
  }

  @override
  Widget build(BuildContext context) {
    return Scaffold(
      appBar: AppBar(title: const Text("Quản lý tài khoản")),
      body: SingleChildScrollView(
        padding: const EdgeInsets.all(16),
        child: Column(
          children: [
            _buildAddAccountSection(),
            const SizedBox(height: 20),
            StreamBuilder<QuerySnapshot>(
              stream: _db.collection("accounts").orderBy("createdAt", descending: true).snapshots(),
              builder: (context, snapshot) {
                if (!snapshot.hasData) return const Center(child: CircularProgressIndicator());
                final accounts = snapshot.data!.docs;

                if (accounts.isEmpty) {
                  return const Center(child: Text("Chưa có tài khoản nào"));
                }

                return Column(
                  crossAxisAlignment: CrossAxisAlignment.start,
                  children: accounts.map((acc) {
                    final data = acc.data() as Map<String, dynamic>;
                    final isActive = data['active'] == true;
                    final id = acc.id;
                    final role = data['role'] ?? "user";

                    return Card(
                      elevation: 3,
                      child: ListTile(
                        leading: CircleAvatar(
                          child: Text(data['username'][0].toUpperCase()),
                        ),
                        title: Text("${data['username']}"),
                        subtitle: Text(
                          "Quyền: $role\n"
                          "Trạng thái: ${isActive ? "Hoạt động" : "Vô hiệu hóa"}",
                        ),
                        isThreeLine: true,
                        trailing: PopupMenuButton<String>(
                          onSelected: (value) async {
                            if (value == "deactivate") {
                              await toggleAccount(id, isActive, role);
                            } else if (value == "activate") {
                              await toggleAccount(id, isActive, role);
                            } else if (value == "delete") {
                              await deleteAccount(id, role);
                            } else if (value == "resetPassword") {
                              await resetPassword(id, data['username'], role);
                            } else {
                              await updateRole(id, value, role);
                            }
                          },
                          itemBuilder: (context) {
                            final items = <PopupMenuEntry<String>>[];

                            if (isActive) {
                              items.add(const PopupMenuItem(value: "deactivate", child: Text("Vô hiệu hóa")));
                            } else {
                              items.add(const PopupMenuItem(value: "activate", child: Text("Kích hoạt")));
                            }

                            items.addAll([
                              const PopupMenuItem(value: "superadmin", child: Text("Thăng hạng Superadmin")),
                              const PopupMenuItem(value: "admin", child: Text("Thăng/Giáng hạng Admin")),
                              const PopupMenuItem(value: "checker", child: Text("Thăng/Giáng hạng Checker")),
                              const PopupMenuItem(value: "user", child: Text("Giáng hạng User")),
                              const PopupMenuItem(value: "delete", child: Text("Xóa tài khoản")),
                            ]);

                            if (role != "superadmin") {
                              items.add(const PopupMenuItem(value: "resetPassword", child: Text("Đặt lại mật khẩu")));
                            }

                            return items;
                          },
                        ),
                      ),
                    );
                  }).toList(),
                );
              },
            ),
          ],
        ),
      ),
      bottomNavigationBar: const AppFooter(),
    );
  }

  Widget _buildAddAccountSection() {
    return Card(
      elevation: 3,
      child: Padding(
        padding: const EdgeInsets.all(12),
        child: Column(
          children: [
            TextField(
              controller: usernameController,
              decoration: const InputDecoration(
                labelText: "Tên đăng nhập",
                prefixIcon: Icon(Icons.person),
              ),
            ),
            TextField(
              controller: passwordController,
              decoration: const InputDecoration(
                labelText: "Mật khẩu",
                prefixIcon: Icon(Icons.lock),
              ),
              obscureText: true,
            ),
            DropdownButton<String>(
              value: selectedRole,
              isExpanded: true,
              items: const [
                DropdownMenuItem(value: "superadmin", child: Text("SuperAdmin")),
                DropdownMenuItem(value: "admin", child: Text("Admin")),
                DropdownMenuItem(value: "checker", child: Text("Bộ phận kiểm tra")),
                DropdownMenuItem(value: "user", child: Text("User")),
              ],
              onChanged: (val) => setState(() => selectedRole = val!),
            ),
            const SizedBox(height: 10),
            ElevatedButton.icon(
              onPressed: createAccount,
              icon: const Icon(Icons.add),
              label: const Text("Tạo tài khoản"),
              style: ElevatedButton.styleFrom(
                backgroundColor: Colors.blue,
                foregroundColor: Colors.white,
              ),
            ),
          ],
        ),
      ),
    );
  }
}
