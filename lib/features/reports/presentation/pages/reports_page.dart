import 'package:fl_chart/fl_chart.dart';
import 'package:flutter/material.dart';
import 'package:intl/intl.dart';
import 'package:provider/provider.dart';
import '../../../../core/constants/app_colors.dart';
import '../../../../core/constants/app_text_styles.dart';
import '../../../auth/presentation/providers/auth_provider.dart';
import '../../../dashboard/data/datasources/salah_data_source.dart';
import '../../../dashboard/data/repositories/salah_repository_impl.dart';
import '../../domain/usecases/report_usecases.dart';
import 'package:supabase_flutter/supabase_flutter.dart';

// Partner colour (weekly bars + monthly calendar)
const _partnerColor = Color(0xFFFF6B6B); // coral / rose
// Both-in-sync colour (monthly calendar only)
const _syncColor = Color(0xFF4CAF50); // emerald green

class ReportsPage extends StatefulWidget {
  const ReportsPage({super.key});

  @override
  State<ReportsPage> createState() => _ReportsPageState();
}

class _ReportsPageState extends State<ReportsPage>
    with SingleTickerProviderStateMixin {
  late TabController _tabController;
  WeeklyStats? _weekly;
  MonthlyStats? _monthly;
  bool _loading = false;
  int _currentYear = DateTime.now().year;
  int _currentMonth = DateTime.now().month;

  late final GetWeeklyReport _getWeekly;
  late final GetMonthlyReport _getMonthly;

  @override
  void initState() {
    super.initState();
    _tabController = TabController(length: 2, vsync: this);
    final repo =
        SalahRepositoryImpl(SalahDataSource(Supabase.instance.client));
    _getWeekly = GetWeeklyReport(repo);
    _getMonthly = GetMonthlyReport(repo);
    _tabController.addListener(_onTabChanged);
  }

  void _onTabChanged() {
    if (!_tabController.indexIsChanging) _loadData();
  }

  @override
  void didChangeDependencies() {
    super.didChangeDependencies();
    _loadData();
  }

  Future<void> _loadData() async {
    final auth = context.read<AuthProvider>();
    final pairId = auth.profile?.pairId;
    final myId = auth.profile?.id;
    final partnerId = auth.partnerId;
    final partnerName =
        auth.partnerProfile?.displayName ?? 'Partner';
    if (pairId == null || myId == null || !auth.profile!.isPaired) return;

    setState(() => _loading = true);
    try {
      if (_tabController.index == 0) {
        _weekly =
            await _getWeekly.call(pairId, myId, partnerId, partnerName);
      } else {
        _monthly = await _getMonthly.call(
            pairId, myId, partnerId, partnerName, _currentYear, _currentMonth);
      }
    } finally {
      if (mounted) setState(() => _loading = false);
    }
  }

  @override
  void dispose() {
    _tabController.removeListener(_onTabChanged);
    _tabController.dispose();
    super.dispose();
  }

  @override
  Widget build(BuildContext context) {
    return Scaffold(
      backgroundColor: AppColors.background,
      appBar: AppBar(
        backgroundColor: AppColors.background,
        elevation: 0,
        title: Text('Analytics', style: AppTextStyles.heading2),
        bottom: TabBar(
          controller: _tabController,
          indicatorColor: AppColors.primary,
          labelColor: AppColors.primary,
          unselectedLabelColor: AppColors.textSecondary,
          labelStyle: AppTextStyles.label,
          tabs: const [Tab(text: 'WEEKLY'), Tab(text: 'MONTHLY')],
        ),
      ),
      body: _loading
          ? const Center(
              child: CircularProgressIndicator(color: AppColors.primary))
          : TabBarView(
              controller: _tabController,
              children: [
                _WeeklyTab(stats: _weekly),
                _MonthlyTab(
                  stats: _monthly,
                  year: _currentYear,
                  month: _currentMonth,
                  onPrev: () {
                    setState(() {
                      if (_currentMonth == 1) {
                        _currentMonth = 12;
                        _currentYear--;
                      } else {
                        _currentMonth--;
                      }
                    });
                    _loadData();
                  },
                  onNext: () {
                    setState(() {
                      if (_currentMonth == 12) {
                        _currentMonth = 1;
                        _currentYear++;
                      } else {
                        _currentMonth++;
                      }
                    });
                    _loadData();
                  },
                ),
              ],
            ),
    );
  }
}

