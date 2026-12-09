import 'package:flutter/material.dart';
import 'package:flutter/services.dart';

import '../app_state.dart';
import '../core/theme/app_theme.dart';
import '../services/lawn_service.dart';
import '../widgets/badges.dart';
import '../widgets/dual_delete_dialog.dart';
import 'add_booking_screen.dart';

enum _EnquiryFilter { all, pending, converted, closed }

/// Screen wrapper around [EnquiriesView] for standalone navigation.
class EnquiriesScreen extends StatelessWidget {
  const EnquiriesScreen({super.key});

  /// Opens the Add / Edit Enquiry modal dialog and saves via [AppState].
  static Future<Enquiry?> showFormDialog(
    BuildContext context, {
    Enquiry? existing,
  }) {
    return showDialog<Enquiry>(
      context: context,
      builder: (_) => _EnquiryFormDialog(existing: existing),
    );
  }

  @override
  Widget build(BuildContext context) {
    final strings = AppScope.of(context).strings;
    return Scaffold(
      appBar: AppBar(
        title: Text(strings.enquiriesTitle),
        actions: [
          const LanguageToggleButton(),
          IconButton(
            tooltip: strings.addEnquiryTitle,
            icon: const Icon(Icons.add_circle_outline_rounded),
            onPressed: () => EnquiriesScreen.showFormDialog(context),
          ),
        ],
      ),
      body: const EnquiriesView(),
      floatingActionButton: FloatingActionButton.extended(
        onPressed: () => EnquiriesScreen.showFormDialog(context),
        icon: const Icon(Icons.add_rounded),
        label: Text(strings.addEnquiryTitle),
      ),
    );
  }
}

class _EnquiryFormDialog extends StatefulWidget {
  const _EnquiryFormDialog({this.existing});

  final Enquiry? existing;

  @override
  State<_EnquiryFormDialog> createState() => _EnquiryFormDialogState();
}

class _EnquiryFormDialogState extends State<_EnquiryFormDialog> {
  final _formKey = GlobalKey<FormState>();

  late final TextEditingController _nameCtrl;
  late final TextEditingController _contactCtrl;
  late DateTime _date;
  late BookingSlot _slot;
  late EventType _occasion;
  late EnquiryStatus _status;
  bool _isSaving = false;

  @override
  void initState() {
    super.initState();
    final existing = widget.existing;
    _nameCtrl = TextEditingController(text: existing?.name ?? '');
    _contactCtrl = TextEditingController(text: existing?.contact ?? '');
    _date = LawnService.normalizeDate(existing?.date ?? DateTime.now());
    _slot = existing?.slot ?? BookingSlot.day;
    _occasion = existing?.occasion ?? EventType.wedding;
    _status = existing?.status ?? EnquiryStatus.pending;
  }

  @override
  void dispose() {
    _nameCtrl.dispose();
    _contactCtrl.dispose();
    super.dispose();
  }

