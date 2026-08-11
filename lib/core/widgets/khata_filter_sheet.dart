import 'package:flutter/material.dart';
import '../../../../core/constants/app_colors.dart';
import '../../../../core/widgets/custom_button.dart';
import '../../feature/khata/domain/khata_models.dart';
import '../../presentation/providers/khata_provider.dart' as provider;

/// FR-LEDGER-007 – Filter Ledger: Party Type, Direction (Credit/Debit),
/// Date Range, Amount Range. Shown as a bottom sheet so the main list
/// stays visible/scrollable underneath while filters are being set.
class KhataFilterSheet extends StatefulWidget {
  final provider.KhataFilters initialFilters;
  final void Function(provider.KhataFilters) onApply;

  const KhataFilterSheet({super.key, required this.initialFilters, required this.onApply});

  @override
  State<KhataFilterSheet> createState() => _KhataFilterSheetState();
}

class _KhataFilterSheetState extends State<KhataFilterSheet> {
  PartyType? _partyType;
  bool? _isCredit;
  DateTimeRange? _dateRange;
  final _minController = TextEditingController();
  final _maxController = TextEditingController();

  @override
  void initState() {
    super.initState();
    _partyType = widget.initialFilters.partyType;
    _isCredit = widget.initialFilters.isCredit;
    if (widget.initialFilters.dateRange != null) {
      _dateRange = DateTimeRange(
        start: widget.initialFilters.dateRange!.start,
        end: widget.initialFilters.dateRange!.end,
      );
    }
    if (widget.initialFilters.minAmount != null) {
      _minController.text = widget.initialFilters.minAmount!.toStringAsFixed(0);
    }
    if (widget.initialFilters.maxAmount != null) {
      _maxController.text = widget.initialFilters.maxAmount!.toStringAsFixed(0);
    }
  }

  @override
  Widget build(BuildContext context) {
    return SafeArea(
      child: Padding(
        padding: EdgeInsets.only(
          left: 20, right: 20, top: 20,
          bottom: MediaQuery.of(context).viewInsets.bottom + 20,
        ),
        child: Column(
          mainAxisSize: MainAxisSize.min,
          crossAxisAlignment: CrossAxisAlignment.start,
          children: [
            const Text('Filter Transactions', style: TextStyle(fontSize: 16, fontWeight: FontWeight.bold)),
            const SizedBox(height: 18),

            const Text('Party Type', style: TextStyle(fontSize: 13, fontWeight: FontWeight.w600)),
            const SizedBox(height: 8),
            Wrap(
              spacing: 8,
              children: [
                ChoiceChip(
                  label: const Text('All'),
                  selected: _partyType == null,
                  onSelected: (_) => setState(() => _partyType = null),
                ),
                ChoiceChip(
                  label: const Text('Customers'),
                  selected: _partyType == PartyType.customer,
                  onSelected: (_) => setState(() => _partyType = PartyType.customer),
                ),
                ChoiceChip(
                  label: const Text('Suppliers'),
                  selected: _partyType == PartyType.supplier,
                  onSelected: (_) => setState(() => _partyType = PartyType.supplier),
                ),
              ],
            ),
            const SizedBox(height: 16),

            const Text('Direction', style: TextStyle(fontSize: 13, fontWeight: FontWeight.w600)),
            const SizedBox(height: 8),
            Wrap(
              spacing: 8,
              children: [
                ChoiceChip(label: const Text('All'), selected: _isCredit == null, onSelected: (_) => setState(() => _isCredit = null)),
                ChoiceChip(label: const Text('Credit (money in)'), selected: _isCredit == true, onSelected: (_) => setState(() => _isCredit = true)),
                ChoiceChip(label: const Text('Debit (money out)'), selected: _isCredit == false, onSelected: (_) => setState(() => _isCredit = false)),
              ],
            ),
            const SizedBox(height: 16),

            const Text('Date Range', style: TextStyle(fontSize: 13, fontWeight: FontWeight.w600)),
            const SizedBox(height: 8),
            OutlinedButton.icon(
              onPressed: () async {
                final picked = await showDateRangePicker(
                  context: context,
                  firstDate: DateTime(2020),
                  lastDate: DateTime.now(),
                  initialDateRange: _dateRange,
                );
                if (picked != null) setState(() => _dateRange = picked);
              },
              icon: const Icon(Icons.date_range_outlined),
              label: Text(_dateRange == null
                  ? 'Select date range'
                  : '${_dateRange!.start.day}/${_dateRange!.start.month} - ${_dateRange!.end.day}/${_dateRange!.end.month}'),
              style: OutlinedButton.styleFrom(minimumSize: const Size.fromHeight(48)),
            ),
            const SizedBox(height: 16),

            const Text('Amount Range', style: TextStyle(fontSize: 13, fontWeight: FontWeight.w600)),
            const SizedBox(height: 8),
            Row(
              children: [
                Expanded(
                  child: TextField(
                    controller: _minController,
                    keyboardType: TextInputType.number,
                    decoration: InputDecoration(
                      labelText: 'Min',
                      border: OutlineInputBorder(borderRadius: BorderRadius.circular(10)),
                    ),
                  ),
                ),
                const SizedBox(width: 12),
                Expanded(
                  child: TextField(
                    controller: _maxController,
                    keyboardType: TextInputType.number,
                    decoration: InputDecoration(
                      labelText: 'Max',
                      border: OutlineInputBorder(borderRadius: BorderRadius.circular(10)),
                    ),
                  ),
                ),
              ],
            ),
            const SizedBox(height: 24),

            Row(
              children: [
                Expanded(
                  child: CustomButton(
                    label: 'Clear',
                    isOutlined: true,
                    onPressed: () {
                      widget.onApply(const provider.KhataFilters());
                      Navigator.pop(context);
                    },
                  ),
                ),
                const SizedBox(width: 12),
                Expanded(
                  child: CustomButton(
                    label: 'Apply',
                    onPressed: () {
                      widget.onApply(provider.KhataFilters(
                        partyType: _partyType,
                        isCredit: _isCredit,
                        dateRange: _dateRange == null
                            ? null
                            : provider.DateTimeRange(start: _dateRange!.start, end: _dateRange!.end),
                        minAmount: double.tryParse(_minController.text),
                        maxAmount: double.tryParse(_maxController.text),
                      ));
                      Navigator.pop(context);
                    },
                  ),
                ),
              ],
            ),
          ],
        ),
      ),
    );
  }
}