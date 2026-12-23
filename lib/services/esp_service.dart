import 'dart:convert';
import 'package:http/http.dart' as http;
import 'package:intl/intl.dart';
import '../models/medicine_slot.dart';

class EspService {
  static const String rtdbBaseUrl =
      'https://smart-medbox-1549b-default-rtdb.europe-west1.firebasedatabase.app';

  // Kept temporarily so existing files don't break before Step 3
  String espIp = '';
  bool isMockMode = false;

  /// Check if Firebase Realtime Database bridge is reachable
  Future<bool> testConnection() async {
    try {
      final response = await http
          .get(Uri.parse('$rtdbBaseUrl/medbox.json'))
          .timeout(const Duration(seconds: 5));
      return response.statusCode == 200;
    } catch (_) {
      return false;
    }
  }

  /// Write slot LED state (1-3) to Realtime Database for ESP32 to read
  Future<bool> setSlotLed(int slotNumber, bool turnOn) async {
    try {
      final response = await http
          .patch(
            Uri.parse('$rtdbBaseUrl/medbox/leds.json'),
            headers: {'Content-Type': 'application/json'},
            body: jsonEncode({'slot$slotNumber': turnOn}),
          )
          .timeout(const Duration(seconds: 5));
      return response.statusCode == 200;
    } catch (_) {
      return false;
    }
  }

  /// Write buzzer state to Realtime Database for ESP32 to read
  Future<bool> triggerBuzzer({bool turnOn = true}) async {
    try {
      final response = await http
          .patch(
            Uri.parse('$rtdbBaseUrl/medbox.json'),
            headers: {'Content-Type': 'application/json'},
            body: jsonEncode({'buzzer': turnOn}),
          )
          .timeout(const Duration(seconds: 5));
      return response.statusCode == 200;
    } catch (_) {
      return false;
    }
  }

  /// Read ESP32's lid switches & TCRT5000 IR sensors from Realtime Database
  Future<Map<String, dynamic>?> fetchLiveStatus() async {
    try {
      final response = await http
          .get(Uri.parse('$rtdbBaseUrl/medbox/sensors.json'))
          .timeout(const Duration(seconds: 5));
      if (response.statusCode == 200 && response.body != 'null') {
        return jsonDecode(response.body) as Map<String, dynamic>;
      }
      return null;
    } catch (_) {
      return null;
    }
  }

  String _to24Hour(String raw) {
    for (final fmt in ['h:mm a', 'HH:mm']) {
      try {
        final dt = DateFormat(fmt).parse(raw.trim());
        return DateFormat('HH:mm').format(dt);
      } catch (_) {}
    }
    return raw.trim();
  }

  /// Send all 3 slots' scheduled times to Firebase so ESP32 + RTC know them
  Future<void> syncSchedules(List<MedicineSlot> slots) async {
    final Map<String, List<String>> payload = {};
    for (final slot in slots) {
      // If slot needs refill, send empty list so the RTC does not alarm!
      payload['slot${slot.slotNumber}'] = slot.needsRefill
          ? []
          : slot.scheduledTimes.map(_to24Hour).toList();
    }
    try {
      await http
          .put(
            Uri.parse('$rtdbBaseUrl/medbox/schedules.json'),
            headers: {'Content-Type': 'application/json'},
            body: jsonEncode(payload),
          )
          .timeout(const Duration(seconds: 5));
    } catch (_) {}
  }

  /// Read LED states from Firebase (in case ESP32 + RTC triggered an alarm)
  Future<Map<String, dynamic>?> fetchLedStates() async {
    try {
      final response = await http
          .get(Uri.parse('$rtdbBaseUrl/medbox/leds.json'))
          .timeout(const Duration(seconds: 5));
      if (response.statusCode == 200 && response.body != 'null') {
        return jsonDecode(response.body) as Map<String, dynamic>;
      }
      return null;
    } catch (_) {
      return null;
    }
  }
}