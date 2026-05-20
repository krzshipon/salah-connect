import 'package:flutter/material.dart';
import '../../../../core/constants/app_colors.dart';
import '../../../../core/constants/app_text_styles.dart';

class TodayProgressBar extends StatelessWidget {
  final int verifiedCount;
  final int total;

  const TodayProgressBar({
    super.key,
    required this.verifiedCount,
    this.total = 5,
  });

  @override
  Widget build(BuildContext context) {
    final progress = total == 0 ? 0.0 : verifiedCount / total;

    return Container(
      padding: const EdgeInsets.all(16),
      decoration: BoxDecoration(
        color: AppColors.surface,
        borderRadius: BorderRadius.circular(12),
        border: Border.all(color: AppColors.divider),
      ),
      child: Column(
        crossAxisAlignment: CrossAxisAlignment.start,
        children: [
          Row(
            mainAxisAlignment: MainAxisAlignment.spaceBetween,
            children: [
              Text("Today's Progress", style: AppTextStyles.label),
              Text(
                '$verifiedCount / $total Verified',
                style: AppTextStyles.label
                    .copyWith(color: AppColors.verified),
              ),
            ],
          ),
          const SizedBox(height: 10),
          ClipRRect(
            borderRadius: BorderRadius.circular(4),
            child: AnimatedContainer(
              duration: const Duration(milliseconds: 400),
              height: 6,
              child: LinearProgressIndicator(
                value: progress,
                backgroundColor: AppColors.unloggedBorder,
                valueColor: const AlwaysStoppedAnimation<Color>(
                    AppColors.verified),
              ),
            ),
          ),
        ],
      ),
    );
  }
}
