import 'package:flutter_test/flutter_test.dart';
import 'package:mynewapp/features/app_update/data/remote_config_update_gateway.dart';

void main() {
  test('without Firebase the app is never held back', () async {
    final gateway = RemoteConfigUpdateGateway(installedBuild: () async => 1);
    expect(await gateway.updateRequired(), isFalse);
  });
}
