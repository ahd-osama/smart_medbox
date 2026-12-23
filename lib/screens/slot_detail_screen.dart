import 'package:flutter/material.dart';
import 'package:provider/provider.dart';
import '../models/drug_info.dart';
import '../models/medicine_slot.dart';
import '../providers/medbox_provider.dart';
import '../theme/app_theme.dart';
import '../widgets/drug_search_field.dart';

class SlotDetailScreen extends StatefulWidget {
  final int slotNumber;
  const SlotDetailScreen({super.key, required this.slotNumber});

  @override
  State<SlotDetailScreen> createState() => _SlotDetailScreenState();
}

class _SlotDetailScreenState extends State<SlotDetailScreen> {
  late TextEditingController _nameCtrl;
  late TextEditingController _pillCountCtrl;
  late int _frequencyPerDay;
  late String _mealInstruction;
  late List<String> _scheduledTimes;
  DrugInfo? _selectedDrugInfo;

  final List<String> _mealOptions = const [
    'Before Meal',
    'After Meal',
    'Anytime',
  ];

  @override
  void initState() {
    super.initState();
    final slot = context
        .read<MedBoxProvider>()
        .slots
        .firstWhere((s) => s.slotNumber == widget.slotNumber);
    _nameCtrl = TextEditingController(text: slot.medicineName);
    _pillCountCtrl = TextEditingController(text: '${slot.pillCount}');
    _frequencyPerDay = slot.frequencyPerDay;
    _mealInstruction = slot.mealInstruction;
    _scheduledTimes = List<String>.from(slot.scheduledTimes);
    _syncTimesCount(_frequencyPerDay);
  }

  void _syncTimesCount(int count) {
    const defaults = ['08:00 AM', '02:00 PM', '09:00 PM'];
    while (_scheduledTimes.length < count) {
      _scheduledTimes.add(defaults[_scheduledTimes.length]);
    }
    if (_scheduledTimes.length > count) {
      _scheduledTimes = _scheduledTimes.sublist(0, count);
    }
  }

  @override
  void dispose() {
    _nameCtrl.dispose();
    _pillCountCtrl.dispose();
    super.dispose();
  }

  Future<void> _pickTimeAt(int index) async {
    final picked = await showTimePicker(
      context: context,
      initialTime: TimeOfDay(hour: index == 0 ? 8 : (index == 1 ? 14 : 21), minute: 0),
    );
    if (picked != null && mounted) {
      setState(() {
        _scheduledTimes[index] = picked.format(context);
      });
    }
  }

  void _saveChanges() {
    final provider = context.read<MedBoxProvider>();
    provider.updateSlotDetails(
      slotNumber: widget.slotNumber,
      medicineName: _nameCtrl.text.trim().isEmpty ? 'Medicine' : _nameCtrl.text.trim(),
      frequencyPerDay: _frequencyPerDay,
      mealInstruction: _mealInstruction,
      scheduledTimes: _scheduledTimes,
      pillCount: int.tryParse(_pillCountCtrl.text) ?? 0,
    );
    Navigator.pop(context);
    ScaffoldMessenger.of(context).showSnackBar(
      SnackBar(content: Text('Slot ${widget.slotNumber} updated')),
    );
  }

