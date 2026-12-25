import '../../domain/models.dart';
import '../../l10n/gen/strings.dart';

DateTime _at(int ms) => DateTime.fromMillisecondsSinceEpoch(ms);

String clockOf(int ms) {
  final t = _at(ms);
  return '${t.hour}:${t.minute.toString().padLeft(2, '0')}';
}

String durationOf(int ms) {
  final s = ms ~/ 1000;
  return '${s ~/ 60}:${(s % 60).toString().padLeft(2, '0')}';
}

/// فرق الأيام بالتقويم لا بالساعات: الحادية عشرة ليلًا أمس هي «أمس».
int daysAgo(int ms) {
  final a = _at(ms), n = DateTime.now();
  return DateTime.utc(
    n.year,
    n.month,
    n.day,
  ).difference(DateTime.utc(a.year, a.month, a.day)).inDays;
}

String _date(int ms) {
  final t = _at(ms);
  return '${t.day}/${t.month}/${t.year}';
}

String agoOf(CaveStrings s, int ms) {
  if (ms == 0) return '';
  final m = DateTime.now().difference(_at(ms)).inMinutes;
  if (m < 1) return s.timeNow;
  if (m < 60) return s.timeMinutes(m);
  final days = daysAgo(ms);
  if (days == 0) return s.timeHours(m ~/ 60);
  if (days == 1) return s.yesterdayAt(clockOf(ms));
  return days <= 10 ? s.timeDays(days) : _date(ms);
}

/// في صف المحادثة: الساعة اليوم، ثم «أمس»، ثم التاريخ.
String rowTimeOf(CaveStrings s, int ms) => ms == 0
    ? ''
    : switch (daysAgo(ms)) {
        <= 0 => clockOf(ms),
        1 => s.yesterday,
        _ => _date(ms),
      };

String dayOf(CaveStrings s, int ms) => switch (daysAgo(ms)) {
  <= 0 => s.today,
  1 => s.yesterday,
  _ => _date(ms),
};

String presenceOf(CaveStrings s, CaveUser u) => u.isOnline
    ? s.online
    : u.hidePresence || u.lastSeen == 0
    ? s.seenHidden
    : s.seenAt(agoOf(s, u.lastSeen));

String messagePreviewOf(CaveStrings s, Message m) => m.deleted
    ? s.messageDeleted
    : m.sharedPostId != null
    ? s.kindPost
    : switch (m.kind) {
        'image' => m.text.isEmpty ? s.kindImage : m.text,
        'voice' => s.kindVoice,
        'video' => s.kindVideo,
        'file' => m.fileName.isEmpty ? s.kindFile : m.fileName,
        'location' => s.kindLocation,
        _ => m.text,
      };
