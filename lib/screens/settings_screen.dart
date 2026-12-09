import 'package:flutter/material.dart';
import 'package:flutter/services.dart';

import '../app_state.dart';
import '../core/theme/app_theme.dart';
import '../widgets/badges.dart';
import '../widgets/dual_delete_dialog.dart';

/// Screen for configuring the lawn's name, owner contact, address, guest
/// capacity, slot timings, default package rates, lawn services catalog,
/// app language, and signed-in account logout.
class SettingsScreen extends StatefulWidget {
  const SettingsScreen({super.key});

  @override
  State<SettingsScreen> createState() => _SettingsScreenState();
}

class _SettingsScreenState extends State<SettingsScreen> {
  final _formKey = GlobalKey<FormState>();

  late final TextEditingController _nameController;
  late final TextEditingController _nameMrController;
  late final TextEditingController _ownerController;
  late final TextEditingController _phoneController;
  late final TextEditingController _addressController;
  late final TextEditingController _capacityController;
  late final TextEditingController _dayTimingController;
  late final TextEditingController _nightTimingController;
  late final TextEditingController _dayPriceController;
  late final TextEditingController _nightPriceController;
  late final TextEditingController _rulesController;

  bool _initialized = false;
  bool _isSaving = false;
  bool _userEditedRules = false;
  AppLocale? _loadedRulesLocale;

  @override
  void didChangeDependencies() {
    super.didChangeDependencies();
    final state = AppScope.of(context);
    final s = state.settings;
    if (!_initialized) {
      _initialized = true;
      _nameController = TextEditingController(
        text: s.customName ?? 'Shubhangan Lawns',
      );
      _nameMrController = TextEditingController(text: s.customNameMr ?? '');
      _ownerController = TextEditingController(text: s.ownerName);
      _phoneController = TextEditingController(text: s.contactPhone);
      _addressController = TextEditingController(text: s.address);
      _capacityController = TextEditingController(text: '${s.capacity}');
      _dayTimingController = TextEditingController(text: s.daySlotTiming);
      _nightTimingController = TextEditingController(text: s.nightSlotTiming);
      _dayPriceController = TextEditingController(
        text: s.defaultDayPrice.toStringAsFixed(0),
      );
      _nightPriceController = TextEditingController(
        text: s.defaultNightPrice.toStringAsFixed(0),
      );
      _rulesController = TextEditingController(
        text: s.localizedInvoiceRules(state.locale),
      );
      _loadedRulesLocale = state.locale;
    } else if (!_userEditedRules && _loadedRulesLocale != state.locale) {
      _loadedRulesLocale = state.locale;
      _rulesController.text = s.localizedInvoiceRules(state.locale);
    }
  }

  @override
  void dispose() {
    _nameController.dispose();
    _nameMrController.dispose();
    _ownerController.dispose();
    _phoneController.dispose();
    _addressController.dispose();
    _capacityController.dispose();
    _dayTimingController.dispose();
    _nightTimingController.dispose();
    _dayPriceController.dispose();
    _nightPriceController.dispose();
    _rulesController.dispose();
    super.dispose();
  }

