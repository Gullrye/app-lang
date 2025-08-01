import 'package:flutter/material.dart';
import 'package:app_lang/services/tech_stack_detector.dart';
import 'package:app_lang/services/app_service.dart';

class AppDetailScreen extends StatefulWidget {
  final AppInfo app;

  const AppDetailScreen({super.key, required this.app});

  @override
  State<AppDetailScreen> createState() => _AppDetailScreenState();
}

class _AppDetailScreenState extends State<AppDetailScreen> {
  TechStack? _techStack;
  bool _isAnalyzing = true;

  @override
  void initState() {
    super.initState();
    _analyzeTechStack();
  }

  Future<void> _analyzeTechStack() async {
    try {
      TechStack stack = await TechStackDetector.detectTechStack(widget.app);
      setState(() {
        _techStack = stack;
        _isAnalyzing = false;
      });
    } catch (e) {
      setState(() {
        _isAnalyzing = false;
      });
    }
  }

  @override
  Widget build(BuildContext context) {
    return Scaffold(
      appBar: AppBar(
        title: Text(widget.app.appName),
        backgroundColor: Theme.of(context).colorScheme.inversePrimary,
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
      child: Padding(
        padding: const EdgeInsets.all(16),
        child: Column(
          crossAxisAlignment: CrossAxisAlignment.start,
          children: [
            Row(
              children: [
                const Icon(Icons.android, size: 64),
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
      padding: const EdgeInsets.symmetric(vertical: 4),
      child: Row(
        crossAxisAlignment: CrossAxisAlignment.start,
        children: [
          SizedBox(
            width: 80,
            child: Text(
              label,
              style: TextStyle(
                fontWeight: FontWeight.bold,
                color: Colors.grey[700],
              ),
            ),
          ),
          Expanded(
            child: Text(value),
          ),
        ],
      ),
    );
  }

  Widget _buildTechStackAnalysis() {
    return Card(
      child: Padding(
        padding: const EdgeInsets.all(16),
        child: Column(
          crossAxisAlignment: CrossAxisAlignment.start,
          children: [
            Text(
              '技术栈分析',
              style: Theme.of(context).textTheme.headlineSmall,
            ),
            const SizedBox(height: 16),
            if (_isAnalyzing)
              const Center(
                child: Column(
                  children: [
                    CircularProgressIndicator(),
                    SizedBox(height: 16),
                    Text('正在分析技术栈...'),
                  ],
                ),
              )
            else if (_techStack != null)
              _buildTechStackResult(_techStack!)
            else
              const Text('分析失败，请重试'),
          ],
        ),
      ),
    );
  }

  Widget _buildTechStackResult(TechStack techStack) {
    String stackName = TechStackDetector.getTechStackName(techStack);
    Color stackColor = _getTechStackColor(techStack);
    IconData stackIcon = _getTechStackIcon(techStack);

    return Container(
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
    );
  }

  Color _getTechStackColor(TechStack techStack) {
    switch (techStack) {
      case TechStack.flutter:
        return Colors.blue;
      case TechStack.reactNative:
        return Colors.cyan;
      case TechStack.native:
        return Colors.green;
      case TechStack.uniApp:
        return Colors.orange;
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
      case TechStack.native:
        return Icons.android;
      case TechStack.uniApp:
        return Icons.web;
      case TechStack.unknown:
        return Icons.help_outline;
    }
  }
}