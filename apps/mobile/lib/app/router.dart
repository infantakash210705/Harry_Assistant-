// lib/app/router.dart
import 'package:flutter/material.dart';
import 'package:flutter_bloc/flutter_bloc.dart';
import '../core/di/injection.dart';
import '../features/auth/presentation/pages/login_page.dart';
import '../features/auth/presentation/pages/onboarding_page.dart';
import '../features/dashboard/presentation/pages/dashboard_page.dart';
import '../features/chat/presentation/pages/chat_page.dart';
import '../features/planner/presentation/pages/planner_page.dart';
import '../features/health/presentation/pages/health_page.dart';
import '../features/analytics/presentation/pages/analytics_page.dart';
import '../features/settings/presentation/pages/settings_page.dart';
import '../features/memory/presentation/pages/memory_page.dart';
import '../features/planner/presentation/bloc/planner_bloc.dart';
import '../features/health/presentation/bloc/health_bloc.dart';
import '../features/analytics/presentation/bloc/analytics_bloc.dart';

Route<dynamic> onGenerateRoute(RouteSettings settings) {
  switch (settings.name) {
    case '/':         return _fade(const MainScaffold());
    case '/login':    return _fade(const LoginPage());
    case '/onboarding': return _fade(const OnboardingPage());
    case '/chat':
      final args = settings.arguments as Map<String, dynamic>?;
      return _slide(ChatPage(conversationId: args?['conversationId'] as String?));
    case '/planner':  return _slide(BlocProvider(create: (_) => sl<PlannerBloc>()..add(LoadPlannerEvent()), child: const PlannerPage()));
    case '/health':   return _slide(BlocProvider(create: (_) => sl<HealthBloc>()..add(LoadHealthEvent()), child: const HealthPage()));
    case '/analytics': return _slide(BlocProvider(create: (_) => sl<AnalyticsBloc>()..add(LoadAnalyticsEvent()), child: const AnalyticsPage()));
    case '/settings': return _slide(const SettingsPage());
    case '/memory':   return _slide(const MemoryPage());
    default:          return _fade(const MainScaffold());
  }
}

PageRoute _fade(Widget page) => PageRouteBuilder(
  pageBuilder: (_, __, ___) => page,
  transitionsBuilder: (_, anim, __, child) => FadeTransition(opacity: anim, child: child),
  transitionDuration: const Duration(milliseconds: 200),
);

PageRoute _slide(Widget page) => PageRouteBuilder(
  pageBuilder: (_, __, ___) => page,
  transitionsBuilder: (_, anim, __, child) => SlideTransition(
    position: Tween(begin: const Offset(1, 0), end: Offset.zero).animate(CurvedAnimation(parent: anim, curve: Curves.easeOutCubic)),
    child: child,
  ),
  transitionDuration: const Duration(milliseconds: 280),
);

// Main scaffold with bottom navigation
class MainScaffold extends StatefulWidget {
  const MainScaffold({super.key});
  @override State<MainScaffold> createState() => _MainScaffoldState();
}

class _MainScaffoldState extends State<MainScaffold> {
  int _index = 0;

  final _pages = const [
    DashboardPage(),
    ChatPage(),
    PlannerPage(),
    HealthPage(),
    AnalyticsPage(),
  ];

  @override
  Widget build(BuildContext context) {
    final isWide = MediaQuery.of(context).size.width >= 720;

    return Scaffold(
      body: isWide
          ? Row(children: [
              _buildNavigationRail(),
              Expanded(child: _pages[_index]),
            ])
          : _pages[_index],
      bottomNavigationBar: isWide ? null : _buildBottomNav(),
    );
  }

  Widget _buildBottomNav() => Container(
    decoration: const BoxDecoration(
      color: Color(0xFF111118),
      border: Border(top: BorderSide(color: Color(0xFF2A2A40), width: 0.5)),
    ),
    child: BottomNavigationBar(
      currentIndex: _index,
      onTap: (i) => setState(() => _index = i),
      backgroundColor: Colors.transparent,
      selectedItemColor: const Color(0xFF7C3AED),
      unselectedItemColor: const Color(0xFF444460),
      type: BottomNavigationBarType.fixed,
      elevation: 0,
      selectedFontSize: 10,
      unselectedFontSize: 10,
      items: const [
        BottomNavigationBarItem(icon: Icon(Icons.home_outlined), activeIcon: Icon(Icons.home), label: 'Home'),
        BottomNavigationBarItem(icon: Icon(Icons.chat_bubble_outline), activeIcon: Icon(Icons.chat_bubble), label: 'Harry'),
        BottomNavigationBarItem(icon: Icon(Icons.calendar_today_outlined), activeIcon: Icon(Icons.calendar_today), label: 'Plan'),
        BottomNavigationBarItem(icon: Icon(Icons.favorite_outline), activeIcon: Icon(Icons.favorite), label: 'Health'),
        BottomNavigationBarItem(icon: Icon(Icons.bar_chart_outlined), activeIcon: Icon(Icons.bar_chart), label: 'Stats'),
      ],
    ),
  );

  Widget _buildNavigationRail() => Container(
    decoration: const BoxDecoration(
      color: Color(0xFF111118),
      border: Border(right: BorderSide(color: Color(0xFF2A2A40), width: 0.5)),
    ),
    child: NavigationRail(
      selectedIndex: _index,
      onDestinationSelected: (i) => setState(() => _index = i),
      backgroundColor: Colors.transparent,
      selectedIconTheme: const IconThemeData(color: Color(0xFF7C3AED)),
      unselectedIconTheme: const IconThemeData(color: Color(0xFF444460)),
      selectedLabelTextStyle: const TextStyle(color: Color(0xFF7C3AED), fontSize: 11),
      unselectedLabelTextStyle: const TextStyle(color: Color(0xFF444460), fontSize: 11),
      leading: Padding(
        padding: const EdgeInsets.symmetric(vertical: 16),
        child: Container(width: 36, height: 36,
          decoration: BoxDecoration(gradient: const LinearGradient(colors: [Color(0xFF7C3AED), Color(0xFF2DD4BF)]), borderRadius: BorderRadius.circular(10)),
          child: const Center(child: Text('H', style: TextStyle(color: Colors.white, fontSize: 18, fontWeight: FontWeight.w800))),
        ),
      ),
      destinations: const [
        NavigationRailDestination(icon: Icon(Icons.home_outlined), selectedIcon: Icon(Icons.home), label: Text('Home')),
        NavigationRailDestination(icon: Icon(Icons.chat_bubble_outline), selectedIcon: Icon(Icons.chat_bubble), label: Text('Harry')),
        NavigationRailDestination(icon: Icon(Icons.calendar_today_outlined), selectedIcon: Icon(Icons.calendar_today), label: Text('Plan')),
        NavigationRailDestination(icon: Icon(Icons.favorite_outline), selectedIcon: Icon(Icons.favorite), label: Text('Health')),
        NavigationRailDestination(icon: Icon(Icons.bar_chart_outlined), selectedIcon: Icon(Icons.bar_chart), label: Text('Stats')),
      ],
    ),
  );
}