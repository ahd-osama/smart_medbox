import 'dart:convert';
import 'package:http/http.dart' as http;

class TelegramVerifyResult {
  final bool success;
  final String? chatId;
  final String message;

  const TelegramVerifyResult({
    required this.success,
    this.chatId,
    required this.message,
  });
}

class TelegramService {
  static const String botToken = String.fromEnvironment(
    '9285719486:AAHp-3EpWb31CqcXBHNUB5i1akWpoqKcwyA',
    defaultValue: '',
  );
  static const String botUsername = '@SmartMedBoxAssistantBot'; 

  static String get _baseUrl => 'https://api.telegram.org/bot$botToken';

  /// Verifies a Telegram @username or numeric Chat ID & sends a test welcome message
  Future<TelegramVerifyResult> verifyAndSendTest(String input) async {
    final clean = input.trim().replaceFirst('@', '').toLowerCase();
    if (clean.isEmpty) {
      return const TelegramVerifyResult(
        success: false,
        message: 'Please enter a Telegram @username or Chat ID.',
      );
    }

    if (botToken == 'PASTE_YOUR_BOT_TOKEN_HERE') {
      return const TelegramVerifyResult(
        success: false,
        message: 'Add your @BotFather token in telegram_service.dart first.',
      );
    }

    try {
      String? resolvedChatId;

      // Case 1: User typed a numeric Chat ID directly
      if (int.tryParse(clean) != null) {
        final chatRes = await http
            .get(Uri.parse('$_baseUrl/getChat?chat_id=$clean'))
            .timeout(const Duration(seconds: 6));
        if (chatRes.statusCode == 200) {
          resolvedChatId = clean;
        }
      } else {
        // Case 2: User typed a @username -> look through people who tapped Start on the bot
        final updatesRes = await http
            .get(Uri.parse('$_baseUrl/getUpdates'))
            .timeout(const Duration(seconds: 6));

        if (updatesRes.statusCode == 200) {
          final data = jsonDecode(updatesRes.body) as Map<String, dynamic>;
          final results = (data['result'] as List<dynamic>?) ?? [];

          for (final item in results.reversed) {
            final msg = item['message'] as Map<String, dynamic>?;
            final chat = msg?['chat'] as Map<String, dynamic>?;
            final uname = (chat?['username'] as String?)?.toLowerCase();
            if (uname == clean && chat?['id'] != null) {
              resolvedChatId = chat!['id'].toString();
              break;
            }
          }
        }
      }

      if (resolvedChatId == null) {
        return const TelegramVerifyResult(
          success: false,
          message:
              'Account not found! Make sure they opened your bot in Telegram and tapped Start first.',
        );
      }

      // Send a real verification message!
      final sent = await sendAlert(
        chatId: resolvedChatId,
        text: '✅ Smart MedBox connected! You will receive alerts if a dose is missed.',
      );

      if (!sent) {
        return const TelegramVerifyResult(
          success: false,
          message: 'Found account, but failed to send test message.',
        );
      }

      return TelegramVerifyResult(
        success: true,
        chatId: resolvedChatId,
        message: 'Verified! Test message sent to Telegram.',
      );
    } catch (_) {
      return const TelegramVerifyResult(
        success: false,
        message: 'Network error while checking Telegram.',
      );
    }
  }

  /// Sends a real Telegram message to the verified Chat ID
  Future<bool> sendAlert({required String chatId, required String text}) async {
    if (botToken == 'PASTE_YOUR_BOT_TOKEN_HERE' || chatId.trim().isEmpty) {
      return false;
    }

    try {
      final res = await http
          .post(
            Uri.parse('$_baseUrl/sendMessage'),
            headers: {'Content-Type': 'application/json'},
            body: jsonEncode({
              'chat_id': chatId.trim(),
              'text': text,
            }),
          )
          .timeout(const Duration(seconds: 6));
      return res.statusCode == 200;
    } catch (_) {
      return false;
    }
  }
}