// ─── Weekly Tab ───────────────────────────────────────────────────────────────

class _WeeklyTab extends StatelessWidget {
  final WeeklyStats? stats;
  const _WeeklyTab({this.stats});

  @override
  Widget build(BuildContext context) {
    final auth = context.watch<AuthProvider>();
    final myName = auth.profile?.displayName ?? 'Me';

    if (stats == null) {
      return Center(child: Text('No data yet', style: AppTextStyles.bodySmall));
    }

    final entries = stats!.daily.entries.toList();

    final barGroups = entries.asMap().entries.map((e) {
      final idx = e.key;
      final day = e.value.value;
      return BarChartGroupData(
        x: idx,
        barsSpace: 4,
        barRods: [
          BarChartRodData(
            toY: day.myVerified.toDouble(),
            width: 14,
            color: AppColors.primary,
            borderRadius: BorderRadius.circular(4),
            backDrawRodData: BackgroundBarChartRodData(
              show: true,
              toY: 5,
              color: AppColors.surface,
            ),
          ),
          BarChartRodData(
            toY: day.partnerVerified.toDouble(),
            width: 14,
            color: _partnerColor,
            borderRadius: BorderRadius.circular(4),
            backDrawRodData: BackgroundBarChartRodData(
              show: true,
              toY: 5,
              color: AppColors.surface,
            ),
          ),
        ],
      );
    }).toList();

    final lead = stats!.myTotal - stats!.partnerTotal;
    final insight = lead == 0
        ? 'You\'re neck and neck! 🤝'
        : lead > 0
            ? 'You\'re ahead by $lead prayer${lead == 1 ? '' : 's'} 🌟'
            : '${stats!.partnerName} leads by ${-lead} prayer${-lead == 1 ? '' : 's'} 💪';

    return SingleChildScrollView(
      padding: const EdgeInsets.all(20),
      child: Column(
        crossAxisAlignment: CrossAxisAlignment.start,
        children: [
          // Insight banner
          Container(
            width: double.infinity,
            padding: const EdgeInsets.symmetric(horizontal: 16, vertical: 12),
            decoration: BoxDecoration(
              gradient: LinearGradient(
                colors: [
                  AppColors.primary.withValues(alpha: 0.15),
                  _partnerColor.withValues(alpha: 0.10),
                ],
              ),
              borderRadius: BorderRadius.circular(12),
              border: Border.all(
                  color: AppColors.primary.withValues(alpha: 0.3)),
            ),
            child: Text(insight,
                style: AppTextStyles.body
                    .copyWith(color: AppColors.textPrimary)),
          ),
          const SizedBox(height: 20),

          // Score cards row
          Row(
            children: [
              Expanded(
                child: _ScoreCard(
                  name: myName,
                  total: stats!.myTotal,
                  streak: stats!.myStreak,
                  color: AppColors.primary,
                ),
              ),
              const SizedBox(width: 12),
              Expanded(
                child: _ScoreCard(
                  name: stats!.partnerName,
                  total: stats!.partnerTotal,
                  streak: stats!.partnerStreak,
                  color: _partnerColor,
                ),
              ),
            ],
          ),
          const SizedBox(height: 24),

          Text('Verified Prayers per Day', style: AppTextStyles.heading3),
          const SizedBox(height: 4),
          // Legend
          Row(
            children: [
              _LegendDot(color: AppColors.primary),
              const SizedBox(width: 4),
              Text(myName, style: AppTextStyles.caption),
              const SizedBox(width: 16),
              _LegendDot(color: _partnerColor),
              const SizedBox(width: 4),
              Text(stats!.partnerName, style: AppTextStyles.caption),
            ],
          ),
          const SizedBox(height: 16),

          SizedBox(
            height: 220,
            child: BarChart(
              BarChartData(
                maxY: 5,
                groupsSpace: 12,
                gridData: FlGridData(
                  show: true,
                  drawVerticalLine: false,
                  horizontalInterval: 1,
                  getDrawingHorizontalLine: (_) => FlLine(
                    color: AppColors.divider,
                    strokeWidth: 1,
                  ),
                ),
                borderData: FlBorderData(show: false),
                titlesData: FlTitlesData(
                  leftTitles: AxisTitles(
                    sideTitles: SideTitles(
                      showTitles: true,
                      interval: 1,
                      getTitlesWidget: (v, _) => Text(
                        v.toInt().toString(),
                        style: AppTextStyles.caption,
                      ),
                      reservedSize: 24,
                    ),
                  ),
                  bottomTitles: AxisTitles(
                    sideTitles: SideTitles(
                      showTitles: true,
                      getTitlesWidget: (v, _) {
                        final idx = v.toInt();
                        if (idx < 0 || idx >= entries.length) {
                          return const SizedBox.shrink();
                        }
                        final date = DateTime.parse(entries[idx].key);
                        return Padding(
                          padding: const EdgeInsets.only(top: 4),
                          child: Text(
                            DateFormat('E').format(date),
                            style: AppTextStyles.caption,
                          ),
                        );
                      },
                    ),
                  ),
                  rightTitles: const AxisTitles(
                      sideTitles: SideTitles(showTitles: false)),
                  topTitles: const AxisTitles(
                      sideTitles: SideTitles(showTitles: false)),
                ),
                barGroups: barGroups,
              ),
            ),
          ),
        ],
      ),
    );
  }
}

