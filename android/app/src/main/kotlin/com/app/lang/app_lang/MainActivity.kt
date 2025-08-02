package com.app.lang.app_lang

import android.content.pm.ApplicationInfo
import android.content.pm.PackageManager
import android.graphics.Bitmap
import android.graphics.Canvas
import android.graphics.drawable.Drawable
import android.util.Base64
import android.util.Log
import io.flutter.embedding.android.FlutterActivity
import io.flutter.embedding.engine.FlutterEngine
import io.flutter.plugin.common.MethodChannel
import java.io.ByteArrayOutputStream
import java.io.File
import java.util.zip.ZipFile
import kotlin.concurrent.thread

class MainActivity: FlutterActivity() {
    private val APP_SERVICE_CHANNEL = "app_lang/app_service"
    private val TECH_STACK_CHANNEL = "app_lang/tech_stack_detector"

    override fun configureFlutterEngine(flutterEngine: FlutterEngine) {
        super.configureFlutterEngine(flutterEngine)
        
        // App service channel
        MethodChannel(flutterEngine.dartExecutor.binaryMessenger, APP_SERVICE_CHANNEL).setMethodCallHandler { call, result ->
            if (call.method == "getInstalledApps") {
                val apps = getInstalledApps()
                result.success(apps)
            } else {
                result.notImplemented()
            }
        }
        
        // Tech stack detector channel
        MethodChannel(flutterEngine.dartExecutor.binaryMessenger, TECH_STACK_CHANNEL).setMethodCallHandler { call, result ->
            if (call.method == "analyzeApk") {
                val apkPath = call.argument<String>("apkPath")
                val packageName = call.argument<String>("packageName")
                
                // 在后台线程中执行分析
                thread {
                    try {
                        val techStack = analyzeApk(apkPath, packageName)
                        // 回到主线程返回结果
                        runOnUiThread {
                            result.success(techStack)
                        }
                    } catch (e: Exception) {
                        Log.e("TechStackDetector", "Error in background thread: ${e.message}")
                        runOnUiThread {
                            result.error("ANALYSIS_ERROR", e.message, null)
                        }
                    }
                }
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
                
                // 获取应用图标
                val iconData = try {
                    val drawable = appInfo.loadIcon(packageManager)
                    drawableToByteArray(drawable)
                } catch (e: Exception) {
                    null
                }
                
                val appMap = mapOf(
                    "appName" to appInfo.loadLabel(packageManager).toString(),
                    "packageName" to appInfo.packageName,
                    "versionName" to packageInfo.versionName,
                    "versionCode" to packageInfo.versionCode,
                    "apkPath" to appInfo.sourceDir,
                    "installTimeMillis" to packageInfo.firstInstallTime,
                    "updateTimeMillis" to packageInfo.lastUpdateTime,
                    "iconData" to iconData
                )
                
                appsList.add(appMap)
            } catch (e: Exception) {
                // Skip apps that can't be accessed
                continue
            }
        }
        
        return appsList
    }

    private fun drawableToByteArray(drawable: Drawable): ByteArray? {
        try {
            val bitmap = Bitmap.createBitmap(
                drawable.intrinsicWidth,
                drawable.intrinsicHeight,
                Bitmap.Config.ARGB_8888
            )
            
            val canvas = Canvas(bitmap)
            drawable.setBounds(0, 0, canvas.width, canvas.height)
            drawable.draw(canvas)
            
            val outputStream = ByteArrayOutputStream()
            bitmap.compress(Bitmap.CompressFormat.PNG, 100, outputStream)
            return outputStream.toByteArray()
        } catch (e: Exception) {
            Log.e("MainActivity", "Error converting drawable to byte array: ${e.message}")
            return null
        }
    }

