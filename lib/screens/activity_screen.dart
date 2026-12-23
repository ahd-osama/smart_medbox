import 'package:flutter/material.dart';
import 'package:intl/intl.dart';
import 'package:provider/provider.dart';
import '../providers/medbox_provider.dart';
import '../theme/app_theme.dart';

class ActivityScreen extends StatelessWidget {
  const ActivityScreen({super.key});

  @override
  Widget build(BuildContext context) {
    final logs = context.watch<MedBoxProvider>().logs;

    return Scaffold(
      appBar: AppBar(title: const Text('Dose Activity')),
      body: logs.isEmpty
          ? const Center(
              child: Text(
                'No dose activity recorded yet.',
                style: TextStyle(color: AppTheme.textMuted),
              ),
            )
          : ListView.separated(
              padding: const EdgeInsets.all(20),
              itemCount: logs.length,
              separatorBuilder: (_, __) => const SizedBox(height: 10),
              itemBuilder: (ctx, i) {
                final log = logs[i];
                final Color color;
                final IconData icon;
                final String label;

                if (log.status == 'taken') {
                  color = AppTheme.statusSuccess;
                  icon = Icons.check_circle_outline_rounded;
                  label = 'Dose Taken';
                } else if (log.status == 'missed') {
                  color = AppTheme.statusDanger;
                  icon = Icons.notification_important_outlined;
                  label = 'Missed • Family Alerted';
                } else {
                  color = AppTheme.statusWarning;
                  icon = Icons.inventory_2_outlined;
                  label = 'Empty Slot (Refill)';
                }

                return Card(
                  child: ListTile(
                    leading: CircleAvatar(
                      backgroundColor: color.withValues(alpha: 0.12),
                      child: Icon(icon, color: color, size: 22),
                    ),
                    title: Text(
                      '${log.medicineName} (Slot ${log.slotNumber})',
                      style: const TextStyle(fontWeight: FontWeight.w600),
                    ),
                    subtitle: Text(
                      '$label • ${DateFormat('MMM d, h:mm a').format(log.timestamp)}',
                      style: const TextStyle(fontSize: 12, color: AppTheme.textMuted),
                    ),
                  ),
                );
              },
            ),
    );
  }
}