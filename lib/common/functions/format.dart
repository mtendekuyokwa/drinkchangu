import 'package:intl/intl.dart';

/// "7,500".
String mwk(int amount) => NumberFormat.decimalPattern('en').format(amount);

/// "31.5k", "45k", "900".
String mwkShort(int amount) {
  if (amount < 1000) return '$amount';
  final k = amount / 1000;
  final text = k >= 100 || k == k.roundToDouble()
      ? k.round().toString()
      : k.toStringAsFixed(1);
  return '${text.endsWith('.0') ? text.substring(0, text.length - 2) : text}k';
}

/// "7 PM", "7:30 PM".
String clock(DateTime at) {
  final local = at.toLocal();
  return DateFormat(local.minute == 0 ? 'h a' : 'h:mm a').format(local);
}

/// "Tonight 7 PM", "Today 2 PM", "Tomorrow 8 PM", "Sat 7 PM".
String whenLabel(DateTime at, {DateTime? now}) {
  final local = at.toLocal();
  final today = now ?? DateTime.now();
  final day = DateTime(local.year, local.month, local.day);
  final start = DateTime(today.year, today.month, today.day);
  final diff = day.difference(start).inDays;
  final time = clock(local);
  if (diff == 0) return local.hour >= 17 ? 'Tonight $time' : 'Today $time';
  if (diff == 1) return 'Tomorrow $time';
  return '${DateFormat('EEE').format(local)} $time';
}

/// "1.2 km away", "300 m away".
String distanceLabel(double km) => km < 1
    ? '${(km * 1000 / 50).round() * 50} m away'
    : '${km.toStringAsFixed(1)} km away';

/// "750 ml", "1.5 L".
String sizeLabel(int ml) {
  if (ml < 1000) return '$ml ml';
  final litres = ml / 1000;
  return '${litres == litres.roundToDouble() ? litres.round() : litres.toStringAsFixed(1)} L';
}
