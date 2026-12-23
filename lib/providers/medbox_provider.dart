import 'dart:async';
import 'package:flutter/material.dart';
import 'package:image_picker/image_picker.dart';
import 'package:cloud_firestore/cloud_firestore.dart';
import 'package:intl/intl.dart';
import '../models/dose_log.dart';
import '../models/medicine_slot.dart';
import '../services/esp_service.dart';
import '../services/firebase_service.dart';
import '../services/notification_service.dart';
import '../services/telegram_service.dart';

class MedBoxProvider extends ChangeNotifier {
  final EspService _espService = EspService();
  final FirebaseService _firebase = FirebaseService();

  bool _isConnected = true;
  bool _isLoading = false;
  bool _isBuzzerOn = false;
  bool _setupCompleted = false;
  String? _lastAlertMessage;
  String _userName = 'User';
  String _caregiverName = 'Family Member';
  String _caregiverTelegramId = '';
  String? _profileImageUrl;

  Timer? _liveTimer;
  final List<bool> _prevLidOpen = [false, false, false];
  final Map<int, DateTime> _dueStartTime = {};
  String _lastCheckedMinute = '';
  StreamSubscription<DocumentSnapshot<Map<String, dynamic>>>? _firestoreSub;

  final List<MedicineSlot> _slots = [
    const MedicineSlot(
      slotNumber: 1,
      medicineName: 'Amoxicillin',
      frequencyPerDay: 2,
      mealInstruction: 'After Meal',
      scheduledTimes: ['08:00 AM', '08:00 PM'],
      pillCount: 12,
    ),
    const MedicineSlot(
      slotNumber: 2,
      medicineName: 'Vitamin D3',
      frequencyPerDay: 1,
      mealInstruction: 'With Meal',
      scheduledTimes: ['01:00 PM'],
      pillCount: 2,
    ),
    const MedicineSlot(
      slotNumber: 3,
      medicineName: 'Panadol Extra',
      frequencyPerDay: 1,
      mealInstruction: 'After Meal',
      scheduledTimes: ['09:00 PM'],
      pillCount: 0,
      isEmptyIr: true,
    ),
  ];

  final List<DoseLog> _logs = [];

  // Getters
  List<MedicineSlot> get slots => List.unmodifiable(_slots);
  List<DoseLog> get logs => List.unmodifiable(_logs);
  bool get isConnected => _isConnected;
  bool get isLoading => _isLoading;
  bool get isBuzzerOn => _isBuzzerOn;
  bool get isMockMode => false;
  bool get setupCompleted => _setupCompleted;
  String get espIp => '';
  String? get lastAlertMessage => _lastAlertMessage;
  String get userName => _userName;
  String get caregiverName => _caregiverName;
  String get caregiverTelegramId => _caregiverTelegramId;
  String? get profileImageUrl => _profileImageUrl;

  int get emptySlotsCount => _slots.where((s) => s.needsRefill).length;

  MedicineSlot? get nextDoseSlot {
    for (final s in _slots) {
      if (!s.needsRefill) return s;
    }
    return _slots.isNotEmpty ? _slots.first : null;
  }

  /// Load user's box, slots, family contact, and dose logs from Firestore
  Future<void> loadFromFirebase() async {
    final data = await _firebase.loadUserData();
    if (data != null) {
      _userName = (data['userName'] as String?) ?? 'User';
      _setupCompleted = (data['setupCompleted'] as bool?) ?? false;
      _caregiverName = (data['familyName'] as String?) ?? 'Family Member';
      _caregiverTelegramId = (data['familyContact'] as String?) ?? '';
      _profileImageUrl = data['profileImageUrl'] as String?;

      final rawSlots = data['slots'] as List<dynamic>?;
      if (rawSlots != null && rawSlots.length == 3) {
        for (int i = 0; i < 3; i++) {
          _slots[i] = MedicineSlot.fromJson(rawSlots[i] as Map<String, dynamic>);
        }
      }
    }

    final remoteLogs = await _firebase.loadDoseLogs();
    _logs
      ..clear()
      ..addAll(remoteLogs);

    _firestoreSub?.cancel();
    _firestoreSub = _firebase.userDocumentStream().listen((snapshot) {
      if (snapshot.exists && snapshot.data() != null) {
        final snapData = snapshot.data()!;
        _userName = (snapData['userName'] as String?) ?? _userName;
        _caregiverName = (snapData['familyName'] as String?) ?? _caregiverName;
        _caregiverTelegramId = (snapData['familyContact'] as String?) ?? _caregiverTelegramId;
        _profileImageUrl = snapData['profileImageUrl'] as String? ?? _profileImageUrl;

        final rawSlots = snapData['slots'] as List<dynamic>?;
        if (rawSlots != null && rawSlots.length == 3) {
          for (int i = 0; i < 3; i++) {
            _slots[i] = MedicineSlot.fromJson(rawSlots[i] as Map<String, dynamic>);
          }
        }
        notifyListeners();
      }
    });

    await checkCloudBridge();
    await _espService.syncSchedules(_slots);
    _startTimer();
    notifyListeners();
  }

