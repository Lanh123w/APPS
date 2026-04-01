import 'package:flutter/material.dart';
import 'package:marquee/marquee.dart';

class AppFooter extends StatelessWidget {
  const AppFooter({super.key});

  @override
  Widget build(BuildContext context) {
    // Lấy kích thước màn hình
    final screenWidth = MediaQuery.of(context).size.width;

    // Responsive font size: nhỏ hơn trên mobile, lớn hơn trên desktop
    final double fontSize = screenWidth < 600 ? 12 : 16;

    // Responsive velocity: chậm hơn trên mobile, nhanh hơn trên desktop
    final double velocity = screenWidth < 600 ? 20 : 35;

    return SizedBox(
      height: 40, // ✅ chiều cao vừa phải cho hiệu ứng chạy
      child: Directionality(
        textDirection: TextDirection.ltr,
        child: Container(
          color: Colors.grey.shade200,
          padding: const EdgeInsets.symmetric(horizontal: 12),
          child: Marquee(
            text: 'Copyright © 2026 Phước Lành. All rights reserved. '
                'Ứng dụng này được bảo hộ bởi luật sở hữu trí tuệ. '
                'Không được sao chép, chỉnh sửa hoặc phân phối nếu không có sự cho phép.',
            style: TextStyle(
              fontSize: fontSize,
              color: const Color.fromARGB(137, 10, 136, 145),
            ),
            scrollAxis: Axis.horizontal,
            crossAxisAlignment: CrossAxisAlignment.center,
            blankSpace: 40.0,
            velocity: velocity,
            pauseAfterRound: const Duration(seconds: 1),
            startPadding: 10.0,
            accelerationDuration: const Duration(seconds: 1),
            decelerationDuration: const Duration(seconds: 1),
          ),
        ),
      ),
    );
  }
}
