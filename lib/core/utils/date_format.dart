/// Tiny hand-rolled date formatting so the UI doesn't need the `intl`
/// package (and the `flutter pub get` + locale-data download that comes
/// with it) just to print a friendly date.
library;

const _months = [
  'Jan', 'Feb', 'Mar', 'Apr', 'May', 'Jun',
  'Jul', 'Aug', 'Sep', 'Oct', 'Nov', 'Dec',
];

String _twoDigits(int n) => n.toString().padLeft(2, '0');

/// e.g. "Jul 22, 2026"
String friendlyDate(DateTime dt) {
  final local = dt.toLocal();
  return '${_months[local.month - 1]} ${local.day}, ${local.year}';
}

/// e.g. "3:45 PM"
String friendlyTime(DateTime dt) {
  final local = dt.toLocal();
  final hour24 = local.hour;
  final period = hour24 >= 12 ? 'PM' : 'AM';
  var hour12 = hour24 % 12;
  if (hour12 == 0) hour12 = 12;
  return '$hour12:${_twoDigits(local.minute)} $period';
}

/// e.g. "Jul 22, 2026 · 3:45 PM"
String friendlyDateTime(DateTime dt) =>
    '${friendlyDate(dt)} · ${friendlyTime(dt)}';

/// e.g. "2:07" for a duration of 2 minutes 7 seconds.
String friendlyDuration(Duration d) {
  final minutes = d.inMinutes.remainder(60).toString().padLeft(2, '0');
  final seconds = d.inSeconds.remainder(60).toString().padLeft(2, '0');
  return '$minutes:$seconds';
}
