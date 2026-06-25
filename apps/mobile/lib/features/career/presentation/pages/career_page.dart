// ── Career Page ──────────────────────────────────────────────────────────
// lib/features/career/presentation/pages/career_page.dart
import 'package:flutter/material.dart';
import 'package:flutter_bloc/flutter_bloc.dart';
import '../bloc/career_bloc.dart';

class CareerPage extends StatefulWidget {
  const CareerPage({super.key});
  @override State<CareerPage> createState() => _CareerPageState();
}

class _CareerPageState extends State<CareerPage> with SingleTickerProviderStateMixin {
  late TabController _tabs;

  @override
  void initState() {
    super.initState();
    _tabs = TabController(length: 3, vsync: this);
    context.read<CareerBloc>().add(LoadCareerEvent());
  }

  @override
  void dispose() { _tabs.dispose(); super.dispose(); }

  @override
  Widget build(BuildContext context) => Scaffold(
    backgroundColor: const Color(0xFF0A0A0F),
    appBar: AppBar(
      backgroundColor: const Color(0xFF0A0A0F),
      title: const Text('Career', style: TextStyle(color: Colors.white, fontSize: 22, fontWeight: FontWeight.w700)),
      bottom: TabBar(
        controller: _tabs, indicatorColor: const Color(0xFF7C3AED),
        labelColor: const Color(0xFF7C3AED), unselectedLabelColor: const Color(0xFF666680),
        tabs: const [Tab(text: 'Skills'), Tab(text: 'Projects'), Tab(text: 'Applications')],
      ),
    ),
    body: BlocBuilder<CareerBloc, CareerState>(
      builder: (context, state) => TabBarView(controller: _tabs, children: [
        _buildSkillsTab(state), _buildProjectsTab(state), _buildApplicationsTab(state),
      ]),
    ),
  );

  Widget _buildSkillsTab(CareerState state) => ListView(
    padding: const EdgeInsets.all(16),
    children: [
      _buildProfileStrengthCard(state.profileStrength),
      const SizedBox(height: 16),
      const Text('SKILLS', style: TextStyle(color: Color(0xFF888888), fontSize: 10, letterSpacing: 1.2, fontWeight: FontWeight.w600)),
      const SizedBox(height: 10),
      ...state.skills.map((s) => _buildSkillTile(s)),
      const SizedBox(height: 80),
    ],
  );

  Widget _buildProfileStrengthCard(int strength) => Container(
    padding: const EdgeInsets.all(14),
    decoration: BoxDecoration(color: const Color(0xFF111118), borderRadius: BorderRadius.circular(16), border: Border.all(color: const Color(0xFF2A2A40), width: 0.5)),
    child: Row(children: [
      Column(crossAxisAlignment: CrossAxisAlignment.start, children: [
        const Text('PROFILE STRENGTH', style: TextStyle(color: Color(0xFF888888), fontSize: 10, letterSpacing: 1.2, fontWeight: FontWeight.w600)),
        const SizedBox(height: 4),
        Text('$strength%', style: const TextStyle(color: Colors.white, fontSize: 28, fontWeight: FontWeight.w800)),
        Text(strength >= 80 ? 'Excellent' : strength >= 60 ? 'Good' : 'Needs work', style: TextStyle(color: strength >= 80 ? const Color(0xFF22C55E) : const Color(0xFFEAB308), fontSize: 12)),
      ]),
      const Spacer(),
      SizedBox(width: 60, height: 60, child: Stack(alignment: Alignment.center, children: [
        CircularProgressIndicator(
          value: strength / 100, strokeWidth: 5,
          backgroundColor: const Color(0xFF2A2A40),
          valueColor: AlwaysStoppedAnimation(strength >= 80 ? const Color(0xFF22C55E) : const Color(0xFF7C3AED)),
        ),
        Icon(Icons.person, color: const Color(0xFF7C3AED), size: 22),
      ])),
    ]),
  );

  Widget _buildSkillTile(Map<String, dynamic> skill) {
    final level = skill['proficiency_level'] as int? ?? 1;
    return Container(
      margin: const EdgeInsets.only(bottom: 8),
      padding: const EdgeInsets.all(12),
      decoration: BoxDecoration(color: const Color(0xFF111118), borderRadius: BorderRadius.circular(12), border: Border.all(color: const Color(0xFF2A2A40), width: 0.5)),
      child: Row(children: [
        Expanded(child: Column(crossAxisAlignment: CrossAxisAlignment.start, children: [
          Text(skill['name'] as String? ?? '', style: const TextStyle(color: Colors.white, fontSize: 13, fontWeight: FontWeight.w500)),
          if (skill['category'] != null) Text(skill['category'] as String, style: const TextStyle(color: Color(0xFF666680), fontSize: 11)),
        ])),
        Row(children: List.generate(5, (i) => Container(
          width: 8, height: 8, margin: const EdgeInsets.only(left: 3),
          decoration: BoxDecoration(
            shape: BoxShape.circle,
            color: i < level ? const Color(0xFF7C3AED) : const Color(0xFF2A2A40),
          ),
        ))),
      ]),
    );
  }

