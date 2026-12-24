import 'dart:typed_data';

import 'package:mynewapp/core/share/image_sharer.dart';
import 'package:mynewapp/features/greetings/domain/greeting.dart';

class FakeGreetingStore implements GreetingStore {
  FakeGreetingStore([this.choice = const GreetingChoice()]);

  GreetingChoice choice;

  @override
  GreetingChoice load() => choice;

  @override
  Future<void> save(GreetingChoice choice) async => this.choice = choice;

  @override
  Future<void> clear() async => choice = const GreetingChoice();
}

class FakeImageSharer implements ImageSharer {
  final shared = <Uint8List>[];
  String? text;
  bool fail = false;

  @override
  Future<void> shareText(String text) async {
    if (fail) throw StateError('no share sheet');
    this.text = text;
  }

  @override
  Future<void> sharePngs(List<Uint8List> pngs, {required String text}) async {
    if (fail) throw StateError('no share sheet');
    shared.addAll(pngs);
    this.text = text;
  }
}