  @override
  Widget build(BuildContext context) {
    final state = AppScope.read(context);
    final strings = state.strings;
    final existing = widget.existing;

    return AlertDialog(
      title: Text(
        existing == null ? strings.addEnquiryTitle : strings.editEnquiryTitle,
      ),
      content: Form(
        key: _formKey,
        child: SingleChildScrollView(
          child: Column(
            mainAxisSize: MainAxisSize.min,
            crossAxisAlignment: CrossAxisAlignment.stretch,
            children: [
              // 1. Name
              TextFormField(
                controller: _nameCtrl,
                textCapitalization: TextCapitalization.words,
                decoration: InputDecoration(
                  labelText: strings.enquiryNameLabel,
                  prefixIcon: const Icon(Icons.person_outline_rounded),
                ),
                validator: (v) => (v == null || v.trim().isEmpty)
                    ? strings.errorRequired
                    : null,
              ),
              const SizedBox(height: 12),

              // 2. Date
              InkWell(
                onTap: () async {
                  final picked = await showDatePicker(
                    context: context,
                    initialDate: _date,
                    firstDate: DateTime(2020),
                    lastDate: DateTime(2035),
                  );
                  if (picked != null && mounted) {
                    setState(() => _date = LawnService.normalizeDate(picked));
                  }
                },
                borderRadius: BorderRadius.circular(12),
                child: InputDecorator(
                  decoration: InputDecoration(
                    labelText: strings.bookingDateLabel,
                    prefixIcon: const Icon(Icons.calendar_month_rounded),
                  ),
                  child: Text(strings.formatDate(_date)),
                ),
              ),
              const SizedBox(height: 12),

              // 3. Slot (Day / Night)
              Text(
                strings.selectSlotLabel,
                style: Theme.of(context).textTheme.labelMedium?.copyWith(
                      fontWeight: FontWeight.w700,
                    ),
              ),
              const SizedBox(height: 6),
              SegmentedButton<BookingSlot>(
                segments: [
                  ButtonSegment<BookingSlot>(
                    value: BookingSlot.day,
                    icon: const Icon(Icons.wb_sunny_rounded, size: 17),
                    label: Text(strings.daySlot),
                  ),
                  ButtonSegment<BookingSlot>(
                    value: BookingSlot.night,
                    icon: const Icon(Icons.nightlight_round, size: 17),
                    label: Text(strings.nightSlot),
                  ),
                ],
                selected: {_slot},
                onSelectionChanged: (sel) {
                  setState(() => _slot = sel.first);
                },
              ),
              const SizedBox(height: 12),

              // 4. Contact
              TextFormField(
                controller: _contactCtrl,
                keyboardType: TextInputType.phone,
                inputFormatters: [
                  FilteringTextInputFormatter.allow(RegExp(r'[0-9+\s-]')),
                ],
                decoration: InputDecoration(
                  labelText: strings.enquiryContactLabel,
                  hintText: strings.phoneNumberHint,
                  prefixIcon: const Icon(Icons.phone_outlined),
                ),
                validator: (v) {
                  final digits = (v ?? '').replaceAll(RegExp(r'[^0-9]'), '');
                  if (digits.length < 10) {
                    return strings.errorInvalidPhone;
                  }
                  return null;
                },
              ),
              const SizedBox(height: 12),

              // 5. Occasion
              DropdownButtonFormField<EventType>(
                initialValue: _occasion,
                isExpanded: true,
                decoration: InputDecoration(
                  labelText: strings.enquiryOccasionLabel,
                  prefixIcon: const Icon(Icons.celebration_outlined),
                ),
                items: EventType.values
                    .map(
                      (e) => DropdownMenuItem(
                        value: e,
                        child: Text(strings.eventTypeLabel(e)),
                      ),
                    )
                    .toList(),
                onChanged: (val) {
                  if (val != null) setState(() => _occasion = val);
                },
              ),

              if (existing != null) ...[
                const SizedBox(height: 12),
                DropdownButtonFormField<EnquiryStatus>(
                  initialValue: _status,
                  isExpanded: true,
                  decoration: InputDecoration(
                    labelText: strings.updateStatusTitle,
                    prefixIcon: const Icon(Icons.flag_outlined),
                  ),
                  items: EnquiryStatus.values
                      .map(
                        (s) => DropdownMenuItem(
                          value: s,
                          child: Text(strings.enquiryStatusLabel(s)),
                        ),
                      )
                      .toList(),
                  onChanged: (val) {
                    if (val != null) setState(() => _status = val);
                  },
                ),
              ],
            ],
          ),
        ),
      ),
      actions: [
        TextButton(
          onPressed: _isSaving ? null : () => Navigator.of(context).pop(),
          child: Text(strings.cancel),
        ),
        FilledButton(
          onPressed: _isSaving
              ? null
              : () async {
                  if (!_formKey.currentState!.validate()) return;
                  final navigator = Navigator.of(context);
                  final messenger = ScaffoldMessenger.of(context);
                  final errorColor = Theme.of(context).colorScheme.error;
                  final enquiry = Enquiry(
                    id: existing?.id ??
                        'enq_${DateTime.now().microsecondsSinceEpoch}',
                    name: _nameCtrl.text.trim(),
                    date: _date,
                    slot: _slot,
                    contact: _contactCtrl.text.trim(),
                    occasion: _occasion,
                    notes: existing?.notes ?? '',
                    status: _status,
                    createdAt: existing?.createdAt,
                  );
                  setState(() => _isSaving = true);
                  try {
                    await state.saveEnquiry(enquiry);
                    if (!mounted) return;
                    navigator.pop(enquiry);
                    messenger.showSnackBar(
                      SnackBar(content: Text(strings.enquirySavedSuccess)),
                    );
                  } catch (e) {
                    if (!mounted) return;
                    messenger.showSnackBar(
                      SnackBar(
                        backgroundColor: errorColor,
                        content: Text('${strings.operationFailedPrefix} $e'),
                      ),
                    );
                  } finally {
                    if (mounted) {
                      setState(() => _isSaving = false);
                    }
                  }
                },
          child: _isSaving
              ? const SizedBox(
                  width: 16,
                  height: 16,
                  child: CircularProgressIndicator(
                    strokeWidth: 2,
                    color: Colors.white,
                  ),
                )
              : Text(strings.save),
        ),
      ],
    );
  }
}

