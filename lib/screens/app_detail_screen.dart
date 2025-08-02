import 'package:flutter/material.dart';
import 'dart:async';
import 'package:async/async.dart';
import 'package:flutter/services.dart';
import 'package:app_lang/services/tech_stack_detector.dart';
import 'package:app_lang/services/app_service.dart';
import 'dart:typed_data';

class AppDetailScreen extends StatefulWidget {
  final AppInfo app;

  const AppDetailScreen({super.key, required this.app});

  @override
  State<AppDetailScreen> createState() => _AppDetailScreenState();
}

class _AppDetailScreenState extends State<AppDetailScreen> {
  TechStack? _techStack;
  bool _isAnalyzing = true;
  CancelableOperation? _analysisOperation;

  @override
  void initState() {
    super.initState();
    _analyzeTechStack();
  }

  @override
  void dispose() {
    _analysisOperation?.cancel();
    super.dispose();
  }

  Future<void> _analyzeTechStack() async {
    // 取消之前的操作
    _analysisOperation?.cancel();
    _analysisOperation = null;

    setState(() {
      _isAnalyzing = true;
      _techStack = null;
    });

    _analysisOperation = CancelableOperation.fromFuture(
      TechStackDetector.detectTechStack(widget.app).timeout(
        const Duration(seconds: 30),
        onTimeout: () {
          throw TimeoutException('分析超时，请重试');
        },
      ),
    );

    try {
      TechStack stack = await _analysisOperation!.value;
      if (mounted) {
        setState(() {
          _techStack = stack;
          _isAnalyzing = false;
        });
      }
    } on PlatformException catch (e) {
      if (mounted) {
        setState(() {
          _isAnalyzing = false;
        });
        ScaffoldMessenger.of(context).showSnackBar(
          SnackBar(content: Text('分析失败: ${e.message}')),
        );
      }
    } on TimeoutException catch (e) {
      if (mounted) {
        setState(() {
          _isAnalyzing = false;
        });
        ScaffoldMessenger.of(context).showSnackBar(
          SnackBar(content: Text(e.message ?? '分析超时')),
        );
      }
    } catch (e) {
      if (mounted) {
        setState(() {
          _isAnalyzing = false;
        });
        ScaffoldMessenger.of(context).showSnackBar(
          SnackBar(content: Text('分析失败: ${e.toString()}')),
        );
      }
    }
  }

  void _cancelAnalysis() {
    _analysisOperation?.cancel();
    setState(() {
      _isAnalyzing = false;
    });
  }

  @override
  Widget build(BuildContext context) {
    return Scaffold(
      appBar: AppBar(
        title: Text(widget.app.appName),
        leading: IconButton(
          icon: const Icon(Icons.arrow_back),
          onPressed: _isAnalyzing ? _cancelAnalysis : () => Navigator.pop(context),
          tooltip: _isAnalyzing ? '取消分析' : '返回',
        ),
        actions: [
          if (_isAnalyzing)
            IconButton(
              icon: const Icon(Icons.close),
              onPressed: _cancelAnalysis,
              tooltip: '取消分析',
            ),
        ],
      ),
      body: SingleChildScrollView(
        padding: const EdgeInsets.all(16),
        child: Column(
          crossAxisAlignment: CrossAxisAlignment.start,
          children: [
            _buildAppInfo(),
            const SizedBox(height: 24),
            _buildTechStackAnalysis(),
          ],
        ),
      ),
    );
  }

  Widget _buildAppInfo() {
    return Card(
      elevation: 2,
      shape: RoundedRectangleBorder(
        borderRadius: BorderRadius.circular(16),
      ),
      child: Padding(
        padding: const EdgeInsets.all(20),
        child: Column(
          crossAxisAlignment: CrossAxisAlignment.start,
          children: [
            Row(
              children: [
                Container(
                  decoration: BoxDecoration(
                    borderRadius: BorderRadius.circular(16),
                  ),
                  child: widget.app.iconData != null
                    ? Image.memory(widget.app.iconData!, width: 56, height: 56, fit: BoxFit.contain)
                    : Icon(
                        Icons.android,
                        size: 56,
                        color: Theme.of(context).colorScheme.primary,
                      ),
                ),
                const SizedBox(width: 16),
                Expanded(
                  child: Column(
                    crossAxisAlignment: CrossAxisAlignment.start,
                    children: [
                      Text(
                        widget.app.appName,
                        style: Theme.of(context).textTheme.headlineSmall,
                      ),
                      const SizedBox(height: 4),
                      Text(
                        widget.app.packageName,
                        style: Theme.of(context).textTheme.bodyMedium?.copyWith(
                          color: Colors.grey[600],
                        ),
                      ),
                    ],
                  ),
                ),
              ],
            ),
            const SizedBox(height: 16),
            _buildInfoRow('版本', widget.app.versionName ?? '未知'),
            _buildInfoRow('包名', widget.app.packageName),
            _buildInfoRow('安装时间', widget.app.installTimeMillis != null
                ? DateTime.fromMillisecondsSinceEpoch(widget.app.installTimeMillis!).toString().split(' ')[0]
                : '未知'),
            _buildInfoRow('更新时间', widget.app.updateTimeMillis != null
                ? DateTime.fromMillisecondsSinceEpoch(widget.app.updateTimeMillis!).toString().split(' ')[0]
                : '未知'),
          ],
        ),
      ),
    );
  }

