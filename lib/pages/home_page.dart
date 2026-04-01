import 'package:flutter/material.dart';
import 'package:cloud_firestore/cloud_firestore.dart';
import 'package:quan_ly_co_so_vat_chat/manage_facilities_page.dart';
import '../widgets/header_banner.dart';
import '../checker_page.dart';
import '../manage_accounts_page.dart';
import '../manage_online_page.dart';
import '../user_view_page.dart';
import '../manage_campus_page.dart';
import '../profile_page.dart';
import '../device_stats_page.dart';
import '../borrow_management_page.dart';
import '../ReportManagementPage.dart';
import '../app_footer.dart';
import '../main.dart';
import 'login_page.dart';
import 'inventory_page.dart';
import 'maintenance_page.dart';
import 'report_export_page.dart';
import 'device_filter_page.dart';
import 'info_page.dart';
import 'package:firebase_auth/firebase_auth.dart';
import '../pages/login_page.dart';

class HomePage extends StatelessWidget {
  final String username;
  final Role role;
  final String userId;
  const HomePage({
    super.key,
    required this.username,
    required this.role,
    required this.userId,
  });

  bool hasRole(Role r) => role == r || role == Role.superadmin;

  @override
  Widget build(BuildContext context) {
    // Lấy kích thước màn hình để điều chỉnh số cột
    final width = MediaQuery.of(context).size.width;
    int crossAxisCount = 2; // mặc định mobile
    if (width > 1200) {
      crossAxisCount = 4; // desktop lớn
    } else if (width > 800) {
      crossAxisCount = 3; // tablet / desktop vừa
    }

    return Scaffold(
      body: Column(
        children: [
          const HeaderBanner(),
          Expanded(
            child: Padding(
              padding: const EdgeInsets.all(12),
              child: Column(
                crossAxisAlignment: CrossAxisAlignment.start,
                children: [
                  Text(
                    "Xin chào $username",
                    style: const TextStyle(
                      fontSize: 20,
                      fontWeight: FontWeight.bold,
                    ),
                  ),
                  Text(
                    "Quyền: ${role.name}",
                    style: const TextStyle(fontSize: 16, color: Colors.grey),
                  ),
                  const SizedBox(height: 16),
                  Expanded(
                    child: Center(
                      child: ConstrainedBox(
                        constraints: const BoxConstraints(maxWidth: 1000),
                        child: GridView.count(
                          crossAxisCount: crossAxisCount,
                          crossAxisSpacing: 12,
                          mainAxisSpacing: 12,
                          childAspectRatio: 1,
                          children: [
                            // Superadmin & Admin
                            if (role == Role.superadmin ||
                                role == Role.admin) ...[
                              _buildFeatureCard(
                                context,
                                icon: Icons.apartment,
                                label: "Quản lý khu/phòng",
                                onTap: () => Navigator.push(
                                  context,
                                  MaterialPageRoute(
                                    builder: (_) =>
                                        ManageCampusPage(username: username),
                                  ),
                                ),
                              ),
                              _buildFeatureCard(
                                context,
                                icon: Icons.supervised_user_circle,
                                label: "Quản lý tài khoản",
                                onTap: () => Navigator.push(
                                  context,
                                  MaterialPageRoute(
                                    builder: (_) => const ManageAccountsPage(),
                                  ),
                                ),
                              ),
                              _buildFeatureCard(
                                context,
                                icon: Icons.online_prediction,
                                label: "Quản lý online",
                                onTap: () => Navigator.push(
                                  context,
                                  MaterialPageRoute(
                                    builder: (_) => const ManageOnlinePage(),
                                  ),
                                ),
                              ),
                              _buildFeatureCard(
                                context,
                                icon: Icons.build,
                                label: "Cập nhật thiết bị",
                                onTap: () => Navigator.push(
                                  context,
                                  MaterialPageRoute(
                                    builder: (_) =>
                                        CheckerPage(username: username),
                                  ),
                                ),
                              ),
                              _buildFeatureCard(
                                context,
                                icon: Icons.visibility,
                                label: "Xem thiết bị",
                                onTap: () => Navigator.push(
                                  context,
                                  MaterialPageRoute(
                                    builder: (_) => const UserViewPage(),
                                  ),
                                ),
                              ),
                              _buildFeatureCard(
                                context,
                                icon: Icons.pie_chart,
                                label: "Thống kê thiết bị",
                                onTap: () => Navigator.push(
                                  context,
                                  MaterialPageRoute(
                                    builder: (_) => const DeviceStatsPage(),
                                  ),
                                ),
                              ),
                              _buildFeatureCard(
                                context,
                                icon: Icons.report_problem,
                                label: "Quản lý báo hỏng",
                                onTap: () => Navigator.push(
                                  context,
                                  MaterialPageRoute(
                                    builder: (_) =>
                                        ReportManagementPage(role: role.name),
                                  ),
                                ),
                              ),
                              _buildFeatureCard(
                                context,
                                icon: Icons.bar_chart,
                                label: "Xuất báo cáo",
                                onTap: () => Navigator.push(
                                  context,
                                  MaterialPageRoute(
                                    builder: (_) => const ReportExportPage(),
                                  ),
                                ),
                              ),
                            ],

                            // Checker
                            if (role == Role.checker) ...[
                              _buildFeatureCard(
                                context,
                                icon: Icons.build,
                                label: "Cập nhật thiết bị",
                                onTap: () => Navigator.push(
                                  context,
                                  MaterialPageRoute(
                                    builder: (_) =>
                                        CheckerPage(username: username),
                                  ),
                                ),
                              ),
                              _buildFeatureCard(
                                context,
                                icon: Icons.visibility,
                                label: "Xem thiết bị",
                                onTap: () => Navigator.push(
                                  context,
                                  MaterialPageRoute(
                                    builder: (_) => const UserViewPage(),
                                  ),
                                ),
                              ),
                              _buildFeatureCard(
                                context,
                                icon: Icons.pie_chart,
                                label: "Thống kê thiết bị",
                                onTap: () => Navigator.push(
                                  context,
                                  MaterialPageRoute(
                                    builder: (_) => const DeviceStatsPage(),
                                  ),
                                ),
                              ),
                              _buildFeatureCard(
                                context,
                                icon: Icons.apartment,
                                label: "Quản lý khu/phòng",
                                onTap: () => Navigator.push(
                                  context,
                                  MaterialPageRoute(
                                    builder: (_) =>
                                        ManageCampusPage(username: username),
                                  ),
                                ),
                              ),
                            ],

                            if (role == Role.superadmin ||
                                role == Role.admin ||
                                role == Role.checker)
                              _buildFeatureCard(
                                context,
                                icon: Icons.build_circle,
                                label: "Bảo trì định kỳ",
                                onTap: () => Navigator.push(
                                  context,
                                  MaterialPageRoute(
                                    builder: (_) => const MaintenancePage(),
                                  ),
                                ),
                              ),

                            if (role == Role.superadmin || role == Role.admin)
                              _buildFeatureCard(
                                context,
                                icon: Icons.inventory,
                                label: "Tồn kho thiết bị",
                                onTap: () => Navigator.push(
                                  context,
                                  MaterialPageRoute(
                                    builder: (_) => const InventoryPage(),
                                  ),
                                ),
                              ),

                            // User
                            if (role == Role.user)
                              _buildFeatureCard(
                                context,
                                icon: Icons.visibility,
                                label: "Xem thiết bị",
                                onTap: () => Navigator.push(
                                  context,
                                  MaterialPageRoute(
                                    builder: (_) => const UserViewPage(),
                                  ),
                                ),
                              ),

                            _buildFeatureCard(
                              context,
                              icon: Icons.assignment,
                              label: "Thiết bị cho mượn",
                              onTap: () => Navigator.push(
                                context,
                                MaterialPageRoute(
                                  builder: (_) => BorrowManagementPage(
                                    role: role.name,
                                    username: username,
                                  ),
                                ),
                              ),
                            ),
                            _buildFeatureCard(
                              context,
                              icon: Icons.person,
                              label: "Hồ sơ cá nhân",
                              onTap: () => Navigator.push(
                                context,
                                MaterialPageRoute(
                                  builder: (_) =>
                                      ProfilePage(username: username),
                                ),
                              ),
                            ),
                            _buildFeatureCard(
                              context,
                              icon: Icons.filter_alt,
                              label: "Tìm kiếm & lọc",
                              onTap: () => Navigator.push(
                                context,
                                MaterialPageRoute(
                                  builder: (_) => const DeviceFilterPage(),
                                ),
                              ),
                            ),
                            _buildFeatureCard(
                              context,
                              icon: Icons.logout,
                              label: "Đăng xuất",
                              onTap: () async {
                                await FirebaseFirestore.instance
                                    .collection("accounts")
                                    .doc(userId)
                                    .update({
                                      "isOnline": false,
                                      "lastSeen": DateTime.now(),
                                    });
                                Navigator.pushAndRemoveUntil(
                                  context,
                                  MaterialPageRoute(
                                    builder: (_) => const LoginPage(),
                                  ),
                                  (route) => false,
                                );
                              },
                            ),
                            _buildFeatureCard(
                              context,
                              icon: Icons.info_outline,
                              label: "Thông tin app",
                              onTap: () => Navigator.push(
                                context,
                                MaterialPageRoute(
                                  builder: (_) => const InfoPage(),
                                ),
                              ),
                            ),
                          ],
                        ),
                      ),
                    ),
                  ),
                ],
              ),
            ),
          ),
        ],
      ),
      bottomNavigationBar: const AppFooter(),
    );
  }
}

Widget _buildFeatureCard(
  BuildContext context, {
  required IconData icon,
  required String label,
  required VoidCallback onTap,
}) {
  return InkWell(
    onTap: onTap,
    borderRadius: BorderRadius.circular(10),
    child: Container(
      decoration: BoxDecoration(
        color: Theme.of(context).colorScheme.secondary.withOpacity(0.08),
        borderRadius: BorderRadius.circular(10),
        border: Border.all(color: Theme.of(context).colorScheme.secondary),
      ),
      padding: const EdgeInsets.all(8),
      child: Column(
        mainAxisAlignment: MainAxisAlignment.center,
        children: [
          Icon(icon, size: 28, color: Theme.of(context).colorScheme.secondary),
          const SizedBox(height: 6),
          Text(
            label,
            textAlign: TextAlign.center,
            style: const TextStyle(fontSize: 13, fontWeight: FontWeight.w500),
          ),
        ],
      ),
    ),
  );
}
