/// The date typed into the day/month/year boxes, or null if it isn't a real
/// date (31 February) or isn't complete.
DateTime? dateFromParts(String day, String month, String year) {
  final d = int.tryParse(day);
  final m = int.tryParse(month);
  final y = int.tryParse(year);
  if (d == null || m == null || y == null || year.length != 4) return null;
  final date = DateTime(y, m, d);
  if (date.year != y || date.month != m || date.day != d) return null;
  return date;
}

/// Whole years between [birthday] and [today].
int ageOn(DateTime birthday, DateTime today) {
  var age = today.year - birthday.year;
  if (today.month < birthday.month ||
      (today.month == birthday.month && today.day < birthday.day)) {
    age--;
  }
  return age;
}
