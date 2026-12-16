import 'dart:io';

import 'package:dotenv/dotenv.dart';

class Environment {
  Environment._();

  static final DotEnv _env = DotEnv(includePlatformEnvironment: false);

  static bool _initialized = false;

  // Load local environment configuration.
  static void initialize() {
    if (_initialized) {
      return;
    }

    if (File('.env').existsSync()) {
      _env.load(['.env']);
    }

    _initialized = true;
  }

  // Operating system variables take precedence.
  static String? _read(String key) {
    if (!_initialized) {
      throw StateError('Environment.initialize() must be called first.');
    }

    return Platform.environment[key] ?? _env[key];
  }

  // Read a required configuration value.
  static String require(String key) {
    final value = _read(key);

    if (value == null || value.trim().isEmpty) {
      throw StateError('Missing required environment variable: $key');
    }

    return value;
  }

  // Server listening address.
  static String get host {
    return _read('HOST') ?? '127.0.0.1';
  }

  // Server listening port.
  static int get port {
    final value = _read('PORT') ?? '8080';
    final parsedPort = int.tryParse(value);

    if (parsedPort == null || parsedPort < 1 || parsedPort > 65535) {
      throw FormatException('Invalid server port: $value');
    }

    return parsedPort;
  }

  // Application environment.
  static String get appEnvironment {
    final value = _read('APP_ENV') ?? 'development';

    const allowedEnvironments = {
      'development',
      'test',
      'staging',
      'production',
    };

    if (!allowedEnvironments.contains(value)) {
      throw StateError('Invalid application environment.');
    }

    return value;
  }

  static bool get isDevelopment {
    return appEnvironment == 'development';
  }

  static bool get isProduction {
    return appEnvironment == 'production';
  }

  // Public PostgreSQL connection string.
  static String get databasePublicUrl {
    return require('DATABASE_PUBLIC_URL');
  }

  // Authenticated PostgreSQL connection string.
  static String get databaseAppUrl {
    return require('DATABASE_APP_URL');
  }
}
