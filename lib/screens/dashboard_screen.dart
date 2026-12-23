import 'package:flutter/material.dart';
import 'package:provider/provider.dart';
import '../providers/medbox_provider.dart';
import '../theme/app_theme.dart';
import '../widgets/slot_card.dart';
import 'slot_detail_screen.dart';

class DashboardScreen extends StatelessWidget {
  const DashboardScreen({super.key});

  String _greetingText() {
    final hour = DateTime.now().hour;
    if (hour < 12) return 'Good morning';
    if (hour < 17) return 'Good afternoon';
    return 'Good evening';
  }

  @override
  Widget build(BuildContext context) {
    final provider = context.watch<MedBoxProvider>();
    final nextSlot = provider.nextDoseSlot;
    final nextTime = nextSlot?.nextUpcomingTime ?? '--:--';

    return Scaffold(
      body: Column(
        children: [
          // Top Healthcare Teal Header
          Container(
            width: double.infinity,
            padding: EdgeInsets.fromLTRB(
              22,
              MediaQuery.of(context).padding.top + 18,
              22,
              22,
            ),
            decoration: const BoxDecoration(
              color: AppTheme.primaryTeal,
            ),
            child: Column(
              crossAxisAlignment: CrossAxisAlignment.start,
              children: [
                Row(
                  children: [
                    // Circular Profile Avatar in My Box
                    CircleAvatar(
                      radius: 24,
                      backgroundColor: Colors.white.withValues(alpha: 0.2),
                      backgroundImage: provider.profileImageUrl != null &&
                              provider.profileImageUrl!.isNotEmpty
                          ? NetworkImage(provider.profileImageUrl!)
                          : null,
                      child: provider.profileImageUrl == null ||
                              provider.profileImageUrl!.isEmpty
                          ? const Icon(Icons.person_rounded, size: 26, color: Colors.white)
                          : null,
                    ),
                    const SizedBox(width: 14),
                    Expanded(
                      child: Column(
                        crossAxisAlignment: CrossAxisAlignment.start,
                        children: [
                          Text(
                            _greetingText(),
                            style: TextStyle(
                              fontSize: 14,
                              color: Colors.white.withValues(alpha: 0.85),
                              fontWeight: FontWeight.w500,
                            ),
                          ),
                          const SizedBox(height: 2),
                          Text(
                            'Hello, ${provider.userName}',
                            overflow: TextOverflow.ellipsis,
                            style: const TextStyle(
                              fontSize: 23,
                              fontWeight: FontWeight.w800,
                              color: Colors.white,
                            ),
                          ),
                        ],
                      ),
                    ),
                    // Circular Notification / Buzzer Button
                    Stack(
                      children: [
                        Container(
                          decoration: BoxDecoration(
                            color: Colors.white.withValues(alpha: 0.18),
                            shape: BoxShape.circle,
                          ),
                          child: IconButton(
                            tooltip: provider.isBuzzerOn
                                ? 'Silence Buzzer'
                                : 'Test Buzzer',
                            onPressed: provider.toggleBuzzer,
                            icon: Icon(
                              provider.isBuzzerOn
                                  ? Icons.notifications_active_rounded
                                  : Icons.notifications_none_rounded,
                              color: Colors.white,
                            ),
                          ),
                        ),
                        if (provider.isBuzzerOn || provider.emptySlotsCount > 0)
                          Positioned(
                            right: 10,
                            top: 10,
                            child: Container(
                              width: 9,
                              height: 9,
                              decoration: const BoxDecoration(
                                color: Color(0xFFEF4444),
                                shape: BoxShape.circle,
                              ),
                            ),
                          ),
                      ],
                    ),
                  ],
                ),
                const SizedBox(height: 18),

                // White "Next dose" Pill Bar
                Container(
                  padding: const EdgeInsets.symmetric(horizontal: 18, vertical: 13),
                  decoration: BoxDecoration(
                    color: Colors.white,
                    borderRadius: BorderRadius.circular(30),
                  ),
                  child: Row(
                    children: [
                      const Text(
                        'Next dose',
                        style: TextStyle(
                          fontSize: 13,
                          color: AppTheme.textMuted,
                          fontWeight: FontWeight.w500,
                        ),
                      ),
                      const SizedBox(width: 12),
                      Expanded(
                        child: Text(
                          nextSlot != null
                              ? '$nextTime • ${nextSlot.medicineName}'
                              : 'All slots empty',
                          textAlign: TextAlign.right,
                          overflow: TextOverflow.ellipsis,
                          style: const TextStyle(
                            fontSize: 14,
                            fontWeight: FontWeight.w800,
                            color: AppTheme.primaryTeal,
                          ),
                        ),
                      ),
                    ],
                  ),
                ),
              ],
            ),
          ),

          // Scrollable 3-Slot Area
          Expanded(
            child: ListView(
              padding: const EdgeInsets.fromLTRB(20, 20, 20, 24),
              children: [
                if (provider.lastAlertMessage != null)
                  if (provider.lastAlertMessage != null)
                  Container(
                    margin: const EdgeInsets.only(bottom: 16),
                    padding: const EdgeInsets.symmetric(horizontal: 14, vertical: 10),
                    decoration: BoxDecoration(
                      color: AppTheme.primaryTeal.withValues(alpha: 0.1),
                      borderRadius: BorderRadius.circular(14),
                    ),
                    child: Row(
                      children: [
                        const Icon(Icons.notifications_rounded,
                            size: 20, color: AppTheme.primaryTeal),
                        const SizedBox(width: 10),
                        Expanded(
                          child: Text(
                            provider.lastAlertMessage!,
                            style: const TextStyle(
                                fontSize: 13, fontWeight: FontWeight.w600),
                          ),
                        ),
                        if (provider.isBuzzerOn)
                          TextButton.icon(
                            onPressed: provider.toggleBuzzer,
                            icon: const Icon(Icons.volume_off_rounded,
                                size: 18, color: AppTheme.statusDanger),
                            label: const Text(
                              'Mute',
                              style: TextStyle(
                                color: AppTheme.statusDanger,
                                fontWeight: FontWeight.bold,
                              ),
                            ),
                          )
                        else
                          IconButton(
                            icon: const Icon(Icons.close, size: 18),
                            onPressed: provider.clearAlertBanner,
                          ),
                      ],
                    ),
                  ),

                ...provider.slots.map(
                  (slot) => SlotCard(
                    slot: slot,
                    onToggleLed: () => provider.toggleSlotLed(slot.slotNumber),
                    onTapCard: () {
                      Navigator.of(context).push(
                        MaterialPageRoute(
                          builder: (_) =>
                              SlotDetailScreen(slotNumber: slot.slotNumber),
                        ),
                      );
                    },
                  ),
                ),
              ],
            ),
          ),
        ],
      ),
    );
  }
}