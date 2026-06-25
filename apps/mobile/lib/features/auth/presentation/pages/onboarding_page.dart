// lib/features/auth/presentation/pages/onboarding_page.dart
import 'package:flutter/material.dart';
import '../../../../core/di/injection.dart';
import '../../../../core/network/api_client.dart';

class OnboardingPage extends StatefulWidget {
  const OnboardingPage({super.key});
  @override State<OnboardingPage> createState() => _OnboardingPageState();
}

class _OnboardingPageState extends State<OnboardingPage> {
  final _pageCtrl = PageController();
  int _page = 0;

  // User inputs collected across pages
  String _name = '';
  final List<String> _selectedGoals = [];
  String _studyFocus = '';
  String _careerFocus = '';
  int _dailyStudyHours = 3;
  String _wakeTime = '07:00';
  String _sleepTime = '23:00';

  final _steps = ['Welcome', 'Your Goals', 'Study & Career', 'Daily Routine', 'All Set'];

  void _next() {
    if (_page < _steps.length - 1) {
      _pageCtrl.animateToPage(_page + 1, duration: const Duration(milliseconds: 350), curve: Curves.easeInOut);
      setState(() => _page++);
    } else {
      _completeOnboarding();
    }
  }

  Future<void> _completeOnboarding() async {
    // Save preferences via API and mark onboarding complete
    await sl<ApiClient>().post('/auth/onboarding', body: {
      'displayName': _name,
      'goals': _selectedGoals,
      'studyFocus': _studyFocus,
      'careerFocus': _careerFocus,
      'dailyStudyHours': _dailyStudyHours,
      'wakeTime': _wakeTime,
      'sleepTime': _sleepTime,
    });
    if (mounted) Navigator.pushReplacementNamed(context, '/');
  }

  @override
  Widget build(BuildContext context) {
    return Scaffold(
      backgroundColor: const Color(0xFF0A0A0F),
      body: SafeArea(
        child: Column(children: [
          // Progress bar
          Padding(
            padding: const EdgeInsets.fromLTRB(24, 16, 24, 0),
            child: Row(children: List.generate(_steps.length, (i) => Expanded(
              child: Container(
                height: 3, margin: EdgeInsets.only(right: i < _steps.length - 1 ? 4 : 0),
                decoration: BoxDecoration(
                  color: i <= _page ? const Color(0xFF7C3AED) : const Color(0xFF2A2A40),
                  borderRadius: BorderRadius.circular(2),
                ),
              ),
            ))),
          ),
          const SizedBox(height: 8),
          Padding(
            padding: const EdgeInsets.symmetric(horizontal: 24),
            child: Row(children: [
              if (_page > 0) TextButton(onPressed: () { _pageCtrl.previousPage(duration: const Duration(milliseconds: 350), curve: Curves.easeInOut); setState(() => _page--); }, child: const Text('Back', style: TextStyle(color: Color(0xFF666680)))),
              const Spacer(),
              Text('${_page + 1} / ${_steps.length}', style: const TextStyle(color: Color(0xFF666680), fontSize: 12)),
            ]),
          ),
          Expanded(
            child: PageView(
              controller: _pageCtrl,
              physics: const NeverScrollableScrollPhysics(),
              children: [
                _buildWelcomePage(),
                _buildGoalsPage(),
                _buildStudyCareerPage(),
                _buildRoutinePage(),
                _buildReadyPage(),
              ],
            ),
          ),
          Padding(
            padding: const EdgeInsets.fromLTRB(24, 0, 24, 24),
            child: SizedBox(
              width: double.infinity,
              child: ElevatedButton(
                onPressed: _next,
                child: Text(_page == _steps.length - 1 ? 'Start with Harry ✨' : 'Continue'),
              ),
            ),
          ),
        ]),
      ),
    );
  }

  Widget _buildWelcomePage() => Padding(
    padding: const EdgeInsets.all(24),
    child: Column(crossAxisAlignment: CrossAxisAlignment.start, children: [
      const SizedBox(height: 24),
      const Text('Hey there 👋', style: TextStyle(color: Color(0xFF7C3AED), fontSize: 14, fontWeight: FontWeight.w600)),
      const SizedBox(height: 8),
      const Text("I'm Harry.\nWhat should I call you?", style: TextStyle(color: Colors.white, fontSize: 28, fontWeight: FontWeight.w700, height: 1.3)),
      const SizedBox(height: 32),
      TextField(
        autofocus: true,
        style: const TextStyle(color: Colors.white, fontSize: 18),
        decoration: const InputDecoration(hintText: 'Your first name', prefixIcon: Icon(Icons.person_outline, color: Color(0xFF444460))),
        onChanged: (v) => _name = v,
        textCapitalization: TextCapitalization.words,
      ),
      const SizedBox(height: 20),
      const Text('I\'ll use this to personalize everything for you.', style: TextStyle(color: Color(0xFF666680), fontSize: 13)),
    ]),
  );

