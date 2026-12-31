/// hadeeths' own backend proxy for the Quran Foundation Content API
/// (docs/QURAN_API_REFACTOR_PLAN.md, section 2) -- never the Quran Foundation API directly.
/// The proxy, not this app, holds the OAuth client secret.
const quranContentBaseUrl =
    'https://hadeeths-quran-proxy.naabdo198.workers.dev/production/';

const translationEditionsPath = 'editions/translations';
const tafsirEditionsPath = 'editions/tafsirs';
const recitationEditionsPath = 'editions/recitations';
const translationSearchPath = 'search';

String translationByAyahPath(int editionId, String verseKey) =>
    'translations/$editionId/ayah/$verseKey';

String tafsirByAyahPath(int editionId, String verseKey) =>
    'tafsirs/$editionId/ayah/$verseKey';

String recitationByAyahPath(int recitationId, String verseKey) =>
    'recitations/$recitationId/ayah/$verseKey';

/// The same, with when each word is heard.
String recitationWordsPath(int recitationId, String verseKey) =>
    '${recitationByAyahPath(recitationId, verseKey)}/words';

/// The recordings of a whole sura, a page (of up to 50) at a time.
String recitationByChapterPath(int recitationId, int sura) =>
    'recitations/$recitationId/chapter/$sura';

/// MP3Quran.net, asked directly: it needs no key, and lets any developer use what it has
/// (https://www.mp3quran.net/eng/privacy, "Copyrights").
const mp3QuranBaseUrl = 'https://api.mp3quran.net/v4/';

/// When each verse of [sura] is heard in the recording [code].
String verseTimesPath(String code, int sura) =>
    'recitations/$code/surahs/$sura/ayah-timings';

/// When each word of [sura] is heard in the recording [code].
String wordTimesPath(String code, int sura) =>
    'recitations/$code/surahs/$sura/word-timings';

/// The recording itself, at one bitrate throughout, so that a part of it can be asked for.
Uri suraRecordingUrl(String code, int sura) => Uri.parse(
  'https://cdn.mp3quran.net/audio/$code/${'$sura'.padLeft(3, '0')}-64k.mp3',
);

String qiraatMatrixPath(String verseKey) => 'qiraat/matrix/ayah/$verseKey';