  Future<void> _saveSettings() async {
    if (_isSaving || !_formKey.currentState!.validate()) return;
    final state = AppScope.read(context);
    final strings = state.strings;

    final rawName = _nameController.text.trim();
    final rawNameMr = _nameMrController.text.trim();
    final capacity = int.tryParse(_capacityController.text.trim()) ?? 800;
    final dayPrice =
        double.tryParse(_dayPriceController.text.trim()) ?? 27000;
    final nightPrice =
        double.tryParse(_nightPriceController.text.trim()) ?? 32000;
    final rawRules = _rulesController.text.trim();

    final updated = LawnSettings(
      customName: rawName,
      customNameMr: rawNameMr.isEmpty ? null : rawNameMr,
      ownerName: _ownerController.text.trim(),
      contactPhone: _phoneController.text.trim(),
      address: _addressController.text.trim(),
      capacity: capacity,
      daySlotTiming: _dayTimingController.text.trim(),
      nightSlotTiming: _nightTimingController.text.trim(),
      defaultDayPrice: dayPrice,
      defaultNightPrice: nightPrice,
      invoiceRules: state.locale == AppLocale.en
          ? (rawRules.isEmpty ? LawnSettings.defaultInvoiceRulesText : rawRules)
          : state.settings.invoiceRules,
      invoiceRulesMr: state.locale == AppLocale.mr
          ? (rawRules.isEmpty
                ? LawnSettings.defaultInvoiceRulesTextMr
                : rawRules)
          : state.settings.invoiceRulesMr,
    );

    setState(() => _isSaving = true);
    try {
      await state.updateSettings(updated);
      if (!mounted) return;
      ScaffoldMessenger.of(context).showSnackBar(
        SnackBar(content: Text(strings.settingsSavedSuccess)),
      );
      Navigator.of(context).pop();
    } catch (e) {
      if (!mounted) return;
      ScaffoldMessenger.of(context).showSnackBar(
        SnackBar(
          backgroundColor: Theme.of(context).colorScheme.error,
          content: Text('${strings.operationFailedPrefix} $e'),
        ),
      );
    } finally {
      if (mounted) setState(() => _isSaving = false);
    }
  }

