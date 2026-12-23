import 'package:flutter/material.dart';
import 'package:provider/provider.dart';
import '../models/medicine_slot.dart';
import '../providers/medbox_provider.dart';
import '../theme/app_theme.dart';
import '../widgets/drug_search_field.dart';
import 'home_shell.dart';
import '../services/telegram_service.dart';
import 'package:image_picker/image_picker.dart';

class SetupWizardScreen extends StatefulWidget {
  const SetupWizardScreen({super.key});

  @override
  State<SetupWizardScreen> createState() => _SetupWizardScreenState();
}

class _SlotDraft {
  final TextEditingController nameCtrl = TextEditingController();
  final TextEditingController pillsCtrl = TextEditingController(text: '15');
  int frequencyPerDay = 1;
  String mealInstruction = 'After Meal';
  List<String> times = ['08:00 AM'];

  void syncTimes(int count) {
    const defaults = ['08:00 AM', '02:00 PM', '09:00 PM'];
    while (times.length < count) {
      times.add(defaults[times.length]);
    }
    if (times.length > count) {
      times = times.sublist(0, count);
    }
  }

  void dispose() {
    nameCtrl.dispose();
    pillsCtrl.dispose();
  }
}

class _SetupWizardScreenState extends State<SetupWizardScreen> {
  // 0 = Welcome Intro, 1 = Name, 2 = Slot 1, 3 = Slot 2, 4 = Slot 3, 5 = Family Contact
  int _step = 0;
  bool _isVerifyingTelegram = false;
  bool _telegramVerified = false;
  String? _verifiedChatId;

  final _userNameCtrl = TextEditingController();
  final _familyNameCtrl = TextEditingController();
  final _familyContactCtrl = TextEditingController();
  final List<_SlotDraft> _drafts = [_SlotDraft(), _SlotDraft(), _SlotDraft()];
  final _mealOptions = const ['Before Meal', 'After Meal', 'Anytime'];

  @override
  void dispose() {
    _userNameCtrl.dispose();
    _familyNameCtrl.dispose();
    _familyContactCtrl.dispose();
    for (final d in _drafts) {
      d.dispose();
    }
    super.dispose();
  }

  Color _slotColor(int slotNum) {
    switch (slotNum) {
      case 1:
        return AppTheme.primaryTeal;
      case 2:
        return const Color(0xFFB45309);
      default:
        return const Color(0xFF6D28D9);
    }
  }

  Future<void> _pickTime(int slotIdx, int doseIdx) async {
    final draft = _drafts[slotIdx];
    final picked = await showTimePicker(
      context: context,
      initialTime: TimeOfDay(hour: doseIdx == 0 ? 8 : (doseIdx == 1 ? 14 : 21), minute: 0),
    );
    if (picked != null && mounted) {
      setState(() {
        draft.times[doseIdx] = picked.format(context);
      });
    }
  }

  void _nextStep() {
    if (_step == 1 && _userNameCtrl.text.trim().isEmpty) {
      ScaffoldMessenger.of(context).showSnackBar(
        const SnackBar(content: Text('Please enter your name')),
      );
      return;
    }
    if (_step < 5) {
      setState(() => _step++);
    } else {
      _finishSetup();
    }
  }

