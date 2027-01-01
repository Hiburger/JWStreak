import 'package:flutter/widgets.dart';

import 'bible_data.dart';

const String kDefaultBook = 'Genesis';
const int kDefaultChapter = 1;
const int kDefaultReminderHour = 8;
const int kDefaultReminderMinute = 0;
const int kQuizzesPerFreeze = 3;

// jw.org's own language code (`wtlocale`) for each of the app's UI languages.
// These are jw.org's internal symbols, which don't always match the ISO code
// (e.g. Spanish is `S`, Italian `I`, Portuguese `T`, Russian `U`, Chinese
// Simplified `CHS`). French `F` is the fallback for any unmapped locale.
const Map<String, String> _kWtLocaleByLanguage = <String, String>{
  'fr': 'F',
  'en': 'E',
  'de': 'X',
  'pl': 'P',
  'es': 'S',
  'it': 'I',
  'pt': 'T',
  'ru': 'U',
  'zh': 'CHS',
};

/// jw.org's `wtlocale` code for [languageCode], used both for the web fallback
/// URL and for the JW Library deep link (so the app opens content in the same
/// language as JW Streak). Falls back to French for unknown codes.
String wtLocaleFor(String? languageCode) =>
    _kWtLocaleByLanguage[languageCode] ?? 'F';

// wol.jw.org's per-language URL segments. `path` is the language folder,
// `r`/`lp` are jw.org's internal library identifiers. These build both the
// daily-text page (`/wol/h/{r}/{lp}`) and Bible chapters
// (`/wol/b/{r}/{lp}/nwtsty/{book}/{chapter}`), used as the web fallback and
// opened in a Chrome Custom Tab — still a real browser (jw.org's Terms of
// Use prohibit embedding their content in-app), just nicer than a full
// external browser hop. wol.jw.org is *not* one of JW Library's registered
// App Link domains (only `https://www.jw.org/finder` is), so this URL never
// gets handed off to the app regardless of launch mode; reaching the app on
// purpose goes through jwLibraryChapterDeepLink/jwLibraryDailyTextDeepLink's
// `https://www.jw.org/finder` links instead, which *are* on the registered
// domain. French is the fallback for any unmapped locale.
class _WolLanguage {
  const _WolLanguage(this.path, this.r, this.lp);
  final String path;
  final String r;
  final String lp;
}

const Map<String, _WolLanguage> _kWolByLanguage = <String, _WolLanguage>{
  'fr': _WolLanguage('fr', 'r30', 'lp-f'),
  'en': _WolLanguage('en', 'r1', 'lp-e'),
  'de': _WolLanguage('de', 'r10', 'lp-x'),
  'pl': _WolLanguage('pl', 'r12', 'lp-p'),
  'es': _WolLanguage('es', 'r4', 'lp-s'),
  'it': _WolLanguage('it', 'r6', 'lp-i'),
  'pt': _WolLanguage('pt', 'r5', 'lp-t'),
  'ru': _WolLanguage('ru', 'r2', 'lp-u'),
  'zh': _WolLanguage('cmn-Hans', 'r23', 'lp-chs'),
};

_WolLanguage _wolFor(String? languageCode) =>
    _kWolByLanguage[languageCode] ?? _kWolByLanguage['fr']!;

/// The daily-text URL for [languageCode]. Falls back to French for unknown
/// codes.
String dailyTextUrlFor(String? languageCode) {
  final _WolLanguage wol = _wolFor(languageCode);
  return 'https://wol.jw.org/${wol.path}/wol/h/${wol.r}/${wol.lp}';
}

/// The wol.jw.org web URL for a specific Bible chapter, used when the user has
/// chosen to read on jw.org instead of the JW Library app. [bookNumber] is the
/// 1-based Bible book number. Falls back to French for unknown codes.
String jwOrgChapterUrlFor(int bookNumber, int chapter, String? languageCode) {
  final _WolLanguage wol = _wolFor(languageCode);
  return 'https://wol.jw.org/${wol.path}/wol/b/${wol.r}/${wol.lp}'
      '/nwtsty/$bookNumber/$chapter';
}

/// The JW Library deep link for [date]'s daily text — the same
/// `https://www.jw.org/finder?...` URL JW Library's own in-app Share button
/// produces for the daily text. Like [jwLibraryChapterDeepLink], it relies on
/// `www.jw.org/finder` being the domain JW Library claims through its
/// universal-links / App Links configuration: the OS opens the app when it
/// is installed, and the browser otherwise (where jw.org redirects to the
/// daily text on the web).
String jwLibraryDailyTextDeepLink(DateTime date, {String? languageCode}) {
  final String yyyymmdd =
      '${date.year.toString().padLeft(4, '0')}'
      '${date.month.toString().padLeft(2, '0')}'
      '${date.day.toString().padLeft(2, '0')}';
  return 'https://www.jw.org/finder?srcid=jwlshare'
      '&wtlocale=${wtLocaleFor(languageCode)}'
      '&prefer=lang&alias=daily-text&date=$yyyymmdd';
}

/// The legacy `jwlibrary://` form of a JW Library [finderUri] — the https
/// form comes from [jwLibraryChapterDeepLink] / [jwLibraryDailyTextDeepLink].
/// JW Library versions that still register the scheme open it directly,
/// with no app-link verification involved, which matters on devices where
/// the https link would land in a browser or a chooser instead. Versions
/// that dropped the scheme simply fail the launch, and the caller falls
/// through to the https link.
///
/// Temporary compatibility shim: drop it and its call sites once old
/// JW Library versions are rare enough to stop supporting.
Uri jwLibraryLegacySchemeUri(Uri finderUri) => Uri(
  scheme: 'jwlibrary',
  host: '',
  path: finderUri.path,
  query: finderUri.query,
);

const int kStreakRiskHour = 20;
const String kGithubRepoUrl = 'https://github.com/Hiburger/JWStreak';

/// The name this release carries alongside its number. Versions are named
/// after astronomical objects, in creation's own register — 1.8.0 is
/// Pleiades, the cluster Job 38:31 asks about: "Can you tie the cords of
/// the Pleiades?" A loose cluster of bright points felt right for a
/// release that adds stars, streaks and celebrations.
const String kVersionName = 'Pleiades';

/// Where someone can sponsor the project, if they want to! ;)
/// Must always be opened with `LaunchMode.externalApplication` (see
/// [openExternalUri]) rather than an in-app browser view. Apple's guideline
/// 3.2.2(iv) lets a free app raise money only "outside of the app, such as
/// via Safari"; collecting inside the app would need in-app purchase. The
/// same rule is why sponsoring must never unlock anything here: both stores
/// require in-app purchase for any gift "connected to or associated at any
/// point in time with receiving digital content".
const String kGithubSponsorsUrl = 'https://github.com/sponsors/Hiburger';
const String kSupportEmail = 'contact@olynthe.org';

String displayReference(BuildContext context, String book, int chapter) {
  final BibleBook? bibleBook = bibleBookById(book);
  if (bibleBook != null) {
    return '${localizedBookName(context, bibleBook)} $chapter';
  }
  return '$book $chapter';
}