  Future<void> _showServiceFormDialog({
    LawnPackageService? existing,
  }) async {
    final state = AppScope.read(context);
    final strings = state.strings;
    final messenger = ScaffoldMessenger.of(context);
    final errorColor = Theme.of(context).colorScheme.error;
    final formKey = GlobalKey<FormState>();
    final nameCtrl = TextEditingController(text: existing?.name ?? '');
    final nameMrCtrl = TextEditingController(text: existing?.nameMr ?? '');
    final descCtrl = TextEditingController(text: existing?.description ?? '');
    final priceCtrl = TextEditingController(
      text: existing != null ? existing.price.toStringAsFixed(0) : '',
    );
    final unitCtrl = TextEditingController(
      text: existing?.unit ?? 'Per Event',
    );
    var isActive = existing?.isActive ?? true;
    var isSubmitting = false;

    await showDialog<void>(
      context: context,
      builder: (ctx) => StatefulBuilder(
        builder: (ctx, setDialogState) {
          return AlertDialog(
            title: Text(
              existing == null
                  ? strings.addServiceTitle
                  : strings.editServiceTitle,
            ),
            content: SizedBox(
              width: 400,
              child: SingleChildScrollView(
                child: Form(
                  key: formKey,
                  child: Column(
                    mainAxisSize: MainAxisSize.min,
                    children: [
                      TextFormField(
                        controller: nameCtrl,
                        decoration: InputDecoration(
                          labelText: strings.serviceNameLabel,
                        ),
                        validator: (v) => (v == null || v.trim().isEmpty)
                            ? strings.errorRequired
                            : null,
                      ),
                      const SizedBox(height: 10),
                      TextFormField(
                        controller: nameMrCtrl,
                        decoration: InputDecoration(
                          labelText: strings.serviceNameMrLabel,
                        ),
                      ),
                      const SizedBox(height: 10),
                      Row(
                        children: [
                          Expanded(
                            child: TextFormField(
                              controller: priceCtrl,
                              keyboardType:
                                  const TextInputType.numberWithOptions(
                                    decimal: true,
                                  ),
                              inputFormatters: [
                                FilteringTextInputFormatter.allow(
                                  RegExp(r'[0-9.]'),
                                ),
                              ],
                              decoration: InputDecoration(
                                labelText: strings.servicePriceLabel,
                                prefixText: '₹ ',
                              ),
                              validator: (v) {
                                final parsed = double.tryParse(v?.trim() ?? '');
                                if (parsed == null || parsed < 0) {
                                  return strings.errorNegativeAmount;
                                }
                                return null;
                              },
                            ),
                          ),
                          const SizedBox(width: 10),
                          Expanded(
                            child: TextFormField(
                              controller: unitCtrl,
                              decoration: InputDecoration(
                                labelText: strings.serviceUnitLabel,
                              ),
                            ),
                          ),
                        ],
                      ),
                      const SizedBox(height: 10),
                      TextFormField(
                        controller: descCtrl,
                        maxLines: 2,
                        decoration: InputDecoration(
                          labelText:
                              '${strings.serviceDescLabel} (${strings.optional})',
                        ),
                      ),
                      const SizedBox(height: 8),
                      SwitchListTile(
                        contentPadding: EdgeInsets.zero,
                        title: Text(strings.serviceActiveLabel),
                        value: isActive,
                        onChanged: (v) => setDialogState(() => isActive = v),
                      ),
                    ],
                  ),
                ),
              ),
            ),
            actions: [
              TextButton(
                onPressed: isSubmitting ? null : () => Navigator.of(ctx).pop(),
                child: Text(strings.cancel),
              ),
              FilledButton(
                onPressed: isSubmitting
                    ? null
                    : () async {
                        if (!formKey.currentState!.validate()) return;
                        setDialogState(() => isSubmitting = true);
                        try {
                          final service = LawnPackageService(
                            id:
                                existing?.id ??
                                'srv_${DateTime.now().microsecondsSinceEpoch}',
                            name: nameCtrl.text.trim(),
                            nameMr: nameMrCtrl.text.trim(),
                            description: descCtrl.text.trim(),
                            price: double.parse(priceCtrl.text.trim()),
                            unit: unitCtrl.text.trim().isEmpty
                                ? 'Per Event'
                                : unitCtrl.text.trim(),
                            isActive: isActive,
                            createdAt: existing?.createdAt ?? DateTime.now(),
                          );
                          await state.saveLawnService(service);
                          if (!ctx.mounted) return;
                          Navigator.of(ctx).pop();
                          messenger.showSnackBar(
                            SnackBar(content: Text(strings.serviceSavedSuccess)),
                          );
                        } catch (e) {
                          if (!ctx.mounted) return;
                          messenger.showSnackBar(
                            SnackBar(
                              backgroundColor: errorColor,
                              content: Text(
                                '${strings.operationFailedPrefix} $e',
                              ),
                            ),
                          );
                        } finally {
                          if (ctx.mounted) {
                            setDialogState(() => isSubmitting = false);
                          }
                        }
                      },
                child: Text(strings.save),
              ),
            ],
          );
        },
      ),
    );
  }

