package com.app.lang.app_lang

import android.content.pm.ApplicationInfo
import android.content.pm.PackageManager
import io.flutter.embedding.android.FlutterActivity
import io.flutter.embedding.engine.FlutterEngine
import io.flutter.plugin.common.MethodChannel

class MainActivity: FlutterActivity() {
    private val CHANNEL = "app_lang/app_service"

    override fun configureFlutterEngine(flutterEngine: FlutterEngine) {
        super.configureFlutterEngine(flutterEngine)
        MethodChannel(flutterEngine.dartExecutor.binaryMessenger, CHANNEL).setMethodCallHandler { call, result ->
            if (call.method == "getInstalledApps") {
                val apps = getInstalledApps()
                result.success(apps)
            } else {
                result.notImplemented()
            }
        }
    }

    private fun getInstalledApps(): List<Map<String, Any?>> {
        val packageManager = packageManager
        val packages = packageManager.getInstalledApplications(PackageManager.GET_META_DATA)
        val appsList = mutableListOf<Map<String, Any?>>()

        for (appInfo in packages) {
            try {
                val packageInfo = packageManager.getPackageInfo(appInfo.packageName, 0)
                
                val appMap = mapOf(
                    "appName" to appInfo.loadLabel(packageManager).toString(),
                    "packageName" to appInfo.packageName,
                    "versionName" to packageInfo.versionName,
                    "versionCode" to packageInfo.versionCode,
                    "apkPath" to appInfo.sourceDir,
                    "installTimeMillis" to packageInfo.firstInstallTime,
                    "updateTimeMillis" to packageInfo.lastUpdateTime
                )
                
                appsList.add(appMap)
            } catch (e: Exception) {
                // Skip apps that can't be accessed
                continue
            }
        }
        
        return appsList
    }
}
