import 'package:flutter/material.dart';
import '../app_footer.dart';
import 'package:package_info_plus/package_info_plus.dart';
import 'dart:io' show Platform;

class InfoPage extends StatefulWidget {
  const InfoPage({super.key});

  @override
  State<InfoPage> createState() => _InfoPageState();
}

class _InfoPageState extends State<InfoPage> {
  String appVersion = '1.0.0+1';
  String buildNumber = 'Build 1';

  @override
  void initState() {
    super.initState();
    _loadAppInfo();
  }

  Future<void> _loadAppInfo() async {
    try {
      PackageInfo packageInfo = await PackageInfo.fromPlatform();
      setState(() {
        appVersion = packageInfo.version;
        buildNumber = packageInfo.buildNumber;
      });
    } catch (e) {
      // Fallback
    }
  }

  @override
  Widget build(BuildContext context) {
    return Scaffold(
      appBar: AppBar(
        title: Row(
          children: [
            Image.asset(
              'assets/Logo.jpeg',
              height: 40,
              errorBuilder: (_, __, ___) =>
                  Icon(Icons.school, color: Colors.white),
            ),
            SizedBox(width: 12),
            Text(
              'Thông tin ứng dụng',
              style: TextStyle(fontSize: 20, fontWeight: FontWeight.bold),
            ),
          ],
        ),
        backgroundColor: Colors.indigo,
        foregroundColor: Colors.white,
      ),
      body: SingleChildScrollView(
        padding: EdgeInsets.all(16),
        child: Column(
          crossAxisAlignment: CrossAxisAlignment.start,
          children: [
            // App Header Card
            Card(
              elevation: 8,
              shape: RoundedRectangleBorder(
                borderRadius: BorderRadius.circular(16),
              ),
              child: Container(
                decoration: BoxDecoration(
                  gradient: LinearGradient(
                    colors: [Colors.indigo.shade400, Colors.indigo.shade600],
                    begin: Alignment.topLeft,
                    end: Alignment.bottomRight,
                  ),
                  borderRadius: BorderRadius.circular(16),
                ),
                padding: EdgeInsets.all(24),
                child: Column(
                  children: [
                    Icon(
                      Icons.inventory_2_outlined,
                      size: 80,
                      color: Colors.white,
                    ),
                    SizedBox(height: 16),
                    Text(
                      'QUẢN LÝ CƠ SỞ VẬT CHẤT',
                      style: TextStyle(
                        fontSize: 22,
                        fontWeight: FontWeight.bold,
                        color: Colors.white,
                      ),
                      textAlign: TextAlign.center,
                    ),
                    Text(
                      'Hệ thống quản lý',
                      style: TextStyle(fontSize: 16, color: Colors.white70),
                    ),
                    SizedBox(height: 20),
                    Container(
                      padding: EdgeInsets.symmetric(
                        horizontal: 20,
                        vertical: 12,
                      ),
                      decoration: BoxDecoration(
                        color: Colors.white.withOpacity(0.2),
                        borderRadius: BorderRadius.circular(25),
                      ),
                      child: Column(
                        children: [
                          Text(
                            'Phiên bản',
                            style: TextStyle(
                              color: Colors.white,
                              fontWeight: FontWeight.w600,
                            ),
                          ),
                          Text(
                            appVersion,
                            style: TextStyle(
                              color: Colors.white,
                              fontSize: 20,
                              fontWeight: FontWeight.bold,
                            ),
                          ),
                          Text(
                            '($buildNumber)',
                            style: TextStyle(
                              color: Colors.white70,
                              fontSize: 14,
                            ),
                          ),
                          Text(
                            Platform.isAndroid
                                ? 'Android'
                                : Platform.isIOS
                                ? 'iOS'
                                : 'Desktop/Web',
                            style: TextStyle(color: Colors.white70),
                          ),
                        ],
                      ),
                    ),
                  ],
                ),
              ),
            ),
            SizedBox(height: 24),

            // Changelog
            Card(
              elevation: 4,
              child: ExpansionTile(
                leading: Icon(Icons.update, color: Colors.orange),
                title: Text(
                  'Nhật ký cập nhật',
                  style: TextStyle(fontWeight: FontWeight.bold, fontSize: 18),
                ),
                childrenPadding: EdgeInsets.all(16),
                children: [
                  _buildChangelogItem('v1.0.0+1', '02/2026', [
                    '• Realtime device status checking (CheckerPage)',
                    '• Full borrow/return management with validation',
                    '• Role-based access (4 roles)',
                    '• Reports + PDF/Excel export',
                    '• Maintenance scheduling & history',
                    '• Device stats & inventory',
                  ]),
                  _buildChangelogItem('v0.9.0', '01/2026', [
                    '• Login system with SHA256 hash',
                    '• Account CRUD (ManageAccountsPage)',
                    '• Facilities hierarchy (Campus/Facilities pages)',
                  ]),
                ],
              ),
            ),
            SizedBox(height: 24),

            // Security
            Card(
              color: Colors.green.shade50,
              elevation: 4,
              child: ExpansionTile(
                leading: Icon(Icons.security, color: Colors.green),
                title: Text(
                  'Bảo mật & Quyền riêng tư',
                  style: TextStyle(
                    fontWeight: FontWeight.bold,
                    color: Colors.green.shade800,
                    fontSize: 18,
                  ),
                ),
                childrenPadding: EdgeInsets.all(16),
                children: [
                  _buildSecurityList([
                    '🔐 Mã hóa mật khẩu SHA-256 (AccountService)',
                    '• 4 cấp quyền: SuperAdmin/Admin/Checker/User',
                    '• Lockout 3 lần đăng nhập sai (LoginPage)',
                    '• SuperAdmin không self-modify/delete',
                    '• Realtime sync - no local sensitive data',
                    '• Firebase Firestore enterprise security',
                    '• Default avatar - no personal photo storage',
                  ]),
                  SizedBox(height: 16),
                  Text(
                    'Trách nhiệm người dùng:',
                    style: TextStyle(fontWeight: FontWeight.bold),
                  ),
                  _buildSecurityList([
                    'Không chia sẻ credentials',
                    'Báo cáo lỗ hổng qua Reports',
                    'Sử dụng đúng mục đích học thuật',
                  ]),
                ],
              ),
            ),
            SizedBox(height: 24),

            // Terms
            Card(
              color: Colors.blue.shade50,
              elevation: 4,
              child: ExpansionTile(
                leading: Icon(Icons.description, color: Colors.blue),
                title: Text(
                  'Điều khoản sử dụng',
                  style: TextStyle(
                    fontWeight: FontWeight.bold,
                    color: Colors.blue.shade800,
                    fontSize: 18,
                  ),
                ),
                childrenPadding: EdgeInsets.all(16),
                children: [
                  Text(
                    'Mục đích:',
                    style: TextStyle(fontWeight: FontWeight.bold),
                  ),
                  _buildSecurityList([
                    'Chỉ dùng nội bộ hệ thống',
                    'Hỗ trợ Checker/Admin mượn/trả/check',
                  ]),
                  SizedBox(height: 16),
                  Text(
                    'Cấm:',
                    style: TextStyle(
                      fontWeight: FontWeight.bold,
                      color: Colors.red.shade700,
                    ),
                  ),
                  _buildSecurityList([
                    'Sửa đổi app/source code',
                    'Reverse engineering',
                    'Dùng sai mục đích (mượn giả)',
                    'Commercial use',
                  ]),
                  SizedBox(height: 16),
                  Text(
                    'Hỗ trợ:',
                    style: TextStyle(fontWeight: FontWeight.bold),
                  ),
                  _buildSecurityList([
                    'Admin hệ thống',
                    'Firebase Reports cho bug',
                  ]),
                  SizedBox(height: 12),
                  Text(
                    '© 2026. All rights reserved.',
                    style: TextStyle(fontSize: 12, color: Colors.grey),
                  ),
                ],
              ),
            ),
            SizedBox(height: 24),
            Center(
              child: ElevatedButton.icon(
                onPressed: () => Navigator.pop(context),
                icon: Icon(Icons.arrow_back),
                label: Text('Quay lại'),
                style: ElevatedButton.styleFrom(
                  backgroundColor: Colors.indigo,
                  foregroundColor: Colors.white,
                  padding: EdgeInsets.symmetric(horizontal: 32, vertical: 12),
                ),
              ),
            ),
          ],
        ),
      ),
      bottomNavigationBar: AppFooter(),
    );
  }

