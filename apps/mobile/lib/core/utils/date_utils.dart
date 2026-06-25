// lib/core/utils/date_utils.dart
extension DateTimeX on DateTime {
  /// "Today", "Yesterday", or "Jan 14"
  String get relativeLabel {
    final now = DateTime.now();
    final today = DateTime(now.year, now.month, now.day);
    final d = DateTime(year, month, day);
    final diff = today.difference(d).inDays;
    if (diff == 0) return 'Today';
    if (diff == 1) return 'Yesterday';
    const months = ['Jan','Feb','Mar','Apr','May','Jun','Jul','Aug','Sep','Oct','Nov','Dec'];
    return '${months[month - 1]} $day';
  }

  /// "09:30 AM"
  String get timeLabel {
    final h = hour % 12 == 0 ? 12 : hour % 12;
    final m = minute.toString().padLeft(2, '0');
    return '$h:$m ${hour >= 12 ? 'PM' : 'AM'}';
  }

  /// Returns true if today
  bool get isToday {
    final now = DateTime.now();
    return year == now.year && month == now.month && day == now.day;
  }

  /// Days until this date (negative if past)
  int get daysFromNow => DateTime(year, month, day).difference(DateTime(DateTime.now().year, DateTime.now().month, DateTime.now().day)).inDays;
}

extension StringX on String {
  /// Capitalizes first letter
  String get capitalized => isEmpty ? this : '${this[0].toUpperCase()}${substring(1)}';

  /// Truncates with ellipsis
  String truncate(int maxLength) => length <= maxLength ? this : '${substring(0, maxLength)}…';
}

extension ContextX on Object {
  bool get isSmallScreen {
    // Access via BuildContext extension pattern — use MediaQuery in widgets
    return false;
  }
}