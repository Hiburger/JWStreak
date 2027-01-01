import 'package:flutter_test/flutter_test.dart';
import 'package:jwstreak/app_constants.dart';
import 'package:jwstreak/bible_data.dart';

void main() {
  // JW Library dropped its custom URL scheme, so links go over the HTTPS
  // finder address it claims through universal links / App Links — with the
  // legacy scheme kept as a first attempt for older versions (see
  // jwLibraryLegacySchemeUri). These tests pin both formats down: a link
  // that drifted to some third form would fail silently on every device.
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

  group('jwLibraryLegacySchemeUri', () {
    test('rewrites a chapter finder link onto the legacy scheme', () {
      expect(
        jwLibraryLegacySchemeUri(
          Uri.parse(jwLibraryChapterDeepLink(1, 1)),
        ).toString(),
        'jwlibrary:///finder?bible=01001000',
      );
    });

    test('keeps the path and query parameters intact', () {
      final Uri legacy = jwLibraryLegacySchemeUri(
        Uri.parse(
          jwLibraryDailyTextDeepLink(DateTime(2027, 1, 1), languageCode: 'en'),
        ),
      );
      expect(legacy.scheme, 'jwlibrary');
      expect(legacy.path, '/finder');
      expect(legacy.query, contains('wtlocale=E'));
      expect(legacy.query, contains('alias=daily-text'));
      expect(legacy.query, contains('date=20270101'));
    });

    test('preserves the wtlocale chapter form', () {
      expect(
        jwLibraryLegacySchemeUri(
          Uri.parse(jwLibraryChapterDeepLink(1, 1, wtlocale: 'F')),
        ).toString(),
        'jwlibrary:///finder?wtlocale=F&prefer=lang&bible=01001000',
      );
    });
  });
}
