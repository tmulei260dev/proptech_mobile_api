import 'dart:io';

class Environment {
  Environment._();

  static String get host {
    return Platform.environment['HOST'] ?? '127.0.0.1';
  }

  static int get port {
    final value = Platform.environment['PORT'] ?? '8080';
    final parsedPort = int.tryParse(value);

    if (parsedPort == null || parsedPort < 1 || parsedPort > 65535) {
      throw FormatException('Invalid server port: $value');
    }

    return parsedPort;
  }

  static String get appEnvironment {
    return Platform.environment['APP_ENV'] ?? 'development';
  }
}
