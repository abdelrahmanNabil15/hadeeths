import 'package:mynewapp/core/cache/cached_fetcher.dart';
import 'package:mynewapp/core/errors/failure.dart';
import 'package:mynewapp/core/network/hadeeth_client.dart' show parseResponse;
import 'package:mynewapp/core/network/quran_content_client.dart';
import 'package:mynewapp/core/network/quran_content_endpoints.dart';
import 'package:mynewapp/features/quran/data/quran_content_dtos.dart';
import 'package:mynewapp/features/quran/domain/qiraat.dart';
import 'package:mynewapp/features/quran/domain/quran_translation_search.dart';
import 'package:mynewapp/features/quran/domain/sura_recitations.dart';

abstract interface class QuranContentRemoteDataSource {
  /// All methods throw a `Failure` on any error.
  Future<List<TranslationEditionDto>> fetchTranslationEditions({
    required String language,
  });

  Future<List<TafsirEditionDto>> fetchTafsirEditions();

  Future<List<ReciterDto>> fetchReciters();

  Future<String> fetchTranslation({
    required int editionId,
    required String verseKey,
  });

  Future<String> fetchTafsir({
    required int editionId,
    required String verseKey,
  });

  Future<Uri> fetchRecitationAudioUrl({
    required int reciterId,
    required String verseKey,
  });

  /// Every verse of [sura] by [reciterId], by its key.
  Future<Map<String, Uri>> fetchSuraAudioUrls({
    required int reciterId,
    required int sura,
  });

  Future<TranslationSearchResults> searchTranslation({
    required int editionId,
    required String query,
    required int page,
  });

  Future<QiraatMatrix> fetchQiraatMatrix({required String verseKey});
}

class HttpQuranContentRemoteDataSource implements QuranContentRemoteDataSource {
  HttpQuranContentRemoteDataSource(this._client, this._fetcher);

  final QuranContentClient _client;
  final CachedFetcher _fetcher;

  /// Edition lists change rarely (a new translation or reciter added); a month is generous
  /// without asking on every reader open.
  static const editionsPolicy = CachePolicy(fresh: Duration(days: 30));

  /// Translation, tafsir and recitation content. Quran Foundation's terms let an app keep a copy for
  /// at most a week, connection or not (https://api-docs.quran.foundation/legal/developer-terms/).
  static const contentPolicy = CachePolicy(
    fresh: Duration(days: 7),
    maxStale: Duration(days: 7),
  );

  @override
  Future<List<TranslationEditionDto>> fetchTranslationEditions({
    required String language,
  }) {
    final query = {'language': language};
    return _fetcher.fetch(
      key: CachedFetcher.keyFor(translationEditionsPath, query),
      policy: editionsPolicy,
      load: () => _client.get(translationEditionsPath, query),
      parse: (data) => parseResponse(() => translationEditionsFromJson(data)),
    );
  }

  @override
  Future<List<TafsirEditionDto>> fetchTafsirEditions() {
    const query = <String, dynamic>{};
    return _fetcher.fetch(
      key: CachedFetcher.keyFor(tafsirEditionsPath, query),
      policy: editionsPolicy,
      load: () => _client.get(tafsirEditionsPath, query),
      parse: (data) => parseResponse(() => tafsirEditionsFromJson(data)),
    );
  }

  @override
  Future<List<ReciterDto>> fetchReciters() async {
    const query = <String, dynamic>{};
    final suraReciters = _fetchSuraReciters();
    final reciters = await _fetcher.fetch(
      key: CachedFetcher.keyFor(recitationEditionsPath, query),
      policy: editionsPolicy,
      load: () => _client.get(recitationEditionsPath, query),
      parse: (data) => parseResponse(() => recitersFromJson(data)),
    );
    return [...reciters, ...await suraReciters];
  }

  /// None when they cannot be had: the others are still worth showing.
  Future<List<ReciterDto>> _fetchSuraReciters() async {
    const query = <String, dynamic>{};
    try {
      return await _fetcher.fetch(
        key: CachedFetcher.keyFor(suraReciterEditionsPath, query),
        policy: editionsPolicy,
        load: () => _client.get(suraReciterEditionsPath, query),
        parse: (data) => parseResponse(() => suraRecitersFromJson(data)),
      );
    } on Failure {
      return const [];
    }
  }

