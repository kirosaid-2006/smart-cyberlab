import 'package:flutter/material.dart';
import '../../core/constants/app_colors.dart';

class StatusBadge extends StatelessWidget {
  final String label;
  final Color color;
  final IconData? icon;

  const StatusBadge({
    super.key,
    required this.label,
    required this.color,
    this.icon,
  });

  factory StatusBadge.severity(String severity) {
    switch (severity.toLowerCase()) {
      case 'critical':
        return const StatusBadge(
          label: 'CRITICAL',
          color: AppColors.criticalBright,
          icon: Icons.gpp_bad_outlined,
        );
      case 'high':
        return const StatusBadge(
          label: 'HIGH',
          color: AppColors.highRisk,
          icon: Icons.warning_amber_rounded,
        );
      case 'medium':
        return const StatusBadge(
          label: 'MEDIUM',
          color: AppColors.warning,
          icon: Icons.shield_outlined,
        );
      case 'low':
        return const StatusBadge(
          label: 'LOW',
          color: AppColors.info,
          icon: Icons.info_outline,
        );
      default:
        return const StatusBadge(
          label: 'SAFE / INFO',
          color: AppColors.lime,
          icon: Icons.verified_user_outlined,
        );
    }
  }

  @override
  Widget build(BuildContext context) {
    return Container(
      padding: const EdgeInsets.symmetric(horizontal: 10, vertical: 5),
      decoration: BoxDecoration(
        color: color.withValues(alpha: 0.14),
        borderRadius: BorderRadius.circular(8),
        border: Border.all(color: color.withValues(alpha: 0.45)),
      ),
      child: Row(
        mainAxisSize: MainAxisSize.min,
        children: [
          if (icon != null) ...[
            Icon(icon, size: 13, color: color),
            const SizedBox(width: 5),
          ],
          Text(
            label,
            style: TextStyle(
              color: color,
              fontSize: 11,
              fontWeight: FontWeight.w700,
              letterSpacing: 0.4,
            ),
          ),
        ],
      ),
    );
  }
}
