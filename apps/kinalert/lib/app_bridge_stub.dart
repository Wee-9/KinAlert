import 'app_bridge.dart';

AppBridge createBridge() => _StubBridge();

class _StubBridge implements AppBridge {
  @override
  String read() => '{}';
  @override
  Future<void> run(String action, Map<String, String> values) async {}
}
