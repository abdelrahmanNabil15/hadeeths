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

/// The recordings of a whole sura, a page (of up to 50) at a time.
String recitationByChapterPath(int recitationId, int sura) =>
    'recitations/$recitationId/chapter/$sura';

/// Reciters recorded a sura at a time, and one such sura with the time of each verse in it.
const suraReciterEditionsPath = 'editions/sura-recitations';
String suraRecitationPath(int reciterId, int sura) =>
    'sura-recitations/$reciterId/$sura';

String qiraatMatrixPath(String verseKey) => 'qiraat/matrix/ayah/$verseKey';