  Widget _buildGoalsPage() {
    const goals = [
      {'icon': '📚', 'label': 'Academic Excellence'},
      {'icon': '💼', 'label': 'Career Growth'},
      {'icon': '💪', 'label': 'Health & Fitness'},
      {'icon': '🧠', 'label': 'Learn New Skills'},
      {'icon': '🎯', 'label': 'Build Habits'},
      {'icon': '🌍', 'label': 'Personal Projects'},
      {'icon': '💰', 'label': 'Financial Goals'},
      {'icon': '🧘', 'label': 'Mental Wellness'},
    ];
    return Padding(
      padding: const EdgeInsets.all(24),
      child: Column(crossAxisAlignment: CrossAxisAlignment.start, children: [
        const SizedBox(height: 24),
        const Text('What are your main goals?', style: TextStyle(color: Colors.white, fontSize: 24, fontWeight: FontWeight.w700)),
        const SizedBox(height: 8),
        const Text('Pick all that apply. Harry will focus on these.', style: TextStyle(color: Color(0xFF666680), fontSize: 13)),
        const SizedBox(height: 24),
        Expanded(child: GridView.count(
          crossAxisCount: 2, crossAxisSpacing: 10, mainAxisSpacing: 10, childAspectRatio: 2.2,
          children: goals.map((g) {
            final label = g['label']!;
            final selected = _selectedGoals.contains(label);
            return GestureDetector(
              onTap: () => setState(() => selected ? _selectedGoals.remove(label) : _selectedGoals.add(label)),
              child: Container(
                padding: const EdgeInsets.symmetric(horizontal: 14, vertical: 12),
                decoration: BoxDecoration(
                  color: selected ? const Color(0xFF1A1040) : const Color(0xFF111118),
                  borderRadius: BorderRadius.circular(12),
                  border: Border.all(color: selected ? const Color(0xFF7C3AED) : const Color(0xFF2A2A40), width: selected ? 1.5 : 0.5),
                ),
                child: Row(children: [
                  Text(g['icon']!, style: const TextStyle(fontSize: 18)),
                  const SizedBox(width: 8),
                  Expanded(child: Text(label, style: TextStyle(color: selected ? const Color(0xFFDDD6FE) : const Color(0xFF888888), fontSize: 12, fontWeight: FontWeight.w500))),
                ]),
              ),
            );
          }).toList(),
        )),
      ]),
    );
  }

  Widget _buildStudyCareerPage() => Padding(
    padding: const EdgeInsets.all(24),
    child: Column(crossAxisAlignment: CrossAxisAlignment.start, children: [
      const SizedBox(height: 24),
      const Text('Study & Career Focus', style: TextStyle(color: Colors.white, fontSize: 24, fontWeight: FontWeight.w700)),
      const SizedBox(height: 8),
      const Text('Help Harry understand what you\'re working toward.', style: TextStyle(color: Color(0xFF666680), fontSize: 13)),
      const SizedBox(height: 28),
      const Text('What are you studying or learning?', style: TextStyle(color: Color(0xFF888888), fontSize: 12, fontWeight: FontWeight.w600)),
      const SizedBox(height: 8),
      TextField(
        style: const TextStyle(color: Colors.white),
        decoration: const InputDecoration(hintText: 'e.g. Computer Science, Data Science, MBA...'),
        onChanged: (v) => _studyFocus = v,
        textCapitalization: TextCapitalization.words,
      ),
      const SizedBox(height: 20),
      const Text('What\'s your career goal?', style: TextStyle(color: Color(0xFF888888), fontSize: 12, fontWeight: FontWeight.w600)),
      const SizedBox(height: 8),
      TextField(
        style: const TextStyle(color: Colors.white),
        decoration: const InputDecoration(hintText: 'e.g. Software Engineer at a startup, ML Researcher...'),
        onChanged: (v) => _careerFocus = v,
        textCapitalization: TextCapitalization.sentences,
        maxLines: 2,
      ),
      const SizedBox(height: 20),
      Text('Daily study target: ${_dailyStudyHours}h', style: const TextStyle(color: Color(0xFF888888), fontSize: 12, fontWeight: FontWeight.w600)),
      Slider(
        value: _dailyStudyHours.toDouble(), min: 1, max: 12, divisions: 11,
        label: '$_dailyStudyHours hours',
        onChanged: (v) => setState(() => _dailyStudyHours = v.round()),
      ),
    ]),
  );

