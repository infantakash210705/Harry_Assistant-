// lib/features/dashboard/presentation/pages/dashboard_page.dart
import 'package:flutter/material.dart';
import 'package:flutter_bloc/flutter_bloc.dart';
import '../../../../core/constants/app_colors.dart';
import '../../../../shared/widgets/harry_card.dart';
import '../../../../shared/widgets/section_header.dart';
import '../bloc/dashboard_bloc.dart';
import '../widgets/daily_summary_card.dart';
import '../widgets/goal_progress_card.dart';
import '../widgets/health_ring_card.dart';
import '../widgets/upcoming_tasks_card.dart';

class DashboardPage extends StatefulWidget {
  const DashboardPage({super.key});

  @override
  State<DashboardPage> createState() => _DashboardPageState();
}

class _DashboardPageState extends State<DashboardPage> {
  @override
  void initState() {
    super.initState();
    context.read<DashboardBloc>().add(LoadDashboardEvent());
  }

  Future<void> _onRefresh() async {
    context.read<DashboardBloc>().add(RefreshDashboardEvent());
    // Give the BLoC a moment to emit before the RefreshIndicator dismisses.
    await Future.delayed(const Duration(milliseconds: 400));
  }

  @override
  Widget build(BuildContext context) {
    return Scaffold(
      backgroundColor: AppColors.bg900,
      body: BlocBuilder<DashboardBloc, DashboardState>(
        builder: (context, state) {
          return RefreshIndicator(
            color: AppColors.primary,
            backgroundColor: AppColors.bg700,
            onRefresh: _onRefresh,
            child: CustomScrollView(
              slivers: [
                _buildSliverAppBar(state),
                SliverPadding(
                  padding: const EdgeInsets.all(16),
                  sliver: SliverList(
                    delegate: SliverChildListDelegate([
                      DailyGreetingCard(
                        greeting: state.harryGreeting,
                        onChatTap: () => Navigator.pushNamed(context, '/chat'),
                      ),
                      if (state.harryGreeting != null && state.harryGreeting!.isNotEmpty)
                        const SizedBox(height: 16),
                      DailySummaryMetricRow(
                        tasksCompleted: state.tasksCompleted,
                        tasksTotal: state.tasksTotal,
                        waterMl: state.waterMl,
                        activeGoals: state.activeGoals,
                      ),
                      const SizedBox(height: 16),
                      NextTaskCard(
                        task: state.nextTask,
                        onStart: () {
                          final id = state.nextTask?['id'] as String?;
                          if (id != null) {
                            context.read<DashboardBloc>().add(StartTaskEvent(id));
                          }
                        },
                        onReschedule: () => Navigator.pushNamed(context, '/planner'),
                      ),
                      if (state.nextTask != null) const SizedBox(height: 16),
                      HealthRingCard(
                        wellnessScore: (state.weeklyHealth ?? 0) * 100,
                        waterMl: state.waterMl,
                        exerciseMinutes: 0,
                        onTap: () => Navigator.pushNamed(context, '/health'),
                      ),
                      const SizedBox(height: 16),
                      if (state.goals.isNotEmpty) ...[
                        GoalProgressCard(
                          goals: state.goals,
                          onSeeAll: () => Navigator.pushNamed(context, '/goals'),
                        ),
                        const SizedBox(height: 16),
                      ],
                      _buildWeeklyProgressCard(state),
                      const SizedBox(height: 16),
                      _buildNewsRow(state),
                      const SizedBox(height: 80),
                    ]),
                  ),
                ),
              ],
            ),
          );
        },
      ),
    );
  }

  SliverAppBar _buildSliverAppBar(DashboardState state) {
    final now = DateTime.now();
    final greeting = now.hour < 12
        ? 'Good morning'
        : now.hour < 17
            ? 'Good afternoon'
            : 'Good evening';
    final userName = state.userName?.split(' ').first ?? 'there';

    return SliverAppBar(
      expandedHeight: 110,
      floating: true,
      backgroundColor: AppColors.bg900,
      flexibleSpace: FlexibleSpaceBar(
        titlePadding: const EdgeInsets.fromLTRB(16, 0, 16, 16),
        title: Column(
          mainAxisSize: MainAxisSize.min,
          crossAxisAlignment: CrossAxisAlignment.start,
          children: [
            Text(
              '$greeting, $userName.',
              style: const TextStyle(fontSize: 22, fontWeight: FontWeight.w700, color: Colors.white),
            ),
            Text(
              _formatDate(now),
              style: const TextStyle(fontSize: 12, color: AppColors.textMuted, fontWeight: FontWeight.w400),
            ),
          ],
        ),
      ),
      actions: [
        if (state.productivityScore != null)
          Padding(
            padding: const EdgeInsets.only(right: 8, top: 8),
            child: _ProductivityBadge(score: state.productivityScore!),
          ),
        IconButton(
          icon: const Icon(Icons.notifications_outlined, color: AppColors.textLink),
          onPressed: () => Navigator.pushNamed(context, '/notifications'),
        ),
      ],
    );
  }