    private fun analyzeApk(apkPath: String?, packageName: String?): String? {
        if (apkPath == null || packageName == null) {
            return null
        }

        try {
            val apkFile = File(apkPath)
            if (!apkFile.exists()) {
                return null
            }

            // 检查 APK 大小，过大的文件可能需要更长时间处理
            val apkSize = apkFile.length()
            if (apkSize > 100 * 1024 * 1024) { // 100MB
                Log.w("TechStackDetector", "APK file is large (${apkSize / 1024 / 1024}MB), analysis may take longer")
            }

            // 按优先级顺序检测技术栈
            // 1. 首先检测SO库（最可靠的检测方式）
            val soResult = detectTechStackBySoLibraries(apkFile)
            if (soResult != null) {
                return soResult
            }
            
            // 2. 检测DEX文件中的特征（次优检测方式）
            val dexResult = detectTechStackByDexFiles(apkFile)
            if (dexResult != null) {
                return dexResult
            }
            
            // 3. 检测资产文件（较弱的检测方式）
            val assetsResult = detectTechStackByAssets(apkFile)
            if (assetsResult != null) {
                return assetsResult
            }
            
            // 4. 检测Manifest文件（辅助检测方式）
            val manifestResult = detectTechStackByManifest(apkFile)
            if (manifestResult != null) {
                return manifestResult
            }
            
            // 如果没有检测到特定技术栈，则认为是原生应用
            return "native"
        } catch (e: Exception) {
            Log.e("TechStackDetector", "Error analyzing APK: ${e.message}")
            return null
        }
    }

    private fun detectTechStackBySoLibraries(apkFile: File): String? {
        try {
            var hasFlutterLibs = false
            var hasReactNativeLibs = false
            var hasUniAppLibs = false
            
            ZipFile(apkFile).use { zip ->
                val entries = zip.entries()
                while (entries.hasMoreElements()) {
                    val entry = entries.nextElement()
                    val name = entry.name.lowercase()
                    
                    when {
                        // Flutter 检测 - 更全面的检测
                        name.contains("libflutter.so") || 
                        name.contains("libapp.so") ||
                        name.contains("libflutter_elf.so") ||
                        name.contains("libflutter_wrapper.so") -> {
                            hasFlutterLibs = true
                        }
                        
                        // React Native 检测
                        name.contains("libreactnativejni.so") || 
                        name.contains("libjsc.so") ||
                        name.contains("libhermes.so") ||
                        name.contains("libreactnative.so") -> {
                            hasReactNativeLibs = true
                        }
                        
                        // Uni-app 检测
                        name.contains("libweexcore.so") || 
                        name.contains("libweexjs.so") ||
                        name.contains("libweexjst.so") -> {
                            hasUniAppLibs = true
                        }
                    }
                }
            }
            
            // 返回检测到的技术栈（按优先级）
            return when {
                hasFlutterLibs -> "flutter"
                hasReactNativeLibs -> "react_native"
                hasUniAppLibs -> "uni_app"
                else -> null
            }
        } catch (e: Exception) {
            Log.e("TechStackDetector", "Error detecting SO libraries: ${e.message}")
        }
        return null
    }

    private fun detectTechStackByDexFiles(apkFile: File): String? {
        try {
            var hasFlutterDex = false
            var hasReactNativeDex = false
            var hasUniAppDex = false
            
            ZipFile(apkFile).use { zip ->
                val entries = zip.entries()
                var processedFiles = 0
                
                while (entries.hasMoreElements()) {
                    val entry = entries.nextElement()
                    val name = entry.name.lowercase()
                    
                    if (name.endsWith(".dex")) {
                        processedFiles++
                        
                        // 对于非常大的DEX文件，仍然进行读取但增加缓冲区大小
                        val bufferSize = if (entry.size > 5 * 1024 * 1024) {
                            2 * 1024 * 1024 // 2MB for large files
                        } else {
                            minOf(entry.size.toInt(), 3 * 1024 * 1024) // 3MB or full file for smaller ones
                        }
                        
                        try {
                            val inputStream = zip.getInputStream(entry)
                            val content = inputStream.bufferedReader().use { reader ->
                                val buffer = CharArray(bufferSize)
                                val bytesRead = reader.read(buffer)
                                String(buffer, 0, bytesRead)
                            }
                        
                            // Flutter 检测 - 优先检测核心特征
                            if (content.contains("io.flutter") || 
                                content.contains("FlutterEngine") ||
                                content.contains("FlutterActivity") ||
                                content.contains("dart:ui") ||
                                content.contains("package:flutter") ||
                                content.contains("FlutterMain") ||
                                content.contains("DartExecutor") ||
                                content.contains("FlutterLoader") ||
                                content.contains("Isolate") ||
                                content.contains("Zone") ||
                                content.contains("ui.Image") ||
                                content.contains("Canvas") ||
                                content.contains("RenderObject") ||
                                content.contains("flutter.embedding")) {
                                hasFlutterDex = true
                            }
                            
                            // React Native 检测
                            if (content.contains("com.facebook.react") || 
                                content.contains("ReactActivity") ||
                                content.contains("ReactNativeHost") ||
                                content.contains("ReactApplication") ||
                                content.contains("com.facebook.react.modules") ||
                                content.contains("reactnative") ||
                                content.contains("ReactRootView")) {
                                hasReactNativeDex = true
                            }
                            
                            // Uni-app 检测
                            if (content.contains("io.dcloud") || 
                                content.contains("weex") ||
                                content.contains("io.dcloud.common") ||
                                content.contains("io.dcloud.feature") ||
                                content.contains("uni-app") ||
                                content.contains("DCUniApp")) {
                                hasUniAppDex = true
                            }
                            
                            // 如果已经检测到所有技术栈，提前退出
                            if (hasFlutterDex && hasReactNativeDex && hasUniAppDex) {
                                break
                            }
                        } catch (e: Exception) {
                            Log.w("TechStackDetector", "Error reading DEX file ${entry.name}: ${e.message}")
                        }
                    }
                }
                
                Log.d("TechStackDetector", "Processed $processedFiles DEX files")
            }
            
            // 返回检测到的技术栈（按优先级）
            return when {
                hasFlutterDex -> "flutter"
                hasReactNativeDex -> "react_native"
                hasUniAppDex -> "uni_app"
                else -> null
            }
        } catch (e: Exception) {
            Log.e("TechStackDetector", "Error detecting DEX files: ${e.message}")
        }
        return null
    }