  Future<Map<String, Uri>> _fetchSuraRecitation(int reciterId, int sura) async {
    if (SuraRecitations.missing(reciterId).contains(sura)) {
      throw const Failure(FailureKind.notFound);
    }
    final path = suraRecitationPath(reciterId, sura);
    const query = <String, dynamic>{};
    return _fetcher.fetch(
      key: CachedFetcher.keyFor(path, query),
      policy: contentPolicy,
      load: () => _client.get(path, query),
      parse: (data) => parseResponse(
        () => suraRecitationFromJson(
          data,
          shift: SuraRecitations.shift(reciterId, sura),
        ),
      ),
    );
  }

  @override
  Future<String> fetchTranslation({
    required int editionId,
    required String verseKey,
  }) {
    final path = translationByAyahPath(editionId, verseKey);
    const query = <String, dynamic>{};
    return _fetcher.fetch(
      key: CachedFetcher.keyFor(path, query),
      policy: contentPolicy,
      load: () => _client.get(path, query),
      parse: (data) => parseResponse(() => translationTextFromJson(data)),
    );
  }

  @override
  Future<String> fetchTafsir({
    required int editionId,
    required String verseKey,
  }) {
    final path = tafsirByAyahPath(editionId, verseKey);
    const query = <String, dynamic>{};
    return _fetcher.fetch(
      key: CachedFetcher.keyFor(path, query),
      policy: contentPolicy,
      load: () => _client.get(path, query),
      parse: (data) => parseResponse(() => tafsirTextFromJson(data)),
    );
  }

  @override
  Future<Uri> fetchRecitationAudioUrl({
    required int reciterId,
    required String verseKey,
  }) async {
    if (SuraRecitations.has(reciterId)) {
      final sura = int.parse(verseKey.split(':').first);
      final verses = await _fetchSuraRecitation(reciterId, sura);
      return verses[verseKey] ?? (throw const Failure(FailureKind.notFound));
    }
    final path = recitationByAyahPath(reciterId, verseKey);
    const query = <String, dynamic>{};
    return _fetcher.fetch(
      key: CachedFetcher.keyFor(path, query),
      policy: contentPolicy,
      load: () => _client.get(path, query),
      parse: (data) => parseResponse(() => recitationAudioUrlFromJson(data)),
    );
  }

  @override
  Future<Map<String, Uri>> fetchSuraAudioUrls({
    required int reciterId,
    required int sura,
  }) async {
    if (SuraRecitations.has(reciterId)) {
      return _fetchSuraRecitation(reciterId, sura);
    }
    final path = recitationByChapterPath(reciterId, sura);
    final all = <String, Uri>{};
    int? page = 1;
    // Not cached: asked once, to download from. The longest sura has 6 pages.
    while (page != null && page <= 12) {
      final data = await _client.get(path, {'page': '$page'});
      final (urls, next) = parseResponse(() => recitationChapterFromJson(data));
      all.addAll(urls);
      page = next == page ? null : next;
    }
    return all;
  }

  @override
  Future<TranslationSearchResults> searchTranslation({
    required int editionId,
    required String query,
    required int page,
  }) async {
    // Not cached through `_fetcher`: a search result depends on live query text and page, so
    // there is nothing stable to key a cache entry by (unlike editions and per-ayah content,
    // which never change once published).
    final data = await _client.get(translationSearchPath, {
      'query': query,
      'translation_ids': '$editionId',
      'page': '$page',
    });
    return parseResponse(() => translationSearchResultsFromJson(data));
  }

  @override
  Future<QiraatMatrix> fetchQiraatMatrix({required String verseKey}) async {
    final path = qiraatMatrixPath(verseKey);
    const query = <String, dynamic>{};
    try {
      return await _fetcher.fetch(
        key: CachedFetcher.keyFor(path, query),
        policy: contentPolicy,
        load: () => _client.get(path, query),
        parse: (data) => parseResponse(() => qiraatMatrixFromJson(data)),
      );
    } on Failure catch (e) {
      // The upstream API's own way of saying "this verse has no approved variations" -- the
      // normal case for most verses, not an error.
      if (e.kind == FailureKind.notFound) return QiraatMatrix.empty;
      rethrow;
    }
  }
}