  Future<void> _finishSetup() async {
    if (_familyNameCtrl.text.trim().isEmpty || _familyContactCtrl.text.trim().isEmpty) {
        ScaffoldMessenger.of(context).showSnackBar(
          const SnackBar(content: Text('Please enter your family contact details')),
        );
        return;
      }

      if (!_telegramVerified || _verifiedChatId == null) {
        ScaffoldMessenger.of(context).showSnackBar(
          const SnackBar(
            content: Text('Please tap "Verify Telegram" first to confirm the account'),
            backgroundColor: AppTheme.statusDanger,
          ),
        );
        return;
      }
        if (_familyNameCtrl.text.trim().isEmpty || _familyContactCtrl.text.trim().isEmpty) {
          ScaffoldMessenger.of(context).showSnackBar(
            const SnackBar(content: Text('Please enter your family contact details')),
          );
          return;
        }

        final configured = List.generate(3, (i) {
          final d = _drafts[i];
          final name = d.nameCtrl.text.trim().isEmpty
              ? 'Slot ${i + 1} Medicine'
              : d.nameCtrl.text.trim();
          final pills = int.tryParse(d.pillsCtrl.text) ?? 10;
          return MedicineSlot(
            slotNumber: i + 1,
            medicineName: name,
            frequencyPerDay: d.frequencyPerDay,
            mealInstruction: d.mealInstruction,
            scheduledTimes: List<String>.from(d.times),
            pillCount: pills,
            isEmptyIr: pills <= 0,
          );
        });

        context.read<MedBoxProvider>().completeFirstTimeSetup(
              userName: _userNameCtrl.text.trim(),
              configuredSlots: configured,
              caregiverName: _familyNameCtrl.text.trim(),
              caregiverContact: _verifiedChatId!,
            );

        Navigator.of(context).pushReplacement(
          MaterialPageRoute(builder: (_) => const HomeShell()),
        );
      }

  @override
  Widget build(BuildContext context) {
    if (_step == 0) {
      return _buildWelcomeIntro();
    }

    return Scaffold(
      backgroundColor: AppTheme.background,
      body: SafeArea(
        child: Column(
          children: [
            // Top Progress Header 
            Container(
              color: AppTheme.surfaceWhite,
              padding: const EdgeInsets.fromLTRB(20, 14, 20, 18),
              child: Column(
                children: [
                  Row(
                    children: [
                      InkWell(
                        onTap: () => setState(() => _step--),
                        borderRadius: BorderRadius.circular(20),
                        child: Container(
                          width: 38,
                          height: 38,
                          decoration: const BoxDecoration(
                            color: AppTheme.background,
                            shape: BoxShape.circle,
                          ),
                          child: const Icon(Icons.chevron_left_rounded,
                              color: AppTheme.textDark),
                        ),
                      ),
                      const SizedBox(width: 12),
                      Text(
                        'Step $_step of 5',
                        style: const TextStyle(
                          fontSize: 15,
                          fontWeight: FontWeight.w700,
                          color: AppTheme.textDark,
                        ),
                      ),
                    ],
                  ),
                  const SizedBox(height: 16),
                  Row(
                    children: List.generate(5, (i) {
                      final active = (i + 1) <= _step;
                      return Expanded(
                        child: AnimatedContainer(
                          duration: const Duration(milliseconds: 250),
                          height: 4,
                          margin: EdgeInsets.only(right: i < 4 ? 6 : 0),
                          decoration: BoxDecoration(
                            color: active ? AppTheme.primaryTeal : AppTheme.borderLight,
                            borderRadius: BorderRadius.circular(4),
                          ),
                        ),
                      );
                    }),
                  ),
                ],
              ),
            ),

            // Step Content
            Expanded(
              child: SingleChildScrollView(
                padding: const EdgeInsets.all(22),
                child: _buildStepBody(),
              ),
            ),

            // Bottom Full-Width Pill Button
            Padding(
              padding: const EdgeInsets.fromLTRB(22, 8, 22, 20),
              child: SizedBox(
                width: double.infinity,
                child: ElevatedButton(
                  onPressed: _nextStep,
                  style: ElevatedButton.styleFrom(
                    padding: const EdgeInsets.symmetric(vertical: 16),
                    shape: RoundedRectangleBorder(
                      borderRadius: BorderRadius.circular(30),
                    ),
                  ),
                  child: Text(_step == 5 ? 'Finish Setup' : 'Continue'),
                ),
              ),
            ),
          ],
        ),
      ),
    );
  }

