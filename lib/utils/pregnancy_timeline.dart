import '../models/maternal_profile.dart';

/// Display-ready gestational age, derived exclusively from user-supplied dating.
class PregnancyTimeline {
  final int week;
  final int day;
  final DateTime? dueDate;

  const PregnancyTimeline({
    required this.week,
    required this.day,
    this.dueDate,
  });

  String get trimester => week <= 13
      ? 'First trimester'
      : week <= 27
      ? 'Second trimester'
      : 'Third trimester';

  int? remainingDays({DateTime? today}) => dueDate == null
      ? null
      : _dateOnly(dueDate!)
            .difference(_dateOnly(today ?? DateTime.now()))
            .inDays;

  double get progress =>
      (((week - 1) * 7 + day) / 280.0).clamp(0.0, 1.0).toDouble();
}

PregnancyTimeline? pregnancyTimelineFor(
  MaternalProfile profile, {
  DateTime? today,
}) {
  final now = _dateOnly(today ?? DateTime.now());
  var dueDate = profile.dueDate;
  if (dueDate == null && profile.lastMenstrualPeriod != null) {
    final lmp = _dateOnly(profile.lastMenstrualPeriod!);
    dueDate = DateTime(lmp.year, lmp.month, lmp.day + 280);
  }
  if (dueDate != null) {
    final elapsed = 280 - _dateOnly(dueDate).difference(now).inDays;
    if (elapsed >= 0 && elapsed <= 280) {
      return PregnancyTimeline(
        week: (elapsed ~/ 7 + 1).clamp(1, 40),
        day: elapsed == 280 ? 6 : elapsed % 7,
        dueDate: dueDate,
      );
    }
  }
  final week = profile.pregnancyWeekNumber;
  return week != null && week >= 1 && week <= 40
      ? PregnancyTimeline(week: week, day: 0)
      : null;
}

DateTime _dateOnly(DateTime value) =>
    DateTime(value.year, value.month, value.day);
