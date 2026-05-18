import 'package:flutter/material.dart';
import '../../core/constants/app_colors.dart';

class SidebarItem extends StatelessWidget {
  final IconData icon;
  final String title;
  final bool isActive;
  final VoidCallback onTap;

  const SidebarItem({
    super.key,
    required this.icon,
    required this.title,
    this.isActive = false,
    required this.onTap,
  });

  @override
  Widget build(BuildContext context) {
    return InkWell(
      onTap: onTap,
      child: Container(
        height: 50,
        margin: const EdgeInsets.symmetric(vertical: 4),
        decoration: BoxDecoration(
          color: isActive ? AppColors.sidebarActiveTile : Colors.transparent,
        ),
        child: Row(
          children: [
            const SizedBox(width: 20),
            Icon(icon,
                color: isActive ? AppColors.primaryOrange : Colors.grey,
                size: 20),
            const SizedBox(width: 15),
            Text(
              title,
              style: TextStyle(
                color: isActive ? Colors.white : Colors.grey[400],
                fontWeight: isActive ? FontWeight.bold : FontWeight.normal,
              ),
            ),
            const Spacer(),
            // The Orange Active Indicator
            if (isActive)
              Container(
                width: 4,
                height: 30,
                decoration: BoxDecoration(
                  color: AppColors.primaryOrange,
                  borderRadius: BorderRadius.circular(10),
                ),
              ),
          ],
        ),
      ),
    );
  }
}
