import 'package:flutter/material.dart';
import 'package:provider/provider.dart';
import '../../../../core/constants/app_colors.dart';
import '../../../../core/constants/app_text_styles.dart';
import '../../../auth/presentation/providers/auth_provider.dart';
import '../../domain/entities/salah_log.dart';
import '../providers/dashboard_provider.dart';
import '../widgets/waqt_card.dart';
import '../widgets/today_progress_bar.dart';

class DashboardPage extends StatefulWidget {
  const DashboardPage({super.key});

  @override
  State<DashboardPage> createState() => _DashboardPageState();
}

class _DashboardPageState extends State<DashboardPage> {
  @override
  void didChangeDependencies() {
    super.didChangeDependencies();
    WidgetsBinding.instance.addPostFrameCallback((_) {
      if (mounted) _tryStartStream();
    });
  }

  void _tryStartStream() {
    final auth = context.read<AuthProvider>();
    final pairId = auth.profile?.pairId;
    final myId = auth.profile?.id;
    if (pairId != null && myId != null) {
      context.read<DashboardProvider>().startWatching(pairId, userId: myId);
    }
  }

  @override
  Widget build(BuildContext context) {
    final auth = context.watch<AuthProvider>();
    final dashboard = context.watch<DashboardProvider>();

    final profile = auth.profile;
    // Guard: profile is null briefly during sign-out transition
    if (profile == null) {
      return const Scaffold(
        backgroundColor: AppColors.background,
        body: Center(child: CircularProgressIndicator(color: AppColors.primary)),
      );
    }

    // context.watch registers AuthProvider as a dependency so
    // didChangeDependencies fires (and _tryStartStream runs) on auth changes.
    final myId = profile.id;
    final partnerId = auth.partnerId;

    final waqts = WaqtName.values;

    final String? errorMsg = dashboard.errorMessage;

    return Scaffold(
      backgroundColor: AppColors.background,
      appBar: AppBar(
        backgroundColor: AppColors.background,
        elevation: 0,
        title: Column(
          crossAxisAlignment: CrossAxisAlignment.start,
          children: [
            Text('SalahConnect', style: AppTextStyles.heading2),
            if (auth.partnerProfile != null)
              Text(
                'With ${auth.partnerProfile!.displayName}',
                style: AppTextStyles.caption.copyWith(color: AppColors.textMuted),
              ),
          ],
        ),
        actions: [
          IconButton(
            icon: const Icon(Icons.logout, color: AppColors.textSecondary),
            onPressed: () => context.read<AuthProvider>().signOut(),
          ),
        ],
      ),
      body: SafeArea(
        child: Padding(
          padding: const EdgeInsets.symmetric(horizontal: 16),
          child: Column(
            children: [
              const SizedBox(height: 8),

              // Error banner
              if (errorMsg != null)
                Container(
                  width: double.infinity,
                  margin: const EdgeInsets.only(bottom: 8),
                  padding: const EdgeInsets.symmetric(horizontal: 14, vertical: 10),
                  decoration: BoxDecoration(
                    color: AppColors.error.withValues(alpha: 0.1),
                    borderRadius: BorderRadius.circular(8),
                    border: Border.all(color: AppColors.error.withValues(alpha: 0.4)),
                  ),
                  child: Row(
                    children: [
                      const Icon(Icons.error_outline, size: 16, color: AppColors.error),
                      const SizedBox(width: 8),
                      Expanded(
                        child: Text(errorMsg,
                            style: AppTextStyles.bodySmall.copyWith(color: AppColors.error)),
                      ),
                      GestureDetector(
                        onTap: () => context.read<DashboardProvider>().clearError(),
                        child: const Icon(Icons.close, size: 16, color: AppColors.error),
                      ),
                    ],
                  ),
                ),

              // Not paired yet — show a prompt
              if (!profile.isPaired) ...[
                const Expanded(
                  child: Center(
                    child: _NotPairedPrompt(),
                  ),
                ),
              ] else ...[
                TodayProgressBar(
                  verifiedCount: dashboard.verifiedCount(myId),
                ),
                const SizedBox(height: 20),

                // Column headers with names
                Row(
                  children: [
                    Expanded(
                      child: Center(
                        child: Text(
                          auth.profile?.displayName ?? 'Me',
                          style: AppTextStyles.heading3.copyWith(color: AppColors.primary),
                          overflow: TextOverflow.ellipsis,
                        ),
                      ),
                    ),
                    Expanded(
                      child: Center(
                        child: Text(
                          auth.partnerProfile?.displayName ?? 'Partner',
                          style: AppTextStyles.heading3.copyWith(color: AppColors.textSecondary),
                          overflow: TextOverflow.ellipsis,
                        ),
                      ),
                    ),
                  ],
                ),
                const SizedBox(height: 12),

                // Prayer rows
                Expanded(
                  child: dashboard.loading
                      ? const Center(child: CircularProgressIndicator(color: AppColors.primary))
                      : ListView.separated(
                          itemCount: waqts.length,
                          separatorBuilder: (_, _) => const SizedBox(height: 10),
                          itemBuilder: (context, index) {
                            final waqt = waqts[index];
                            final myLog = dashboard.logFor(myId, waqt);
                            final partnerLog = partnerId.isNotEmpty
                                ? dashboard.logFor(partnerId, waqt)
                                : null;

                            return Row(
                              children: [
                                // My card — tap to log, long-press pending to unlog
                                Expanded(
                                  child: WaqtCard(
                                    waqt: waqt,
                                    log: myLog,
                                    isMyCard: true,
                                    onTap: myLog == null
                                        ? () => dashboard.logWaqt(myId, waqt)
                                        : null,
                                    onLongPress: (myLog != null &&
                                            myLog.status == SalahStatus.pending)
                                        ? () async {
                                            final ok =
                                                await showDialog<bool>(
                                              context: context,
                                              builder: (ctx) => AlertDialog(
                                                backgroundColor:
                                                    AppColors.surface,
                                                title: Text(
                                                    'Remove ${waqt.displayName}?',
                                                    style: AppTextStyles
                                                        .heading3),
                                                content: Text(
                                                  'This will unmark the prayer as prayed.',
                                                  style: AppTextStyles.body,
                                                ),
                                                actions: [
                                                  TextButton(
                                                    onPressed: () =>
                                                        Navigator.pop(
                                                            ctx, false),
                                                    child: Text('Cancel',
                                                        style: AppTextStyles
                                                            .label
                                                            .copyWith(
                                                                color: AppColors
                                                                    .textSecondary)),
                                                  ),
                                                  TextButton(
                                                    onPressed: () =>
                                                        Navigator.pop(
                                                            ctx, true),
                                                    child: Text('Remove',
                                                        style: AppTextStyles
                                                            .label
                                                            .copyWith(
                                                                color: AppColors
                                                                    .error)),
                                                  ),
                                                ],
                                              ),
                                            );
                                            if (ok == true &&
                                                context.mounted) {
                                              await context
                                                  .read<DashboardProvider>()
                                                  .deleteWaqt(myLog.id);
                                            }
                                          }
                                        : null,
                                  ),
                                ),
                                const SizedBox(width: 10),
                                // Partner card — tap to verify their pending prayer
                                Expanded(
                                  child: WaqtCard(
                                    waqt: waqt,
                                    log: partnerLog,
                                    isMyCard: false,
                                    onTap: (partnerLog?.status ==
                                            SalahStatus.pending)
                                        ? () => dashboard
                                            .verifyWaqt(partnerLog!.id)
                                        : null,
                                  ),
                                ),
                              ],
                            );
                          },
                        ),
                ),
                const SizedBox(height: 8),
              ],
            ],
          ),
        ),
      ),
    );
  }
}

class _NotPairedPrompt extends StatelessWidget {
  const _NotPairedPrompt();

  @override
  Widget build(BuildContext context) {
    return Column(
      mainAxisSize: MainAxisSize.min,
      children: [
        const Icon(Icons.link_off_rounded, size: 48, color: AppColors.textMuted),
        const SizedBox(height: 16),
        Text('Not paired yet', style: AppTextStyles.heading3),
        const SizedBox(height: 8),
        Text(
          'Go to Pairing to connect with your partner.',
          style: AppTextStyles.bodySmall,
          textAlign: TextAlign.center,
        ),
      ],
    );
  }
}
