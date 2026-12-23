import 'dart:math' as math;

const List<String> _monthsTr = [
  'Oca',
  'Şub',
  'Mar',
  'Nis',
  'May',
  'Haz',
  'Tem',
  'Ağu',
  'Eyl',
  'Eki',
  'Kas',
  'Ara',
];

String timeAgo(DateTime date) {
  final now = DateTime.now();
  final diff = now.difference(date.toLocal());
  if (diff.isNegative || diff.inSeconds < 45) return 'az önce';
  if (diff.inMinutes < 60) return '${math.max(diff.inMinutes, 1)} dk önce';
  if (diff.inHours < 24) return '${diff.inHours} saat önce';
  if (diff.inDays < 7) return '${diff.inDays} gün önce';
  if (diff.inDays < 30) return '${(diff.inDays / 7).floor()} hafta önce';
  return formatDate(date);
}

String formatDate(DateTime date, {bool withTime = true}) {
  final local = date.toLocal();
  final base = '${local.day} ${_monthsTr[local.month - 1]}';
  if (!withTime) return base;
  final minute = local.minute.toString().padLeft(2, '0');
  return '$base, ${local.hour}:$minute';
}

String formatNumber(int value) {
  final digits = value.abs().toString();
  final buffer = StringBuffer();
  for (var i = 0; i < digits.length; i++) {
    if (i > 0 && (digits.length - i) % 3 == 0) buffer.write('.');
    buffer.write(digits[i]);
  }
  return '${value < 0 ? '-' : ''}$buffer';
}

String formatPoints(int points) => '${formatNumber(points)} puan';
String formatLira(int points) {
  final totalKurus = points.abs() * 10;
  final lira = totalKurus ~/ 100;
  final kurus = (totalKurus % 100).toString().padLeft(2, '0');
  return '${points < 0 ? '-' : ''}${formatNumber(lira)},$kurus ₺';
}

String initialsOf(String name) {
  final parts = name
      .trim()
      .split(RegExp(r'\s+'))
      .where((part) => part.isNotEmpty)
      .toList();
  if (parts.isEmpty) return '?';
  if (parts.length == 1) return parts.first.substring(0, 1).toUpperCase();
  return '${parts.first.substring(0, 1)}${parts.last.substring(0, 1)}'
      .toUpperCase();
}

String firstNameOf(String name) {
  final parts = name.trim().split(RegExp(r'\s+'));
  return parts.isEmpty || parts.first.isEmpty ? name : parts.first;
}

String fileSizeLabel(int bytes) {
  if (bytes < 1024) return '$bytes B';
  final kb = bytes / 1024;
  if (kb < 1024) return '${kb.toStringAsFixed(kb < 10 ? 1 : 0)} KB';
  return '${(kb / 1024).toStringAsFixed(1)} MB';
}