  Future<bool> checkCloudBridge() async {
    _isLoading = true;
    notifyListeners();

    _isConnected = await _espService.testConnection();
    _isLoading = false;
    notifyListeners();
    return _isConnected;
  }

  Future<void> _syncToFirestore() async {
    try {
      await _firebase.saveBoxState(
        userName: _userName,
        setupCompleted: _setupCompleted,
        slots: _slots,
        familyName: _caregiverName,
        familyContact: _caregiverTelegramId,
        profileImageUrl: _profileImageUrl,
      );
      await _espService.syncSchedules(_slots);
    } catch (_) {}
  }

  Future<void> _saveLog(DoseLog log) async {
    _logs.insert(0, log);
    try {
      await _firebase.addDoseLog(log);
    } catch (_) {}
  }

  Future<void> uploadProfilePhoto(XFile file) async {
    try {
      _isLoading = true;
      notifyListeners();
      
      final url = await _firebase.uploadProfilePhoto(file);
      _profileImageUrl = url;
      notifyListeners();
      await _syncToFirestore();
    } catch (e) {
      print('Upload error: $e');
    } finally {
      _isLoading = false;
      notifyListeners();
    }
  }
 
  void resetLocalState() {
    _stopTimer();
    _setupCompleted = false;
    _userName = 'User';
    _profileImageUrl = null;
    _lastAlertMessage = null;
    _logs.clear();
    notifyListeners();
  }

  Future<void> toggleSlotLed(int slotNumber) async {
    final index = _slots.indexWhere((s) => s.slotNumber == slotNumber);
    if (index == -1) return;

    final nextState = !_slots[index].isLedOn;
    _slots[index] = _slots[index].copyWith(isLedOn: nextState);
    notifyListeners();
    await _espService.setSlotLed(slotNumber, nextState);
  }

  Future<void> toggleBuzzer() async {
    final nextState = !_isBuzzerOn;
    _isBuzzerOn = nextState;
    notifyListeners();
    await _espService.triggerBuzzer(turnOn: nextState);
  }

  Future<void> triggerScheduledReminder(int slotNumber) async {
    final index = _slots.indexWhere((s) => s.slotNumber == slotNumber);
    if (index == -1) return;

    _isBuzzerOn = true;
    _slots[index] = _slots[index].copyWith(isLedOn: true, isDueNow: true);
    _lastAlertMessage =
        'Time to take ${_slots[index].medicineName} (Slot $slotNumber)!';

    NotificationService.show(
      id: slotNumber,
      title: 'Dose Due • Slot $slotNumber',
      body: _lastAlertMessage!,
    );
    notifyListeners();

    await _espService.setSlotLed(slotNumber, true);
    await _espService.triggerBuzzer(turnOn: true);
  }

  Future<void> markDoseTaken(int slotNumber) async {
    final index = _slots.indexWhere((s) => s.slotNumber == slotNumber);
    if (index == -1) return;

    _dueStartTime.remove(slotNumber);
    final current = _slots[index];
    final newCount = current.pillCount > 0 ? current.pillCount - 1 : 0;
    final nowEmpty = newCount == 0;

    _slots[index] = current.copyWith(
      pillCount: newCount,
      isLedOn: false,
      isDueNow: false,
      isEmptyIr: nowEmpty,
    );
    _isBuzzerOn = false;

    await _saveLog(DoseLog(
      id: 'log_${DateTime.now().millisecondsSinceEpoch}',
      slotNumber: slotNumber,
      medicineName: current.medicineName,
      status: 'taken',
      timestamp: DateTime.now(),
    ));

    if (nowEmpty) {
      _lastAlertMessage =
          'Slot $slotNumber (${current.medicineName}) is now EMPTY! Refill needed.';
      await _saveLog(DoseLog(
        id: 'refill_${DateTime.now().millisecondsSinceEpoch}',
        slotNumber: slotNumber,
        medicineName: current.medicineName,
        status: 'refill_alert',
        timestamp: DateTime.now(),
      ));
      NotificationService.show(
        id: 10 + slotNumber,
        title: 'Slot $slotNumber Empty',
        body: _lastAlertMessage!,
      );
    } else {
      _lastAlertMessage = null;
    }

    notifyListeners();
    await _espService.setSlotLed(slotNumber, false);
    await _espService.triggerBuzzer(turnOn: false);
    await _syncToFirestore();
  }