// ─── Monthly Tab ─────────────────────────────────────────────────────────────

class _MonthlyTab extends StatelessWidget {
  final MonthlyStats? stats;
  final int year;
  final int month;
  final VoidCallback onPrev;
  final VoidCallback onNext;

  const _MonthlyTab({
    this.stats,
    required this.year,
    required this.month,
    required this.onPrev,
    required this.onNext,
  });

  @override
  Widget build(BuildContext context) {
    final auth = context.watch<AuthProvider>();
    final myName = auth.profile?.displayName ?? 'Me';
    final monthLabel = DateFormat('MMMM yyyy').format(DateTime(year, month));
    final daysInMonth = DateTime(year, month + 1, 0).day;
    final firstWeekday = DateTime(year, month, 1).weekday % 7;
    final fmt = DateFormat('yyyy-MM-dd');

    return SingleChildScrollView(
      padding: const EdgeInsets.all(16),
      child: Column(
        crossAxisAlignment: CrossAxisAlignment.start,
        children: [
          // Month navigation
          Row(
            mainAxisAlignment: MainAxisAlignment.spaceBetween,
            children: [
              IconButton(
                icon: const Icon(Icons.chevron_left,
                    color: AppColors.textSecondary),
                onPressed: onPrev,
              ),
              Text(monthLabel, style: AppTextStyles.heading3),
              IconButton(
                icon: const Icon(Icons.chevron_right,
                    color: AppColors.textSecondary),
                onPressed: onNext,
              ),
            ],
          ),
          const SizedBox(height: 4),

          // Pair summary stats
          if (stats != null) ...[
            _PairStatRow(
              myName: myName,
              myValue: stats!.myMonthTotal,
              partnerName: stats!.partnerName,
              partnerValue: stats!.partnerMonthTotal,
              syncDays: stats!.syncDays,
            ),
            const SizedBox(height: 12),
          ],

          // Day of week headers
          Row(
            children: ['S', 'M', 'T', 'W', 'T', 'F', 'S'].map((d) {
              return Expanded(
                child: Center(
                  child: Text(d,
                      style: AppTextStyles.label
                          .copyWith(color: AppColors.textMuted)),
                ),
              );
            }).toList(),
          ),
          const SizedBox(height: 8),

          // Calendar grid
          GridView.builder(
            shrinkWrap: true,
            physics: const NeverScrollableScrollPhysics(),
            gridDelegate:
                const SliverGridDelegateWithFixedCrossAxisCount(
              crossAxisCount: 7,
              childAspectRatio: 0.9,
              mainAxisSpacing: 4,
              crossAxisSpacing: 4,
            ),
            itemCount: firstWeekday + daysInMonth,
            itemBuilder: (context, index) {
              if (index < firstWeekday) return const SizedBox.shrink();
              final day = index - firstWeekday + 1;
              final dateStr =
                  fmt.format(DateTime(year, month, day));
              final status = stats?.daily[dateStr];
              final me = status?.meVerifiedAll ?? false;
              final partner = status?.partnerVerifiedAll ?? false;
              final both = me && partner;
              final isToday = DateTime.now().day == day &&
                  DateTime.now().month == month &&
                  DateTime.now().year == year;

              // Color logic:
              // both → emerald, only me → blue, only partner → coral, none → surface
              Color bg, border;
              if (both) {
                bg = _syncColor.withValues(alpha: 0.20);
                border = _syncColor;
              } else if (me) {
                bg = AppColors.primary.withValues(alpha: 0.18);
                border = AppColors.primary;
              } else if (partner) {
                bg = _partnerColor.withValues(alpha: 0.18);
                border = _partnerColor;
              } else {
                bg = AppColors.surface;
                border = isToday ? AppColors.primary : AppColors.divider;
              }

              return Container(
                decoration: BoxDecoration(
                  color: bg,
                  borderRadius: BorderRadius.circular(6),
                  border: Border.all(color: border, width: 1),
                ),
                child: Column(
                  mainAxisAlignment: MainAxisAlignment.center,
                  children: [
                    Text(
                      '$day',
                      style: AppTextStyles.bodySmall.copyWith(
                        color: (me || partner || isToday)
                            ? AppColors.textPrimary
                            : AppColors.textSecondary,
                        fontWeight: (me || partner || isToday)
                            ? FontWeight.w600
                            : FontWeight.w400,
                        fontSize: 11,
                      ),
                    ),
                    // Dot indicators
                    if (me || partner)
                      const SizedBox(height: 2),
                    if (me || partner)
                      Row(
                        mainAxisAlignment: MainAxisAlignment.center,
                        children: [
                          if (me)
                            Container(
                              width: 4,
                              height: 4,
                              margin: const EdgeInsets.symmetric(horizontal: 1),
                              decoration: BoxDecoration(
                                color: AppColors.primary,
                                shape: BoxShape.circle,
                              ),
                            ),
                          if (partner)
                            Container(
                              width: 4,
                              height: 4,
                              margin: const EdgeInsets.symmetric(horizontal: 1),
                              decoration: BoxDecoration(
                                color: _partnerColor,
                                shape: BoxShape.circle,
                              ),
                            ),
                        ],
                      ),
                  ],
                ),
              );
            },
          ),
          const SizedBox(height: 16),

          // Legend
          Wrap(
            spacing: 16,
            runSpacing: 8,
            children: [
              _LegendItem(
                  color: AppColors.primary, label: myName),
              _LegendItem(
                  color: _partnerColor,
                  label: stats?.partnerName ?? 'Partner'),
              _LegendItem(
                  color: _syncColor,
                  label: 'Both (5/5)'),
            ],
          ),
        ],
      ),
    );
  }
}

