import 'package:flutter/material.dart';
import '../services/alert_service.dart';
import 'confirm_step.dart';

/// Chuông thông báo trên AppBar: số cảnh báo hiện tại, bấm vào để xem và xác nhận.
class AlertBell extends StatelessWidget {
  const AlertBell({super.key});

  @override
  Widget build(BuildContext context) {
    return ListenableBuilder(
      listenable: AlertService.instance,
      builder: (context, _) {
        final service = AlertService.instance;
        final count = service.alerts.length;
        return IconButton(
          tooltip: 'Thông báo',
          icon: Badge(
            isLabelVisible: service.serverError || count > 0,
            label: Text(service.serverError ? '!' : '$count'),
            backgroundColor: Colors.red,
            child: const Icon(Icons.notifications, color: Colors.white),
          ),
          onPressed: () => _showAlerts(context),
        );
      },
    );
  }

  void _showAlerts(BuildContext context) {
    showModalBottomSheet(
      context: context,
      builder: (_) => ListenableBuilder(
        listenable: AlertService.instance,
        builder: (sheetContext, _) {
          final service = AlertService.instance;
          if (service.serverError || service.alerts.isEmpty) {
            return SizedBox(
              height: 120,
              child: Center(
                child: Text(service.serverError ? 'Không kết nối được máy chủ' : 'Không có thông báo'),
              ),
            );
          }
          return ListView(
            shrinkWrap: true,
            children: [
              for (final a in service.alerts)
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
}