/// Reusable Enquiries management view (embeddable inside BookingsScreen or
/// hosted inside [EnquiriesScreen]).
class EnquiriesView extends StatefulWidget {
  const EnquiriesView({super.key});

  @override
  State<EnquiriesView> createState() => _EnquiriesViewState();
}

class _EnquiriesViewState extends State<EnquiriesView> {
  _EnquiryFilter _filter = _EnquiryFilter.all;
  String _searchQuery = '';

  List<Enquiry> _filteredEnquiries(AppState state) {
    final q = _searchQuery.trim().toLowerCase();
    return state.enquiries.where((e) {
      if (q.isNotEmpty) {
        final matchName = e.name.toLowerCase().contains(q);
        final matchPhone = e.contact.toLowerCase().contains(q);
        if (!matchName && !matchPhone) return false;
      }
      switch (_filter) {
        case _EnquiryFilter.all:
          return true;
        case _EnquiryFilter.pending:
          return e.status == EnquiryStatus.pending;
        case _EnquiryFilter.converted:
          return e.status == EnquiryStatus.converted;
        case _EnquiryFilter.closed:
          return e.status == EnquiryStatus.closed;
      }
    }).toList();
  }

  Future<void> _confirmDelete(BuildContext context, Enquiry enquiry) async {
    final state = AppScope.read(context);
    final strings = state.strings;
    final confirmed = await showDualDeleteConfirmation(
      context,
      title: strings.delete,
      message: strings.confirmPermanentDeleteMessage,
      itemName: '${enquiry.name} (${strings.formatDate(enquiry.date)})',
    );
    if (confirmed && context.mounted) {
      await state.deleteEnquiry(enquiry.id);
      if (context.mounted) {
        ScaffoldMessenger.of(context).showSnackBar(
          SnackBar(content: Text(strings.enquiryDeletedSuccess)),
        );
      }
    }
  }

