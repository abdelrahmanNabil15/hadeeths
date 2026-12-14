/// Whether this installed build is too old to keep running.
abstract interface class UpdateGateway {
  /// True only when the app is known to be older than the lowest build the owner still supports.
  /// Never throws; any doubt (no network, no setting yet, a read error) is false, so the app always
  /// opens: a Quran and prayer app must not lock someone out because they are offline.
  Future<bool> updateRequired();
}

/// Compares the installed build number with the lowest supported one. A minimum of 0 or less means
/// "no minimum", which is the app's built-in default until the owner sets one.
bool buildTooOld({required int installed, required int minimum}) =>
    minimum > 0 && installed < minimum;
