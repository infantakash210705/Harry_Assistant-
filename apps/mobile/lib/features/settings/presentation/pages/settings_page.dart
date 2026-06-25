// lib/features/settings/presentation/pages/settings_page.dart
import 'package:flutter/material.dart';
import 'package:flutter_bloc/flutter_bloc.dart';
import '../../../../core/di/injection.dart';
import '../../../../core/services/notification_service.dart';
import '../../../auth/presentation/bloc/auth_bloc.dart';

class SettingsPage extends StatelessWidget {
  const SettingsPage({super.key});

  @override
  Widget build(BuildContext context) {
    return Scaffold(
      backgroundColor: const Color(0xFF0A0A0F),
      appBar: AppBar(
        backgroundColor: const Color(0xFF0A0A0F),
        title: const Text('Settings', style: TextStyle(color: Colors.white, fontSize: 20, fontWeight: FontWeight.w700)),
      ),
      body: ListView(padding: const EdgeInsets.all(16), children: [
        _sectionHeader('Account'),
        _settingsTile(context, icon: Icons.person_outline, label: 'Edit Profile', onTap: () {}),
        _settingsTile(context, icon: Icons.notifications_outlined, label: 'Notification Preferences', onTap: () {}),
        _settingsTile(context, icon: Icons.palette_outlined, label: 'Appearance', onTap: () {}),
        const SizedBox(height: 20),
        _sectionHeader('Harry AI'),
        _settingsTile(context, icon: Icons.psychology_outlined, label: 'Harry\'s Persona', subtitle: 'Professional', onTap: () => _showPersonaSheet(context)),
        _settingsTile(context, icon: Icons.memory_outlined, label: 'View Memories', onTap: () => Navigator.pushNamed(context, '/memory')),
        _settingsTile(context, icon: Icons.delete_sweep_outlined, label: 'Clear All Memories', isDestructive: true, onTap: () => _confirmClearMemories(context)),
        const SizedBox(height: 20),
        _sectionHeader('Data'),
        _settingsTile(context, icon: Icons.download_outlined, label: 'Export My Data', onTap: () {}),
        _settingsTile(context, icon: Icons.info_outline, label: 'Privacy Policy', onTap: () {}),
        const SizedBox(height: 20),
        _sectionHeader('Account'),
        _settingsTile(context, icon: Icons.logout, label: 'Sign Out', isDestructive: true, onTap: () {
          context.read<AuthBloc>().add(SignOutEvent());
          sl<NotificationService>().cancelAll();
        }),
        const SizedBox(height: 40),
        const Center(child: Text('Harry v1.0.0', style: TextStyle(color: Color(0xFF444460), fontSize: 12))),
      ]),
    );
  }

  Widget _sectionHeader(String title) => Padding(
    padding: const EdgeInsets.only(bottom: 8, top: 4),
    child: Text(title.toUpperCase(), style: const TextStyle(color: Color(0xFF888888), fontSize: 10, letterSpacing: 1.2, fontWeight: FontWeight.w600)),
  );

  Widget _settingsTile(BuildContext context, {
    required IconData icon, required String label, String? subtitle,
    bool isDestructive = false, required VoidCallback onTap,
  }) => Container(
    margin: const EdgeInsets.only(bottom: 6),
    decoration: BoxDecoration(color: const Color(0xFF111118), borderRadius: BorderRadius.circular(12), border: Border.all(color: const Color(0xFF2A2A40), width: 0.5)),
    child: ListTile(
      leading: Icon(icon, color: isDestructive ? const Color(0xFFEF4444) : const Color(0xFFAAAAFF), size: 20),
      title: Text(label, style: TextStyle(color: isDestructive ? const Color(0xFFEF4444) : Colors.white, fontSize: 14)),
      subtitle: subtitle != null ? Text(subtitle, style: const TextStyle(color: Color(0xFF666680), fontSize: 12)) : null,
      trailing: const Icon(Icons.chevron_right, color: Color(0xFF444460), size: 18),
      onTap: onTap,
    ),
  );

  void _showPersonaSheet(BuildContext context) => showModalBottomSheet(
    context: context,
    builder: (_) => Padding(
      padding: const EdgeInsets.all(20),
      child: Column(mainAxisSize: MainAxisSize.min, crossAxisAlignment: CrossAxisAlignment.start, children: [
        const Text('Harry\'s Persona', style: TextStyle(color: Colors.white, fontSize: 17, fontWeight: FontWeight.w600)),
        const SizedBox(height: 14),
        ...['Professional', 'Friendly', 'Coach', 'Minimal'].map((p) => ListTile(
          leading: Text(p == 'Professional' ? '💼' : p == 'Friendly' ? '😊' : p == 'Coach' ? '🏆' : '⚡', style: const TextStyle(fontSize: 20)),
          title: Text(p, style: const TextStyle(color: Colors.white)),
          trailing: p == 'Professional' ? const Icon(Icons.check, color: Color(0xFF7C3AED)) : null,
          onTap: () => Navigator.pop(context),
        )),
      ]),
    ),
  );

  void _confirmClearMemories(BuildContext context) => showDialog(
    context: context,
    builder: (_) => AlertDialog(
      title: const Text('Clear All Memories?'),
      content: const Text('Harry will forget everything about you. This cannot be undone.', style: TextStyle(color: Color(0xFF888888))),
      actions: [
        TextButton(onPressed: () => Navigator.pop(context), child: const Text('Cancel', style: TextStyle(color: Color(0xFF888888)))),
        TextButton(onPressed: () { Navigator.pop(context); /* call API */ }, child: const Text('Clear', style: TextStyle(color: Color(0xFFEF4444)))),
      ],
    ),
  );
}