  Widget _buildWelcomeIntro() {
    return Scaffold(
      backgroundColor: AppTheme.background,
      body: SafeArea(
        child: LayoutBuilder(
          builder: (context, constraints) {
            return SingleChildScrollView(
              padding: const EdgeInsets.all(24),
              child: ConstrainedBox(
                constraints: BoxConstraints(minHeight: constraints.maxHeight - 48),
                child: IntrinsicHeight(
                  child: Column(
                    children: [
                      const Spacer(),
                      Container(
                        width: 96,
                        height: 96,
                        decoration: BoxDecoration(
                          color: AppTheme.primaryTeal.withValues(alpha: 0.1),
                          shape: BoxShape.circle,
                        ),
                        child: const Icon(
                          Icons.medication_rounded,
                          size: 46,
                          color: AppTheme.primaryTeal,
                        ),
                      ),
                      const SizedBox(height: 24),
                      const Text(
                        'Set up your MedBox',
                        textAlign: TextAlign.center,
                        style: TextStyle(
                          fontSize: 26,
                          fontWeight: FontWeight.w800,
                          color: AppTheme.textDark,
                        ),
                      ),
                      const SizedBox(height: 12),
                      const Text(
                        'Tell us what goes in each of the 3 slots.\nWe will remind you at the right time and\nalert a family member if a dose is missed.',
                        textAlign: TextAlign.center,
                        style: TextStyle(
                          fontSize: 15,
                          height: 1.5,
                          color: AppTheme.textMuted,
                        ),
                      ),
                      const SizedBox(height: 22),
                      // 3 Slot Color Dots
                      Row(
                        mainAxisAlignment: MainAxisAlignment.center,
                        children: [
                          _dot(AppTheme.primaryTeal),
                          const SizedBox(width: 8),
                          _dot(const Color(0xFFB45309)),
                          const SizedBox(width: 8),
                          _dot(const Color(0xFF6D28D9)),
                        ],
                      ),
                      const Spacer(),
                      const SizedBox(height: 24),
                      SizedBox(
                        width: double.infinity,
                        child: ElevatedButton(
                          onPressed: () => setState(() => _step = 1),
                          style: ElevatedButton.styleFrom(
                            padding: const EdgeInsets.symmetric(vertical: 16),
                            shape: RoundedRectangleBorder(
                              borderRadius: BorderRadius.circular(30),
                            ),
                          ),
                          child: const Text('Get started'),
                        ),
                      ),
                      const SizedBox(height: 10),
                    ],
                  ),
                ),
              ),
            );
          },
        ),
      ),
    );
  }

  Widget _dot(Color color) {
    return Container(
      width: 9,
      height: 9,
      decoration: BoxDecoration(color: color, shape: BoxShape.circle),
    );
  }

