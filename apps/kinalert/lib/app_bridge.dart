import 'app_bridge_stub.dart'
    if (dart.library.js_interop) 'app_bridge_web.dart'
    as platform;

abstract class AppBridge {
  String read();
  Future<void> run(String action, Map<String, String> values);
}

AppBridge createAppBridge() => platform.createBridge();
