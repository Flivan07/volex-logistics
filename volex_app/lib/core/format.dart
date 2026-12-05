/// Volex is based in Muscat, so prices are shown in Omani rial (3 decimals).
String formatOmr(double value) => 'OMR ${value.toStringAsFixed(3)}';

String formatKm(double value) => '${value.toStringAsFixed(1)} km';

String formatWeight(double kg) =>
    kg == kg.roundToDouble() ? '${kg.toInt()} kg' : '${kg.toStringAsFixed(1)} kg';

String formatDuration(int minutes) {
  if (minutes < 60) return '$minutes min';
  final h = minutes ~/ 60;
  final m = minutes % 60;
  return m == 0 ? '$h h' : '$h h $m min';
}

const _months = [
  'Jan', 'Feb', 'Mar', 'Apr', 'May', 'Jun',
  'Jul', 'Aug', 'Sep', 'Oct', 'Nov', 'Dec',
];

String formatDateTime(DateTime d) {
  final hh = d.hour.toString().padLeft(2, '0');
  final mm = d.minute.toString().padLeft(2, '0');
  return '${_months[d.month - 1]} ${d.day}, $hh:$mm';
}
