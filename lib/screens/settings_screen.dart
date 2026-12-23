import 'package:flutter/material.dart';
import 'package:provider/provider.dart';
import '../providers/medbox_provider.dart';
import '../services/firebase_service.dart';
import '../services/telegram_service.dart';
import '../theme/app_theme.dart';
import 'login_screen.dart';
import 'package:image_picker/image_picker.dart';
import 'dart:convert';

class SettingsScreen extends StatefulWidget {
  const SettingsScreen({super.key});

  @override
  State<SettingsScreen> createState() => _SettingsScreenState();
}

class _SettingsScreenState extends State<SettingsScreen> {
  late TextEditingController _familyNameCtrl;
  late TextEditingController _familyContactCtrl;
  bool _isVerifying = false;

  @override
  void initState() {
    super.initState();
    final p = context.read<MedBoxProvider>();
    _familyNameCtrl = TextEditingController(text: p.caregiverName);
    _familyContactCtrl = TextEditingController(text: p.caregiverTelegramId);
  }

  @override
  void dispose() {
    _familyNameCtrl.dispose();
    _familyContactCtrl.dispose();
    super.dispose();
  }

  @override
  Widget build(BuildContext context) {
    final provider = context.watch<MedBoxProvider>();
    print('DEBUG UI - current profileImageUrl: ${provider.profileImageUrl}');  

    return Scaffold(
      appBar: AppBar(title: const Text('Settings')),
      body: ListView(
        padding: const EdgeInsets.all(20),
        children: [
          // User Profile Card
          Card(
            child: Padding(
              padding: const EdgeInsets.symmetric(horizontal: 16, vertical: 12),
              child: Row(
                children: [
                  GestureDetector(
                    onTap: () async {
                      final picker = ImagePicker();
                      final image = await picker.pickImage(
                        source: ImageSource.gallery,
                        maxWidth: 400,
                        imageQuality: 75,
                      );
                      if (image != null && context.mounted) {
                        await provider.uploadProfilePhoto(image);
                        if (!context.mounted) return;
                        ScaffoldMessenger.of(context).showSnackBar(
                          const SnackBar(
                            content: Text('Profile photo updated successfully!'),
                            backgroundColor: AppTheme.statusSuccess,
                          ),
                        );
                      }
                    },
                    child: Stack(
                      children: [
                        CircleAvatar(
                            radius: 28,
                            backgroundColor: AppTheme.primaryTeal.withValues(alpha: 0.14),
                            backgroundImage: _getAvatarProvider(provider.profileImageUrl),
                            child: provider.profileImageUrl == null || provider.profileImageUrl!.isEmpty
                                ? const Icon(Icons.person_rounded, size: 30, color: AppTheme.primaryTeal)
                                : null,
                          ),
                        Positioned(
                          bottom: 0,
                          right: 0,
                          child: Container(
                            padding: const EdgeInsets.all(4),
                            decoration: const BoxDecoration(
                              color: AppTheme.primaryTeal,
                              shape: BoxShape.circle,
                            ),
                            child: const Icon(Icons.camera_alt_rounded, size: 10, color: Colors.white),
                          ),
                        ),
                      ],
                    ),
                  ),
                  const SizedBox(width: 16),
                  Expanded(
                    child: Column(
                      crossAxisAlignment: CrossAxisAlignment.start,
                      children: [
                        Text(
                          provider.userName,
                          style: const TextStyle(fontWeight: FontWeight.bold, fontSize: 16),
                        ),
                        const SizedBox(height: 2),
                        Text(
                          FirebaseService().currentUser?.email ?? 'Signed in',
                          style: const TextStyle(fontSize: 12, color: AppTheme.textMuted),
                          overflow: TextOverflow.ellipsis,
                        ),
                      ],
                    ),
                  ),
                  TextButton(
                    onPressed: () async {
                      await FirebaseService().signOut();
                      provider.resetLocalState();
                      if (!context.mounted) return;
                      Navigator.of(context).pushAndRemoveUntil(
                        MaterialPageRoute(builder: (_) => const LoginScreen()),
                        (_) => false,
                      );
                    },
                    child: const Text('Sign Out', style: TextStyle(color: AppTheme.statusDanger)),
                  ),
                ],
              ),
            ),
          ),
          const SizedBox(height: 16),

          // Family Contact Card (Verifies Telegram before saving)
          Card(
            child: Padding(
              padding: const EdgeInsets.all(18),
              child: Column(
                crossAxisAlignment: CrossAxisAlignment.stretch,
                children: [
                  const Text(
                    'Family Contact (Telegram Alert)',
                    style: TextStyle(fontSize: 16, fontWeight: FontWeight.bold),
                  ),
                  const SizedBox(height: 14),
                  TextField(
                    controller: _familyNameCtrl,
                    decoration: const InputDecoration(
                      labelText: 'Contact Name',
                      prefixIcon: Icon(Icons.family_restroom_rounded),
                    ),
                  ),
                  const SizedBox(height: 12),
                  TextField(
                    controller: _familyContactCtrl,
                    decoration: const InputDecoration(
                      labelText: 'Telegram @username or Chat ID',
                      hintText: 'e.g., @username (tap Start on bot first)',
                      prefixIcon: Icon(Icons.send_rounded),
                    ),
                  ),
                  const SizedBox(height: 14),
                  ElevatedButton(
                    onPressed: _isVerifying
                        ? null
                        : () async {
                            if (_familyNameCtrl.text.trim().isEmpty) {
                              ScaffoldMessenger.of(context).showSnackBar(
                                const SnackBar(content: Text('Please enter a contact name')),
                              );
                              return;
                            }
                            setState(() => _isVerifying = true);
                            final res = await TelegramService()
                                .verifyAndSendTest(_familyContactCtrl.text);
                            if (!mounted) return;
                            setState(() => _isVerifying = false);

                            if (res.success && res.chatId != null) {
                              provider.updateCaregiverSettings(
                                _familyNameCtrl.text.trim(),
                                res.chatId!,
                              );
                              _familyContactCtrl.text = res.chatId!;
                            }

                            ScaffoldMessenger.of(context).showSnackBar(
                              SnackBar(
                                content: Text(res.message),
                                backgroundColor: res.success
                                    ? AppTheme.statusSuccess
                                    : AppTheme.statusDanger,
                              ),
                            );
                          },
                    child: Text(
                      _isVerifying
                          ? 'Verifying Telegram...'
                          : 'Verify & Save Family Contact',
                    ),
                  ),
                ],
              ),
            ),
          ),
          const SizedBox(height: 16),

          // Centralized Cloud Bridge Card (No IP needed!)
          Card(
            child: Padding(
              padding: const EdgeInsets.all(18),
              child: Column(
                crossAxisAlignment: CrossAxisAlignment.stretch,
                children: [
                  Row(
                    children: [
                      const Expanded(
                        child: Text(
                          'Medicine Box Cloud Sync',
                          style: TextStyle(fontSize: 16, fontWeight: FontWeight.bold),
                        ),
                      ),
                      Text(
                        provider.isConnected ? 'Synced' : 'Offline',
                        style: TextStyle(
                          fontSize: 12,
                          fontWeight: FontWeight.w700,
                          color: provider.isConnected
                              ? AppTheme.statusSuccess
                              : AppTheme.statusDanger,
                        ),
                      ),
                    ],
                  ),
                  const SizedBox(height: 8),
                  const Text(
                    'Your ESP32 box and app sync automatically through Firebase Realtime Database from any Wi-Fi.',
                    style: TextStyle(fontSize: 13, color: AppTheme.textMuted),
                  ),
                  const SizedBox(height: 14),
                  OutlinedButton.icon(
                    onPressed: provider.isLoading
                        ? null
                        : () async {
                            final ok = await provider.checkCloudBridge();
                            if (!mounted) return;
                            ScaffoldMessenger.of(context).showSnackBar(
                              SnackBar(
                                content: Text(ok
                                    ? 'Cloud bridge is online!'
                                    : 'Could not reach Firebase Realtime Database.'),
                                backgroundColor: ok
                                    ? AppTheme.statusSuccess
                                    : AppTheme.statusDanger,
                              ),
                            );
                          },
                    icon: const Icon(Icons.cloud_done_outlined),
                    label: Text(
                      provider.isLoading ? 'Checking...' : 'Test Cloud Connection',
                    ),
                  ),
                ],
              ),
            ),
          ),
        ],
      ),
    );
  }
}

 ImageProvider? _getAvatarProvider(String? urlOrBase64) {
  if (urlOrBase64 == null || urlOrBase64.isEmpty) return null;
  if (urlOrBase64.startsWith('data:image')) {
    try {
      final commaIndex = urlOrBase64.indexOf(',');
      if (commaIndex != -1) {
        final bytes = base64Decode(urlOrBase64.substring(commaIndex + 1));
        return MemoryImage(bytes);
      }
    } catch (_) {}
  }
  return NetworkImage(urlOrBase64);
}