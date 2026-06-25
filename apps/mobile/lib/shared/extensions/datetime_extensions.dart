// lib/shared/extensions/datetime_extensions.dart

/// Formatting and comparison helpers used throughout Harry's UI —
/// task due labels, message timestamps, exam countdowns, etc.
extension DateTimeX on DateTime {
  static const _months = [
    'Jan', 'Feb', 'Mar', 'Apr', 'May', 'Jun',
    'Jul', 'Aug', 'Sep', 'Oct', 'Nov', 'Dec',
  ];
  static const _weekdays = ['Mon', 'Tue', 'Wed', 'Thu', 'Fri', 'Sat', 'Sun'];

  DateTime get _dateOnly => DateTime(year, month, day);

  /// "Today", "Yesterday", "Tomorrow", or "Jan 14"
  String get relativeLabel {
    final today = DateTime.now()._dateOnly;
    final diff = _dateOnly.difference(today).inDays;
    if (diff == 0) return 'Today';
    if (diff == -1) return 'Yesterday';
    if (diff == 1) return 'Tomorrow';
    return '${_months[month - 1]} $day';
  }

  /// "Mon, Jan 14"
  String get dayDateLabel => '${_weekdays[weekday - 1]}, ${_months[month - 1]} $day';

  /// "09:30 AM"
  String get timeLabel {
    final h = hour % 12 == 0 ? 12 : hour % 12;
    final m = minute.toString().padLeft(2, '0');
    return '$h:$m ${hour >= 12 ? 'PM' : 'AM'}';
  }

  /// "Today, 9:30 AM" / "Jan 14, 9:30 AM"
  String get fullLabel => '$relativeLabel, $timeLabel';

  bool get isToday => _dateOnly == DateTime.now()._dateOnly;
  bool get isPast => isBefore(DateTime.now());
  bool get isFuture => isAfter(DateTime.now());

  /// Days from now (negative if in the past, 0 if today).
  int get daysFromNow => _dateOnly.difference(DateTime.now()._dateOnly).inDays;

  /// "in 3 days" / "Overdue" / "Due today" — used for goal/assignment deadlines.
  String get dueLabel {
    final d = daysFromNow;
    if (d < 0) return 'Overdue';
    if (d == 0) return 'Due today';
    if (d == 1) return 'Due tomorrow';
    return 'in $d days';
  }

  /// "Exam in 8 days" style countdown specifically for study urgency UI.
  String examCountdownLabel({String subject = 'Exam'} ) {
    final d = daysFromNow;
    if (d < 0) return '$subject was ${-d}d ago';
    if (d == 0) return '$subject today!';
    if (d == 1) return '$subject tomorrow!';
    return '$subject in $d days';
  }

  /// "YYYY-MM-DD" — the format Harry's backend expects for date-only fields.
  String get isoDate =>
      '$year-${month.toString().padLeft(2, '0')}-${day.toString().padLeft(2, '0')}';

  /// "HH:mm" — the format Harry's backend expects for time-only fields.
  String get isoTime =>
      '${hour.toString().padLeft(2, '0')}:${minute.toString().padLeft(2, '0')}';

  /// Returns the Monday of the week this date falls in — used to query
  /// weekly analytics reports.
  DateTime get weekStart => subtract(Duration(days: weekday - 1))._dateOnly;
}

/// Parsing helpers for the inverse direction (string → DateTime), matching
/// the formats above.
extension DateTimeParsingX on String {
  /// Parses "HH:mm" into today's DateTime at that time.
  DateTime? get parseAsTimeToday {
    final parts = split(':');
    if (parts.length != 2) return null;
    final h = int.tryParse(parts[0]);
    final m = int.tryParse(parts[1]);
    if (h == null || m == null) return null;
    final now = DateTime.now();
    return DateTime(now.year, now.month, now.day, h, m);
  }
}