  Widget _buildWeeklyProgressCard(DashboardState state) {
    return HarryCard(
      child: Column(
        crossAxisAlignment: CrossAxisAlignment.start,
        children: [
          const SectionHeader(title: 'This Week', padding: EdgeInsets.zero),
          const SizedBox(height: 12),
          _ProgressRow(label: 'Productivity', value: state.weeklyProductivity ?? 0, color: AppColors.primary),
          const SizedBox(height: 8),
          _ProgressRow(label: 'Health', value: state.weeklyHealth ?? 0, color: AppColors.success),
          const SizedBox(height: 8),
          _ProgressRow(label: 'Study', value: state.weeklyStudy ?? 0, color: AppColors.info),
        ],
      ),
    );
  }

  Widget _buildNewsRow(DashboardState state) {
    if (state.news.isEmpty) return const SizedBox.shrink();
    return Column(
      crossAxisAlignment: CrossAxisAlignment.start,
      children: [
        const SectionHeader(title: 'World Awareness'),
        SizedBox(
          height: 80,
          child: ListView.separated(
            scrollDirection: Axis.horizontal,
            itemCount: state.news.length,
            separatorBuilder: (_, __) => const SizedBox(width: 10),
            itemBuilder: (context, i) {
              final news = state.news[i];
              return Container(
                width: 220,
                padding: const EdgeInsets.all(10),
                decoration: BoxDecoration(
                  color: AppColors.bg800,
                  borderRadius: BorderRadius.circular(12),
                  border: Border.all(color: AppColors.border, width: 0.5),
                ),
                child: Column(
                  crossAxisAlignment: CrossAxisAlignment.start,
                  children: [
                    Text(
                      (news['category'] as String? ?? '').toUpperCase(),
                      style: const TextStyle(color: AppColors.primary, fontSize: 9, letterSpacing: 1.0, fontWeight: FontWeight.w700),
                    ),
                    const SizedBox(height: 3),
                    Text(
                      news['title'] as String? ?? '',
                      style: const TextStyle(color: AppColors.purpleText, fontSize: 11, height: 1.3),
                      maxLines: 3,
                      overflow: TextOverflow.ellipsis,
                    ),
                  ],
                ),
              );
            },
          ),
        ),
      ],
    );
  }

  String _formatDate(DateTime dt) {
    const months = ['Jan', 'Feb', 'Mar', 'Apr', 'May', 'Jun', 'Jul', 'Aug', 'Sep', 'Oct', 'Nov', 'Dec'];
    const days = ['Mon', 'Tue', 'Wed', 'Thu', 'Fri', 'Sat', 'Sun'];
    return '${days[dt.weekday - 1]}, ${months[dt.month - 1]} ${dt.day}';
  }
}

class _ProgressRow extends StatelessWidget {
  final String label;
  final double value;
  final Color color;

  const _ProgressRow({required this.label, required this.value, required this.color});

  @override
  Widget build(BuildContext context) {
    return Row(
      children: [
        SizedBox(width: 90, child: Text(label, style: const TextStyle(color: AppColors.textSecondary, fontSize: 12))),
        Expanded(
          child: ClipRRect(
            borderRadius: BorderRadius.circular(4),
            child: LinearProgressIndicator(
              value: value.clamp(0, 1),
              backgroundColor: AppColors.border,
              valueColor: AlwaysStoppedAnimation(color),
              minHeight: 6,
            ),
          ),
        ),
        const SizedBox(width: 8),
        SizedBox(
          width: 32,
          child: Text(
            '${(value * 100).round()}%',
            style: const TextStyle(color: AppColors.textSecondary, fontSize: 11),
            textAlign: TextAlign.right,
          ),
        ),
      ],
    );
  }
}

class _ProductivityBadge extends StatelessWidget {
  final double score;

  const _ProductivityBadge({required this.score});

  @override
  Widget build(BuildContext context) {
    final color = score >= 0.75
        ? AppColors.success
        : score >= 0.5
            ? AppColors.warning
            : AppColors.danger;
    return Container(
      padding: const EdgeInsets.symmetric(horizontal: 8, vertical: 4),
      decoration: BoxDecoration(
        color: color.withValues(alpha: 0.12),
        borderRadius: BorderRadius.circular(12),
        border: Border.all(color: color.withValues(alpha: 0.4), width: 0.5),
      ),
      child: Row(
        mainAxisSize: MainAxisSize.min,
        children: [
          Icon(Icons.bolt, color: color, size: 12),
          const SizedBox(width: 2),
          Text('${(score * 100).round()}', style: TextStyle(color: color, fontSize: 11, fontWeight: FontWeight.w700)),
        ],
      ),
    );
  }
}