  @override
  Widget build(BuildContext context) {
    final state = AppScope.of(context);
    final strings = state.strings;
    final items = _filteredEnquiries(state);

    return ListView(
      padding: const EdgeInsets.fromLTRB(16, 12, 16, 96),
      children: [
        Row(
          children: [
            Expanded(
              child: TextField(
                onChanged: (v) => setState(() => _searchQuery = v),
                decoration: InputDecoration(
                  hintText: strings.searchCustomerHint,
                  prefixIcon: const Icon(Icons.search_rounded),
                  isDense: true,
                ),
              ),
            ),
            const SizedBox(width: 8),
            FilledButton.tonalIcon(
              onPressed: () => EnquiriesScreen.showFormDialog(context),
              icon: const Icon(Icons.add_rounded, size: 18),
              label: Text(strings.addEnquiryTitle),
            ),
          ],
        ),
        const SizedBox(height: 10),
        SingleChildScrollView(
          scrollDirection: Axis.horizontal,
          child: Row(
            children: [
              _FilterChip(
                label: strings.filterAll,
                selected: _filter == _EnquiryFilter.all,
                onTap: () => setState(() => _filter = _EnquiryFilter.all),
              ),
              const SizedBox(width: 8),
              _FilterChip(
                label: strings.enquiryStatusLabel(EnquiryStatus.pending),
                selected: _filter == _EnquiryFilter.pending,
                onTap: () => setState(() => _filter = _EnquiryFilter.pending),
              ),
              const SizedBox(width: 8),
              _FilterChip(
                label: strings.enquiryStatusLabel(EnquiryStatus.converted),
                selected: _filter == _EnquiryFilter.converted,
                onTap: () => setState(() => _filter = _EnquiryFilter.converted),
              ),
              const SizedBox(width: 8),
              _FilterChip(
                label: strings.enquiryStatusLabel(EnquiryStatus.closed),
                selected: _filter == _EnquiryFilter.closed,
                onTap: () => setState(() => _filter = _EnquiryFilter.closed),
              ),
            ],
          ),
        ),
        const SizedBox(height: 12),
        if (items.isEmpty)
          Card(
            child: Padding(
              padding: const EdgeInsets.all(28),
              child: Column(
                children: [
                  Icon(
                    Icons.contact_phone_outlined,
                    size: 40,
                    color: Colors.grey.shade400,
                  ),
                  const SizedBox(height: 10),
                  Text(
                    strings.noEnquiriesFound,
                    textAlign: TextAlign.center,
                    style: TextStyle(color: Colors.grey.shade600),
                  ),
                ],
              ),
            ),
          )
        else
          ...items.map(
            (enquiry) => _EnquiryCard(
              enquiry: enquiry,
              onEdit: () =>
                  EnquiriesScreen.showFormDialog(context, existing: enquiry),
              onDelete: () => _confirmDelete(context, enquiry),
              onConvert: () {
                Navigator.of(context).push(
                  MaterialPageRoute<void>(
                    builder: (_) => AddBookingScreen(
                      initialDate: enquiry.date,
                      initialSlot: enquiry.slot,
                      initialCustomerName: enquiry.name,
                      initialPhone: enquiry.contact,
                      initialEventType: enquiry.occasion,
                      sourceEnquiryId: enquiry.id,
                    ),
                  ),
                );
              },
            ),
          ),
      ],
    );
  }
}

class _FilterChip extends StatelessWidget {
  const _FilterChip({
    required this.label,
    required this.selected,
    required this.onTap,
  });

  final String label;
  final bool selected;
  final VoidCallback onTap;

  @override
  Widget build(BuildContext context) {
    return ChoiceChip(
      label: Text(label),
      selected: selected,
      onSelected: (_) => onTap(),
    );
  }
}

class _EnquiryCard extends StatelessWidget {
  const _EnquiryCard({
    required this.enquiry,
    required this.onEdit,
    required this.onDelete,
    required this.onConvert,
  });

  final Enquiry enquiry;
  final VoidCallback onEdit;
  final VoidCallback onDelete;
  final VoidCallback onConvert;

