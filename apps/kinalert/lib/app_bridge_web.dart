import 'dart:convert';
import 'dart:js_interop';

import 'app_bridge.dart';

@JS('kinAlert.snapshot')
external JSString _snapshot();
@JS('kinAlert.run')
external JSPromise<JSAny?> _run(JSString action, JSString data);

AppBridge createBridge() => _WebBridge();

class _WebBridge implements AppBridge {
  @override
  String read() => _snapshot().toDart;
  @override
  Future<void> run(String action, Map<String, String> values) async {
    await _run(action.toJS, jsonEncode(values).toJS).toDart;
  }
}
