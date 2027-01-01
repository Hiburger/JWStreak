import 'dart:io';

import 'package:flutter_test/flutter_test.dart';
import 'package:jwstreak/app_constants.dart';
import 'package:jwstreak/bible_data.dart';

void main() {
  // JW Library stopped registering its custom URL scheme, so every link the
  // app sends out must go over the HTTPS finder address it claims through
  // universal links / App Links. These tests pin that format down: a link
  // that drifted back to the old scheme would fail silently on every device.
  group('jwLibraryChapterDeepLink', () {
    test('builds an HTTPS finder URL', () {
      expect(
        jwLibraryChapterDeepLink(1, 1),
        'https://www.jw.org/finder?bible=01001000',
      );
    });

    test('keeps the verse component at 000 to land at the chapter top', () {
      expect(
        jwLibraryChapterDeepLink(43, 15),
        'https://www.jw.org/finder?bible=43015000',
      );
    });

    test('passes wtlocale along with prefer=lang when provided', () {
      expect(
        jwLibraryChapterDeepLink(1, 1, wtlocale: 'F'),
        'https://www.jw.org/finder?wtlocale=F&prefer=lang&bible=01001000',
      );
    });

    test('targets the domain JW Library claims for its links', () {
      final Uri uri = Uri.parse(jwLibraryChapterDeepLink(1, 1));
      expect(uri.scheme, 'https');
      expect(uri.host, 'www.jw.org');
      expect(uri.path, '/finder');
    });
  });

  group('jwLibraryDailyTextDeepLink', () {
    test('mirrors the share link JW Library itself produces', () {
      expect(
        jwLibraryDailyTextDeepLink(DateTime(2027, 1, 1), languageCode: 'en'),
        'https://www.jw.org/finder?srcid=jwlshare'
        '&wtlocale=E&prefer=lang&alias=daily-text&date=20270101',
      );
    });

    test('falls back to French for unmapped languages', () {
      expect(
        jwLibraryDailyTextDeepLink(DateTime(2027, 1, 1)),
        'https://www.jw.org/finder?srcid=jwlshare'
        '&wtlocale=F&prefer=lang&alias=daily-text&date=20270101',
      );
    });

    test('pads the date to YYYYMMDD', () {
      expect(
        jwLibraryDailyTextDeepLink(DateTime(2027, 12, 3)),
        contains('date=20271203'),
      );
    });
  });

  test('no jwlibrary:// scheme reference is left in lib', () {
    final List<String> offenders = <String>[];
    final List<FileSystemEntity> entries = Directory(
      'lib',
    ).listSync(recursive: true);
    for (final FileSystemEntity entry in entries) {
      if (entry is! File || !entry.path.endsWith('.dart')) {
        continue;
      }
      if (entry.readAsStringSync().contains('jwlibrary://')) {
        offenders.add(entry.path);
      }
    }
    expect(offenders, isEmpty);
  });
}
