import 'package:flutter_bloc/flutter_bloc.dart';
import 'package:mynewapp/core/time/clock.dart';
import 'package:mynewapp/features/bag/domain/bag.dart';
import 'package:mynewapp/features/bag/domain/bag_repository.dart';
import 'package:mynewapp/features/qada/domain/qada.dart';
import 'package:mynewapp/features/qada/domain/qada_repository.dart';
import 'package:mynewapp/features/ramadan/domain/ramadan_hub.dart';
import 'package:mynewapp/features/tracker/domain/day_key.dart';

/// Reads where the preparation items stand. It only reads: every item keeps its own data.
/// A part that cannot be read is simply left out, never an error screen.
class RamadanHubCubit extends Cubit<RamadanHubSnapshot?> {
  RamadanHubCubit({required this.clock, this.bag, this.qada, this.facts})
    : super(null);

  final Clock clock;
  final BagRepository? bag;
  final QadaRepository? qada;
  final RamadanFacts? facts;

  Future<void> load() async {
    final today = DayKey.fromWallClock(clock.now().toLocal());
    BagSnapshot? bagSnapshot;
    QadaSnapshot? qadaSnapshot;
    try {
      bagSnapshot = await bag?.load(today);
    } on Object {
      bagSnapshot = null;
    }
    try {
      qadaSnapshot = await qada?.load();
    } on Object {
      qadaSnapshot = null;
    }
    int? days;
    var inShaban = false;
    var inRamadan = false;
    try {
      final f = await facts?.call(DateTime(today.year, today.month, today.day));
      days = f?.daysToRamadan;
      inShaban = f?.inShaban ?? false;
      inRamadan = f?.inRamadan ?? false;
    } on Object {
      days = null;
    }
    if (isClosed) return;
    emit(
      RamadanHubSnapshot(
        bag: bagSnapshot,
        qada: qadaSnapshot,
        daysToRamadan: days,
        inShaban: inShaban,
        inRamadan: inRamadan,
      ),
    );
  }
}
