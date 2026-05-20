import 'package:flutter/material.dart';
import '../../../../core/constants/app_colors.dart';
import '../../../../core/constants/app_text_styles.dart';
import '../../domain/entities/salah_log.dart';

class WaqtCard extends StatelessWidget {
  final WaqtName waqt;
  final SalahLog? log;
  final bool isMyCard;
  final VoidCallback? onTap;
  final VoidCallback? onLongPress;

  const WaqtCard({
    super.key,
    required this.waqt,
    required this.log,
    required this.isMyCard,
    this.onTap,
    this.onLongPress,
  });

  Color get _bgColor {
    if (log == null) return AppColors.unlogged;
    switch (log!.status) {
      case SalahStatus.pending:
        return AppColors.pending.withValues(alpha: 0.15);
      case SalahStatus.verified:
        return AppColors.verified.withValues(alpha: 0.15);
      default:
        return AppColors.unlogged;
    }
  }

  Color get _borderColor {
    if (log == null) return AppColors.unloggedBorder;
    switch (log!.status) {
      case SalahStatus.pending:
        return AppColors.pending;
      case SalahStatus.verified:
        return AppColors.verified;
      default:
        return AppColors.unloggedBorder;
    }
  }

  Color get _iconColor {
    if (log == null) return AppColors.textMuted;
    switch (log!.status) {
      case SalahStatus.pending:
        return AppColors.pending;
      case SalahStatus.verified:
        return AppColors.verified;
      default:
        return AppColors.textMuted;
    }
  }

  IconData get _icon {
    if (log == null) return Icons.radio_button_unchecked;
    switch (log!.status) {
      case SalahStatus.pending:
        return Icons.access_time_rounded;
      case SalahStatus.verified:
        return Icons.check_circle_rounded;
      default:
        return Icons.radio_button_unchecked;
    }
  }

  @override
  Widget build(BuildContext context) {
    return GestureDetector(
      onTap: onTap,
      onLongPress: onLongPress,
      child: AnimatedContainer(
        duration: const Duration(milliseconds: 250),
        curve: Curves.easeOut,
        padding:
            const EdgeInsets.symmetric(vertical: 14, horizontal: 10),
        decoration: BoxDecoration(
          color: _bgColor,
          borderRadius: BorderRadius.circular(12),
          border: Border.all(color: _borderColor, width: 1.5),
        ),
        child: Column(
          mainAxisSize: MainAxisSize.min,
          children: [
            Icon(_icon, color: _iconColor, size: 22),
            const SizedBox(height: 6),
            Text(
              waqt.displayName,
              style: AppTextStyles.label.copyWith(
                color: log != null
                    ? AppColors.textPrimary
                    : AppColors.textSecondary,
              ),
            ),
            // Hint for pending own prayers
            if (isMyCard &&
                onLongPress != null &&
                log?.status == SalahStatus.pending) ...
              [
                const SizedBox(height: 2),
                Text(
                  'hold to remove',
                  style: AppTextStyles.caption.copyWith(
                      color: AppColors.textMuted, fontSize: 9),
                ),
              ],
          ],
        ),
      ),
    );
  }
}
