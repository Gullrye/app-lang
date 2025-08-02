import 'package:flutter/material.dart';
import 'package:flutter/gestures.dart'; // 添加ScrollDirection定义的库
import 'package:app_lang/services/app_service.dart';
import 'package:app_lang/services/tech_stack_detector.dart';
import 'package:app_lang/screens/app_detail_screen.dart';
import 'package:app_lang/screens/permission_screen.dart';
import 'dart:typed_data';

class HomeScreen extends StatefulWidget {
  const HomeScreen({super.key});

  @override
  State<HomeScreen> createState() => _HomeScreenState();
}

class _HomeScreenState extends State<HomeScreen> {
  final AppService _appService = AppService();
  final TextEditingController _searchController = TextEditingController();

  List<AppInfo> _apps = [];
  List<AppInfo> _filteredApps = [];
  bool _isLoading = true;
  bool _hasPermission = false;

  @override
  void initState() {
    super.initState();
    _loadApps();
    _searchController.addListener(_filterApps);
  }

  @override
  void dispose() {
    _searchController.dispose();
    super.dispose();
  }

  Future<void> _loadApps() async {
    setState(() {
      _isLoading = true;
      _filteredApps = []; // 清空当前显示的应用列表
    });

    try {
      bool hasPermission = await _appService.requestPermissions();
      if (!hasPermission) {
        setState(() {
          _hasPermission = false;
          _isLoading = false;
          _apps = [];
          _filteredApps = [];
        });
        return;
      }

      List<AppInfo> apps = await _appService.getInstalledApps();
      final query = _searchController.text.toLowerCase();

      setState(() {
        _apps = apps; // 保存完整应用列表
        _hasPermission = true;
        _isLoading = false;

        // 根据当前搜索词过滤应用
        _filteredApps = query.isEmpty
            ? apps
            : apps.where((app) {
                return app.appName.toLowerCase().contains(query) ||
                       app.packageName.toLowerCase().contains(query);
              }).toList();
      });
    } catch (e) {
      setState(() {
        _isLoading = false;
        _hasPermission = false;
        _apps = [];
        _filteredApps = [];
      });
    }
  }

  void _filterApps() {
    final query = _searchController.text.toLowerCase();
    setState(() {
      _filteredApps = query.isEmpty
          ? _apps
          : _apps.where((app) {
              return app.appName.toLowerCase().contains(query) ||
                     app.packageName.toLowerCase().contains(query);
            }).toList();
    });
  }

  @override
  Widget build(BuildContext context) {
    return Scaffold(
      appBar: AppBar(
        title: const Text('应用技术栈分析器'),
        backgroundColor: Theme.of(context).colorScheme.inversePrimary,
        actions: [
          IconButton(
            icon: const Icon(Icons.privacy_tip),
            onPressed: () {
              Navigator.push(
                context,
                MaterialPageRoute(
                  builder: (context) => const PermissionScreen(),
                ),
              );
            },
            tooltip: '权限管理',
          ),
          IconButton(
            icon: const Icon(Icons.refresh),
            onPressed: _loadApps,
            tooltip: '刷新应用列表',
          ),
        ],
      ),
      body: Column(
        children: [
          _buildSearchBar(),
          _buildContent(),
        ],
      ),
    );
  }

  Widget _buildSearchBar() {
    return Padding(
      padding: const EdgeInsets.all(8.0),
      child: TextField(
        controller: _searchController,
        autofocus: false,
        decoration: InputDecoration(
          hintText: '搜索应用...',
          prefixIcon: const Icon(Icons.search),
          border: OutlineInputBorder(
            borderRadius: BorderRadius.circular(8),
          ),
        ),
      ),
    );
  }

  Widget _buildContent() {
    if (_isLoading) {
      return const Expanded(
        child: Center(
          child: CircularProgressIndicator(),
        ),
      );
    }

    if (!_hasPermission) {
      return const Expanded(
        child: Center(
          child: Column(
            mainAxisAlignment: MainAxisAlignment.center,
            children: [
              Icon(Icons.error, size: 64, color: Colors.red),
              SizedBox(height: 16),
              Text('需要权限才能获取应用列表'),
              SizedBox(height: 16),
              Text('请在设置中授予应用包查询权限'),
            ],
          ),
        ),
      );
    }

    if (_filteredApps.isEmpty) {
      return const Expanded(
        child: Center(
          child: Text('没有找到应用'),
        ),
      );
    }

    return Expanded(
      child: NotificationListener<ScrollNotification>(
        onNotification: (notification) {
          if (notification is ScrollStartNotification) {
            FocusScope.of(context).unfocus();
          }
          return true;
        },
        child: ListView.builder(
          itemCount: _filteredApps.length,
          itemBuilder: (context, index) {
            AppInfo app = _filteredApps[index];
            return _buildAppListItem(app);
          },
        ),
      ),
    );
  }

  Widget _buildAppListItem(AppInfo app) {
    return ListTile(
      leading: app.iconData != null 
        ? Image.memory(app.iconData!, width: 48, height: 48, fit: BoxFit.contain)
        : const Icon(Icons.android, size: 48),
      title: Text(app.appName),
      subtitle: Text(app.packageName),
      trailing: const Icon(Icons.arrow_forward_ios),
      onTap: () {
        Navigator.push(
          context,
          MaterialPageRoute(
            builder: (context) => AppDetailScreen(app: app),
          ),
        );
      },
    );
  }
}
