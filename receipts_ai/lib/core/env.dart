import 'package:flutter/foundation.dart';

class Env {
  Env._();

  static const bool useEmulators =
      bool.fromEnvironment('USE_EMULATORS', defaultValue: false);

  static const bool useMockAi =
      bool.fromEnvironment('USE_MOCK_AI', defaultValue: false);

  static const String mockAiUrl =
      String.fromEnvironment('MOCK_AI_URL', defaultValue: 'http://localhost:8088');

  static bool get isWeb => kIsWeb;
}
