import 'package:intl/intl.dart';

class MedicineSlot {
  final int slotNumber; // 1 to 3
  final String medicineName;
  final int frequencyPerDay; // 1, 2, or 3 times per day
  final String mealInstruction; // 'Before Meal', 'After Meal', 'With Meal', 'Anytime'
  final List<String> scheduledTimes; // 1 to 3 times matching frequencyPerDay
  final int pillCount; // Tracked by lid switch counter
  final bool isLedOn;
  final bool isEmptyIr; // TCRT5000 IR sensor
  final bool isDueNow;

  const MedicineSlot({
    required this.slotNumber,
    required this.medicineName,
    this.frequencyPerDay = 1,
    this.mealInstruction = 'After Meal',
    this.scheduledTimes = const ['08:00 AM'],
    required this.pillCount,
    this.isLedOn = false,
    this.isEmptyIr = false,
    this.isDueNow = false,
  });

  // Clean computed labels for the cards
  String get dosage => '${frequencyPerDay}x daily • $mealInstruction';
  String get scheduledTime =>
      scheduledTimes.isNotEmpty ? scheduledTimes.join(' • ') : '08:00 AM';

  DateTime? _parseToday(String raw) {
    final now = DateTime.now();
    for (final fmt in ['h:mm a', 'HH:mm']) {
      try {
        final parsed = DateFormat(fmt).parse(raw.trim());
        return DateTime(now.year, now.month, now.day, parsed.hour, parsed.minute);
      } catch (_) {}
    }
    return null;
  }

  String get closestScheduledTime {
    if (scheduledTimes.isEmpty) return '08:00 AM';
    if (scheduledTimes.length == 1) return scheduledTimes.first;

    final now = DateTime.now();
    String best = scheduledTimes.last;
    int smallestMinutesAgo = 999999;

    for (final t in scheduledTimes) {
      var dt = _parseToday(t);
      if (dt == null) continue;

      // If this time hasn't happened yet today, check yesterday's occurrence
      if (dt.isAfter(now)) {
        dt = dt.subtract(const Duration(days: 1));
      }

      final minutesAgo = now.difference(dt).inMinutes;
      if (minutesAgo < smallestMinutesAgo) {
        smallestMinutesAgo = minutesAgo;
        best = t;
      }
    }
    return best;
  }

  String get nextUpcomingTime {
    if (scheduledTimes.isEmpty) return '--:--';
    final now = DateTime.now();
    for (final t in scheduledTimes) {
      final dt = _parseToday(t);
      if (dt != null && dt.isAfter(now)) return t;
    }
    return scheduledTimes.first;
  }

  bool get isLowStock => pillCount > 0 && pillCount <= 3 && !isEmptyIr;
  bool get needsRefill => isEmptyIr || pillCount <= 0;

  MedicineSlot copyWith({
    String? medicineName,
    int? frequencyPerDay,
    String? mealInstruction,
    List<String>? scheduledTimes,
    int? pillCount,
    bool? isLedOn,
    bool? isEmptyIr,
    bool? isDueNow,
  }) {
    return MedicineSlot(
      slotNumber: slotNumber,
      medicineName: medicineName ?? this.medicineName,
      frequencyPerDay: frequencyPerDay ?? this.frequencyPerDay,
      mealInstruction: mealInstruction ?? this.mealInstruction,
      scheduledTimes: scheduledTimes ?? this.scheduledTimes,
      pillCount: pillCount ?? this.pillCount,
      isLedOn: isLedOn ?? this.isLedOn,
      isEmptyIr: isEmptyIr ?? this.isEmptyIr,
      isDueNow: isDueNow ?? this.isDueNow,
    );
  }

  Map<String, dynamic> toJson() {
    return {
      'slotNumber': slotNumber,
      'medicineName': medicineName,
      'frequencyPerDay': frequencyPerDay,
      'mealInstruction': mealInstruction,
      'scheduledTimes': scheduledTimes,
      'pillCount': pillCount,
      'isLedOn': isLedOn,
      'isEmptyIr': isEmptyIr,
      'isDueNow': isDueNow,
    };
  }

  factory MedicineSlot.fromJson(Map<String, dynamic> json) {
    final rawTimes = json['scheduledTimes'];
    List<String> parsedTimes = ['08:00 AM'];
    if (rawTimes is List && rawTimes.isNotEmpty) {
      parsedTimes = rawTimes.map((e) => e.toString()).toList();
    }

    return MedicineSlot(
      slotNumber: json['slotNumber'] ?? 1,
      medicineName: json['medicineName'] ?? 'Unassigned',
      frequencyPerDay: json['frequencyPerDay'] ?? 1,
      mealInstruction: json['mealInstruction'] ?? 'After Meal',
      scheduledTimes: parsedTimes,
      pillCount: json['pillCount'] ?? 0,
      isLedOn: json['isLedOn'] ?? false,
      isEmptyIr: json['isEmptyIr'] ?? false,
      isDueNow: json['isDueNow'] ?? false,
    );
  }
}