  Widget _buildChangelogItem(
    String version,
    String date,
    List<String> changes,
  ) {
    return Padding(
      padding: EdgeInsets.symmetric(vertical: 8),
      child: Column(
        crossAxisAlignment: CrossAxisAlignment.start,
        children: [
          Row(
            children: [
              Container(
                padding: EdgeInsets.all(4),
                decoration: BoxDecoration(
                  color: Colors.orange.shade100,
                  shape: BoxShape.circle,
                ),
                child: Text(
                  version,
                  style: TextStyle(fontWeight: FontWeight.bold),
                ),
              ),
              SizedBox(width: 12),
              Text('$date', style: TextStyle(color: Colors.grey[600])),
            ],
          ),
          SizedBox(height: 8),
          ...changes.map(
            (change) => Padding(
              padding: EdgeInsets.only(left: 20, bottom: 4),
              child: Row(
                crossAxisAlignment: CrossAxisAlignment.start,
                children: [
                  Text('• ', style: TextStyle(fontSize: 16)),
                  Expanded(child: Text(change)),
                ],
              ),
            ),
          ),
          Divider(),
        ],
      ),
    );
  }

  Widget _buildSecurityList(List<String> items) {
    return Column(
      children: items
          .map(
            (item) => Padding(
              padding: EdgeInsets.only(bottom: 8),
              child: Row(
                crossAxisAlignment: CrossAxisAlignment.start,
                children: [
                  Text(
                    item.startsWith('•') || item.startsWith('🔐') ? '' : '• ',
                    style: TextStyle(fontSize: 16),
                  ),
                  Expanded(child: Text(item)),
                ],
              ),
            ),
          )
          .toList(),
    );
  }
}
