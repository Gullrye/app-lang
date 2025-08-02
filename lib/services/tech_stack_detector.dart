import 'package:flutter/services.dart';
import 'package:app_lang/services/app_service.dart';

enum TechStack {
  flutter,
  reactNative,
  uniApp,
  cordova,
  xamarin,
  ionic,
  hybrid,
  webview,
  native,
  web,
  unknown,
}

class TechStackDetector {
  static const MethodChannel _channel = MethodChannel('app_lang/tech_stack_detector');
  
  static Future<TechStack> detectTechStack(AppInfo app) async {
    try {
      if (app.apkPath == null) {
        return _fallbackDetection(app);
      }
      
      final String? result = await _channel.invokeMethod('analyzeApk', {
        'apkPath': app.apkPath,
        'packageName': app.packageName,
      });
      
      if (result != null) {
        switch (result) {
          case 'flutter':
            return TechStack.flutter;
          case 'react_native':
            return TechStack.reactNative;
          case 'uni_app':
            return TechStack.uniApp;
          case 'cordova':
            return TechStack.cordova;
          case 'xamarin':
            return TechStack.xamarin;
          case 'ionic':
            return TechStack.ionic;
          case 'hybrid':
            return TechStack.hybrid;
          case 'webview':
            return TechStack.webview;
          case 'native':
            return TechStack.native;
          case 'web':
            return TechStack.web;
        }
      }
      
      return _fallbackDetection(app);
    } on PlatformException catch (e) {
      print('Platform error detecting tech stack: $e');
      return _fallbackDetection(app);
    } catch (e) {
      print('Error detecting tech stack: $e');
      return _fallbackDetection(app);
    }
  }
  
  static TechStack _fallbackDetection(AppInfo app) {
    // 基于包名的启发式检测作为后备方案
    final String packageName = app.packageName.toLowerCase();
    final String appName = app.appName.toLowerCase();
    
    // Flutter 应用特征
    if (packageName.contains('flutter') || 
        packageName.contains('io.flutter') ||
        appName.contains('flutter')) {
      return TechStack.flutter;
    }
    
    // React Native 应用特征
    if (packageName.contains('react') || 
        packageName.contains('rn') ||
        appName.contains('react')) {
      return TechStack.reactNative;
    }
    
    // Uni-app 应用特征
    if (packageName.contains('uni') || 
        packageName.contains('dcloud') ||
        appName.contains('uni')) {
      return TechStack.uniApp;
    }
    
    // 一些知名应用的技术栈（示例）
    final Map<String, TechStack> knownApps = {
      'com.tencent.mm': TechStack.native, // 微信
      'com.tencent.mobileqq': TechStack.native, // QQ
      'com.eg.android.AlipayGphone': TechStack.native, // 支付宝
      'com.taobao.taobao': TechStack.native, // 淘宝
      'com.baidu.searchbox': TechStack.native, // 百度
      'com.sina.weibo': TechStack.native, // 微博
      'com.jingdong.app.mall': TechStack.native, // 京东
    };
    
    return knownApps[app.packageName] ?? TechStack.native;
  }

  static String getTechStackName(TechStack techStack) {
    switch (techStack) {
      case TechStack.flutter:
        return 'Flutter';
      case TechStack.reactNative:
        return 'React Native';
      case TechStack.uniApp:
        return 'Uni-app';
      case TechStack.cordova:
        return 'Cordova';
      case TechStack.xamarin:
        return 'Xamarin';
      case TechStack.ionic:
        return 'Ionic';
      case TechStack.hybrid:
        return '混合开发';
      case TechStack.webview:
        return 'WebView';
      case TechStack.native:
        return '原生 Android';
      case TechStack.web:
        return 'Web应用';
      case TechStack.unknown:
        return '未知';
    }
  }
}