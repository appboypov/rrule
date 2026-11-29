import 'package:meta/meta.dart';
import 'package:time/time.dart';

import '../utils.dart';

extension DateTimeWeekInfoRrule on DateTime {
  /// The week of this date in weeks that start on [weekStart], as RFC 5545
  /// counts them for `BYWEEKNO`.
  WeekInfo weekInfo(int weekStart) => WeekInfo.forDate(this, weekStart);

  /// The day of this date in a week that starts on [weekStart], from 1 for
  /// [weekStart] to 7.
  int dayOfWeek(int weekStart) =>
      (weekday - weekStart) % DateTime.daysPerWeek + 1;

  int get dayOfYear {
    const common = [0, 31, 59, 90, 120, 151, 181, 212, 243, 273, 304, 334];
    const leapOffsets = [0, 31, 60, 91, 121, 152, 182, 213, 244, 274, 305, 335];
    final offsets = isLeapYear ? leapOffsets : common;
    return offsets[month - 1] + day;
  }

  int get daysInYear => isLeapYear ? 366 : 365;
}

@immutable
class WeekInfo implements Comparable<WeekInfo> {
  const WeekInfo(this.weekBasedYear, this.weekOfYear)
      : assert(weekOfYear >= 1 && weekOfYear <= 53);

  /// The week of [date] in weeks that start on [weekStart]. Week 1 is the
  /// first week with at least four days of the year, as in RFC 5545.
  factory WeekInfo.forDate(DateTime date, int weekStart) {
    assert(date.isValidRruleDate);

    // Algorithm from https://en.wikipedia.org/wiki/ISO_week_date#Algorithms,
    // with the day of the week counted from [weekStart] instead of Monday.
    final year = date.year;
    final weekOfYear = (date.dayOfYear + 10 - date.dayOfWeek(weekStart)) ~/ 7;

    if (weekOfYear == 0) {
      // If the week number thus obtained equals 0, it means that the given date
      // belongs to the preceding (week-based) year.
      return WeekInfo(
        year - 1,
        InternalDateTimeRrule.date(year - 1, 12, 31)
            .weekInfo(weekStart)
            .weekOfYear,
      );
    }

    if (weekOfYear == 53 &&
        InternalDateTimeRrule.date(year, 12, 31).dayOfWeek(weekStart) < 4) {
      // If a week number of 53 is obtained, one must check that the date is not
      // actually in week 1 of the following year.
      return WeekInfo(year + 1, 1);
    }

    return WeekInfo(year, weekOfYear);
  }

  final int weekBasedYear;
  final int weekOfYear;

  static int weeksInYear(int year, int weekStart) {
    // From https://en.wikipedia.org/wiki/ISO_week_date#Weeks_per_year:
    // "The number of weeks in a given year is equal to the corresponding week
    // number of 28 December, because it is the only date that is always in the
    // last week of the year since it is a week before 4 January which is always
    // in the first week of the following year." This holds for weeks that
    // start on any day.
    return InternalDateTimeRrule.date(year, 12, 28)
        .weekInfo(weekStart)
        .weekOfYear;
  }

  @override
  int compareTo(WeekInfo other) {
    final result = weekBasedYear.compareTo(other.weekBasedYear);
    if (result != 0) return result;
    return weekOfYear.compareTo(other.weekOfYear);
  }

  @override
  int get hashCode => Object.hash(weekBasedYear, weekOfYear);

  @override
  bool operator ==(Object other) {
    return other is WeekInfo &&
        other.weekBasedYear == weekBasedYear &&
        other.weekOfYear == weekOfYear;
  }

  @override
  String toString() =>
      'WeekInfo(weekBasedYear = $weekBasedYear, weekOfYear = $weekOfYear)';
}