// ─── Sub-widgets ─────────────────────────────────────────────────────────────

class _ScoreCard extends StatelessWidget {
  final String name;
  final int total;
  final int streak;
  final Color color;

  const _ScoreCard({
    required this.name,
    required this.total,
    required this.streak,
    required this.color,
  });

  @override
  Widget build(BuildContext context) {
    return Container(
      padding: const EdgeInsets.all(14),
      decoration: BoxDecoration(
        color: color.withValues(alpha: 0.08),
        borderRadius: BorderRadius.circular(12),
        border: Border.all(color: color.withValues(alpha: 0.3)),
      ),
      child: Column(
        crossAxisAlignment: CrossAxisAlignment.start,
        children: [
          Row(
            children: [
              Container(
                width: 8,
                height: 8,
                decoration: BoxDecoration(color: color, shape: BoxShape.circle),
              ),
              const SizedBox(width: 6),
              Expanded(
                child: Text(name,
                    style: AppTextStyles.label,
                    overflow: TextOverflow.ellipsis),
              ),
            ],
          ),
          const SizedBox(height: 8),
          Text(
            '$total',
            style: AppTextStyles.heading1.copyWith(color: color),
          ),
          Text('verified this week', style: AppTextStyles.caption),
          const SizedBox(height: 6),
          Row(
            children: [
              Icon(Icons.local_fire_department,
                  size: 12, color: color.withValues(alpha: 0.8)),
              const SizedBox(width: 4),
              Text('$streak-day streak',
                  style: AppTextStyles.caption.copyWith(color: color)),
            ],
          ),
        ],
      ),
    );
  }
}