  Widget _buildRoutinePage() => Padding(
    padding: const EdgeInsets.all(24),
    child: Column(crossAxisAlignment: CrossAxisAlignment.start, children: [
      const SizedBox(height: 24),
      const Text('Your Daily Rhythm', style: TextStyle(color: Colors.white, fontSize: 24, fontWeight: FontWeight.w700)),
      const SizedBox(height: 8),
      const Text('Harry uses this to schedule tasks at the right time.', style: TextStyle(color: Color(0xFF666680), fontSize: 13)),
      const SizedBox(height: 32),
      _timeRow('⏰ Wake up time', _wakeTime, (t) => setState(() => _wakeTime = t)),
      const SizedBox(height: 16),
      _timeRow('🌙 Sleep time', _sleepTime, (t) => setState(() => _sleepTime = t)),
      const SizedBox(height: 32),
      Container(
        padding: const EdgeInsets.all(14),
        decoration: BoxDecoration(color: const Color(0xFF111118), borderRadius: BorderRadius.circular(12), border: Border.all(color: const Color(0xFF2A2A40), width: 0.5)),
        child: Column(crossAxisAlignment: CrossAxisAlignment.start, children: [
          const Text('Harry will:', style: TextStyle(color: Color(0xFF7C3AED), fontSize: 12, fontWeight: FontWeight.w600)),
          const SizedBox(height: 8),
          ...[
            '• Schedule focus blocks during your peak hours',
            '• Send water reminders every 2 hours',
            '• Generate your daily plan each morning',
            '• Reflect with you every evening',
          ].map((t) => Padding(padding: const EdgeInsets.only(bottom: 4), child: Text(t, style: const TextStyle(color: Color(0xFF888888), fontSize: 12, height: 1.4)))),
        ]),
      ),
    ]),
  );

  Widget _buildReadyPage() => Padding(
    padding: const EdgeInsets.all(24),
    child: Column(mainAxisAlignment: MainAxisAlignment.center, crossAxisAlignment: CrossAxisAlignment.center, children: [
      Container(
        width: 80, height: 80,
        decoration: BoxDecoration(
          gradient: const LinearGradient(colors: [Color(0xFF7C3AED), Color(0xFF2DD4BF)]),
          borderRadius: BorderRadius.circular(22),
          boxShadow: [BoxShadow(color: const Color(0xFF7C3AED).withValues(alpha: 0.5), blurRadius: 32, spreadRadius: 4)],
        ),
        child: const Center(child: Text('✓', style: TextStyle(color: Colors.white, fontSize: 36))),
      ),
      const SizedBox(height: 24),
      Text("You're all set${_name.isNotEmpty ? ', $_name' : ''}!", style: const TextStyle(color: Colors.white, fontSize: 26, fontWeight: FontWeight.w700)),
      const SizedBox(height: 12),
      const Text("Harry is ready to be your companion,\ncoach, and second brain.", textAlign: TextAlign.center, style: TextStyle(color: Color(0xFF888888), fontSize: 14, height: 1.6)),
      const SizedBox(height: 32),
      const Row(mainAxisAlignment: MainAxisAlignment.center, children: [
        _ReadyChip('🧠 Memory'),
        SizedBox(width: 8),
        _ReadyChip('📋 Planner'),
        SizedBox(width: 8),
        _ReadyChip('💪 Coach'),
      ]),
    ]),
  );

  Widget _timeRow(String label, String value, Function(String) onChanged) => Row(children: [
    Text(label, style: const TextStyle(color: Colors.white, fontSize: 14)),
    const Spacer(),
    GestureDetector(
      onTap: () async {
        final parts = value.split(':');
        final t = await showTimePicker(
          context: context,
          initialTime: TimeOfDay(hour: int.parse(parts[0]), minute: int.parse(parts[1])),
          builder: (ctx, child) => Theme(data: Theme.of(ctx).copyWith(colorScheme: const ColorScheme.dark(primary: Color(0xFF7C3AED))), child: child!),
        );
        if (t != null) onChanged('${t.hour.toString().padLeft(2,'0')}:${t.minute.toString().padLeft(2,'0')}');
      },
      child: Container(
        padding: const EdgeInsets.symmetric(horizontal: 14, vertical: 8),
        decoration: BoxDecoration(color: const Color(0xFF1A1A25), borderRadius: BorderRadius.circular(10), border: Border.all(color: const Color(0xFF3A3A55))),
        child: Text(value, style: const TextStyle(color: Color(0xFF7C3AED), fontSize: 16, fontWeight: FontWeight.w700)),
      ),
    ),
  ]);
}

class _ReadyChip extends StatelessWidget {
  final String label;
  const _ReadyChip(this.label);
  @override
  Widget build(BuildContext context) => Container(
    padding: const EdgeInsets.symmetric(horizontal: 12, vertical: 6),
    decoration: BoxDecoration(color: const Color(0xFF1A1040), borderRadius: BorderRadius.circular(20), border: Border.all(color: const Color(0xFF4C1D95))),
    child: Text(label, style: const TextStyle(color: Color(0xFFDDD6FE), fontSize: 12, fontWeight: FontWeight.w600)),
  );
}