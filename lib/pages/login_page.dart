import 'dart:async';
import 'package:flutter/material.dart';
import 'package:cloud_firestore/cloud_firestore.dart';
import 'package:shared_preferences/shared_preferences.dart';
import '../widgets/header_banner.dart';
import '../account_service.dart';
import '../main.dart';
import 'home_page.dart';

class LoginPage extends StatefulWidget {
  const LoginPage({super.key});

  @override
  State<LoginPage> createState() => _LoginPageState();
}

class _LoginPageState extends State<LoginPage> {
  final usernameController = TextEditingController();
  final passwordController = TextEditingController();
  bool rememberMe = false;

  int failedAttempts = 0;
  DateTime? lockUntil;

  Timer? _lockTimer;
  int _remainingSeconds = 0;

  @override
  void initState() {
    super.initState();
    _loadSavedCredentials();
  }

  Future<void> _loadSavedCredentials() async {
    final prefs = await SharedPreferences.getInstance();
    final savedUser = prefs.getString("username");
    final savedPass = prefs.getString("password");
    if (savedUser != null && savedPass != null) {
      usernameController.text = savedUser;
      passwordController.text = savedPass;
      rememberMe = true;
      setState(() {});
    }
  }

  Future<void> login() async {
    if (lockUntil != null && DateTime.now().isBefore(lockUntil!)) {
      _startCountdown();
      return;
    }

    final userData = await AccountService.login(
      usernameController.text.trim(),
      passwordController.text.trim(),
    );

    if (userData == null) {
      failedAttempts++;
      if (failedAttempts >= 5) {
        int minutes;
        switch (failedAttempts) {
          case 5: minutes = 1; break;
          case 6: minutes = 5; break;
          case 7: minutes = 10; break;
          case 8: minutes = 15; break;
          case 9: minutes = 20; break;
          case 10: minutes = 60; break;
          case 11: minutes = 240; break;
          default: minutes = 1440;
        }
        lockUntil = DateTime.now().add(Duration(minutes: minutes));
        _startCountdown();

        if (!mounted) return;
        ScaffoldMessenger.of(context).showSnackBar(
          SnackBar(content: Text("Sai quá nhiều lần, vui lòng thử lại sau $minutes phút")),
        );
      } else {
        if (!mounted) return;
        ScaffoldMessenger.of(context).showSnackBar(
          const SnackBar(content: Text("Sai tài khoản hoặc mật khẩu")),
        );
      }
      return;
    }

    failedAttempts = 0;
    lockUntil = null;
    _lockTimer?.cancel();
    _remainingSeconds = 0;

    final prefs = await SharedPreferences.getInstance();
    if (rememberMe) {
      await prefs.setString("username", usernameController.text.trim());
      await prefs.setString("password", passwordController.text.trim());
    } else {
      await prefs.remove("username");
      await prefs.remove("password");
    }
    // Lưu username thực tế từ Firestore để dùng lại
await prefs.setString("login_username", usernameController.text.trim());
await prefs.setString("login_password", passwordController.text.trim());
await prefs.setString("account_username", userData['username']);

    final roleStr = userData['role'] as String;
    final role = Role.values.firstWhere((r) => r.name == roleStr);

    await FirebaseFirestore.instance
        .collection("accounts")
        .doc(userData['id'])
        .update({
      "isOnline": true,
      "lastSeen": DateTime.now(),
    });

    if (!mounted) return;
    Navigator.pushReplacement(
      context,
      MaterialPageRoute(
        builder: (_) => HomePage(
          username: userData['username'],
          role: role,
          userId: userData['id'],
        ),
      ),
    );
  }

  void _startCountdown() {
    _lockTimer?.cancel();
    _remainingSeconds = lockUntil!.difference(DateTime.now()).inSeconds;

    _lockTimer = Timer.periodic(const Duration(seconds: 1), (timer) {
      final diff = lockUntil!.difference(DateTime.now()).inSeconds;
      if (diff <= 0) {
        timer.cancel();
        lockUntil = null;
        setState(() => _remainingSeconds = 0);
        if (!mounted) return;
        ScaffoldMessenger.of(context).showSnackBar(
          const SnackBar(content: Text("Bạn có thể thử lại đăng nhập")),
        );
      } else {
        setState(() => _remainingSeconds = diff);
      }
    });
  }

  @override
  void dispose() {
    _lockTimer?.cancel();
    usernameController.dispose();
    passwordController.dispose();
    super.dispose();
  }

  @override
  Widget build(BuildContext context) {
    final totalMinutes = _remainingSeconds ~/ 60;
    final hours = totalMinutes ~/ 60;
    final minutes = totalMinutes % 60;
    final seconds = _remainingSeconds % 60;
    final FocusNode usernameFocus = FocusNode();
    final FocusNode passwordFocus = FocusNode();
    return Scaffold(
      body: Column(
        children: [
          const HeaderBanner(),
          Expanded(
            child: Padding(
              padding: const EdgeInsets.all(16),
              child: Column(children: [
                const Text("Đăng nhập",
                    style: TextStyle(fontSize: 20, fontWeight: FontWeight.bold)),
                TextField(
                  controller: usernameController,
                  focusNode: usernameFocus,
                  decoration: const InputDecoration(labelText: "Tên đăng nhập"),
                  textInputAction: TextInputAction.next,
                  onSubmitted: (_) {
                    FocusScope.of(context).requestFocus(passwordFocus);
                  },
                ),
                TextField(
                  controller: passwordController,
                  focusNode: passwordFocus,
                  decoration: const InputDecoration(labelText: "Mật khẩu"),
                  obscureText: true,
                  textInputAction: TextInputAction.done,
                  onSubmitted: (_) {
                    login();
                  },
                ),
                Row(
                  children: [
                    Checkbox(
                      value: rememberMe,
                      onChanged: (val) {
                        setState(() => rememberMe = val ?? false);
                      },
                    ),
                    const Text("Nhớ mật khẩu"),
                    const Spacer(),
                    TextButton(
                      onPressed: () {
                        ScaffoldMessenger.of(context).showSnackBar(
                          const SnackBar(
                            content: Text("Liên hệ quản trị viên để được cấp lại mật khẩu"),
                          ),
                        );
                      },
                      child: const Text("Quên mật khẩu?"),
                    ),
                  ],
                ),
                const SizedBox(height: 20),
                ElevatedButton(onPressed: login, child: const Text("Đăng nhập")),
                if (_remainingSeconds > 0) ...[
                  const SizedBox(height: 12),
                  Text(
                    "Thời gian khóa còn lại: $hours giờ $minutes phút $seconds giây",
                    style: const TextStyle(color: Colors.red, fontWeight: FontWeight.w600),
                  ),
                  const SizedBox(height: 6),
                  LinearProgressIndicator(
                    value: lockUntil == null
                        ? 0
                        : _remainingSeconds / lockUntil!.difference(DateTime.now()).inSeconds,
                    minHeight: 6,
                    color: Colors.red,
                    backgroundColor: Colors.red.withValues(alpha: 0.2),
                  ),
                ],
              ]),
            ),
          ),
        ],
      ),
    );
  }
}