  Widget _buildProjectsTab(CareerState state) => ListView(
    padding: const EdgeInsets.all(16),
    children: state.projects.isEmpty
        ? [const Text('No projects yet. Add your work!', style: TextStyle(color: Color(0xFF444460), fontSize: 13))]
        : state.projects.map((p) => Container(
            margin: const EdgeInsets.only(bottom: 10),
            padding: const EdgeInsets.all(14),
            decoration: BoxDecoration(color: const Color(0xFF111118), borderRadius: BorderRadius.circular(14), border: Border.all(color: const Color(0xFF2A2A40), width: 0.5)),
            child: Column(crossAxisAlignment: CrossAxisAlignment.start, children: [
              Row(children: [
                Expanded(child: Text(p['title'] as String? ?? '', style: const TextStyle(color: Colors.white, fontSize: 14, fontWeight: FontWeight.w600))),
                Container(
                  padding: const EdgeInsets.symmetric(horizontal: 8, vertical: 3),
                  decoration: BoxDecoration(color: const Color(0xFF1A1040), borderRadius: BorderRadius.circular(8)),
                  child: Text(p['status'] as String? ?? 'active', style: const TextStyle(color: Color(0xFF7C3AED), fontSize: 10, fontWeight: FontWeight.w600)),
                ),
              ]),
              if (p['description'] != null) ...[
                const SizedBox(height: 6),
                Text(p['description'] as String, style: const TextStyle(color: Color(0xFF888888), fontSize: 12, height: 1.4), maxLines: 2, overflow: TextOverflow.ellipsis),
              ],
              if ((p['tech_stack'] as List<dynamic>?)?.isNotEmpty == true) ...[
                const SizedBox(height: 8),
                Wrap(spacing: 6, children: (p['tech_stack'] as List<dynamic>).take(5).map((t) => Container(
                  padding: const EdgeInsets.symmetric(horizontal: 8, vertical: 3),
                  decoration: BoxDecoration(color: const Color(0xFF1A1A25), borderRadius: BorderRadius.circular(6)),
                  child: Text(t as String, style: const TextStyle(color: Color(0xFFAAAAFF), fontSize: 10)),
                )).toList()),
              ],
            ]),
          )).toList(),
  );

  Widget _buildApplicationsTab(CareerState state) {
    final grouped = <String, List<Map<String, dynamic>>>{};
    for (final a in state.applications) {
      final s = a['status'] as String? ?? 'saved';
      grouped.putIfAbsent(s, () => []).add(a);
    }
    final order = ['interview', 'screening', 'applied', 'saved', 'offer', 'rejected'];
    return ListView(
      padding: const EdgeInsets.all(16),
      children: [
        _buildPipelineStats(state),
        const SizedBox(height: 16),
        ...order.where((s) => grouped.containsKey(s)).expand((status) => [
          Padding(padding: const EdgeInsets.only(bottom: 8, top: 4),
            child: Text(status.toUpperCase(), style: const TextStyle(color: Color(0xFF888888), fontSize: 10, letterSpacing: 1.2, fontWeight: FontWeight.w600))),
          ...(grouped[status] ?? []).map((a) => _buildApplicationTile(a)),
        ]),
        const SizedBox(height: 80),
      ],
    );
  }

  Widget _buildPipelineStats(CareerState state) => Row(children: [
    _statChip('${state.applicationStats['total'] ?? 0}', 'Applied', const Color(0xFF3B82F6)),
    const SizedBox(width: 8),
    _statChip('${state.applicationStats['interview'] ?? 0}', 'Interview', const Color(0xFFEAB308)),
    const SizedBox(width: 8),
    _statChip('${state.applicationStats['offers'] ?? 0}', 'Offers', const Color(0xFF22C55E)),
  ]);

  Widget _statChip(String value, String label, Color color) => Expanded(child: Container(
    padding: const EdgeInsets.all(10),
    decoration: BoxDecoration(color: const Color(0xFF111118), borderRadius: BorderRadius.circular(12), border: Border.all(color: const Color(0xFF2A2A40), width: 0.5)),
    child: Column(children: [
      Text(value, style: TextStyle(color: color, fontSize: 20, fontWeight: FontWeight.w800)),
      Text(label, style: const TextStyle(color: Color(0xFF666680), fontSize: 10)),
    ]),
  ));

  Widget _buildApplicationTile(Map<String, dynamic> a) {
    final status = a['status'] as String? ?? 'saved';
    final statusColors = {'interview': const Color(0xFFEAB308), 'offer': const Color(0xFF22C55E), 'rejected': const Color(0xFF666680), 'screening': const Color(0xFF3B82F6), 'applied': const Color(0xFFAAAAFF), 'saved': const Color(0xFF444460)};
    return Container(
      margin: const EdgeInsets.only(bottom: 6),
      padding: const EdgeInsets.symmetric(horizontal: 14, vertical: 10),
      decoration: BoxDecoration(color: const Color(0xFF111118), borderRadius: BorderRadius.circular(12), border: Border.all(color: const Color(0xFF2A2A40), width: 0.5)),
      child: Row(children: [
        Expanded(child: Column(crossAxisAlignment: CrossAxisAlignment.start, children: [
          Text(a['role'] as String? ?? '', style: const TextStyle(color: Colors.white, fontSize: 13, fontWeight: FontWeight.w500)),
          Text(a['company'] as String? ?? '', style: const TextStyle(color: Color(0xFF666680), fontSize: 11)),
        ])),
        Container(
          width: 8, height: 8, margin: const EdgeInsets.only(right: 6),
          decoration: BoxDecoration(shape: BoxShape.circle, color: statusColors[status] ?? const Color(0xFF444460)),
        ),
      ]),
    );
  }
}