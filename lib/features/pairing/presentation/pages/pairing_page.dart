import 'package:flutter/material.dart';
import 'package:flutter/services.dart';
import 'package:provider/provider.dart';
import '../../../../core/constants/app_colors.dart';
import '../../../../core/constants/app_text_styles.dart';
import '../../../auth/presentation/providers/auth_provider.dart';
import '../providers/pairing_provider.dart';

class PairingPage extends StatefulWidget {
  const PairingPage({super.key});

  @override
  State<PairingPage> createState() => _PairingPageState();
}

class _PairingPageState extends State<PairingPage>
    with SingleTickerProviderStateMixin {
  late TabController _tabController;
  final _codeController = TextEditingController();

  @override
  void initState() {
    super.initState();
    _tabController = TabController(length: 2, vsync: this);
  }

  @override
  void dispose() {
    _tabController.dispose();
    _codeController.dispose();
    super.dispose();
  }

  @override
  Widget build(BuildContext context) {
    return Scaffold(
      backgroundColor: AppColors.background,
      appBar: AppBar(
        backgroundColor: AppColors.background,
        elevation: 0,
        title: Text('Pair with Partner', style: AppTextStyles.heading3),
        actions: [
          IconButton(
            icon: const Icon(Icons.logout, color: AppColors.textSecondary),
            tooltip: 'Sign Out',
            onPressed: () async {
              final confirm = await showDialog<bool>(
                context: context,
                builder: (ctx) => AlertDialog(
                  backgroundColor: AppColors.surface,
                  title: Text('Sign Out', style: AppTextStyles.heading3),
                  content: Text(
                    'Sign out of this account?',
                    style: AppTextStyles.body,
                  ),
                  actions: [
                    TextButton(
                      onPressed: () => Navigator.pop(ctx, false),
                      child: Text('Cancel', style: AppTextStyles.label.copyWith(color: AppColors.textSecondary)),
                    ),
                    TextButton(
                      onPressed: () => Navigator.pop(ctx, true),
                      child: Text('Sign Out', style: AppTextStyles.label.copyWith(color: AppColors.error)),
                    ),
                  ],
                ),
              );
              if (confirm == true && context.mounted) {
                await context.read<AuthProvider>().signOut();
              }
            },
          ),
        ],
        bottom: TabBar(
          controller: _tabController,
          indicatorColor: AppColors.primary,
          labelColor: AppColors.primary,
          unselectedLabelColor: AppColors.textSecondary,
          labelStyle: AppTextStyles.label,
          tabs: const [Tab(text: 'GENERATE CODE'), Tab(text: 'JOIN CODE')],
        ),
      ),
      body: TabBarView(
        controller: _tabController,
        children: [
          _GenerateTab(),
          _JoinTab(controller: _codeController),
        ],
      ),
    );
  }
}

class _GenerateTab extends StatelessWidget {
  @override
  Widget build(BuildContext context) {
    final pairing = context.watch<PairingProvider>();

    return SingleChildScrollView(
      padding: const EdgeInsets.all(32),
      child: Column(
        mainAxisAlignment: MainAxisAlignment.center,
        children: [
          Text(
            'Share this code with your partner',
            style: AppTextStyles.bodySmall,
            textAlign: TextAlign.center,
          ),
          const SizedBox(height: 32),
          if (pairing.pairCode != null)
            GestureDetector(
              onTap: () {
                Clipboard.setData(
                    ClipboardData(text: pairing.pairCode!));
                ScaffoldMessenger.of(context).showSnackBar(
                  const SnackBar(content: Text('Code copied!')),
                );
              },
              child: Container(
                padding: const EdgeInsets.symmetric(
                    horizontal: 32, vertical: 20),
                decoration: BoxDecoration(
                  color: AppColors.surface,
                  borderRadius: BorderRadius.circular(16),
                  border: Border.all(color: AppColors.primary, width: 1.5),
                ),
                child: Text(
                  pairing.pairCode!,
                  style: AppTextStyles.heading1.copyWith(
                    letterSpacing: 8,
                    color: AppColors.primary,
                    fontSize: 32,
                  ),
                ),
              ),
            ),
          if (pairing.pairCode == null) ...[
            Container(
              width: 180,
              height: 80,
              decoration: BoxDecoration(
                color: AppColors.surface,
                borderRadius: BorderRadius.circular(16),
                border:
                    Border.all(color: AppColors.divider, width: 1.5),
              ),
              child: Center(
                child: Text('- - - - - -',
                    style: AppTextStyles.heading1
                        .copyWith(color: AppColors.textMuted, fontSize: 28, letterSpacing: 6)),
              ),
            ),
          ],
          const SizedBox(height: 32),
          if (pairing.status == PairingStatus.loading)
            const CircularProgressIndicator(color: AppColors.primary)
          else
            SizedBox(
              width: double.infinity,
              height: 50,
              child: ElevatedButton(
                style: ElevatedButton.styleFrom(
                  backgroundColor: AppColors.primary,
                  shape: RoundedRectangleBorder(
                      borderRadius: BorderRadius.circular(12)),
                ),
                onPressed: () =>
                    context.read<PairingProvider>().generateCode(),
                child: Text(
                  pairing.pairCode != null
                      ? 'Generate New Code'
                      : 'Generate Code',
                  style: AppTextStyles.body
                      .copyWith(color: Colors.white),
                ),
              ),
            ),
          if (pairing.pairCode != null) ...[
            const SizedBox(height: 12),
            Text('Tap the code to copy',
                style: AppTextStyles.caption),
          ],
        ],
      ),
    );
  }
}

