const _months = [
  'Jan',
  'Feb',
  'Mar',
  'Apr',
  'Mei',
  'Jun',
  'Jul',
  'Agu',
  'Sep',
  'Okt',
  'Nov',
  'Des',
];

String fmtKm(double meters) => '${(meters / 1000).toStringAsFixed(2)} km';

String fmtSpeedKmh(double kmh) => '${kmh.toStringAsFixed(1)} km/h';

String fmtMpm(double mpm) => '${mpm.toStringAsFixed(1)} m/min';

String fmtDuration(num seconds) {
  final s = seconds.round();
  final m = s ~/ 60;
  final sec = s % 60;
  if (m >= 60) {
    return '${m ~/ 60}j ${(m % 60).toString().padLeft(2, '0')}m';
  }
  return '$m:${sec.toString().padLeft(2, '0')}';
}

String fmtMinutes(num seconds) => '${(seconds / 60).toStringAsFixed(1)} mnt';

String fmtDate(DateTime d) {
  final local = d.toLocal();
  final hh = local.hour.toString().padLeft(2, '0');
  final mm = local.minute.toString().padLeft(2, '0');
  return '${local.day} ${_months[local.month - 1]} ${local.year} • $hh:$mm';
}

String fmtShortDate(DateTime d) {
  final local = d.toLocal();
  return '${local.day} ${_months[local.month - 1]}';
}

String fmtPct(double pct) {
  final sign = pct > 0 ? '+' : '';
  return '$sign${pct.toStringAsFixed(1)}%';
}
