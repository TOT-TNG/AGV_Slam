//import 'package:app_tot/callAGVscreen.dart';
import 'package:flutter/material.dart';
import 'package:app_tot/task_execute_screen.dart';
import 'package:app_tot/received_goods_screen.dart';
import 'package:app_tot/login_screen.dart';
import 'package:shared_preferences/shared_preferences.dart';
import 'package:app_tot/setting_screen.dart';
import 'package:app_tot/profile_screen.dart';
import 'package:app_tot/history_screen.dart';
import 'package:app_tot/agv_screen.dart';
import 'package:app_tot/agv_activity_stats_screen.dart'; // Thêm import cho màn hình thống kê
import 'package:app_tot/task-queue_screen.dart';
import 'package:app_tot/map_screen.dart';
import 'package:app_tot/services/alert_service.dart';
import 'package:app_tot/services/factory_info.dart';
import 'package:app_tot/widgets/confirm_step.dart';
import 'package:app_tot/widgets/factory_banner.dart';

class DashboardScreen extends StatefulWidget {
  const DashboardScreen({super.key});

  @override
  _DashboardScreenState createState() => _DashboardScreenState();
}

class _DashboardScreenState extends State<DashboardScreen> {
  String _name = 'Unknown';
  String _maNS = 'Unknown';

  @override
  void initState() {
    super.initState();
    _loadUserInfo();
    FactoryInfo.refresh();
    AlertService.instance.start();
  }

  Future<void> _loadUserInfo() async {
    final prefs = await SharedPreferences.getInstance();
    setState(() {
      _name = prefs.getString('name') ?? 'Unknown';
      _maNS = prefs.getString('maNS') ?? 'Unknown';
    });
  }

  Future<void> _logout(BuildContext context) async {
    final prefs = await SharedPreferences.getInstance();
    await prefs.remove('role');
    AlertService.instance.stop();

    Navigator.pushAndRemoveUntil(
      context,
      MaterialPageRoute(builder: (context) => const LoginScreen()),
      (Route<dynamic> route) => false,
    );
  }

