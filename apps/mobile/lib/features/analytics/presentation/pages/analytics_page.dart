// lib/features/analytics/presentation/pages/analytics_page.dart
import 'package:flutter/material.dart';
import 'package:fl_chart/fl_chart.dart';
import 'package:flutter_bloc/flutter_bloc.dart';
import '../bloc/analytics_bloc.dart';

class AnalyticsPage extends StatefulWidget {
  const AnalyticsPage({super.key});
  @override State<AnalyticsPage> createState() => _AnalyticsPageState();
}

class _AnalyticsPageState extends State<AnalyticsPage> with SingleTickerProviderStateMixin {
  late TabController _tabs;

  @override
  void initState() {
    super.initState();
    _tabs = TabController(length: 3, vsync: this);
    context.read<AnalyticsBloc>().add(LoadAnalyticsEvent());
  }

  @override
  void dispose() { _tabs.dispose(); super.dispose(); }

  @override
  Widget build(BuildContext context) {
    return Scaffold(
      backgroundColor: const Color(0xFF0A0A0F),
      appBar: AppBar(
        backgroundColor: const Color(0xFF0A0A0F),
        title: const Text('Analytics', style: TextStyle(color: Colors.white, fontSize: 22, fontWeight: FontWeight.w700)),
        bottom: TabBar(
          controller: _tabs,
          indicatorColor: const Color(0xFF7C3AED),
          labelColor: const Color(0xFF7C3AED),
          unselectedLabelColor: const Color(0xFF666680),
          tabs: const [Tab(text: 'Week'), Tab(text: 'Trends'), Tab(text: 'Scores')],
        ),
      ),
      body: BlocBuilder<AnalyticsBloc, AnalyticsState>(
        builder: (context, state) {
          if (state.isLoading) return const Center(child: CircularProgressIndicator(color: Color(0xFF7C3AED)));
          return TabBarView(controller: _tabs, children: [
            _buildWeekTab(state),
            _buildTrendsTab(state),
            _buildScoresTab(state),
          ]);
        },
      ),
    );
  }

  Widget _buildWeekTab(AnalyticsState state) {
    final daily = state.weeklyReport?['dailyBreakdown'] as List<dynamic>? ?? [];
    return ListView(padding: const EdgeInsets.all(16), children: [
      _buildSectionHeader('Daily Task Completion'),
      const SizedBox(height: 12),
      SizedBox(height: 180, child: BarChart(
        BarChartData(
          gridData: FlGridData(show: false),
          borderData: FlBorderData(show: false),
          titlesData: FlTitlesData(
            bottomTitles: AxisTitles(sideTitles: SideTitles(showTitles: true, getTitlesWidget: (v, _) {
              const days = ['M', 'T', 'W', 'T', 'F', 'S', 'S'];
              return Text(days[v.toInt() % 7], style: const TextStyle(color: Color(0xFF666680), fontSize: 10));
            })),
            leftTitles: AxisTitles(sideTitles: SideTitles(showTitles: false)),
            topTitles: AxisTitles(sideTitles: SideTitles(showTitles: false)),
            rightTitles: AxisTitles(sideTitles: SideTitles(showTitles: false)),
          ),
          barGroups: List.generate(daily.length, (i) {
            final d = daily[i] as Map<String, dynamic>;
            final v = ((d['taskCompletion'] as num?)?.toDouble() ?? 0).clamp(0.0, 1.0);
            return BarChartGroupData(x: i, barRods: [
              BarChartRodData(toY: v * 100, width: 24, borderRadius: BorderRadius.circular(6),
                gradient: LinearGradient(begin: Alignment.bottomCenter, end: Alignment.topCenter,
                  colors: [const Color(0xFF4C1D95), v > 0.7 ? const Color(0xFF7C3AED) : const Color(0xFF5B21B6)])),
            ]);
          }),
        ),
      )),
      const SizedBox(height: 20),
      _buildSectionHeader('Study Minutes per Day'),
      const SizedBox(height: 12),
      SizedBox(height: 160, child: LineChart(
        LineChartData(
          gridData: FlGridData(drawVerticalLine: false, getDrawingHorizontalLine: (_) => FlLine(color: const Color(0xFF2A2A40), strokeWidth: 0.5)),
          borderData: FlBorderData(show: false),
          titlesData: FlTitlesData(
            bottomTitles: AxisTitles(sideTitles: SideTitles(showTitles: true, getTitlesWidget: (v, _) {
              const days = ['M', 'T', 'W', 'T', 'F', 'S', 'S'];
              return Text(days[v.toInt() % 7], style: const TextStyle(color: Color(0xFF666680), fontSize: 10));
            })),
            leftTitles: AxisTitles(sideTitles: SideTitles(showTitles: true, reservedSize: 32, getTitlesWidget: (v, _) =>
              Text('${v.toInt()}m', style: const TextStyle(color: Color(0xFF666680), fontSize: 9)))),
            topTitles: AxisTitles(sideTitles: SideTitles(showTitles: false)),
            rightTitles: AxisTitles(sideTitles: SideTitles(showTitles: false)),
          ),
          lineBarsData: [
            LineChartBarData(
              spots: List.generate(daily.length, (i) {
                final d = daily[i] as Map<String, dynamic>;
                return FlSpot(i.toDouble(), ((d['studyMinutes'] as num?)?.toDouble() ?? 0));
              }),
              isCurved: true, color: const Color(0xFF3B82F6), barWidth: 2,
              belowBarData: BarAreaData(show: true, color: const Color(0xFF3B82F6).withValues(alpha: 0.1)),
              dotData: FlDotData(show: false),
            ),
          ],
        ),
      )),
    ]);
  }