  void toggleIrEmptySensor(int slotNumber) {
    final index = _slots.indexWhere((s) => s.slotNumber == slotNumber);
    if (index == -1) return;

    final current = _slots[index];
    final nextEmpty = !current.isEmptyIr;
    _slots[index] = current.copyWith(
      isEmptyIr: nextEmpty,
      pillCount: nextEmpty ? 0 : (current.pillCount == 0 ? 10 : current.pillCount),
    );

    if (nextEmpty) {
      _saveLog(DoseLog(
        id: 'ir_${DateTime.now().millisecondsSinceEpoch}',
        slotNumber: slotNumber,
        medicineName: current.medicineName,
        status: 'refill_alert',
        timestamp: DateTime.now(),
      ));
      NotificationService.show(
        id: 20 + slotNumber,
        title: 'Refill Needed • Slot $slotNumber',
        body: 'IR sensor detected ${current.medicineName} is empty.',
      );
    }
    notifyListeners();
    _syncToFirestore();
  }

  void escalateMissedDose(int slotNumber) {
    final index = _slots.indexWhere((s) => s.slotNumber == slotNumber);
    if (index == -1) return;

    final current = _slots[index];
    _slots[index] = current.copyWith(isDueNow: false, isLedOn: false);
    _isBuzzerOn = false;

    _saveLog(DoseLog(
      id: 'miss_${DateTime.now().millisecondsSinceEpoch}',
      slotNumber: slotNumber,
      medicineName: current.medicineName,
      status: 'missed',
      timestamp: DateTime.now(),
    ));

    _lastAlertMessage =
        'Escalation sent to $_caregiverName: Missed ${current.medicineName} (Slot $slotNumber).';
    NotificationService.show(
      id: 30 + slotNumber,
      title: 'Family Alert Sent',
      body: _lastAlertMessage!,
    );
    TelegramService().sendAlert(
      chatId: _caregiverTelegramId,
      text:
          '⚠️ Smart MedBox Alert!\n$_userName missed ${current.medicineName} (Slot $slotNumber) scheduled at ${current.closestScheduledTime}.',
    );
    notifyListeners();
    _espService.setSlotLed(slotNumber, false);
    _espService.triggerBuzzer(turnOn: false);
    _syncToFirestore();
  }

  void refillSlot(int slotNumber, int newPillCount) {
    final index = _slots.indexWhere((s) => s.slotNumber == slotNumber);
    if (index == -1) return;

    _slots[index] = _slots[index].copyWith(
      pillCount: newPillCount,
      isEmptyIr: newPillCount <= 0,
    );
    _lastAlertMessage = null;
    notifyListeners();
    _syncToFirestore();
  }

  void updateSlotDetails({
    required int slotNumber,
    required String medicineName,
    required int frequencyPerDay,
    required String mealInstruction,
    required List<String> scheduledTimes,
    required int pillCount,
  }) {
    final index = _slots.indexWhere((s) => s.slotNumber == slotNumber);
    if (index == -1) return;

    _slots[index] = _slots[index].copyWith(
      medicineName: medicineName,
      frequencyPerDay: frequencyPerDay,
      mealInstruction: mealInstruction,
      scheduledTimes: scheduledTimes,
      pillCount: pillCount,
      isEmptyIr: pillCount <= 0,
    );
    notifyListeners();
    _syncToFirestore();
  }

  void updateCaregiverSettings(String name, String telegramId) {
    _caregiverName = name;
    _caregiverTelegramId = telegramId;
    notifyListeners();
    _syncToFirestore();
  }

