// Debug entry point that lets tools (e.g. the Dart MCP server) drive the UI:
//   flutter run -t test_driver/app.dart
// Release builds start from lib/main.dart, so none of this is in the app.
import 'package:flutter_driver/driver_extension.dart';
import 'package:mietcheck/main.dart' as app;

void main() {
  enableFlutterDriverExtension();
  app.main();
}