  Widget _buildTrendsTab(AnalyticsState state) {
    final health = state.trends?['health'] as List<dynamic>? ?? [];
    return ListView(padding: const EdgeInsets.all(16), children: [
      _buildSectionHeader('Wellness Score — 30 Days'),
      const SizedBox(height: 12),
      SizedBox(height: 200, child: LineChart(
        LineChartData(
          gridData: FlGridData(drawVerticalLine: false, getDrawingHorizontalLine: (_) => FlLine(color: const Color(0xFF2A2A40), strokeWidth: 0.5)),
          borderData: FlBorderData(show: false),
          titlesData: FlTitlesData(
            leftTitles: AxisTitles(sideTitles: SideTitles(showTitles: true, reservedSize: 36, getTitlesWidget: (v, _) =>
              Text('${v.toInt()}', style: const TextStyle(color: Color(0xFF666680), fontSize: 9)))),
            bottomTitles: AxisTitles(sideTitles: SideTitles(showTitles: false)),
            topTitles: AxisTitles(sideTitles: SideTitles(showTitles: false)),
            rightTitles: AxisTitles(sideTitles: SideTitles(showTitles: false)),
          ),
          lineBarsData: [
            LineChartBarData(
              spots: List.generate(health.length, (i) {
                final h = health[i] as Map<String, dynamic>;
                return FlSpot(i.toDouble(), ((h['wellness_score'] as num?)?.toDouble() ?? 0));
              }),
              isCurved: true, color: const Color(0xFF22C55E), barWidth: 2,
              belowBarData: BarAreaData(show: true, gradient: LinearGradient(begin: Alignment.topCenter, end: Alignment.bottomCenter, colors: [const Color(0xFF22C55E).withValues(alpha: 0.3), Colors.transparent])),
              dotData: FlDotData(show: false),
            ),
          ],
        ),
      )),
      const SizedBox(height: 20),
      _buildSectionHeader('Sleep Quality — 30 Days'),
      const SizedBox(height: 12),
      SizedBox(height: 160, child: BarChart(
        BarChartData(
          gridData: FlGridData(show: false),
          borderData: FlBorderData(show: false),
          titlesData: FlTitlesData(
            bottomTitles: AxisTitles(sideTitles: SideTitles(showTitles: false)),
            leftTitles: AxisTitles(sideTitles: SideTitles(showTitles: true, reservedSize: 28, getTitlesWidget: (v, _) =>
              Text('${v.toInt()}h', style: const TextStyle(color: Color(0xFF666680), fontSize: 9)))),
            topTitles: AxisTitles(sideTitles: SideTitles(showTitles: false)),
            rightTitles: AxisTitles(sideTitles: SideTitles(showTitles: false)),
          ),
          barGroups: List.generate(health.length, (i) {
            final h = health[i] as Map<String, dynamic>;
            final sleep = ((h['sleep_hours'] as num?)?.toDouble() ?? 0);
            final isGood = sleep >= 7 && sleep <= 9;
            return BarChartGroupData(x: i, barRods: [
              BarChartRodData(toY: sleep, width: 6, borderRadius: BorderRadius.circular(2),
                color: isGood ? const Color(0xFF8B5CF6) : const Color(0xFF444460)),
            ]);
          }),
        ),
      )),
    ]);
  }

