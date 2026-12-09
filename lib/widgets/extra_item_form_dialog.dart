import 'package:flutter/material.dart';
import 'package:flutter/services.dart';

import '../app_state.dart';

/// Opens a modal dialog for adding or editing a [BookingExtraItem]
/// (`Content | Rate | Quantity` with live computed total).
Future<BookingExtraItem?> showExtraItemFormDialog(
  BuildContext context, {
  BookingExtraItem? existing,
}) {
  return showDialog<BookingExtraItem>(
    context: context,
    builder: (_) => _ExtraItemFormDialog(existing: existing),
  );
}

class _ExtraItemFormDialog extends StatefulWidget {
  const _ExtraItemFormDialog({this.existing});

  final BookingExtraItem? existing;

  @override
  State<_ExtraItemFormDialog> createState() => _ExtraItemFormDialogState();
}

class _ExtraItemFormDialogState extends State<_ExtraItemFormDialog> {
  final _formKey = GlobalKey<FormState>();

  late final TextEditingController _contentCtrl;
  late final TextEditingController _rateCtrl;
  late final TextEditingController _qtyCtrl;
  String? _selectedServiceId;

  @override
  void initState() {
    super.initState();
    final existing = widget.existing;
    _contentCtrl = TextEditingController(text: existing?.content ?? '');
    _rateCtrl = TextEditingController(
      text: existing != null ? existing.rate.toStringAsFixed(0) : '',
    );
    _qtyCtrl = TextEditingController(
      text: existing != null ? existing.quantityDisplay : '1',
    );
  }

  @override
  void dispose() {
    _contentCtrl.dispose();
    _rateCtrl.dispose();
    _qtyCtrl.dispose();
    super.dispose();
  }

  @override
  Widget build(BuildContext context) {
    final state = AppScope.of(context);
    final strings = state.strings;
    final theme = Theme.of(context);
    final existing = widget.existing;
    final activeServices = state.services.where((s) => s.isActive).toList();
    final dropdownValue =
        activeServices.any((s) => s.id == _selectedServiceId)
            ? _selectedServiceId
            : null;

    final rate = double.tryParse(_rateCtrl.text.trim()) ?? 0.0;
    final qty = double.tryParse(_qtyCtrl.text.trim()) ?? 0.0;
    final lineTotal = (rate > 0 && qty > 0) ? rate * qty : 0.0;

    return AlertDialog(
      title: Text(
        existing == null ? strings.addExtraItem : strings.editExtraItem,
      ),
      content: Form(
        key: _formKey,
        child: SingleChildScrollView(
          child: Column(
            mainAxisSize: MainAxisSize.min,
            crossAxisAlignment: CrossAxisAlignment.stretch,
            children: [
              if (activeServices.isNotEmpty) ...[
                DropdownButtonFormField<String?>(
                  initialValue: dropdownValue,
                  isExpanded: true,
                  decoration: InputDecoration(
                    labelText: strings.selectFromServicesLabel,
                    prefixIcon: const Icon(Icons.room_service_outlined),
                  ),
                  items: [
                    DropdownMenuItem<String?>(
                      value: null,
                      child: Text(
                        strings.customItemOptionLabel,
                        overflow: TextOverflow.ellipsis,
                      ),
                    ),
                    ...activeServices.map(
                      (srv) => DropdownMenuItem<String?>(
                        value: srv.id,
                        child: Text(
                          srv.price > 0
                              ? '${srv.localizedName(state.locale)} (${strings.formatCurrency(srv.price)})'
                              : srv.localizedName(state.locale),
                          overflow: TextOverflow.ellipsis,
                        ),
                      ),
                    ),
                  ],
                  onChanged: (selectedId) {
                    setState(() {
                      _selectedServiceId = selectedId;
                      if (selectedId != null) {
                        final srv = activeServices.firstWhere(
                          (s) => s.id == selectedId,
                        );
                        _contentCtrl.text = srv.localizedName(state.locale);
                        if (srv.price > 0) {
                          _rateCtrl.text = srv.price.toStringAsFixed(0);
                        }
                      }
                    });
                  },
                ),
                const SizedBox(height: 12),
              ],
              TextFormField(
                controller: _contentCtrl,
                textCapitalization: TextCapitalization.words,
                decoration: InputDecoration(
                  labelText: strings.itemContentLabel,
                  hintText: strings.itemContentHint,
                  prefixIcon: const Icon(Icons.inventory_2_outlined),
                ),
                validator: (v) => (v == null || v.trim().isEmpty)
                    ? strings.errorRequired
                    : null,
              ),
              const SizedBox(height: 12),
              Row(
                children: [
                  Expanded(
                    child: TextFormField(
                      controller: _rateCtrl,
                      keyboardType: const TextInputType.numberWithOptions(
                        decimal: true,
                      ),
                      inputFormatters: [
                        FilteringTextInputFormatter.allow(RegExp(r'[0-9.]')),
                      ],
                      decoration: InputDecoration(
                        labelText: strings.itemRateLabel,
                        prefixText: '₹ ',
                      ),
                      onChanged: (_) => setState(() {}),
                      validator: (v) {
                        final val = double.tryParse(v?.trim() ?? '');
                        if (val == null || val <= 0) {
                          return strings.errorInvalidAmount;
                        }
                        return null;
                      },
                    ),
                  ),
                  const SizedBox(width: 10),
                  Expanded(
                    child: TextFormField(
                      controller: _qtyCtrl,
                      keyboardType: const TextInputType.numberWithOptions(
                        decimal: true,
                      ),
                      inputFormatters: [
                        FilteringTextInputFormatter.allow(RegExp(r'[0-9.]')),
                      ],
                      decoration: InputDecoration(
                        labelText: strings.itemQtyLabel,
                      ),
                      onChanged: (_) => setState(() {}),
                      validator: (v) {
                        final val = double.tryParse(v?.trim() ?? '');
                        if (val == null || val <= 0) {
                          return strings.errorInvalidAmount;
                        }
                        return null;
                      },
                    ),
                  ),
                ],
              ),
              const SizedBox(height: 14),
              Container(
                padding: const EdgeInsets.symmetric(
                  horizontal: 12,
                  vertical: 10,
                ),
                decoration: BoxDecoration(
                  color: theme.colorScheme.primaryContainer.withAlpha(90),
                  borderRadius: BorderRadius.circular(10),
                ),
                child: Row(
                  mainAxisAlignment: MainAxisAlignment.spaceBetween,
                  children: [
                    Text(
                      strings.itemTotalLabel,
                      style: const TextStyle(fontWeight: FontWeight.w600),
                    ),
                    Text(
                      strings.formatCurrency(lineTotal),
                      style: TextStyle(
                        fontWeight: FontWeight.w800,
                        fontSize: 16,
                        color: theme.colorScheme.primary,
                      ),
                    ),
                  ],
                ),
              ),
            ],
          ),
        ),
      ),
      actions: [
        TextButton(
          onPressed: () => Navigator.of(context).pop(),
          child: Text(strings.cancel),
        ),
        FilledButton(
          onPressed: () {
            if (!_formKey.currentState!.validate()) return;
            Navigator.of(context).pop(
              BookingExtraItem(
                id: existing?.id ??
                    'itm_${DateTime.now().microsecondsSinceEpoch}',
                content: _contentCtrl.text.trim(),
                rate: double.parse(_rateCtrl.text.trim()),
                quantity: double.parse(_qtyCtrl.text.trim()),
              ),
            );
          },
          child: Text(strings.save),
        ),
      ],
    );
  }
}
