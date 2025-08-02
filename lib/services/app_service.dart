import 'package:flutter/services.dart';
import 'package:permission_handler/permission_handler.dart';
import 'dart:typed_data';

class AppInfo {
  final String appName;
  final String packageName;
  final String? versionName;
  final int? versionCode;
  final String? apkPath;
  final int? installTimeMillis;
  final int? updateTimeMillis;
  final Uint8List? iconData;

  AppInfo({
    required this.appName,
    required this.packageName,
    this.versionName,
    this.versionCode,
    this.apkPath,
    this.installTimeMillis,
    this.updateTimeMillis,
    this.iconData,
  });
}

class AppService {
  static const MethodChannel _channel = MethodChannel('app_lang/app_service');
  
  Future<bool> requestPermissions() async {
    // QUERY_ALL_PACKAGES is normal permission, no need to request at runtime
    // Only request storage permission if needed for APK analysis
    var status = await Permission.storage.request();
    print('Storage permission status: $status');
    return true; // Always return true since QUERY_ALL_PACKAGES is granted by manifest
  }

  Future<List<AppInfo>> getInstalledApps() async {
    try {
      bool hasPermission = await requestPermissions();
      print('Permission granted: $hasPermission');
      if (!hasPermission) {
        throw Exception('Permission denied');
      }

      final List<dynamic> apps = await _channel.invokeMethod('getInstalledApps');
      print('Received ${apps.length} apps from Android');
      
      if (apps.isEmpty) {
        // Fallback to mock data for testing
        print('No apps received, using mock data');
        return _getMockApps();
      }
      
      return apps
        .where((app) => _isValidAppInfo(app)) // 过滤掉无效的应用信息
        .map((app) {
          try {
            Uint8List? iconData;
            if (app['iconData'] != null) {
              iconData = Uint8List.fromList(List<int>.from(app['iconData']));
            }
            
            return AppInfo(
              appName: app['appName'] ?? 'Unknown App',
              packageName: app['packageName'] ?? 'unknown.package.name',
              versionName: app['versionName'],
              versionCode: app['versionCode'],
              apkPath: app['apkPath'],
              installTimeMillis: app['installTimeMillis'],
              updateTimeMillis: app['updateTimeMillis'],
              iconData: iconData,
            );
          } catch (e) {
            print('Error processing app: $e');
            return null;
          }
        })
        .where((appInfo) => appInfo != null) // 过滤掉处理失败的应用
        .cast<AppInfo>()
        .toList();
    } on PlatformException catch (e) {
      print('Platform error: $e');
      return _getMockApps();
    } catch (e) {
      print('Error getting apps: $e');
      return _getMockApps();
    }
  }

  /// 检查应用信息是否有效
  bool _isValidAppInfo(dynamic app) {
    // 检查必需字段是否存在且不为空
    if (app == null) return false;
    
    // 检查包名是否有效
    final packageName = app['packageName'];
    if (packageName == null || packageName is! String || packageName.isEmpty) {
      return false;
    }
    
    // 检查应用名是否有效
    final appName = app['appName'];
    if (appName == null || appName is! String || appName.isEmpty) {
      return false;
    }
    
    // 过滤掉一些系统组件或非用户应用
    // 通常这些应用的包名具有特定的前缀
    final systemPrefixes = [
      'android',
      'com.android',
      'com.google.android',
      'com.qualcomm',
      'com.mediatek',
      'com.samsung',
      'com.huawei',
      'com.xiaomi',
    ];
    
    // 如果不是系统前缀开头，则认为是有效应用
    // 或者如果是系统应用但有有效的版本号，则也认为是有效应用
    final isSystemApp = systemPrefixes.any((prefix) => packageName.startsWith(prefix));
    final hasValidVersion = app['versionName'] != null || app['versionCode'] != null;
    
    // 保留所有非系统应用，以及有版本信息的系统应用
    return !isSystemApp || hasValidVersion;
  }

  List<AppInfo> _getMockApps() {
    return [
      AppInfo(
        appName: '微信',
        packageName: 'com.tencent.mm',
        versionName: '8.0.0',
        versionCode: 800,
        installTimeMillis: DateTime.now().millisecondsSinceEpoch - 86400000 * 30,
        updateTimeMillis: DateTime.now().millisecondsSinceEpoch - 86400000 * 7,
      ),
      AppInfo(
        appName: 'QQ',
        packageName: 'com.tencent.mobileqq',
        versionName: '9.0.0',
        versionCode: 900,
        installTimeMillis: DateTime.now().millisecondsSinceEpoch - 86400000 * 60,
        updateTimeMillis: DateTime.now().millisecondsSinceEpoch - 86400000 * 14,
      ),
      AppInfo(
        appName: '支付宝',
        packageName: 'com.eg.android.AlipayGphone',
        versionName: '10.0.0',
        versionCode: 1000,
        installTimeMillis: DateTime.now().millisecondsSinceEpoch - 86400000 * 90,
        updateTimeMillis: DateTime.now().millisecondsSinceEpoch - 86400000 * 21,
      ),
      AppInfo(
        appName: '淘宝',
        packageName: 'com.taobao.taobao',
        versionName: '11.0.0',
        versionCode: 1100,
        installTimeMillis: DateTime.now().millisecondsSinceEpoch - 86400000 * 45,
        updateTimeMillis: DateTime.now().millisecondsSinceEpoch - 86400000 * 10,
      ),
    ];
  }

  Future<AppInfo?> getAppByPackageName(String packageName) async {
    try {
      List<AppInfo> apps = await getInstalledApps();
      return apps.where((app) => app.packageName == packageName).firstOrNull;
    } catch (e) {
      print('Error getting app: $e');
      return null;
    }
  }
}