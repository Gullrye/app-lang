import 'package:app_lang/services/app_service.dart';

enum TechStack {
  flutter,
  reactNative,
  native,
  uniApp,
  unknown,
}

class TechStackDetector {
  static Future<TechStack> detectTechStack(AppInfo app) async {
    try {
      // Check for Flutter
      if (_isFlutterApp(app)) {
        return TechStack.flutter;
      }

      // Check for React Native
      if (_isReactNativeApp(app)) {
        return TechStack.reactNative;
      }

      // Check for Uni-app
      if (_isUniApp(app)) {
        return TechStack.uniApp;
      }

      // Default to native
      return TechStack.native;
    } catch (e) {
      print('Error detecting tech stack: $e');
      return TechStack.unknown;
    }
  }

  static bool _isFlutterApp(AppInfo app) {
    try {
      // Check for Flutter-specific patterns in app name or package name
      return app.packageName.toLowerCase().contains('flutter') ||
             app.appName.toLowerCase().contains('flutter');
    } catch (e) {
      return false;
    }
  }

  static bool _isReactNativeApp(AppInfo app) {
    try {
      // Check for React Native specific patterns
      return app.packageName.toLowerCase().contains('react') ||
             app.appName.toLowerCase().contains('react');
    } catch (e) {
      return false;
    }
  }

  static bool _isUniApp(AppInfo app) {
    try {
      // Check for Uni-app specific patterns
      return app.packageName.toLowerCase().contains('uni') ||
             app.appName.toLowerCase().contains('uni');
    } catch (e) {
      return false;
    }
  }

  static String getTechStackName(TechStack techStack) {
    switch (techStack) {
      case TechStack.flutter:
        return 'Flutter';
      case TechStack.reactNative:
        return 'React Native';
      case TechStack.native:
        return '原生 Android';
      case TechStack.uniApp:
        return 'Uni-app';
      case TechStack.unknown:
        return '未知';
    }
  }
}