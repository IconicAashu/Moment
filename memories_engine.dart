import 'package:flutter/foundation.dart';
import '../../media/domain/media_item.dart';

@immutable
class MemoryYearGroup {
  const MemoryYearGroup({
    required this.year,
    required this.yearsAgo,
    required this.dateLabel,
    required this.items,
  });

  final int year;
  final int yearsAgo;
  final String dateLabel;
  final List<MediaItem> items;
}

/// Discovers "On This Day" memories from previous years matching [now]'s
/// month and day, excluding invalid/future dates, duplicates, and [excludedUris].
List<MemoryYearGroup> buildOnThisDayMemories(
  List<MediaItem> items, {
  DateTime? now,
  Set<String> excludedUris = const {},
}) {
  if (items.isEmpty) return const [];

  final refNow = now ?? DateTime.now();
  final todayEnd = DateTime(refNow.year, refNow.month, refNow.day, 23, 59, 59, 999);
  final seenUris = <String>{};
  final byYear = <int, List<MediaItem>>{};

  for (final item in items) {
    if (excludedUris.contains(item.contentUri)) continue;
    final dt = item.dateTaken;
    if (dt.millisecondsSinceEpoch <= 0 || dt.year < 1990) continue;
    if (dt.isAfter(todayEnd)) continue;
    if (dt.year >= refNow.year) continue;
    if (dt.month != refNow.month || dt.day != refNow.day) continue;
    if (!seenUris.add(item.contentUri)) continue;

    byYear.putIfAbsent(dt.year, () => []).add(item);
  }

  if (byYear.isEmpty) return const [];

  final years = byYear.keys.toList()..sort((a, b) => b.compareTo(a));
  return years.map((year) {
    final diff = refNow.year - year;
    final ago = diff == 1 ? '1 Year Ago' : '$diff Years Ago';
    final yearItems = byYear[year]!
      ..sort((a, b) => b.dateTaken.compareTo(a.dateTaken));
    return MemoryYearGroup(
      year: year,
      yearsAgo: diff,
      dateLabel: '$ago • $year',
      items: yearItems,
    );
  }).toList(growable: false);
}

String formatMonthDay(DateTime date) {
  const months = [
    'January',
    'February',
    'March',
    'April',
    'May',
    'June',
    'July',
    'August',
    'September',
    'October',
    'November',
    'December',
  ];
  return '${months[date.month - 1]} ${date.day}';
}