  @override
  Widget build(BuildContext context) {
    return Scaffold(
      backgroundColor: Colors.grey[100],
      appBar: AppBar(
        backgroundColor: Colors.blue[800],
        title: const Text(
          'TRANG CHỦ',
          style: TextStyle(color: Colors.white, fontWeight: FontWeight.bold),
        ),
        elevation: 0,
        flexibleSpace: Container(
          decoration: const BoxDecoration(
            gradient: LinearGradient(
              begin: Alignment.topLeft,
              end: Alignment.bottomRight,
              colors: [Colors.blue, Colors.lightBlue],
            ),
          ),
        ),
        actions: [
          IconButton(
            icon: const Icon(Icons.logout, color: Colors.white),
            onPressed: () => _logout(context),
          ),
        ],
      ),
      body: Column(
        crossAxisAlignment: CrossAxisAlignment.start,
        children: [
          const FactoryBanner(),
          // Khu vực thông tin người dùng
          Padding(
            padding: const EdgeInsets.symmetric(horizontal: 16.0, vertical: 12.0),
            child: Row(
              children: [
                // Icon user
                Container(
                  padding: const EdgeInsets.all(8.0),
                  decoration: BoxDecoration(
                    color: Colors.blue[800],
                    shape: BoxShape.circle,
                  ),
                  child: const Icon(
                    Icons.person,
                    size: 40,
                    color: Colors.white,
                  ),
                ),
                const SizedBox(width: 12.0),
                // Thông tin người dùng
                Expanded(
                  child: Column(
                    crossAxisAlignment: CrossAxisAlignment.start,
                    children: [
                      Text(
                        _name,
                        style: const TextStyle(
                          fontSize: 18,
                          fontWeight: FontWeight.bold,
                          color: Colors.black87,
                        ),
                      ),
                      Text(
                        'Mã NS: $_maNS',
                        style: const TextStyle(
                          fontSize: 14,
                          color: Colors.grey,
                        ),
                      ),
                    ],
                  ),
                ),
              ],
            ),
          ),
          ListenableBuilder(
            listenable: AlertService.instance,
            builder: (context, _) => _buildAlertBar(context),
          ),
          // Tiêu đề "Hệ thống quản lý"
          const Padding(
            padding: EdgeInsets.symmetric(horizontal: 16.0, vertical: 8.0),
            child: Text(
              'Hệ thống quản lý',
              style: TextStyle(
                fontSize: 24,
                fontWeight: FontWeight.bold,
                color: Colors.black87,
              ),
            ),
          ),
          // Grid 2x3 với các ô màu
          Expanded(
            child: Padding(
              padding: const EdgeInsets.symmetric(horizontal: 16.0),
              child: GridView.count(
                crossAxisCount: 2,
                crossAxisSpacing: 16.0,
                mainAxisSpacing: 16.0,
                childAspectRatio: 1.2,
                children: [
                  _buildGridItem(
                    context,
                    Icons.local_shipping,
                    'Giao Hàng',
                    Colors.blue,
                    onTap: () {
                      Navigator.push(
                        context,
                        MaterialPageRoute(
                          builder: (context) => const TaskExecutedScreen(),
                        ),
                      );
                    },
                  ),
                  _buildGridItem(
                    context,
                    Icons.inventory,
                    'Nhận Hàng',
                    Colors.purple,
                    onTap: () {
                      Navigator.push(
                        context,
                        MaterialPageRoute(
                          builder: (context) => const ReceiveGoodsScreen(),
                        ),
                      );
                    },
                  ),
                  _buildGridItem(
                    context,
                    Icons.drive_eta_outlined,
                    'Quản lý AGV',
                    Colors.green,
                    onTap: () {
                      Navigator.push(
                        context,
                        MaterialPageRoute(
                          builder: (context) => const AGVManagementScreen(),
                        ),
                      );
                    },
                  ),
                  _buildGridItem(
                    context,
                    Icons.list_rounded,
                    'Danh sách lệnh',
                    Colors.red,
                    onTap: () {
                      Navigator.push(
                        context,
                        MaterialPageRoute(
                          builder: (context) => const TaskQueueScreen(),
                        ),
                      );
                    },
                  ),
                  _buildGridItem(
                    context,
                    Icons.history,
                    'Lịch Sử Giao Hàng',
                    Colors.orange,
                    onTap: () {
                      Navigator.push(
                        context,
                        MaterialPageRoute(
                          builder: (context) => const HistoryScreen(),
                        ),
                      );
                    },
                  ),
                  _buildGridItem(
                    context,
                    Icons.settings,
                    'Cài Đặt',
                    Colors.grey,
                    onTap: () async {
                      await Navigator.push(
                        context,
                        MaterialPageRoute(
                          builder: (context) => const SettingsScreen(),
                        ),
                      );
                      FactoryInfo.refresh();
                      AlertService.instance.reset();
                    },
                  ),
                  _buildGridItem(
                    context,
                    Icons.map_outlined,
                    'Bản đồ AGV',
                    Colors.teal,
                    onTap: () {
                      Navigator.push(
                        context,
                        MaterialPageRoute(builder: (context) => const MapScreen()),
                      );
                    },
                  ),
                ],
              ),
            ),
          ),
        ],
      ),
      bottomNavigationBar: BottomNavigationBar(
        backgroundColor: Colors.white,
        selectedItemColor: Colors.blue[800],
        unselectedItemColor: Colors.grey,
        selectedLabelStyle: const TextStyle(fontWeight: FontWeight.bold),
        unselectedLabelStyle: const TextStyle(fontWeight: FontWeight.normal),
        items: const [
          BottomNavigationBarItem(
            icon: Icon(Icons.home),
            label: 'Trang Chủ',
          ),
          BottomNavigationBarItem(
            icon: Icon(Icons.bar_chart),
            label: 'Thống Kê',
          ),
          BottomNavigationBarItem(
            icon: Icon(Icons.person),
            label: 'Hồ Sơ',
          ),
        ],
        currentIndex: 0,
        onTap: (index) {
          if (index == 1) {
            Navigator.push(
              context,
              MaterialPageRoute(
                builder: (context) => const AGVActivityStatsScreen(),
              ),
            );
          } else if (index == 2) {
            Navigator.push(
              context,
              MaterialPageRoute(
                builder: (context) => const ProfileScreen(),
              ),
            );
          }
        },
      ),
    );
  }

