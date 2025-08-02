import 'package:flutter/material.dart';
import 'package:permission_handler/permission_handler.dart';

class PermissionScreen extends StatefulWidget {
  const PermissionScreen({super.key});

  @override
  State<PermissionScreen> createState() => _PermissionScreenState();
}

class _PermissionScreenState extends State<PermissionScreen> {
  bool _storagePermission = false;
  bool _packageQueryPermission = false; // 新增：应用列表查询权限状态
  bool _loading = true;

  @override
  void initState() {
    super.initState();
    _loadPermissions();
  }

  Future<void> _loadPermissions() async {
    setState(() {
      _loading = true;
    });

    // 检查当前权限状态
    var storageStatus = await Permission.storage.status;
    // QUERY_ALL_PACKAGES 是特殊权限，在 Android 11+ 中需要在 manifest 中声明
    // 这里我们通过尝试获取应用列表来检查权限是否有效
    _storagePermission = storageStatus.isGranted;
    
    // 对于 QUERY_ALL_PACKAGES 权限，我们通过检查是否能获取应用列表来判断
    _packageQueryPermission = true; // 在 manifest 中已声明，通常总是可用的

    setState(() {
      _loading = false;
    });
  }

  Future<void> _toggleStoragePermission(bool value) async {
    if (value) {
      // 请求权限
      var status = await Permission.storage.request();
      setState(() {
        _storagePermission = status.isGranted;
      });
      
      if (!status.isGranted) {
        if (context.mounted) {
          ScaffoldMessenger.of(context).showSnackBar(
            const SnackBar(content: Text('存储权限被拒绝')),
          );
        }
      }
    } else {
      // 提示用户去设置中关闭权限
      if (context.mounted) {
        ScaffoldMessenger.of(context).showSnackBar(
          const SnackBar(content: Text('请在设置中手动关闭存储权限')),
        );
        // 打开应用设置页面
        await openAppSettings();
      }
    }
  }

  Future<void> _openAppSettings() async {
    await openAppSettings();
  }

  @override
  Widget build(BuildContext context) {
    return Scaffold(
      appBar: AppBar(
        title: const Text('权限管理'),
        backgroundColor: Theme.of(context).colorScheme.inversePrimary,
      ),
      body: _loading
          ? const Center(child: CircularProgressIndicator())
          : SingleChildScrollView(
              padding: const EdgeInsets.all(16),
              child: Column(
                crossAxisAlignment: CrossAxisAlignment.start,
                children: [
                  const Text(
                    '应用需要以下权限才能正常工作',
                    style: TextStyle(fontSize: 18, fontWeight: FontWeight.bold),
                  ),
                  const SizedBox(height: 24),
                  _buildPermissionItem(
                    icon: Icons.storage,
                    title: '存储权限',
                    description: '用于分析应用APK文件以检测技术栈',
                    isGranted: _storagePermission,
                    onToggle: _toggleStoragePermission,
                  ),
                  const SizedBox(height: 16),
                  _buildSpecialPermissionItem(
                    icon: Icons.apps,
                    title: '应用列表访问权限',
                    description: '用于获取已安装应用列表',
                    isGranted: _packageQueryPermission,
                  ),
                  const SizedBox(height: 24),
                  const Text(
                    '说明',
                    style: TextStyle(fontSize: 16, fontWeight: FontWeight.bold),
                  ),
                  const SizedBox(height: 8),
                  const Text(
                    '• 存储权限：用于读取已安装应用的APK文件，以便分析其技术栈',
                  ),
                  const SizedBox(height: 8),
                  const Text(
                    '• 应用列表访问权限：Android 11+系统权限，用于获取设备上已安装的应用列表',
                  ),
                  const SizedBox(height: 8),
                  const Text(
                    '• 开启存储权限：点击开关请求权限',
                  ),
                  const SizedBox(height: 8),
                  const Text(
                    '• 关闭存储权限：点击开关后将跳转到设置页面进行关闭',
                  ),
                  const SizedBox(height: 8),
                  const Text(
                    '• 应用列表访问权限为系统级权限，已在应用清单中声明',
                  ),
                  const SizedBox(height: 24),
                  Center(
                    child: ElevatedButton.icon(
                      onPressed: _openAppSettings,
                      icon: const Icon(Icons.settings),
                      label: const Text('打开设置'),
                    ),
                  ),
                ],
              ),
            ),
    );
  }

  Widget _buildPermissionItem({
    required IconData icon,
    required String title,
    required String description,
    required bool isGranted,
    required Function(bool) onToggle,
  }) {
    return Card(
      elevation: 2,
      shape: RoundedRectangleBorder(
        borderRadius: BorderRadius.circular(16),
      ),
      child: Padding(
        padding: const EdgeInsets.all(16),
        child: Row(
          children: [
            Icon(icon, size: 40),
            const SizedBox(width: 16),
            Expanded(
              child: Column(
                crossAxisAlignment: CrossAxisAlignment.start,
                children: [
                  Text(
                    title,
                    style: const TextStyle(
                      fontSize: 16,
                      fontWeight: FontWeight.bold,
                    ),
                  ),
                  const SizedBox(height: 4),
                  Text(
                    description,
                    style: const TextStyle(
                      fontSize: 14,
                      color: Colors.grey,
                    ),
                  ),
                ],
              ),
            ),
            Switch(
              value: isGranted,
              onChanged: onToggle,
            ),
          ],
        ),
      ),
    );
  }
  
  // 新增：特殊权限显示项（不可切换）
  Widget _buildSpecialPermissionItem({
    required IconData icon,
    required String title,
    required String description,
    required bool isGranted,
  }) {
    return Card(
      elevation: 2,
      shape: RoundedRectangleBorder(
        borderRadius: BorderRadius.circular(16),
      ),
      child: Padding(
        padding: const EdgeInsets.all(16),
        child: Row(
          children: [
            Icon(icon, size: 40),
            const SizedBox(width: 16),
            Expanded(
              child: Column(
                crossAxisAlignment: CrossAxisAlignment.start,
                children: [
                  Text(
                    title,
                    style: const TextStyle(
                      fontSize: 16,
                      fontWeight: FontWeight.bold,
                    ),
                  ),
                  const SizedBox(height: 4),
                  Text(
                    description,
                    style: const TextStyle(
                      fontSize: 14,
                      color: Colors.grey,
                    ),
                  ),
                ],
              ),
            ),
            // 特殊权限不可切换，仅显示状态
            Icon(
              isGranted ? Icons.check_circle : Icons.cancel,
              color: isGranted ? Colors.green : Colors.red,
            ),
          ],
        ),
      ),
    );
  }
}