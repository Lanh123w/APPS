import 'package:flutter/material.dart';
import 'package:auto_size_text/auto_size_text.dart';

class HeaderBanner extends StatelessWidget {
  const HeaderBanner({super.key});

  @override
  Widget build(BuildContext context) {
    return Container(
      color: Colors.indigo,
      padding: const EdgeInsets.symmetric(horizontal: 16, vertical: 12),
      child: Row(
        mainAxisAlignment: MainAxisAlignment.spaceBetween,
        children: [
          Image.asset(
            'assets/Logo.jpeg',
            height: 48,
            fit: BoxFit.contain,
            errorBuilder: (_, __, ___) =>
                const Icon(Icons.school, size: 32, color: Colors.white),
          ),
          const SizedBox(width: 12),
          Expanded(
            child: AutoSizeText(
              "Quản lí cơ sở vật chất",
              style: const TextStyle(
                fontSize: 22,
                fontWeight: FontWeight.bold,
                color: Colors.white,
              ),
              maxLines: 1,
              minFontSize: 12, // ✅ không nhỏ hơn 12
              overflow: TextOverflow.ellipsis,
            ),
          ),
        ],
      ),
    );
  }
}
