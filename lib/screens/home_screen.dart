import 'package:flutter/material.dart';
import 'package:app_lang/services/app_service.dart';
import 'package:app_lang/services/tech_stack_detector.dart';
import 'package:app_lang/screens/app_detail_screen.dart';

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
    });

    try {
      bool hasPermission = await _appService.requestPermissions();
      if (!hasPermission) {
        setState(() {
          _hasPermission = false;
          _isLoading = false;
        });
        return;
      }

      List<AppInfo> apps = await _appService.getInstalledApps();
      setState(() {
        _apps = apps;
        _filteredApps = apps;
        _hasPermission = true;
        _isLoading = false;
      });
    } catch (e) {
      setState(() {
        _isLoading = false;
        _hasPermission = false;
      });
    }
  }

  void _filterApps() {
    String query = _searchController.text.toLowerCase();
    setState(() {
      _filteredApps = _apps.where((app) {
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
      child: ListView.builder(
        itemCount: _filteredApps.length,
        itemBuilder: (context, index) {
          AppInfo app = _filteredApps[index];
          return _buildAppListItem(app);
        },
      ),
    );
  }

  Widget _buildAppListItem(AppInfo app) {
    return ListTile(
      leading: const Icon(Icons.android, size: 48),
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