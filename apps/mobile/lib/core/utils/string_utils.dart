// lib/core/utils/string_utils.dart

/// Formats minutes into human-readable string
String formatMinutes(int minutes) {
  if (minutes < 60) return '${minutes}m';
  final h = minutes ~/ 60;
  final m = minutes % 60;
  return m == 0 ? '${h}h' : '${h}h ${m}m';
}

/// Formats ml to L with 1 decimal
String formatWater(int ml) {
  return ml >= 1000 ? '${(ml / 1000).toStringAsFixed(1)}L' : '${ml}ml';
}

/// Returns emoji for day-of-week (0=Mon)
String dayEmoji(int dayIndex) {
  const emojis = ['💼', '🌿', '⚡', '🎯', '🚀', '🌅', '🏡'];
  return emojis[dayIndex % 7];
}