  @override
  Widget build(BuildContext context) {
    final provider = context.watch<MedBoxProvider>();
    final MedicineSlot slot = provider.slots.firstWhere(
      (s) => s.slotNumber == widget.slotNumber,
    );

    final currentPillCount = int.tryParse(_pillCountCtrl.text) ?? slot.pillCount;
    final pillNum = int.tryParse(_pillCountCtrl.text.trim()) ?? 0;
    final bool isEmpty = pillNum <= 0;

    return Scaffold(
      appBar: AppBar(title: Text('Slot ${widget.slotNumber} Settings')),
      body: SingleChildScrollView(
        padding: const EdgeInsets.all(20),
        child: Column(
          crossAxisAlignment: CrossAxisAlignment.stretch,
          children: [
            // Empty Warning Banner
            if (isEmpty)
              Container(
                margin: const EdgeInsets.only(bottom: 14),
                padding: const EdgeInsets.symmetric(horizontal: 16, vertical: 12),
                decoration: BoxDecoration(
                  color: AppTheme.statusDanger.withValues(alpha: 0.1),
                  borderRadius: BorderRadius.circular(14),
                  border: Border.all(color: AppTheme.statusDanger.withValues(alpha: 0.3)),
                ),
                child: const Row(
                  children: [
                    Icon(Icons.warning_amber_rounded, color: AppTheme.statusDanger),
                    SizedBox(width: 10),
                    Expanded(
                      child: Text(
                        'Compartment is EMPTY. Alarms are paused. Refill pills below to unlock settings.',
                        style: TextStyle(
                          fontSize: 13,
                          fontWeight: FontWeight.w600,
                          color: AppTheme.statusDanger,
                        ),
                      ),
                    ),
                  ],
                ),
              ),

            // Medicine & Dosage Card
            Card(
              child: Padding(
                padding: const EdgeInsets.all(18),
                child: Column(
                  crossAxisAlignment: CrossAxisAlignment.start,
                  children: [
                    IgnorePointer(
                      ignoring: isEmpty,
                      child: Opacity(
                        opacity: isEmpty ? 0.45 : 1.0,
                        child: Column(
                          crossAxisAlignment: CrossAxisAlignment.start,
                          children: [
                            const Text(
                              'Medicine',
                              style: TextStyle(
                                fontSize: 16,
                                fontWeight: FontWeight.bold,
                                color: AppTheme.textDark,
                              ),
                            ),
                            const SizedBox(height: 12),
                            DrugSearchField(
                              controller: _nameCtrl,
                              onDrugSelected: (drug) {
                                setState(() => _selectedDrugInfo = drug);
                              },
                            ),
                            const SizedBox(height: 20),
                            const Text(
                              'Doses per day',
                              style: TextStyle(fontSize: 14, fontWeight: FontWeight.w600),
                            ),
                            const SizedBox(height: 8),
                            SegmentedButton<int>(
                              segments: const [
                                ButtonSegment(value: 1, label: Text('1x / day')),
                                ButtonSegment(value: 2, label: Text('2x / day')),
                                ButtonSegment(value: 3, label: Text('3x / day')),
                              ],
                              selected: {_frequencyPerDay},
                              onSelectionChanged: (val) {
                                setState(() {
                                  _frequencyPerDay = val.first;
                                  _syncTimesCount(_frequencyPerDay);
                                });
                              },
                            ),
                            const SizedBox(height: 18),
                            const Text(
                              'Meal Timing',
                              style: TextStyle(fontSize: 14, fontWeight: FontWeight.w600),
                            ),
                            const SizedBox(height: 8),
                            Wrap(
                              spacing: 8,
                              runSpacing: 8,
                              children: _mealOptions.map((option) {
                                final selected = _mealInstruction == option;
                                return ChoiceChip(
                                  label: Text(option),
                                  selected: selected,
                                  selectedColor: AppTheme.primaryTeal.withValues(alpha: 0.16),
                                  labelStyle: TextStyle(
                                    color: selected ? AppTheme.primaryTeal : AppTheme.textDark,
                                    fontWeight: selected ? FontWeight.w600 : FontWeight.normal,
                                  ),
                                  onSelected: (_) => setState(() => _mealInstruction = option),
                                );
                              }).toList(),
                            ),
                            const SizedBox(height: 18),
                            const Text(
                              'Dose Times',
                              style: TextStyle(fontSize: 14, fontWeight: FontWeight.w600),
                            ),
                            const SizedBox(height: 12),
                            ...List.generate(_frequencyPerDay, (index) {
                              return Padding(
                                padding: const EdgeInsets.only(bottom: 14),
                                child: InkWell(
                                  onTap: () => _pickTimeAt(index),
                                  borderRadius: BorderRadius.circular(12),
                                  child: InputDecorator(
                                    decoration: InputDecoration(
                                      labelText: 'Dose ${index + 1} Time',
                                      prefixIcon: const Icon(Icons.schedule_rounded),
                                    ),
                                    child: Row(
                                      mainAxisAlignment: MainAxisAlignment.spaceBetween,
                                      children: [
                                        Text(
                                          _scheduledTimes[index],
                                          style: const TextStyle(
                                            fontSize: 15,
                                            fontWeight: FontWeight.w600,
                                          ),
                                        ),
                                        const Text(
                                          'Edit',
                                          style: TextStyle(
                                            color: AppTheme.primaryTeal,
                                            fontWeight: FontWeight.w600,
                                          ),
                                        ),
                                      ],
                                    ),
                                  ),
                                ),
                              );
                            }),
                          ],
                        ),
                      ),
                    ),

                    const SizedBox(height: 16),
                    const Text(
                      'Stock',
                      style: TextStyle(fontSize: 14, fontWeight: FontWeight.w700),
                    ),
                    const SizedBox(height: 8),

                    // Pill count & Refill ALWAYS active so the user can refill!
                    IntrinsicHeight(
                      child: Row(
                        crossAxisAlignment: CrossAxisAlignment.stretch,
                        children: [
                          Expanded(
                            child: TextFormField(
                              controller: _pillCountCtrl,
                              keyboardType: TextInputType.number,
                              onChanged: (val) {
                                setState(() {});
                              },
                              decoration: const InputDecoration(
                                labelText: 'Pills Inside Slot',
                                prefixIcon: Icon(Icons.numbers_rounded),
                              ),
                            ),
                          ),
                          const SizedBox(width: 10),
                          OutlinedButton.icon(
                            style: OutlinedButton.styleFrom(
                              padding: const EdgeInsets.symmetric(horizontal: 16),
                              shape: RoundedRectangleBorder(
                                borderRadius: BorderRadius.circular(12),
                              ),
                              side: const BorderSide(color: AppTheme.borderLight),
                            ),
                            onPressed: () {
                              final current = int.tryParse(_pillCountCtrl.text.trim()) ?? 0;
                              setState(() {
                                _pillCountCtrl.text = '${current + 10}'; // Unlocks instantly!
                              });
                            },
                            icon: const Icon(Icons.add),
                            label: const Text('+10 Refill'),
                          ),
                        ],
                      ),
                    ),
                  ],
                ),
              ),
            ),

            if (_selectedDrugInfo != null &&
                (_selectedDrugInfo!.purpose.isNotEmpty ||
                    _selectedDrugInfo!.warnings.isNotEmpty)) ...[
              const SizedBox(height: 14),
              Card(
                child: Padding(
                  padding: const EdgeInsets.all(16),
                  child: Column(
                    crossAxisAlignment: CrossAxisAlignment.start,
                    children: [
                      const Row(
                        children: [
                          Icon(Icons.verified_outlined, size: 18, color: AppTheme.primaryTeal),
                          SizedBox(width: 6),
                          Text(
                            'FDA Drug Information & Warnings',
                            style: TextStyle(fontWeight: FontWeight.bold),
                          ),
                        ],
                      ),
                      if (_selectedDrugInfo!.purpose.isNotEmpty) ...[
                        const SizedBox(height: 8),
                        Text(
                          'Purpose: ${_selectedDrugInfo!.purpose}',
                          style: const TextStyle(fontSize: 12, color: AppTheme.textDark),
                        ),
                      ],
                      if (_selectedDrugInfo!.warnings.isNotEmpty) ...[
                        const SizedBox(height: 8),
                        Text(
                          'Warnings: ${_selectedDrugInfo!.warnings}',
                          style: const TextStyle(fontSize: 12, color: AppTheme.textMuted),
                        ),
                      ],
                    ],
                  ),
                ),
              ),
            ],

            const SizedBox(height: 18),
            ElevatedButton(
              onPressed: _saveChanges,
              child: const Text('Save Slot Changes'),
            ),
            const SizedBox(height: 20),

            // Simulation tools locked when empty
            IgnorePointer(
              ignoring: isEmpty,
              child: Opacity(
                opacity: isEmpty ? 0.45 : 1.0,
                child: Card(
                  child: ExpansionTile(
                    title: const Text(
                      'Hardware Test Tools (Simulation)',
                      style: TextStyle(fontSize: 14, fontWeight: FontWeight.w600),
                    ),
                    subtitle: Text(
                      slot.isEmptyIr ? 'IR Sensor: Empty' : 'IR Sensor: Pills Detected',
                      style: const TextStyle(fontSize: 12, color: AppTheme.textMuted),
                    ),
                    children: [
                      ListTile(
                        leading: const Icon(Icons.sensor_door_outlined, color: AppTheme.primaryTeal),
                        title: const Text('Simulate Lid Open (Auto-Decrement)'),
                        onTap: () async {
                          await provider.markDoseTaken(widget.slotNumber);
                          if (!mounted) return;
                          setState(() {
                            _pillCountCtrl.text =
                                '${provider.slots.firstWhere((s) => s.slotNumber == widget.slotNumber).pillCount}';
                          });
                        },
                      ),
                      ListTile(
                        leading: const Icon(Icons.alarm_rounded, color: AppTheme.primaryTeal),
                        title: const Text('Simulate Dose Alarm (LED + Buzzer)'),
                        onTap: () => provider.triggerScheduledReminder(widget.slotNumber),
                      ),
                      ListTile(
                        leading: const Icon(Icons.sensors_rounded, color: AppTheme.statusWarning),
                        title: const Text('Toggle IR Empty Sensor (TCRT5000)'),
                        onTap: () {
                          provider.toggleIrEmptySensor(widget.slotNumber);
                          setState(() {
                            _pillCountCtrl.text =
                                '${provider.slots.firstWhere((s) => s.slotNumber == widget.slotNumber).pillCount}';
                          });
                        },
                      ),
                      ListTile(
                        leading: const Icon(Icons.notification_important_outlined,
                            color: AppTheme.statusDanger),
                        title: const Text('Simulate Missed → Alert Family Contact'),
                        onTap: () => provider.escalateMissedDose(widget.slotNumber),
                      ),
                    ],
                  ),
                ),
              ),
            ),
          ],
        ),
      ),
    );
  }
}