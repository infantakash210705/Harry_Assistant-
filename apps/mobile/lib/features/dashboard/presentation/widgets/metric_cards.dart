// lib/features/dashboard/presentation/widgets/metric_cards.dart
import 'package:flutter/material.dart';

class MetricCard extends StatelessWidget {
  final IconData icon;
  final Color iconColor;
  final String value;
  final String subtitle;

  const MetricCard({required this.icon, required this.iconColor, required this.value, required this.subtitle, super.key});

  @override
  Widget build(BuildContext context) => Container(
    padding: const EdgeInsets.all(12),
    decoration: BoxDecoration(
      color: const Color(0xFF111118),
      borderRadius: BorderRadius.circular(14),
      border: Border.all(color: const Color(0xFF2A2A40), width: 0.5),
    ),
    child: Column(crossAxisAlignment: CrossAxisAlignment.start, children: [
      Icon(icon, color: iconColor, size: 18),
      const SizedBox(height: 6),
      Text(value, style: const TextStyle(color: Colors.white, fontSize: 20, fontWeight: FontWeight.w700)),
      Text(subtitle, style: const TextStyle(color: Color(0xFF666680), fontSize: 10), maxLines: 1, overflow: TextOverflow.ellipsis),
    ]),
  );
}

class ProgressBar extends StatelessWidget {
  final String label;
  final double value;
  final Color color;

  const ProgressBar({required this.label, required this.value, required this.color, super.key});

  @override
  Widget build(BuildContext context) => Row(children: [
    SizedBox(width: 90, child: Text(label, style: const TextStyle(color: Color(0xFF888888), fontSize: 12))),
    Expanded(
      child: ClipRRect(
        borderRadius: BorderRadius.circular(4),
        child: LinearProgressIndicator(
          value: value.clamp(0.0, 1.0),
          backgroundColor: const Color(0xFF2A2A40),
          valueColor: AlwaysStoppedAnimation(color),
          minHeight: 6,
        ),
      ),
    ),
    const SizedBox(width: 8),
    SizedBox(width: 32, child: Text('${(value * 100).round()}%',
        style: const TextStyle(color: Color(0xFF888888), fontSize: 11), textAlign: TextAlign.right)),
  ]);
}