  @override
  Widget build(BuildContext context) {
    final state = AppScope.of(context);
    final strings = state.strings;
    final theme = Theme.of(context);

    return Scaffold(
      appBar: AppBar(
        title: Text(strings.settingsTitle),
        actions: const [
          Padding(
            padding: EdgeInsets.only(right: 8),
            child: LanguageToggleButton(),
          ),
        ],
      ),
      bottomNavigationBar: SafeArea(
        child: Container(
          padding: const EdgeInsets.fromLTRB(14, 10, 14, 14),
          decoration: BoxDecoration(
            color: Colors.white,
            border: Border(top: BorderSide(color: Colors.grey.shade200)),
          ),
          child: FilledButton.icon(
            key: const ValueKey('save_settings_button'),
            onPressed: _isSaving ? null : _saveSettings,
            icon: _isSaving
                ? const SizedBox(
                    width: 18,
                    height: 18,
                    child: CircularProgressIndicator(
                      strokeWidth: 2,
                      color: Colors.white,
                    ),
                  )
                : const Icon(Icons.check_circle_outline_rounded),
            label: Text(strings.saveSettingsButton),
          ),
        ),
      ),
      body: Form(
        key: _formKey,
        child: ListView(
          padding: const EdgeInsets.all(14),
          children: [
            // 1. Lawn Profile Card
            Card(
              child: Padding(
                padding: const EdgeInsets.all(14),
                child: Column(
                  crossAxisAlignment: CrossAxisAlignment.start,
                  children: [
                    Row(
                      children: [
                        Icon(
                          Icons.celebration_rounded,
                          size: 19,
                          color: theme.colorScheme.primary,
                        ),
                        const SizedBox(width: 8),
                        Text(
                          strings.lawnProfileSection,
                          style: theme.textTheme.titleSmall?.copyWith(
                            fontWeight: FontWeight.w800,
                          ),
                        ),
                      ],
                    ),
                    const SizedBox(height: 12),
                    TextFormField(
                      key: const ValueKey('lawn_name_field'),
                      controller: _nameController,
                      textCapitalization: TextCapitalization.words,
                      decoration: InputDecoration(
                        labelText: strings.lawnNameLabel,
                        hintText: strings.lawnNameHint,
                        prefixIcon: const Icon(Icons.storefront_rounded),
                      ),
                      validator: (v) => (v == null || v.trim().isEmpty)
                          ? strings.errorRequired
                          : null,
                    ),
                    const SizedBox(height: 12),
                    TextFormField(
                      controller: _nameMrController,
                      decoration: InputDecoration(
                        labelText: strings.lawnNameMrLabel,
                        hintText: strings.lawnNameMrHint,
                        prefixIcon: const Icon(Icons.translate_rounded),
                      ),
                    ),
                    const SizedBox(height: 12),
                    TextFormField(
                      controller: _ownerController,
                      textCapitalization: TextCapitalization.words,
                      decoration: InputDecoration(
                        labelText: strings.ownerNameLabel,
                        prefixIcon: const Icon(Icons.person_outline_rounded),
                      ),
                    ),
                    const SizedBox(height: 12),
                    Row(
                      children: [
                        Expanded(
                          flex: 3,
                          child: TextFormField(
                            controller: _phoneController,
                            keyboardType: TextInputType.phone,
                            decoration: InputDecoration(
                              labelText: strings.phoneNumberLabel,
                              prefixIcon: const Icon(Icons.phone_outlined),
                            ),
                          ),
                        ),
                        const SizedBox(width: 10),
                        Expanded(
                          flex: 2,
                          child: TextFormField(
                            controller: _capacityController,
                            keyboardType: TextInputType.number,
                            inputFormatters: [
                              FilteringTextInputFormatter.digitsOnly,
                            ],
                            decoration: InputDecoration(
                              labelText: strings.capacityLabel,
                              prefixIcon: const Icon(Icons.groups_outlined),
                            ),
                            validator: (v) {
                              final parsed = int.tryParse(v?.trim() ?? '');
                              if (parsed == null || parsed <= 0) {
                                return strings.errorInvalidAmount;
                              }
                              return null;
                            },
                          ),
                        ),
                      ],
                    ),
                    const SizedBox(height: 12),
                    TextFormField(
                      controller: _addressController,
                      decoration: InputDecoration(
                        labelText: strings.lawnAddressLabel,
                        prefixIcon: const Icon(Icons.location_on_outlined),
                      ),
                    ),
                  ],
                ),
              ),
            ),

            const SizedBox(height: 12),

            // 2. Slot Timings & Default Package Rates
            Card(
              child: Padding(
                padding: const EdgeInsets.all(14),
                child: Column(
                  crossAxisAlignment: CrossAxisAlignment.start,
                  children: [
                    Row(
                      children: [
                        Icon(
                          Icons.schedule_rounded,
                          size: 19,
                          color: theme.colorScheme.primary,
                        ),
                        const SizedBox(width: 8),
                        Expanded(
                          child: Text(
                            strings.slotDefaultsSection,
                            style: theme.textTheme.titleSmall?.copyWith(
                              fontWeight: FontWeight.w800,
                            ),
                          ),
                        ),
                      ],
                    ),
                    const SizedBox(height: 12),
                    TextFormField(
                      controller: _dayTimingController,
                      decoration: InputDecoration(
                        labelText: strings.dayTimingLabel,
                        prefixIcon: const Icon(Icons.wb_sunny_outlined),
                      ),
                      validator: (v) => (v == null || v.trim().isEmpty)
                          ? strings.errorRequired
                          : null,
                    ),
                    const SizedBox(height: 10),
                    TextFormField(
                      controller: _dayPriceController,
                      keyboardType: const TextInputType.numberWithOptions(
                        decimal: true,
                      ),
                      inputFormatters: [
                        FilteringTextInputFormatter.allow(RegExp(r'[0-9.]')),
                      ],
                      decoration: InputDecoration(
                        labelText: strings.defaultDayPriceLabel,
                        prefixText: '₹ ',
                        prefixIcon: const Icon(Icons.currency_rupee_rounded),
                      ),
                      validator: (v) {
                        final val = double.tryParse(v?.trim() ?? '');
                        if (val == null || val <= 0) {
                          return strings.errorInvalidAmount;
                        }
                        return null;
                      },
                    ),
                    const SizedBox(height: 14),
                    TextFormField(
                      controller: _nightTimingController,
                      decoration: InputDecoration(
                        labelText: strings.nightTimingLabel,
                        prefixIcon: const Icon(Icons.nightlight_outlined),
                      ),
                      validator: (v) => (v == null || v.trim().isEmpty)
                          ? strings.errorRequired
                          : null,
                    ),
                    const SizedBox(height: 10),
                    TextFormField(
                      controller: _nightPriceController,
                      keyboardType: const TextInputType.numberWithOptions(
                        decimal: true,
                      ),
                      inputFormatters: [
                        FilteringTextInputFormatter.allow(RegExp(r'[0-9.]')),
                      ],
                      decoration: InputDecoration(
                        labelText: strings.defaultNightPriceLabel,
                        prefixText: '₹ ',
                        prefixIcon: const Icon(Icons.currency_rupee_rounded),
                      ),
                      validator: (v) {
                        final val = double.tryParse(v?.trim() ?? '');
                        if (val == null || val <= 0) {
                          return strings.errorInvalidAmount;
                        }
                        return null;
                      },
                    ),
                  ],
                ),
              ),
            ),

            const SizedBox(height: 12),

            // Bill / Invoice Rules & Conditions
            Card(
              child: Padding(
                padding: const EdgeInsets.all(14),
                child: Column(
                  crossAxisAlignment: CrossAxisAlignment.start,
                  children: [
                    Row(
                      children: [
                        Icon(
                          Icons.gavel_rounded,
                          size: 19,
                          color: theme.colorScheme.primary,
                        ),
                        const SizedBox(width: 8),
                        Expanded(
                          child: Text(
                            strings.rulesAndConditionsTitle,
                            style: theme.textTheme.titleSmall?.copyWith(
                              fontWeight: FontWeight.w800,
                            ),
                          ),
                        ),
                      ],
                    ),
                    const SizedBox(height: 12),
                    TextFormField(
                      controller: _rulesController,
                      minLines: 4,
                      maxLines: 8,
                      onChanged: (_) => _userEditedRules = true,
                      decoration: InputDecoration(
                        labelText: strings.invoiceRulesLabel,
                        hintText: strings.invoiceRulesHint,
                        alignLabelWithHint: true,
                      ),
                    ),
                  ],
                ),
              ),
            ),

            const SizedBox(height: 12),

            // 3. Lawn Services & Add-ons (`lawn_services` collection)
            Card(
              child: Padding(
                padding: const EdgeInsets.all(14),
                child: Column(
                  crossAxisAlignment: CrossAxisAlignment.start,
                  children: [
                    Row(
                      children: [
                        Icon(
                          Icons.room_service_outlined,
                          size: 19,
                          color: theme.colorScheme.primary,
                        ),
                        const SizedBox(width: 8),
                        Expanded(
                          child: Text(
                            strings.lawnServicesSection,
                            style: theme.textTheme.titleSmall?.copyWith(
                              fontWeight: FontWeight.w800,
                            ),
                          ),
                        ),
                        FilledButton.tonalIcon(
                          onPressed: () => _showServiceFormDialog(),
                          style: FilledButton.styleFrom(
                            visualDensity: VisualDensity.compact,
                          ),
                          icon: const Icon(Icons.add_rounded, size: 17),
                          label: Text(strings.addServiceTitle),
                        ),
                      ],
                    ),
                    const SizedBox(height: 10),
                    if (state.services.isEmpty)
                      Padding(
                        padding: const EdgeInsets.symmetric(vertical: 8),
                        child: Text(
                          strings.noServicesYet,
                          style: TextStyle(color: Colors.grey.shade600),
                        ),
                      )
                    else
                      ...state.services.map(
                        (srv) => Container(
                          margin: const EdgeInsets.only(bottom: 8),
                          padding: const EdgeInsets.all(10),
                          decoration: BoxDecoration(
                            color: const Color(0xFFF8FAFC),
                            borderRadius: BorderRadius.circular(12),
                            border: Border.all(color: Colors.grey.shade200),
                          ),
                          child: Row(
                            children: [
                              Expanded(
                                child: Column(
                                  crossAxisAlignment: CrossAxisAlignment.start,
                                  children: [
                                    Text(
                                      srv.localizedName(state.locale),
                                      style: TextStyle(
                                        fontWeight: FontWeight.w700,
                                        decoration: srv.isActive
                                            ? null
                                            : TextDecoration.lineThrough,
                                      ),
                                    ),
                                    if (srv.description.isNotEmpty)
                                      Text(
                                        srv.description,
                                        style: TextStyle(
                                          fontSize: 12,
                                          color: Colors.grey.shade600,
                                        ),
                                      ),
                                    const SizedBox(height: 2),
                                    Text(
                                      srv.price > 0
                                          ? '${strings.formatCurrency(srv.price)} • ${srv.unit}'
                                          : '${strings.includedInPackageLabel} • ${srv.unit}',
                                      style: const TextStyle(
                                        fontSize: 12,
                                        fontWeight: FontWeight.w700,
                                        color: AppTheme.paidFg,
                                      ),
                                    ),
                                  ],
                                ),
                              ),
                              IconButton(
                                visualDensity: VisualDensity.compact,
                                iconSize: 18,
                                onPressed: () =>
                                    _showServiceFormDialog(existing: srv),
                                icon: const Icon(Icons.edit_outlined),
                              ),
                              IconButton(
                                visualDensity: VisualDensity.compact,
                                iconSize: 18,
                                onPressed: () async {
                                  final confirmed =
                                      await showDualDeleteConfirmation(
                                    context,
                                    title: strings.delete,
                                    message: strings.confirmPermanentDeleteMessage,
                                    itemName: srv.localizedName(state.locale),
                                  );
                                  if (!confirmed || !context.mounted) return;
                                  await state.deleteLawnService(srv.id);
                                  if (context.mounted) {
                                    ScaffoldMessenger.of(
                                      context,
                                    ).showSnackBar(
                                      SnackBar(
                                        content: Text(
                                          strings.serviceDeletedSuccess,
                                        ),
                                      ),
                                    );
                                  }
                                },
                                icon: Icon(
                                  Icons.delete_outline,
                                  color: theme.colorScheme.error,
                                ),
                              ),
                            ],
                          ),
                        ),
                      ),
                  ],
                ),
              ),
            ),

            const SizedBox(height: 16),
          ],
        ),
      ),
    );
  }
}
