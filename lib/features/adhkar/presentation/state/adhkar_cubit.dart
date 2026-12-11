import 'package:flutter_bloc/flutter_bloc.dart';
import 'package:mynewapp/core/haptics/haptics.dart';
import 'package:mynewapp/features/adhkar/domain/adhkar.dart';

enum AdhkarStatus { loading, ready, failed }

class AdhkarState {
  const AdhkarState({
    this.status = AdhkarStatus.loading,
    this.adhkar = const {},
    this.said = const {},
  });

  final AdhkarStatus status;
  final Map<AdhkarCategory, List<Dhikr>> adhkar;

  /// How many times each dhikr has been said so far, by category and position. Kept while the
  /// app is open; nothing is saved.
  final Map<AdhkarCategory, List<int>> said;

  List<Dhikr> of(AdhkarCategory category) => adhkar[category] ?? const [];

  int saidOf(AdhkarCategory category, int index) {
    final counts = said[category];
    return counts == null || index >= counts.length ? 0 : counts[index];
  }

  bool isDone(AdhkarCategory category, int index) =>
      saidOf(category, index) >= of(category)[index].count;

  /// How many of the category's adhkar are complete.
  int doneIn(AdhkarCategory category) => [
    for (var i = 0; i < of(category).length; i++)
      if (isDone(category, i)) i,
  ].length;

  bool allDone(AdhkarCategory category) =>
      of(category).isNotEmpty && doneIn(category) == of(category).length;

  AdhkarState copyWith({
    AdhkarStatus? status,
    Map<AdhkarCategory, List<Dhikr>>? adhkar,
    Map<AdhkarCategory, List<int>>? said,
  }) => AdhkarState(
    status: status ?? this.status,
    adhkar: adhkar ?? this.adhkar,
    said: said ?? this.said,
  );
}

/// The adhkar and how far the user has gone through each category. A tap counts at once and
/// never waits for anything; a light tick per count and a firmer one when a dhikr is complete.
class AdhkarCubit extends Cubit<AdhkarState> {
  AdhkarCubit({required this.repository, required this.haptics})
    : super(const AdhkarState());

  final AdhkarRepository repository;
  final Haptics haptics;

  Future<void> load() async {
    emit(state.copyWith(status: AdhkarStatus.loading));
    try {
      final adhkar = await repository.load();
      if (isClosed) return;
      emit(state.copyWith(status: AdhkarStatus.ready, adhkar: adhkar));
    } on Object {
      if (isClosed) return;
      emit(state.copyWith(status: AdhkarStatus.failed));
    }
  }

  /// One more of the dhikr at [index]. Returns true when this tap completes it.
  bool tap(AdhkarCategory category, int index) {
    final list = state.of(category);
    if (index < 0 || index >= list.length || state.isDone(category, index)) {
      return false;
    }
    final counts = List<int>.of(
      state.said[category] ?? List<int>.filled(list.length, 0),
    );
    counts[index]++;
    emit(state.copyWith(said: {...state.said, category: counts}));
    final done = counts[index] >= list[index].count;
    done ? haptics.alignment() : haptics.selection();
    return done;
  }

  /// Starts the category again from nothing.
  void restart(AdhkarCategory category) {
    final said = {...state.said}..remove(category);
    emit(state.copyWith(said: said));
  }
}