    private fun detectTechStackByAssets(apkFile: File): String? {
        try {
            ZipFile(apkFile).use { zip ->
                val entries = zip.entries()
                while (entries.hasMoreElements()) {
                    val entry = entries.nextElement()
                    val name = entry.name.lowercase()
                    
                    when {
                        // Flutter 资产检测
                        name.contains("assets/flutter_assets") || 
                        name.contains("flutter_assets") ||
                        name.contains("isolate_snapshot_data") ||
                        name.contains("vm_snapshot_data") ||
                        name.contains("kernel_blob.bin") ||
                        name.contains("app_flutter_assets") ||
                        name.contains("flutter_assets.json") -> {
                            return "flutter"
                        }
                        
                        // React Native 资产检测
                        name.contains("assets/index.android.bundle") || 
                        name.contains("assets/index.android.bundle.map") ||
                        name.contains("assets/react_native") -> {
                            return "react_native"
                        }
                        
                        // Uni-app 资产检测
                        name.contains("assets/apps") || 
                        name.contains("assets/__uniapp") ||
                        name.contains("assets/uni-app") -> {
                            return "uni_app"
                        }
                        
                        // 特殊处理：支付宝等应用可能包含uni-app相关资产但并非uni-app应用
                        // 如果发现可疑的资产，需要进一步确认
                        name.contains("uniapp") || name.contains("uni-app") -> {
                            // 需要进一步检测确认是否真的是uni-app应用
                            // 这里我们不立即返回，而是继续检测其他特征
                            Log.d("TechStackDetector", "Found suspicious uni-app assets in $name")
                        }
                    }
                }
            }
        } catch (e: Exception) {
            Log.e("TechStackDetector", "Error detecting assets: ${e.message}")
        }
        return null
    }

    private fun detectTechStackByManifest(apkFile: File): String? {
        try {
            ZipFile(apkFile).use { zip ->
                val entries = zip.entries()
                while (entries.hasMoreElements()) {
                    val entry = entries.nextElement()
                    val name = entry.name.lowercase()
                    
                    if (name.contains("androidmanifest.xml")) {
                        val inputStream = zip.getInputStream(entry)
                        val content = inputStream.bufferedReader().use { it.readText() }
                        
                        when {
                            // Flutter Manifest 检测
                            content.contains("io.flutter.app.FlutterApplication") || 
                            content.contains("io.flutter.embedding.android") ||
                            content.contains("flutter.embedding.engine") ||
                            content.contains("FlutterActivity") ||
                            content.contains("FlutterApplication") -> {
                                return "flutter"
                            }
                            
                            // React Native Manifest 检测
                            content.contains("com.facebook.react") || 
                            content.contains("ReactApplication") -> {
                                return "react_native"
                            }
                            
                            // Uni-app Manifest 检测
                            content.contains("io.dcloud") || 
                            content.contains("weex") -> {
                                // 特殊处理：支付宝等应用可能包含io.dcloud但并非uni-app应用
                                // 需要进一步确认
                                Log.d("TechStackDetector", "Found suspicious uni-app manifest entries")
                            }
                        }
                    }
                }
            }
        } catch (e: Exception) {
            Log.e("TechStackDetector", "Error detecting manifest: ${e.message}")
        }
        return null
    }
}
