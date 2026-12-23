import 'dart:async';
import 'package:flutter/material.dart';
import '../models/drug_info.dart';
import '../services/drug_api_service.dart';
import '../theme/app_theme.dart';

class DrugSearchField extends StatefulWidget {
  final TextEditingController controller;
  final ValueChanged<DrugInfo>? onDrugSelected;
  final String label;

  const DrugSearchField({
    super.key,
    required this.controller,
    this.onDrugSelected,
    this.label = 'Medicine Name',
  });

  @override
  State<DrugSearchField> createState() => _DrugSearchFieldState();
}

class _DrugSearchFieldState extends State<DrugSearchField> {
  final DrugApiService _api = DrugApiService();
  Timer? _debounce;

  bool _isLoading = false;
  bool _hasSearched = false;
  String? _errorMessage;
  List<DrugInfo> _results = [];

  @override
  void dispose() {
    _debounce?.cancel();
    super.dispose();
  }

  void _onChanged(String value) {
    _debounce?.cancel();
    if (value.trim().length < 2) {
      setState(() {
        _results = [];
        _hasSearched = false;
        _errorMessage = null;
      });
      return;
    }
    _debounce = Timer(const Duration(milliseconds: 500), () {
      _runSearch(value);
    });
  }

  Future<void> _runSearch(String query) async {
    if (query.trim().isEmpty) return;

    setState(() {
      _isLoading = true;
      _errorMessage = null;
      _hasSearched = true;
    });

    try {
      final list = await _api.searchDrugs(query);
      if (!mounted) return;
      setState(() {
        _results = list;
        _isLoading = false;
      });
    } on DrugApiException catch (e) {
      if (!mounted) return;
      setState(() {
        _errorMessage = e.message;
        _results = [];
        _isLoading = false;
      });
    }
  }

  @override
  Widget build(BuildContext context) {
    return Column(
      crossAxisAlignment: CrossAxisAlignment.stretch,
      children: [
        TextFormField(
          controller: widget.controller,
          onChanged: _onChanged,
          decoration: InputDecoration(
            labelText: widget.label,
            prefixIcon: const Icon(Icons.search_rounded),
            suffixIcon: _isLoading
                ? const Padding(
                    padding: EdgeInsets.all(12),
                    child: SizedBox(
                      width: 18,
                      height: 18,
                      child: CircularProgressIndicator(strokeWidth: 2),
                    ),
                  )
                : IconButton(
                    tooltip: 'Search FDA Database',
                    icon: const Icon(Icons.travel_explore_rounded, color: AppTheme.primaryTeal),
                    onPressed: () => _runSearch(widget.controller.text),
                  ),
          ),
        ),

        // Offline / Timeout Error with Retry Button
        if (_errorMessage != null)
          Container(
            margin: const EdgeInsets.only(top: 8),
            padding: const EdgeInsets.symmetric(horizontal: 12, vertical: 10),
            decoration: BoxDecoration(
              color: AppTheme.statusDanger.withValues(alpha: 0.08),
              borderRadius: BorderRadius.circular(12),
              border: Border.all(color: AppTheme.statusDanger.withValues(alpha: 0.3)),
            ),
            child: Row(
              children: [
                const Icon(Icons.wifi_off_rounded, size: 18, color: AppTheme.statusDanger),
                const SizedBox(width: 8),
                Expanded(
                  child: Text(
                    _errorMessage!,
                    style: const TextStyle(fontSize: 12, color: AppTheme.statusDanger),
                  ),
                ),
                TextButton(
                  onPressed: () => _runSearch(widget.controller.text),
                  child: const Text('Retry'),
                ),
              ],
            ),
          ),

        // Empty Search Result State
        if (!_isLoading && _errorMessage == null && _hasSearched && _results.isEmpty)
          Padding(
            padding: const EdgeInsets.only(top: 8, left: 4),
            child: Text(
              'No FDA match for "${widget.controller.text}". You can still keep this custom name.',
              style: const TextStyle(fontSize: 12, color: AppTheme.textMuted),
            ),
          ),

        // Live API Dropdown Results
        if (_results.isNotEmpty)
          Container(
            margin: const EdgeInsets.only(top: 6),
            constraints: const BoxConstraints(maxHeight: 200),
            decoration: BoxDecoration(
              color: AppTheme.surfaceWhite,
              borderRadius: BorderRadius.circular(12),
              border: Border.all(color: AppTheme.borderLight),
              boxShadow: [
                BoxShadow(
                  color: Colors.black.withValues(alpha: 0.06),
                  blurRadius: 8,
                  offset: const Offset(0, 4),
                ),
              ],
            ),
            child: ListView.separated(
              shrinkWrap: true,
              itemCount: _results.length,
              separatorBuilder: (_, __) => const Divider(height: 1),
              itemBuilder: (ctx, i) {
                final drug = _results[i];
                return ListTile(
                  dense: true,
                  leading: Transform.rotate(
      angle: -0.78,
      child: Container(
        width: 22,
        height: 11,
        decoration: BoxDecoration(
          borderRadius: BorderRadius.circular(11),
          border: Border.all(color: AppTheme.primaryTeal, width: 1.8),
        ),
        child: Row(
          children: [
            Expanded(
              child: Container(
                decoration: BoxDecoration(
                  color: AppTheme.primaryTeal,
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
    ),
                  title: Text(
                    drug.displayName,
                    style: const TextStyle(fontWeight: FontWeight.w600),
                  ),
                  subtitle: drug.genericName.isNotEmpty
                      ? Text(drug.genericName, maxLines: 1, overflow: TextOverflow.ellipsis)
                      : null,
                  onTap: () {
                    widget.controller.text = drug.displayName;
                    setState(() {
                      _results = [];
                      _hasSearched = false;
                    });
                    widget.onDrugSelected?.call(drug);
                  },
                );
              },
            ),
          ),
      ],
    );
  }
}