  Widget _buildInfoRow(String label, String value) {
    return Padding(
      padding: const EdgeInsets.symmetric(vertical: 8),
      child: Container(
        padding: const EdgeInsets.symmetric(horizontal: 12, vertical: 8),
        decoration: BoxDecoration(
          color: Theme.of(context).colorScheme.surfaceVariant.withOpacity(0.3),
          borderRadius: BorderRadius.circular(8),
        ),
        child: Row(
          crossAxisAlignment: CrossAxisAlignment.center,
          children: [
            SizedBox(
              width: 80,
              child: Text(
                label,
                style: TextStyle(
                  fontWeight: FontWeight.w600,
                  color: Theme.of(context).colorScheme.onSurfaceVariant,
                ),
              ),
            ),
            Expanded(
              child: Text(
                value,
                style: TextStyle(
                  color: Theme.of(context).colorScheme.onBackground,
                ),
              ),
            ),
          ],
        ),
      ),
    );
  }

  Widget _buildTechStackAnalysis() {
    return Card(
      elevation: 2,
      shape: RoundedRectangleBorder(
        borderRadius: BorderRadius.circular(16),
      ),
      child: Padding(
        padding: const EdgeInsets.all(20),
        child: Column(
          crossAxisAlignment: CrossAxisAlignment.start,
          children: [
            Text(
              '技术栈分析',
              style: Theme.of(context).textTheme.headlineSmall?.copyWith(
                color: Theme.of(context).colorScheme.primary,
                fontWeight: FontWeight.bold,
              ),
            ),
            const SizedBox(height: 16),
            if (_isAnalyzing)
              Center(
                child: Column(
                  children: [
                    const CircularProgressIndicator(),
                    const SizedBox(height: 16),
                    const Text('正在分析技术栈...'),
                    const SizedBox(height: 8),
                    TextButton(
                      onPressed: _cancelAnalysis,
                      child: const Text('取消分析'),
                    ),
                  ],
                ),
              )
            else if (_techStack != null)
              _buildTechStackResult(_techStack!)
            else
              Center(
                child: Column(
                  children: [
                    const SizedBox(height: 16),
                    const Text('分析失败，请重试'),
                    const SizedBox(height: 8),
                    TextButton(
                      onPressed: _analyzeTechStack,
                      child: const Text('重新分析'),
                    ),
                  ],
                ),
              )
          ],
        ),
      ),
    );
  }

  Widget _buildTechStackResult(TechStack techStack) {
    String stackName = TechStackDetector.getTechStackName(techStack);
    Color stackColor = _getTechStackColor(techStack);
    IconData stackIcon = _getTechStackIcon(techStack);

    return Column(
      children: [
        Container(
          padding: const EdgeInsets.all(16),
          decoration: BoxDecoration(
            color: stackColor.withOpacity(0.1),
            borderRadius: BorderRadius.circular(8),
            border: Border.all(color: stackColor),
          ),
          child: Row(
            children: [
              Icon(stackIcon, color: stackColor, size: 32),
              const SizedBox(width: 16),
              Expanded(
                child: Column(
                  crossAxisAlignment: CrossAxisAlignment.start,
                  children: [
                    Text(
                      '检测到的技术栈',
                      style: TextStyle(
                        fontWeight: FontWeight.bold,
                        color: Colors.grey[700],
                      ),
                    ),
                    const SizedBox(height: 4),
                    Text(
                      stackName,
                      style: TextStyle(
                        fontSize: 18,
                        fontWeight: FontWeight.bold,
                        color: stackColor,
                      ),
                    ),
                  ],
                ),
              ),
            ],
          ),
        ),
        const SizedBox(height: 16),
        Center(
          child: ElevatedButton.icon(
            onPressed: _analyzeTechStack,
            icon: const Icon(Icons.refresh),
            label: const Text('重新分析'),
          ),
        ),
      ],
    );
  }

  Color _getTechStackColor(TechStack techStack) {
    switch (techStack) {
      case TechStack.flutter:
        return Colors.blue;
      case TechStack.reactNative:
        return Colors.cyan;
      case TechStack.uniApp:
        return Colors.orange;
      case TechStack.cordova:
        return Colors.deepPurple;
      case TechStack.xamarin:
        return Colors.indigo;
      case TechStack.ionic:
        return Colors.blueAccent;
      case TechStack.hybrid:
        return Colors.teal;
      case TechStack.webview:
        return Colors.lime;
      case TechStack.native:
        return Colors.green;
      case TechStack.web:
        return Colors.amber;
      case TechStack.unknown:
        return Colors.grey;
    }
  }

  IconData _getTechStackIcon(TechStack techStack) {
    switch (techStack) {
      case TechStack.flutter:
        return Icons.flutter_dash;
      case TechStack.reactNative:
        return Icons.code;
      case TechStack.uniApp:
        return Icons.web;
      case TechStack.cordova:
        return Icons.phone_android;
      case TechStack.xamarin:
        return Icons.developer_mode;
      case TechStack.ionic:
        return Icons.bolt;
      case TechStack.hybrid:
        return Icons.merge_type;
      case TechStack.webview:
        return Icons.web_asset;
      case TechStack.native:
        return Icons.android;
      case TechStack.web:
        return Icons.language;
      case TechStack.unknown:
        return Icons.help_outline;
    }
  }
}