class _JoinTab extends StatefulWidget {
  final TextEditingController controller;
  const _JoinTab({required this.controller});

  @override
  State<_JoinTab> createState() => _JoinTabState();
}

class _JoinTabState extends State<_JoinTab> {
  Future<void> _join() async {
    final code = widget.controller.text.trim();
    if (code.length != 6) {
      ScaffoldMessenger.of(context).showSnackBar(
        const SnackBar(content: Text('Enter a valid 6-character code')),
      );
      return;
    }
    final success =
        await context.read<PairingProvider>().joinCode(code);
    if (success && mounted) {
      // Reload profile + partner from DB so router navigates to /home
      await context.read<AuthProvider>().reloadAfterPairing();
    }
  }

  @override
  Widget build(BuildContext context) {
    final pairing = context.watch<PairingProvider>();

    return Padding(
      padding: const EdgeInsets.all(32),
      child: Column(
        mainAxisAlignment: MainAxisAlignment.center,
        children: [
          Text(
            'Enter the code from your partner',
            style: AppTextStyles.bodySmall,
            textAlign: TextAlign.center,
          ),
          const SizedBox(height: 32),
          TextField(
            controller: widget.controller,
            textAlign: TextAlign.center,
            style: AppTextStyles.heading2
                .copyWith(letterSpacing: 8, color: AppColors.primary),
            maxLength: 6,
            textCapitalization: TextCapitalization.characters,
            decoration: InputDecoration(
              counterText: '',
              filled: true,
              fillColor: AppColors.surface,
              hintText: '- - - - - -',
              hintStyle: AppTextStyles.heading2
                  .copyWith(color: AppColors.textMuted, letterSpacing: 8),
              border: OutlineInputBorder(
                borderRadius: BorderRadius.circular(12),
                borderSide:
                    const BorderSide(color: AppColors.divider),
              ),
              enabledBorder: OutlineInputBorder(
                borderRadius: BorderRadius.circular(12),
                borderSide:
                    const BorderSide(color: AppColors.divider),
              ),
              focusedBorder: OutlineInputBorder(
                borderRadius: BorderRadius.circular(12),
                borderSide:
                    const BorderSide(color: AppColors.primary),
              ),
            ),
          ),
          const SizedBox(height: 24),
          if (pairing.status == PairingStatus.loading)
            const CircularProgressIndicator(color: AppColors.primary)
          else
            SizedBox(
              width: double.infinity,
              height: 50,
              child: ElevatedButton(
                style: ElevatedButton.styleFrom(
                  backgroundColor: AppColors.verified,
                  shape: RoundedRectangleBorder(
                      borderRadius: BorderRadius.circular(12)),
                ),
                onPressed: _join,
                child: Text('Join Partner',
                    style: AppTextStyles.body
                        .copyWith(color: Colors.white)),
              ),
            ),
          if (pairing.errorMessage != null) ...[
            const SizedBox(height: 16),
            Text(pairing.errorMessage!,
                style: AppTextStyles.bodySmall
                    .copyWith(color: AppColors.error),
                textAlign: TextAlign.center),
          ],
        ],
      ),
    );
  }
}
