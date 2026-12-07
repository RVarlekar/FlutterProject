import 'package:intl/intl.dart';

final _df = DateFormat('dd MMM yyyy');

String formatDate(DateTime? d) => d == null ? '—' : _df.format(d);

String relativeExpiry(int days) {
  if (days < 0) return 'Expired ${-days}d ago';
  if (days == 0) return 'Expires today';
  if (days == 1) return 'Expires tomorrow';
  if (days < 30) return 'in $days days';
  if (days < 365) return 'in ${(days / 30).round()} months';
  return 'in ${(days / 365).toStringAsFixed(1)} years';
}
