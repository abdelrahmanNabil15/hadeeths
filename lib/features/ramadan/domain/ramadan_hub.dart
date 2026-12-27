import 'package:equatable/equatable.dart';
import 'package:mynewapp/features/bag/domain/bag.dart';
import 'package:mynewapp/features/qada/domain/qada.dart';

/// What the preparation screens need to know about the date.
typedef RamadanFacts =
    Future<({int? daysToRamadan, bool inRamadan})> Function(DateTime today);

/// Where each preparation item stands, for the hub and the Home entry. Items that are not
/// available (no storage) are null and not shown.
class RamadanHubSnapshot extends Equatable {
  const RamadanHubSnapshot({
    this.bag,
    this.qada,
    this.daysToRamadan,
    this.inRamadan = false,
  });

  final BagSnapshot? bag;
  final QadaSnapshot? qada;
  final int? daysToRamadan;
  final bool inRamadan;

  /// How long before Ramadan the preparation is offered: 5 January for Ramadan 1448, which starts
  /// on 8 February 2027.
  static const leadDays = 34;

  bool get bagStarted => bag?.hasPlan ?? false;

  /// The days the preparation is offered in: the last [leadDays] before Ramadan starts.
  bool get preparing {
    final days = daysToRamadan;
    return days != null && days > 0 && days <= leadDays;
  }

  /// The big card on Home, only while the bag is not started.
  bool get showHomeCard => bag != null && preparing && !bagStarted;

  @override
  List<Object?> get props => [bag, qada, daysToRamadan, inRamadan];
}