  Widget _buildScoresTab(AnalyticsState state) {
    final scores = state.weeklyReport?['scores'] as Map<String, dynamic>?;
    final totals = state.weeklyReport?['totals'] as Map<String, dynamic>?;
    final items = [
      {'label': 'Productivity', 'value': scores?['productivity'] ?? 0.0, 'color': const Color(0xFF7C3AED)},
      {'label': 'Health', 'value': scores?['health'] ?? 0.0, 'color': const Color(0xFF22C55E)},
      {'label': 'Study', 'value': scores?['study'] ?? 0.0, 'color': const Color(0xFF3B82F6)},
      {'label': 'Overall', 'value': scores?['overall'] ?? 0.0, 'color': const Color(0xFF2DD4BF)},
    ];
    return ListView(padding: const EdgeInsets.all(16), children: [
      _buildSectionHeader('This Week\'s Scores'),
      const SizedBox(height: 14),
      ...items.map((item) => Padding(
        padding: const EdgeInsets.only(bottom: 14),
        child: _buildScoreRow(item['label'] as String, (item['value'] as num).toDouble(), item['color'] as Color),
      )),
      const SizedBox(height: 8),
      _buildSectionHeader('Weekly Totals'),
      const SizedBox(height: 12),
      Row(children: [
        Expanded(child: _buildTotalCard('Tasks Done', '${totals?['tasksCompleted'] ?? 0}', Icons.check_circle_outline, const Color(0xFF7C3AED))),
        const SizedBox(width: 10),
        Expanded(child: _buildTotalCard('Study Hours', '${(totals?['studyHours'] as num?)?.toStringAsFixed(1) ?? '0'}h', Icons.menu_book_outlined, const Color(0xFF3B82F6))),
        const SizedBox(width: 10),
        Expanded(child: _buildTotalCard('Avg Sleep', '${(totals?['avgSleep'] as num?)?.toStringAsFixed(1) ?? '0'}h', Icons.bedtime_outlined, const Color(0xFF8B5CF6))),
      ]),
    ]);
  }

  Widget _buildSectionHeader(String title) => Text(title,
      style: const TextStyle(color: Color(0xFF888888), fontSize: 10, letterSpacing: 1.2, fontWeight: FontWeight.w600));

  Widget _buildScoreRow(String label, double value, Color color) => Column(
    crossAxisAlignment: CrossAxisAlignment.start,
    children: [
      Row(children: [
        Text(label, style: const TextStyle(color: Colors.white, fontSize: 14, fontWeight: FontWeight.w500)),
        const Spacer(),
        Text('${(value * 100).round()}%', style: TextStyle(color: color, fontSize: 14, fontWeight: FontWeight.w700)),
      ]),
      const SizedBox(height: 6),
      ClipRRect(
        borderRadius: BorderRadius.circular(4),
        child: LinearProgressIndicator(value: value.clamp(0.0, 1.0), minHeight: 8,
          backgroundColor: const Color(0xFF2A2A40), valueColor: AlwaysStoppedAnimation(color)),
      ),
    ],
  );

  Widget _buildTotalCard(String label, String value, IconData icon, Color color) => Container(
    padding: const EdgeInsets.all(12),
    decoration: BoxDecoration(color: const Color(0xFF111118), borderRadius: BorderRadius.circular(14), border: Border.all(color: const Color(0xFF2A2A40), width: 0.5)),
    child: Column(crossAxisAlignment: CrossAxisAlignment.start, children: [
      Icon(icon, color: color, size: 16),
      const SizedBox(height: 6),
      Text(value, style: const TextStyle(color: Colors.white, fontSize: 18, fontWeight: FontWeight.w700)),
      Text(label, style: const TextStyle(color: Color(0xFF666680), fontSize: 10), maxLines: 1, overflow: TextOverflow.ellipsis),
    ]),
  );
}