  void completeFirstTimeSetup({
    required String userName,
    required List<MedicineSlot> configuredSlots,
    required String caregiverName,
    required String caregiverContact,
  }) {
    if (userName.trim().isNotEmpty) {
      _userName = userName.trim();
    }
    for (int i = 0; i < 3 && i < configuredSlots.length; i++) {
      _slots[i] = configuredSlots[i];
    }
    _caregiverName = caregiverName;
    _caregiverTelegramId = caregiverContact;
    _setupCompleted = true;
    _startTimer();
    notifyListeners();
    _syncToFirestore();
  }

  void _startTimer() {
    _liveTimer?.cancel();
    _liveTimer = Timer.periodic(const Duration(seconds: 2), (_) async {
      await _pollHardwareSensors();
      _checkMedicationSchedule();
    });
  }

  void _stopTimer() {
    _liveTimer?.cancel();
    _liveTimer = null;
  }

  Future<void> _pollHardwareSensors() async {
    final leds = await _espService.fetchLedStates();
    if (leds != null) {
      bool ledChanged = false;
      for (int i = 0; i < 3; i++) {
        final slotNum = i + 1;
        final ledOn = (leds['slot$slotNum'] as bool?) ?? false;
        if (ledOn && !_slots[i].isLedOn) {
          _isBuzzerOn = true;
          _slots[i] = _slots[i].copyWith(isLedOn: true, isDueNow: true);
          _dueStartTime[slotNum] ??= DateTime.now();
          _lastAlertMessage =
              'Time to take ${_slots[i].medicineName} (Slot $slotNum)!';
          NotificationService.show(
            id: slotNum,
            title: 'Dose Due • Slot $slotNum',
            body: _lastAlertMessage!,
          );
          ledChanged = true;
        }
      }
      if (ledChanged) notifyListeners();
    }
    final data = await _espService.fetchLiveStatus();
    if (data == null) return;

    for (int i = 0; i < 3; i++) {
      final slotNum = i + 1;
      final lidOpen = (data['lid$slotNum'] as bool?) ?? false;
      final irEmpty = (data['ir${slotNum}_empty'] as bool?) ?? false;

      if (lidOpen && !_prevLidOpen[i]) {
        await markDoseTaken(slotNum);
      }
      _prevLidOpen[i] = lidOpen;

      final current = _slots[i];
      if (irEmpty != current.isEmptyIr) {
        _slots[i] = current.copyWith(isEmptyIr: irEmpty);
        if (irEmpty) {
          _lastAlertMessage =
              'Slot $slotNum (${current.medicineName}) IR sensor detected EMPTY!';
          NotificationService.show(
            id: 20 + slotNum,
            title: 'Refill Needed • Slot $slotNum',
            body: _lastAlertMessage!,
          );
          await _saveLog(DoseLog(
            id: 'ir_${DateTime.now().millisecondsSinceEpoch}',
            slotNumber: slotNum,
            medicineName: current.medicineName,
            status: 'refill_alert',
            timestamp: DateTime.now(),
          ));
        }
        notifyListeners();
        await _syncToFirestore();
      }
    }
  }

  void _checkMedicationSchedule() {
    if (!_setupCompleted) return;
    final now = DateTime.now();
    final nowFormatted = DateFormat('h:mm a').format(now);
    final minuteKey = DateFormat('yyyy-MM-dd HH:mm').format(now);

    if (_lastCheckedMinute != minuteKey) {
      _lastCheckedMinute = minuteKey;
      for (final slot in _slots) {
        if (!slot.needsRefill && slot.scheduledTimes.any(
          (t) => t.trim().toUpperCase() == nowFormatted.toUpperCase(),
        )) {
          _dueStartTime[slot.slotNumber] = now;
          triggerScheduledReminder(slot.slotNumber);
        }
      }
    }

    for (final slot in _slots) {
      final start = _dueStartTime[slot.slotNumber];
      if (slot.isDueNow && start != null && now.difference(start).inMinutes >= 2) {
        _dueStartTime.remove(slot.slotNumber);
        escalateMissedDose(slot.slotNumber);
      }
    }
  }

  void clearAlertBanner() {
    _lastAlertMessage = null;
    notifyListeners();
  }

  @override
  void dispose() {
   _stopTimer();
    _firestoreSub?.cancel(); // <-- Add this
    super.dispose();
  }
}