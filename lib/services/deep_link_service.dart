import 'package:flutter/services.dart';
import 'package:url_launcher/url_launcher.dart';

import '../app_constants.dart';
import '../bible_data.dart';
import 'local_db_service.dart';

class DeepLinkService {
  Future<bool> _tryLaunchExternal(Uri uri) async {
    try {
      return await launchUrl(uri, mode: LaunchMode.externalApplication);
    } on PlatformException {
      return false;
    }
  }

  Future<void> openReference({
    required String book,
    required int chapter,
    String? languageCode,
  }) async {
    // User preference: read the chapter on jw.org (web) rather than in the app.
    final bool openOnWeb = await LocalDbService().getOpenBibleOnWeb();
    if (openOnWeb) {
      await _openChapterOnWeb(
        book: book,
        chapter: chapter,
        languageCode: languageCode,
      );
      return;
    }

    final Uri deepLink = _toJwLibraryDeepLink(
      book: book,
      chapter: chapter,
      languageCode: languageCode,
    );
    // Legacy scheme first (see jwLibraryLegacySchemeUri): JW Library versions
    // that still register it open the app directly. Everywhere else the
    // launch fails silently and the https finder link takes over — opening
    // the app when it's installed, the browser when it isn't (jw.org then
    // redirects to the chapter on the web).
    if (await _tryLaunchExternal(jwLibraryLegacySchemeUri(deepLink))) {
      return;
    }
    if (await _tryLaunchExternal(deepLink)) {
      return;
    }

    // Neither link could be taken at all — land on the actual chapter on
    // wol.jw.org rather than jw.org's generic homepage/finder, so the
    // fallback still takes the user to what they asked to read.
    await _openChapterOnWeb(
      book: book,
      chapter: chapter,
      languageCode: languageCode,
    );
  }

  /// Opens a Bible chapter on jw.org in a Chrome Custom Tab, falling back to
  /// an external browser launch if no Custom Tabs provider is available.
  Future<void> _openChapterOnWeb({
    required String book,
    required int chapter,
    String? languageCode,
  }) async {
    final BibleBook resolved = bibleBookById(book) ?? kBibleBooks.first;
    final Uri uri = Uri.parse(
      jwOrgChapterUrlFor(resolved.number, chapter, languageCode),
    );
    try {
      final bool opened = await launchUrl(
        uri,
        mode: LaunchMode.inAppBrowserView,
      );
      if (opened) {
        return;
      }
    } on Exception {
      // No Custom Tabs provider available — fall back below.
    }
    final bool opened = await launchUrl(
      uri,
      mode: LaunchMode.externalApplication,
    );
    if (!opened) {
      throw StateError('Unable to open the Bible chapter on the web.');
    }
  }

  /// Opens the official daily text — in the JW Library app when the reader
  /// prefers it (see [openReference]'s same toggle), falling back to a real
  /// browser tab if that fails or isn't wanted. Never embedded in-app either
  /// way, since jw.org's Terms of Use prohibit framing their content.
  Future<void> openDailyText({String? languageCode}) async {
    final bool openOnWeb = await LocalDbService().getOpenBibleOnWeb();
    if (!openOnWeb) {
      final Uri deepLink = Uri.parse(
        jwLibraryDailyTextDeepLink(DateTime.now(), languageCode: languageCode),
      );
      // Same legacy-scheme-first order as openReference.
      if (await _tryLaunchExternal(jwLibraryLegacySchemeUri(deepLink))) {
        return;
      }
      if (await _tryLaunchExternal(deepLink)) {
        return;
      }
    }

    // Reader prefers the web, or neither link could be taken — land on
    // jw.org's daily text page instead.
    await _openDailyTextOnWeb(languageCode: languageCode);
  }

  /// Opens the daily text on jw.org in a Chrome Custom Tab (same reasoning
  /// as [_openChapterOnWeb]), falling back to an external browser launch if
  /// no Custom Tabs provider is available.
  Future<void> _openDailyTextOnWeb({String? languageCode}) async {
    final Uri uri = Uri.parse(dailyTextUrlFor(languageCode));
    try {
      final bool opened = await launchUrl(
        uri,
        mode: LaunchMode.inAppBrowserView,
      );
      if (opened) {
        return;
      }
    } on Exception {
      // No Custom Tabs provider available — fall back below.
    }
    final bool opened = await launchUrl(
      uri,
      mode: LaunchMode.externalApplication,
    );
    if (!opened) {
      throw StateError('Unable to open the daily text link.');
    }
  }

  Uri _toJwLibraryDeepLink({
    required String book,
    required int chapter,
    String? languageCode,
  }) {
    final BibleBook resolved = bibleBookById(book) ?? kBibleBooks.first;
    return Uri.parse(
      jwLibraryChapterDeepLink(
        resolved.number,
        chapter,
        wtlocale: wtLocaleFor(languageCode),
      ),
    );
  }
}
