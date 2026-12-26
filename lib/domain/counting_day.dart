/// The local day an action at [now] counts on for a daily limit, as midnight
/// UTC whatever the time zone. [last] is the day the limit last counted, or
/// null before the first action.
///
/// The local day can go back when the player travels west. The action then
/// still counts on [last], so the limit doesn't start over.
DateTime countingDay(DateTime? last, DateTime now) {
  final today = DateTime.utc(now.year, now.month, now.day);
  return last != null && last.isAfter(today) ? last : today;
}
