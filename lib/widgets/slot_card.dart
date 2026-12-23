import 'package:flutter/material.dart';
import '../models/medicine_slot.dart';
import '../theme/app_theme.dart';

class SlotCard extends StatelessWidget {
  final MedicineSlot slot;
  final VoidCallback onTapCard;
  final VoidCallback onToggleLed;

  const SlotCard({
    super.key,
    required this.slot,
    required this.onTapCard,
    required this.onToggleLed,
  });

  Color get _slotAccentColor {
    switch (slot.slotNumber) {
      case 1:
        return AppTheme.primaryTeal;
      case 2:
        return const Color(0xFFB45309);
      default:
        return const Color(0xFF6D28D9);
    }
  }

  @override
  Widget build(BuildContext context) {
    final accent = _slotAccentColor;

    final Color badgeBg;
    final Color badgeTextColor;
    final String badgeText;

    if (slot.isDueNow) {
      badgeBg = AppTheme.primaryTeal.withValues(alpha: 0.14);
      badgeTextColor = AppTheme.primaryTeal;
      badgeText = 'Dose Due';
    } else if (slot.needsRefill) {
      badgeBg = AppTheme.statusDanger.withValues(alpha: 0.14);
      badgeTextColor = AppTheme.statusDanger;
      badgeText = 'Empty • 0 left';
    } else if (slot.isLowStock) {
      badgeBg = const Color(0xFFFEF3C7);
      badgeTextColor = const Color(0xFFB45309);
      badgeText = 'Refill • ${slot.pillCount} left';
    } else {
      badgeBg = const Color(0xFFDCFCE7);
      badgeTextColor = const Color(0xFF15803D);
      badgeText = 'Available • ${slot.pillCount} left';
    }

    final bool highlightBorder = slot.isLowStock || slot.needsRefill || slot.isDueNow;
    final Color borderColor = slot.needsRefill
        ? AppTheme.statusDanger.withValues(alpha: 0.45)
        : (slot.isLowStock
            ? const Color(0xFFF59E0B).withValues(alpha: 0.55)
            : (slot.isDueNow ? AppTheme.primaryTeal : AppTheme.borderLight));

    return AnimatedContainer(
      duration: const Duration(milliseconds: 250),
      margin: const EdgeInsets.only(bottom: 16),
      decoration: BoxDecoration(
        color: AppTheme.surfaceWhite,
        borderRadius: BorderRadius.circular(22),
        border: Border.all(
          color: borderColor,
          width: highlightBorder ? 1.5 : 1,
        ),
        boxShadow: [
          BoxShadow(
            color: Colors.black.withValues(alpha: 0.03),
            blurRadius: 12,
            offset: const Offset(0, 4),
          ),
        ],
      ),
      child: InkWell(
        borderRadius: BorderRadius.circular(22),
        onTap: onTapCard,
        child: Padding(
          padding: const EdgeInsets.all(20),
          child: Column(
            crossAxisAlignment: CrossAxisAlignment.start,
            children: [
              // Row 1: Capsule Pill Icon + SLOT X + Status Badge
              Row(
                children: [
                  Container(
                    width: 38,
                    height: 38,
                    decoration: BoxDecoration(
                      color: accent.withValues(alpha: 0.12),
                      borderRadius: BorderRadius.circular(12),
                    ),
                    child: Center(child: _CapsulePillIcon(color: accent)),
                  ),
                  const SizedBox(width: 10),
                  Text(
                    'SLOT ${slot.slotNumber}',
                    style: TextStyle(
                      fontSize: 12,
                      fontWeight: FontWeight.w800,
                      letterSpacing: 0.7,
                      color: accent,
                    ),
                  ),
                  const Spacer(),
                  Container(
                    padding: const EdgeInsets.symmetric(horizontal: 12, vertical: 6),
                    decoration: BoxDecoration(
                      color: badgeBg,
                      borderRadius: BorderRadius.circular(20),
                    ),
                    child: Text(
                      badgeText,
                      style: TextStyle(
                        fontSize: 12,
                        fontWeight: FontWeight.w700,
                        color: badgeTextColor,
                      ),
                    ),
                  ),
                ],
              ),
              const SizedBox(height: 16),

              // Row 2: Big Clean Medicine Name
              Text(
                slot.medicineName,
                overflow: TextOverflow.ellipsis,
                style: const TextStyle(
                  fontSize: 21,
                  fontWeight: FontWeight.w800,
                  color: AppTheme.textDark,
                ),
              ),
              const SizedBox(height: 14),

              // Row 3: Colored Time Chips + Meal (hidden if Anytime) + LED Icon
              Row(
                crossAxisAlignment: CrossAxisAlignment.center,
                children: [
                  Expanded(
                    child: Wrap(
                      spacing: 8,
                      runSpacing: 8,
                      crossAxisAlignment: WrapCrossAlignment.center,
                      children: [
                        ...slot.scheduledTimes.map(
                          (time) => Container(
                            padding: const EdgeInsets.symmetric(
                              horizontal: 12,
                              vertical: 6,
                            ),
                            decoration: BoxDecoration(
                              color: accent.withValues(alpha: 0.11),
                              borderRadius: BorderRadius.circular(10),
                            ),
                            child: Text(
                              time,
                              style: TextStyle(
                                fontSize: 12,
                                fontWeight: FontWeight.w700,
                                color: accent,
                              ),
                            ),
                          ),
                        ),
                        if (slot.mealInstruction != 'Anytime')
                          Text(
                            slot.mealInstruction,
                            style: const TextStyle(
                              fontSize: 13,
                              fontWeight: FontWeight.w500,
                              color: AppTheme.textMuted,
                            ),
                          ),
                      ],
                    ),
                  ),
                  Padding(
                    padding: const EdgeInsets.only(left: 8),
                    child: Icon(
                      slot.isLedOn
                          ? Icons.lightbulb_rounded
                          : Icons.lightbulb_outline_rounded,
                      color: slot.isLedOn ? AppTheme.statusWarning : AppTheme.textMuted,
                    ),
                  ),
                ],
              ),
            ],
          ),
        ),
      ),
    );
  }
}

/// Crisp tilted capsule pill icon
class _CapsulePillIcon extends StatelessWidget {
  final Color color;
  const _CapsulePillIcon({required this.color});

  @override
  Widget build(BuildContext context) {
    return Transform.rotate(
      angle: -0.78,
      child: Container(
        width: 22,
        height: 11,
        decoration: BoxDecoration(
          borderRadius: BorderRadius.circular(11),
          border: Border.all(color: color, width: 1.8),
        ),
        child: Row(
          children: [
            Expanded(
              child: Container(
                decoration: BoxDecoration(
                  color: color,
                  borderRadius: const BorderRadius.horizontal(
                    left: Radius.circular(9),
                  ),
                ),
              ),
            ),
            const Expanded(child: SizedBox()),
          ],
        ),
      ),
    );
  }
}