import 'package:equatable/equatable.dart';
import 'package:mynewapp/features/bag/domain/bag.dart';
import 'package:mynewapp/features/qada/domain/qada.dart';

/// What the preparation screens need to know about the date.
typedef RamadanFacts =
    Future<({int? daysToRamadan, bool inShaban})> Function(DateTime today);

/// Where each preparation item stands, for the hub and the Home entry. Items that are not
/// available (no storage) are null and not shown.
class RamadanHubSnapshot extends Equatable {
  const RamadanHubSnapshot({
    this.bag,
    this.qada,
    this.daysToRamadan,
    this.inShaban = false,
  });

  final BagSnapshot? bag;
  final QadaSnapshot? qada;
  final int? daysToRamadan;
  final bool inShaban;

  bool get bagStarted => bag?.hasPlan ?? false;

  /// The big card on Home: from 1 Shaban until Ramadan, only while the bag is not started.
  bool get showHomeCard =>
      bag != null && inShaban && !bagStarted && (daysToRamadan ?? 0) > 0;

  @override
  List<Object?> get props => [bag, qada, daysToRamadan, inShaban];
}
