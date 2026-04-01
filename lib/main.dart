import 'dart:async';
import 'package:flutter/material.dart';
import 'package:firebase_core/firebase_core.dart';
import 'account_service.dart';
import 'package:cloud_firestore/cloud_firestore.dart';
import 'pages/login_page.dart';
import 'firebase_options.dart'; // nếu có file này
import 'dart:io' show Platform;
 // dùng nếu có firebase_options.dart  options: DefaultFirebaseOptions.currentPlatform
// Future<void> main() async {
//   WidgetsFlutterBinding.ensureInitialized();
//   await Firebase.initializeApp();
//   await ensureDefaultSuperAdmin(); // tạo superadmin mặc định
//   runApp(const FacilityApp());
// }

enum Role { superadmin, admin, checker, user }
Future<void> main() async {
  WidgetsFlutterBinding.ensureInitialized();

  if (Platform.isAndroid || Platform.isIOS) {
    // Mobile: dùng cấu hình mặc định từ google-services.json / GoogleService-Info.plist
    await Firebase.initializeApp();
  } else {
    // Desktop/Web: dùng firebase_options.dart
    await Firebase.initializeApp(options: DefaultFirebaseOptions.currentPlatform);
  }

  await ensureDefaultSuperAdmin(); // tạo superadmin mặc định
  runApp(const FacilityApp());
}

Future<void> ensureDefaultSuperAdmin() async {
  final db = FirebaseFirestore.instance;
  final snapshot = await db
      .collection("accounts")
      .where("username", isEqualTo: "superadmin")
      .limit(1)
      .get();

  if (snapshot.docs.isEmpty) {
    await AccountService.createAccount("superadmin", "123456", "superadmin");
    debugPrint("Tạo tài khoản superadmin mặc định thành công");
  } else {
    debugPrint("Đã có tài khoản superadmin");
  }
}



class FacilityApp extends StatelessWidget {
  const FacilityApp({super.key});

  @override
  Widget build(BuildContext context) {
    return MaterialApp(
      title: 'Quản lý cơ sở vật chất ',
      theme: ThemeData(
        colorScheme: const ColorScheme.light(
          primary: Colors.indigo,
          secondary: Colors.orange,
        ),
        scaffoldBackgroundColor: const Color(0xFFF8FFF8),
        appBarTheme: const AppBarTheme(
          backgroundColor: Colors.indigo,
          foregroundColor: Colors.white,
        ),
        elevatedButtonTheme: ElevatedButtonThemeData(
          style: ElevatedButton.styleFrom(
            backgroundColor: Colors.orange,
            foregroundColor: Colors.white,
          ),
        ),
      ),
      home: const LoginPage(),
    );
  }
}


// class HeaderBanner extends StatelessWidget {
//   const HeaderBanner({super.key});

//   @override
//   Widget build(BuildContext context) {
//     return Container(
//       color: Colors.indigo,
//       padding: const EdgeInsets.symmetric(horizontal: 16, vertical: 12),
//       child: Row(
//         mainAxisAlignment: MainAxisAlignment.spaceBetween,
//         children: [
//           Image.asset(
//             'assets/Logo.jpeg',
//             height: 48,
//             fit: BoxFit.contain,
//             errorBuilder: (_, __, ___) =>
//             const Icon(Icons.school, size: 32, color: Colors.white), ),
//           const SizedBox(width: 12),
//           const Text(
//             "Đại học Sài Gòn",
//             style: TextStyle(
//               fontSize: 22,
//               fontWeight: FontWeight.bold,
//               color: Colors.white,
//             ),
//           ),
//         ],
//       ),
//     );
//   }
// }

// Future<void> main() async {
//   WidgetsFlutterBinding.ensureInitialized();


  
//     await Firebase.initializeApp(
//       options: DefaultFirebaseOptions.currentPlatform,
//     );
  

//   await ensureDefaultSuperAdmin();

//   runApp(const FacilityApp());
// }