  Widget _buildStepBody() {
    if (_step == 1) {
      return Column(
        crossAxisAlignment: CrossAxisAlignment.center,
        children: [
          const Align(
            alignment: Alignment.centerLeft,
            child: Text(
              'What should we call you?',
              style: TextStyle(fontSize: 22, fontWeight: FontWeight.w800),
            ),
          ),
          const SizedBox(height: 6),
          const Align(
            alignment: Alignment.centerLeft,
            child: Text(
              'We will use your name and photo to personalize your daily dashboard.',
              style: TextStyle(color: AppTheme.textMuted),
            ),
          ),
          const SizedBox(height: 24),
          
          // Tappable Circular Avatar Picker
          Center(
            child: Stack(
              children: [
                FutureBuilder<XFile?>(
                  future: Future.value(null), // local state preview handled via provider/setState if needed
                  builder: (context, snapshot) {
                    final provider = context.watch<MedBoxProvider>();
                    return CircleAvatar(
                      radius: 46,
                      backgroundColor: AppTheme.primaryTeal.withValues(alpha: 0.15),
                      backgroundImage: provider.profileImageUrl != null
                          ? NetworkImage(provider.profileImageUrl!)
                          : null,
                      child: provider.profileImageUrl == null
                          ? const Icon(Icons.person_rounded, size: 48, color: AppTheme.primaryTeal)
                          : null,
                    );
                  },
                ),
                Positioned(
                  bottom: 0,
                  right: 0,
                  child: InkWell(
                    onTap: () async { // <-- Changed from onPressed to onTap
                      final picker = ImagePicker();
                      final image = await picker.pickImage(source: ImageSource.gallery);
                      if (image != null && context.mounted) {
                        await context.read<MedBoxProvider>().uploadProfilePhoto(image);
                      }
                    },
                    child: Container(
                      padding: const EdgeInsets.all(8),
                      decoration: const BoxDecoration(
                        color: AppTheme.primaryTeal,
                        shape: BoxShape.circle,
                      ),
                      child: const Icon(Icons.camera_alt_rounded, size: 16, color: Colors.white),
                    ),
                  ),
                ),
              ],
            ),
          ),
          const SizedBox(height: 24),
          Card(
            child: Padding(
              padding: const EdgeInsets.all(18),
              child: TextFormField(
                controller: _userNameCtrl,
                decoration: const InputDecoration(
                  labelText: 'Your First Name',
                  prefixIcon: Icon(Icons.person_outline_rounded),
                ),
              ),
            ),
          ),
        ],
      );
    }

    if (_step >= 2 && _step <= 4) {
      final slotIdx = _step - 2; // 0, 1, 2
      final slotNum = slotIdx + 1;
      final draft = _drafts[slotIdx];
      final accent = _slotColor(slotNum);

      return Column(
        crossAxisAlignment: CrossAxisAlignment.start,
        children: [
          Container(
            padding: const EdgeInsets.symmetric(horizontal: 12, vertical: 6),
            decoration: BoxDecoration(
              color: accent.withValues(alpha: 0.12),
              borderRadius: BorderRadius.circular(20),
            ),
            child: Text(
              'SLOT $slotNum OF 3',
              style: TextStyle(
                fontSize: 12,
                fontWeight: FontWeight.w800,
                color: accent,
              ),
            ),
          ),
          const SizedBox(height: 10),
          Text(
            'Configure Pill $slotNum',
            style: const TextStyle(fontSize: 22, fontWeight: FontWeight.w800),
          ),
          const SizedBox(height: 16),
          Card(
            child: Padding(
              padding: const EdgeInsets.all(18),
              child: Column(
                crossAxisAlignment: CrossAxisAlignment.start,
                children: [
                  DrugSearchField(
                    key: ValueKey('setup_slot_$slotNum'),
                    controller: draft.nameCtrl,
                  ),
                  const SizedBox(height: 18),
                  const Text(
                    'Doses Per Day',
                    style: TextStyle(fontSize: 14, fontWeight: FontWeight.w600),
                  ),
                  const SizedBox(height: 8),
                  Container(
                      padding: const EdgeInsets.all(4),
                      decoration: BoxDecoration(
                        color: AppTheme.background,
                        borderRadius: BorderRadius.circular(14),
                      ),
                      child: Row(
                        children: [1, 2, 3].map((count) {
                          final isSelected = draft.frequencyPerDay == count;
                          return Expanded(
                            child: GestureDetector(
                              onTap: () {
                                setState(() {
                                  draft.frequencyPerDay = count;
                                  draft.syncTimes(count);
                                });
                              },
                              child: AnimatedContainer(
                                duration: const Duration(milliseconds: 200),
                                padding: const EdgeInsets.symmetric(vertical: 11),
                                decoration: BoxDecoration(
                                  color: isSelected
                                      ? AppTheme.surfaceWhite
                                      : Colors.transparent,
                                  borderRadius: BorderRadius.circular(11),
                                  boxShadow: isSelected
                                      ? [
                                          BoxShadow(
                                            color: Colors.black.withValues(alpha: 0.06),
                                            blurRadius: 6,
                                            offset: const Offset(0, 2),
                                          ),
                                        ]
                                      : null,
                                ),
                                child: Text(
                                  '${count}x',
                                  textAlign: TextAlign.center,
                                  style: TextStyle(
                                    fontSize: 14,
                                    fontWeight:
                                        isSelected ? FontWeight.w800 : FontWeight.w600,
                                    color: isSelected ? accent : AppTheme.textMuted,
                                  ),
                                ),
                              ),
                            ),
                          );
                        }).toList(),
                      ),
                    ),
                  const SizedBox(height: 16),
                  const Text(
                    'Meal Timing',
                    style: TextStyle(fontSize: 14, fontWeight: FontWeight.w600),
                  ),
                  const SizedBox(height: 8),
                  Wrap(
                    spacing: 8,
                    runSpacing: 8,
                    children: _mealOptions.map((option) {
                      final selected = draft.mealInstruction == option;
                      return ChoiceChip(
                        label: Text(option),
                        selected: selected,
                        selectedColor: accent.withValues(alpha: 0.15),
                        onSelected: (_) =>
                            setState(() => draft.mealInstruction = option),
                      );
                    }).toList(),
                  ),
                  const SizedBox(height: 18),
                  ...List.generate(draft.frequencyPerDay, (doseIdx) {
                    return Padding(
                      padding: const EdgeInsets.only(bottom: 16),
                      child: InkWell(
                        onTap: () => _pickTime(slotIdx, doseIdx),
                        child: InputDecorator(
                          decoration: InputDecoration(
                            labelText: 'Dose ${doseIdx + 1} Time',
                            prefixIcon: const Icon(Icons.schedule_rounded),
                          ),
                          child: Text(
                            draft.times[doseIdx],
                            style: const TextStyle(fontWeight: FontWeight.w600),
                          ),
                        ),
                      ),
                    );
                  }),
                  const SizedBox(height: 5),
                  TextFormField(
                    controller: draft.pillsCtrl,
                    keyboardType: TextInputType.number,
                    decoration: const InputDecoration(
                      labelText: 'Starting Pill Count',
                      prefixIcon: Icon(Icons.numbers_rounded),
                    ),
                  ),
                ],
              ),
            ),
          ),
        ],
      );
    }

    // Step 5: Family Contact
    return Column(
      crossAxisAlignment: CrossAxisAlignment.start,
      children: [
        const Text(
          'Add a Family Contact',
          style: TextStyle(fontSize: 22, fontWeight: FontWeight.w800),
        ),
        const SizedBox(height: 6),
        const Text(
          'If a scheduled dose is missed, we will alert this person on Telegram.',
          style: TextStyle(color: AppTheme.textMuted),
        ),
        const SizedBox(height: 22),
        Card(
          child: Padding(
            padding: const EdgeInsets.all(18),
            child: Column(
              children: [
                TextFormField(
                  controller: _familyNameCtrl,
                  decoration: const InputDecoration(
                    labelText: 'Family Member / Friend Name',
                    prefixIcon: Icon(Icons.family_restroom_rounded),
                  ),
                ),
                const SizedBox(height: 14),
                TextFormField(
                  controller: _familyContactCtrl,
                  onChanged: (_) => setState(() => _telegramVerified = false),
                  decoration: const InputDecoration(
                    labelText: 'Telegram @username or Chat ID',
                    hintText: 'e.g., @username (tap Start on bot first)',
                    prefixIcon: Icon(Icons.send_rounded),
                  ),
                ),
                const SizedBox(height: 12),
                SizedBox(
                  width: double.infinity,
                  child: OutlinedButton.icon(
                    onPressed: _isVerifyingTelegram
                        ? null
                        : () async {
                            setState(() => _isVerifyingTelegram = true);
                            final res = await TelegramService()
                                .verifyAndSendTest(_familyContactCtrl.text);
                            if (!mounted) return;
                            setState(() {
                              _isVerifyingTelegram = false;
                              _telegramVerified = res.success;
                              _verifiedChatId = res.chatId;
                            });
                            ScaffoldMessenger.of(context).showSnackBar(
                              SnackBar(
                                content: Text(res.message),
                                backgroundColor: res.success
                                    ? AppTheme.statusSuccess
                                    : AppTheme.statusDanger,
                              ),
                            );
                          },
                    icon: Icon(
                      _telegramVerified ? Icons.verified_rounded : Icons.send_rounded,
                      color: _telegramVerified
                          ? AppTheme.statusSuccess
                          : AppTheme.primaryTeal,
                    ),
                    label: Text(
                      _isVerifyingTelegram
                          ? 'Checking Telegram...'
                          : (_telegramVerified
                              ? 'Telegram Verified ✓'
                              : 'Verify & Send Test Message'),
                    ),
                  ),
                ),
              ],
            ),
          ),
        ),
      ],
    );
  }
}