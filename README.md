# appLang

一个不太严谨的安卓应用技术栈分析器

[![License: MIT](https://img.shields.io/badge/License-MIT-yellow.svg)](https://opensource.org/licenses/MIT)

开发成员：GLM-4.5、Claude Sonnet 3.5、通义灵码

## 技术栈

- **Flutter** - 3.5.3
- **Dart** - 主要开发语言
- **Android** - 原生平台

## splash 和 icon 图片生成

```bash
flutter pub run flutter_native_splash:create
flutter pub run flutter_launcher_icons:main
```

## 功能

### 主要功能

1. **获取应用列表**
   - 自动获取手机上已安装的应用列表
   - 显示应用名称、包名、图标等基本信息

2. **技术栈分析**
   - 分析选中应用的开发技术栈
   - 支持检测以下技术栈：
     - Flutter
     - React Native
     - Uni-app
     - Cordova
     - Xamarin
     - Ionic
     - 混合开发
     - WebView
     - 原生 Android
     - Web应用

3. **应用详情**
   - 显示应用的详细信息
   - 技术栈分析结果展示

### 技术栈检测机制

- **主要检测方式**：通过Android原生代码分析APK文件
- **后备检测**：基于包名和应用名称的启发式检测
- **已知应用库**：内置知名应用的技术栈信息

### 注意事项

- 需要授予应用列表访问权限
- 技术栈分析结果仅供参考，可能存在误判
