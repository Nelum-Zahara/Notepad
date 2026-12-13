const List<String> _monthNames = [
  'Jan',
  'Feb',
  'Mar',
  'Apr',
  'May',
  'Jun',
  'Jul',
  'Aug',
  'Sep',
  'Oct',
  'Nov',
  'Dec',
];

/// Formats the `HH:mm` time portion of [dateTime].
String formatClockTime(DateTime dateTime) {
  final hour = dateTime.hour.toString().padLeft(2, '0');
  final minute = dateTime.minute.toString().padLeft(2, '0');
  return '$hour:$minute';
}

/// Formats the relative or calendar day label for [dateTime].
String formatDayLabel(DateTime dateTime, {DateTime? now}) {
  final current = now ?? DateTime.now();
  final today = DateTime.utc(current.year, current.month, current.day);
  final targetDay = DateTime.utc(dateTime.year, dateTime.month, dateTime.day);
  final dayDiff = today.difference(targetDay).inDays;

  if (dayDiff == 0) return 'Today';
  if (dayDiff == 1) return 'Yesterday';
  if (dayDiff == -1) return 'Tomorrow';

  final month = _monthNames[dateTime.month - 1];
  if (dateTime.year == current.year) {
    return '${dateTime.day} $month';
  }
  return '${dateTime.day} $month ${dateTime.year}';
}

/// Formats [dateTime] into a concise, human-readable timestamp string.
String formatTimestamp(DateTime dateTime, {DateTime? now}) {
  final day = formatDayLabel(dateTime, now: now);
  final time = formatClockTime(dateTime);
  return '$day, $time';
}