class _PairStatRow extends StatelessWidget {
  final String myName;
  final int myValue;
  final String partnerName;
  final int partnerValue;
  final int syncDays;

  const _PairStatRow({
    required this.myName,
    required this.myValue,
    required this.partnerName,
    required this.partnerValue,
    required this.syncDays,
  });

  @override
  Widget build(BuildContext context) {
    return Container(
      padding: const EdgeInsets.symmetric(horizontal: 12, vertical: 10),
      decoration: BoxDecoration(
        color: AppColors.surface,
        borderRadius: BorderRadius.circular(10),
        border: Border.all(color: AppColors.divider),
      ),
      child: Row(
        children: [
          Expanded(
            child: Column(
              children: [
                Text('$myValue',
                    style: AppTextStyles.heading3
                        .copyWith(color: AppColors.primary)),
                Text(myName,
                    style: AppTextStyles.caption,
                    overflow: TextOverflow.ellipsis),
              ],
            ),
          ),
          Container(
            padding: const EdgeInsets.symmetric(horizontal: 10, vertical: 4),
            decoration: BoxDecoration(
              color: const Color(0xFF4CAF50).withValues(alpha: 0.12),
              borderRadius: BorderRadius.circular(8),
              border: Border.all(
                  color: const Color(0xFF4CAF50).withValues(alpha: 0.4)),
            ),
            child: Column(
              children: [
                Text('$syncDays',
                    style: AppTextStyles.heading3
                        .copyWith(color: _syncColor)),
                Text('in sync', style: AppTextStyles.caption),
              ],
            ),
          ),
          Expanded(
            child: Column(
              children: [
                Text('$partnerValue',
                    style:
                        AppTextStyles.heading3.copyWith(color: _partnerColor)),
                Text(partnerName,
                    style: AppTextStyles.caption,
                    overflow: TextOverflow.ellipsis),
              ],
            ),
          ),
        ],
      ),
    );
  }
}

class _LegendDot extends StatelessWidget {
  final Color color;
  const _LegendDot({required this.color});

  @override
  Widget build(BuildContext context) {
    return Container(
      width: 8,
      height: 8,
      decoration: BoxDecoration(color: color, shape: BoxShape.circle),
    );
  }
}

class _LegendItem extends StatelessWidget {
  final Color color;
  final String label;
  const _LegendItem({required this.color, required this.label});

  @override
  Widget build(BuildContext context) {
    return Row(
      mainAxisSize: MainAxisSize.min,
      children: [
        _LegendDot(color: color),
        const SizedBox(width: 6),
        Text(label, style: AppTextStyles.caption),
      ],
    );
  }
}