  Widget _buildAlertBar(BuildContext context) {
    final service = AlertService.instance;
    if (service.alerts.isEmpty && !service.serverError) return const SizedBox.shrink();
    final text = service.serverError
        ? 'Không kết nối được máy chủ'
        : '${service.alerts.length} cảnh báo — chạm để xem';
    return Padding(
      padding: const EdgeInsets.symmetric(horizontal: 16.0),
      child: Material(
        color: Colors.red[50],
        borderRadius: BorderRadius.circular(12),
        child: ListTile(
          dense: true,
          leading: Icon(Icons.warning_amber_rounded, color: Colors.red[800]),
          title: Text(text, style: TextStyle(color: Colors.red[900], fontWeight: FontWeight.bold)),
          onTap: service.serverError ? null : () => _showAlerts(context),
        ),
      ),
    );
  }

  void _showAlerts(BuildContext context) {
    showModalBottomSheet(
      context: context,
      builder: (_) => ListenableBuilder(
        listenable: AlertService.instance,
        builder: (sheetContext, _) {
          final alerts = AlertService.instance.alerts;
          if (alerts.isEmpty) {
            return const SizedBox(height: 120, child: Center(child: Text('Không còn cảnh báo')));
          }
          return ListView(
            shrinkWrap: true,
            children: [
              for (final a in alerts)
                ListTile(
                  leading: Icon(
                    a.type == 'confirm' ? Icons.pan_tool_outlined : Icons.warning_amber_rounded,
                    color: a.type == 'confirm' ? Colors.blue[800] : Colors.red[800],
                  ),
                  title: Text(a.agvId, style: const TextStyle(fontWeight: FontWeight.bold)),
                  subtitle: Text(a.message),
                  trailing: a.confirm == null
                      ? null
                      : FilledButton(
                          onPressed: () async {
                            // Đóng bảng trước để thông báo kết quả không bị che
                            Navigator.pop(sheetContext);
                            if (await confirmAgvStep(context, a.agvId, a.confirm!)) {
                              AlertService.instance.refresh();
                            }
                          },
                          child: const Text('Xác nhận'),
                        ),
                ),
            ],
          );
        },
      ),
    );
  }

  Widget _buildGridItem(
    BuildContext context,
    IconData icon,
    String label,
    Color color, {
    required VoidCallback onTap,
  }) {
    return GestureDetector(
      onTap: onTap,
      child: AnimatedContainer(
        duration: const Duration(milliseconds: 200),
        decoration: BoxDecoration(
          color: color,
          borderRadius: BorderRadius.circular(20.0),
          boxShadow: [
            BoxShadow(
              color: Colors.black.withOpacity(0.2),
              spreadRadius: 2,
              blurRadius: 5,
              offset: const Offset(0, 3),
            ),
          ],
        ),
        child: Column(
          mainAxisAlignment: MainAxisAlignment.center,
          children: [
            Icon(
              icon,
              size: 50,
              color: Colors.white,
            ),
            const SizedBox(height: 8.0),
            Text(
              label,
              textAlign: TextAlign.center,
              style: const TextStyle(
                fontSize: 16,
                color: Colors.white,
                fontWeight: FontWeight.w600,
              ),
            ),
          ],
        ),
      ),
    );
  }
}