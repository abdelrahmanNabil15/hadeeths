/// One QCF V2 font file the app may download: where it is served, and the exact size and
/// fingerprint (see `core/integrity/fingerprint.dart`) of the one copy it accepts.
class QcfFontFile {
  const QcfFontFile({
    required this.url,
    required this.byteLength,
    required this.fingerprint,
  });

  final String url;
  final int byteLength;
  final String fingerprint;
}