  @override
  Widget build(BuildContext context) {
    final strings = AppScope.of(context).strings;
    final theme = Theme.of(context);

    final (Color bg, Color fg) = switch (enquiry.status) {
      EnquiryStatus.pending => (AppTheme.pendingBg, AppTheme.pendingFg),
      EnquiryStatus.converted => (AppTheme.paidBg, AppTheme.paidFg),
      EnquiryStatus.closed => (const Color(0xFFF1F5F9), const Color(0xFF475569)),
    };

    return Card(
      margin: const EdgeInsets.only(bottom: 10),
      child: Padding(
        padding: const EdgeInsets.all(14),
        child: Column(
          crossAxisAlignment: CrossAxisAlignment.start,
          children: [
            Wrap(
              spacing: 8,
              runSpacing: 6,
              crossAxisAlignment: WrapCrossAlignment.center,
              children: [
                Container(
                  padding: const EdgeInsets.symmetric(
                    horizontal: 10,
                    vertical: 4,
                  ),
                  decoration: BoxDecoration(
                    color: theme.colorScheme.primaryContainer.withAlpha(110),
                    borderRadius: BorderRadius.circular(20),
                  ),
                  child: Row(
                    mainAxisSize: MainAxisSize.min,
                    children: [
                      Icon(
                        Icons.calendar_today_rounded,
                        size: 13,
                        color: theme.colorScheme.primary,
                      ),
                      const SizedBox(width: 5),
                      Text(
                        strings.formatDate(enquiry.date),
                        style: TextStyle(
                          fontSize: 12,
                          fontWeight: FontWeight.w700,
                          color: theme.colorScheme.primary,
                        ),
                      ),
                    ],
                  ),
                ),
                SlotBadge(slot: enquiry.slot),
                Container(
                  padding: const EdgeInsets.symmetric(
                    horizontal: 9,
                    vertical: 4,
                  ),
                  decoration: BoxDecoration(
                    color: bg,
                    borderRadius: BorderRadius.circular(20),
                  ),
                  child: Text(
                    strings.enquiryStatusLabel(enquiry.status),
                    style: TextStyle(
                      fontSize: 11.5,
                      fontWeight: FontWeight.w700,
                      color: fg,
                    ),
                  ),
                ),
              ],
            ),
            const SizedBox(height: 10),
            Row(
              children: [
                Expanded(
                  child: Text(
                    enquiry.name,
                    style: theme.textTheme.titleMedium?.copyWith(
                      fontWeight: FontWeight.w800,
                    ),
                  ),
                ),
                IconButton(
                  icon: const Icon(Icons.edit_outlined, size: 19),
                  visualDensity: VisualDensity.compact,
                  tooltip: strings.editEnquiryTitle,
                  onPressed: onEdit,
                ),
                IconButton(
                  icon: Icon(
                    Icons.delete_outline_rounded,
                    size: 19,
                    color: theme.colorScheme.error,
                  ),
                  visualDensity: VisualDensity.compact,
                  tooltip: strings.delete,
                  onPressed: onDelete,
                ),
              ],
            ),
            const SizedBox(height: 4),
            Wrap(
              spacing: 14,
              runSpacing: 4,
              children: [
                Row(
                  mainAxisSize: MainAxisSize.min,
                  children: [
                    Icon(
                      Icons.phone_outlined,
                      size: 15,
                      color: Colors.grey.shade600,
                    ),
                    const SizedBox(width: 5),
                    Text(
                      enquiry.contact,
                      style: TextStyle(
                        fontSize: 13,
                        color: Colors.grey.shade700,
                        fontWeight: FontWeight.w600,
                      ),
                    ),
                  ],
                ),
                Row(
                  mainAxisSize: MainAxisSize.min,
                  children: [
                    Icon(
                      Icons.celebration_outlined,
                      size: 15,
                      color: Colors.grey.shade600,
                    ),
                    const SizedBox(width: 5),
                    Text(
                      strings.eventTypeLabel(enquiry.occasion),
                      style: TextStyle(
                        fontSize: 13,
                        color: Colors.grey.shade700,
                        fontWeight: FontWeight.w600,
                      ),
                    ),
                  ],
                ),
              ],
            ),
            if (enquiry.notes.isNotEmpty) ...[
              const SizedBox(height: 6),
              Text(
                enquiry.notes,
                style: TextStyle(
                  fontSize: 12.5,
                  color: Colors.grey.shade600,
                ),
              ),
            ],
            if (enquiry.status != EnquiryStatus.converted) ...[
              const SizedBox(height: 10),
              SizedBox(
                width: double.infinity,
                child: FilledButton.tonalIcon(
                  onPressed: onConvert,
                  icon: const Icon(Icons.event_available_rounded, size: 18),
                  label: Text(strings.convertToBooking),
                ),
              ),
            ],
          ],
        ),
      ),
    );
  }
}
