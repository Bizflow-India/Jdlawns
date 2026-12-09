import 'package:flutter/material.dart';
import 'package:flutter/services.dart';

import '../app_state.dart';
import '../core/theme/app_theme.dart';
import '../services/lawn_service.dart';
import '../widgets/badges.dart';
import '../widgets/dual_delete_dialog.dart';
import '../widgets/extra_item_form_dialog.dart';
import '../widgets/extra_item_row.dart';

/// Form screen for creating a new lawn booking or editing an existing one.
///
/// Actively prevents double-booking on the same Date + Slot (Day vs Night)
/// and displays conflict details when a slot is occupied.
class AddBookingScreen extends StatefulWidget {
  const AddBookingScreen({
    super.key,
    this.existingBooking,
    this.initialDate,
    this.initialSlot,
    this.initialCustomerName,
    this.initialPhone,
    this.initialEventType,
    this.sourceEnquiryId,
  });

  final Booking? existingBooking;
  final DateTime? initialDate;
  final BookingSlot? initialSlot;
  final String? initialCustomerName;
  final String? initialPhone;
  final EventType? initialEventType;
  final String? sourceEnquiryId;

  @override
  State<AddBookingScreen> createState() => _AddBookingScreenState();
}

class _AddBookingScreenState extends State<AddBookingScreen> {
  final _formKey = GlobalKey<FormState>();

  late DateTime _date;
  late BookingSlot _slot;
  late BookingType _bookingType;
  late EventType _eventType;
  late BookingStatus _status;
  late PaymentMode _advanceMode;
  late DateTime _advanceDate;
  late List<BookingExtraItem> _extraItems;

  late final TextEditingController _customerController;
  late final TextEditingController _phoneController;
  late final TextEditingController _altPhoneController;
  late final TextEditingController _addressController;
  late final TextEditingController _baseAmountController;
  late final TextEditingController _guestCountController;
  late final TextEditingController _perPlateRateController;
  late final TextEditingController _foodDetailsController;
  late final TextEditingController _initialAdvanceController;

  bool _isSubmitting = false;
  bool _userEditedBaseRate = false;

  bool get _isEditing => widget.existingBooking != null;

  @override
  void initState() {
    super.initState();
    final existing = widget.existingBooking;
    _date = LawnService.normalizeDate(
      existing?.date ?? widget.initialDate ?? DateTime.now(),
    );
    _slot = existing?.slot ?? widget.initialSlot ?? BookingSlot.day;
    _bookingType = existing?.bookingType ?? BookingType.rental;
    _eventType = existing?.eventType ?? widget.initialEventType ?? EventType.wedding;
    _status = existing?.status ?? BookingStatus.confirmed;
    _advanceMode = PaymentMode.upi;
    _advanceDate = LawnService.normalizeDate(DateTime.now());
    _extraItems = List<BookingExtraItem>.from(existing?.extraItems ?? const []);

    _customerController = TextEditingController(
      text: existing?.customerName ?? widget.initialCustomerName ?? '',
    );
    _phoneController = TextEditingController(
      text: existing?.phone ?? widget.initialPhone ?? '',
    );
    _altPhoneController = TextEditingController(
      text: existing?.alternatePhone ?? '',
    );
    _addressController = TextEditingController(text: existing?.address ?? '');
    _baseAmountController = TextEditingController(
      text: existing != null ? existing.baseAmount.toStringAsFixed(0) : '',
    );
    _guestCountController = TextEditingController(
      text: (existing != null && existing.guestCount > 0)
          ? '${existing.guestCount}'
          : '',
    );
    _perPlateRateController = TextEditingController(
      text: (existing != null && existing.perPlateRate > 0)
          ? existing.perPlateRate.toStringAsFixed(0)
          : '',
    );
    _foodDetailsController = TextEditingController(
      text: existing?.foodPackageDetails ?? '',
    );
    _initialAdvanceController = TextEditingController(text: '');

    _baseAmountController.addListener(_onAmountChanged);
    _guestCountController.addListener(_onAmountChanged);
    _perPlateRateController.addListener(_onAmountChanged);
    _initialAdvanceController.addListener(_onAmountChanged);
  }

  @override
  void didChangeDependencies() {
    super.didChangeDependencies();
    if (!_isEditing && !_userEditedBaseRate) {
      final settings = AppScope.of(context).settings;
      final targetRate = (_slot == BookingSlot.day
              ? settings.defaultDayPrice
              : settings.defaultNightPrice)
          .toStringAsFixed(0);
      if (_baseAmountController.text.trim() != targetRate) {
        _baseAmountController.text = targetRate;
      }
    }
  }

  void _onAmountChanged() {
    setState(() {});
  }

  double get _extraChargesTotal =>
      _extraItems.fold<double>(0.0, (sum, item) => sum + item.total);

  double get _foodChargesTotal {
    if (_bookingType != BookingType.package) return 0.0;
    final guests = int.tryParse(_guestCountController.text.trim()) ?? 0;
    final rate = double.tryParse(_perPlateRateController.text.trim()) ?? 0.0;
    return (guests > 0 && rate > 0) ? guests * rate : 0.0;
  }

  @override
  void dispose() {
    _baseAmountController.removeListener(_onAmountChanged);
    _guestCountController.removeListener(_onAmountChanged);
    _perPlateRateController.removeListener(_onAmountChanged);
    _initialAdvanceController.removeListener(_onAmountChanged);
    _customerController.dispose();
    _phoneController.dispose();
    _altPhoneController.dispose();
    _addressController.dispose();
    _baseAmountController.dispose();
    _guestCountController.dispose();
    _perPlateRateController.dispose();
    _foodDetailsController.dispose();
    _initialAdvanceController.dispose();
    super.dispose();
  }

  Future<void> _pickBookingDate() async {
    final picked = await showDatePicker(
      context: context,
      initialDate: _date,
      firstDate: DateTime(2020),
      lastDate: DateTime(2035),
    );
    if (picked != null) {
      setState(() => _date = LawnService.normalizeDate(picked));
    }
  }

  Future<void> _pickAdvanceDate() async {
    final picked = await showDatePicker(
      context: context,
      initialDate: _advanceDate,
      firstDate: DateTime(2020),
      lastDate: DateTime(2035),
    );
    if (picked != null) {
      setState(() => _advanceDate = LawnService.normalizeDate(picked));
    }
  }

  void _adjustExtraItemQty(int index, double delta) {
    final current = _extraItems[index];
    final nextQty = current.quantity + delta;
    if (nextQty <= 0) return;
    setState(() {
      _extraItems[index] = current.copyWith(quantity: nextQty);
    });
  }

  Future<void> _showExtraItemDialog({
    BookingExtraItem? existing,
    int? editIndex,
  }) async {
    final result = await showExtraItemFormDialog(context, existing: existing);
    if (result == null || !mounted) return;
    setState(() {
      if (editIndex != null &&
          editIndex >= 0 &&
          editIndex < _extraItems.length) {
        _extraItems[editIndex] = result;
      } else {
        _extraItems.add(result);
      }
    });
  }

  Future<void> _saveBooking() async {
    if (_isSubmitting) return;
    final state = AppScope.read(context);
    final strings = state.strings;

    if (!_formKey.currentState!.validate()) return;

    // Double-booking guard for active bookings
    if (_status != BookingStatus.cancelled) {
      final conflict = state.findSlotConflict(
        date: _date,
        slot: _slot,
        excludingBookingId: widget.existingBooking?.id,
      );
      if (conflict != null) {
        ScaffoldMessenger.of(context).showSnackBar(
          SnackBar(
            backgroundColor: Theme.of(context).colorScheme.error,
            content: Text(
              strings.slotConflictDescription(conflict.customerName, _slot),
            ),
          ),
        );
        return;
      }
    }

    final baseAmount = double.parse(_baseAmountController.text.trim());
    final foodTotal = _foodChargesTotal;
    final extraTotal = _extraChargesTotal;
    final totalAmount = baseAmount + foodTotal + extraTotal;
    final guests = _bookingType == BookingType.package
        ? (int.tryParse(_guestCountController.text.trim()) ?? 0)
        : 0;
    final perPlate = _bookingType == BookingType.package
        ? (double.tryParse(_perPlateRateController.text.trim()) ?? 0.0)
        : 0.0;
    final foodDetails = _bookingType == BookingType.package
        ? _foodDetailsController.text.trim()
        : '';
    final existing = widget.existingBooking;

    if (_isEditing && totalAmount < existing!.paidAmount) {
      ScaffoldMessenger.of(context).showSnackBar(
        SnackBar(
          backgroundColor: Theme.of(context).colorScheme.error,
          content: Text(strings.errorAmountBelowPaid),
        ),
      );
      return;
    }

    List<AdvancePayment> advances;
    if (_isEditing) {
      advances = existing!.advances;
    } else {
      final advText = _initialAdvanceController.text.trim();
      final advAmount = advText.isEmpty ? 0.0 : double.parse(advText);
      if (advAmount > 0) {
        advances = [
          AdvancePayment(
            id: 'adv_${DateTime.now().microsecondsSinceEpoch}',
            amount: advAmount,
            date: _advanceDate,
            mode: _advanceMode,
          ),
        ];
      } else {
        advances = const [];
      }
    }

    final booking = Booking(
      id: existing?.id ?? 'bk_${DateTime.now().microsecondsSinceEpoch}',
      date: _date,
      slot: _slot,
      customerName: _customerController.text.trim(),
      phone: _phoneController.text.trim(),
      alternatePhone: _altPhoneController.text.trim(),
      address: _addressController.text.trim(),
      notes: existing?.notes ?? '',
      eventType: _eventType,
      totalAmount: totalAmount,
      baseAmount: baseAmount,
      bookingType: _bookingType,
      guestCount: guests,
      perPlateRate: perPlate,
      foodPackageDetails: foodDetails,
      extraItems: List<BookingExtraItem>.from(_extraItems),
      advances: advances,
      status: _status,
      createdAt: existing?.createdAt,
    );

    setState(() => _isSubmitting = true);
    try {
      if (_isEditing) {
        await state.updateBooking(booking);
      } else {
        await state.addBooking(booking);
        if (widget.sourceEnquiryId != null) {
          await state.markEnquiryConverted(widget.sourceEnquiryId!);
        }
      }
      if (!mounted) return;
      Navigator.of(context).pop(booking);
      ScaffoldMessenger.of(context).showSnackBar(
        SnackBar(
          content: Text(
            _isEditing
                ? strings.bookingUpdatedSuccess
                : strings.bookingCreatedSuccess,
          ),
        ),
      );
    } on SlotConflictException catch (e) {
      if (!mounted) return;
      ScaffoldMessenger.of(context).showSnackBar(
        SnackBar(
          backgroundColor: Theme.of(context).colorScheme.error,
          content: Text(
            strings.slotConflictDescription(
              e.conflictingBooking.customerName,
              _slot,
            ),
          ),
        ),
      );
    } catch (e) {
      if (!mounted) return;
      ScaffoldMessenger.of(context).showSnackBar(
        SnackBar(
          backgroundColor: Theme.of(context).colorScheme.error,
          content: Text('${strings.operationFailedPrefix} $e'),
        ),
      );
    } finally {
      if (mounted) setState(() => _isSubmitting = false);
    }
  }

  @override
  Widget build(BuildContext context) {
    final state = AppScope.of(context);
    final strings = state.strings;
    final theme = Theme.of(context);

    final dayConflict = state.findSlotConflict(
      date: _date,
      slot: BookingSlot.day,
      excludingBookingId: widget.existingBooking?.id,
    );
    final nightConflict = state.findSlotConflict(
      date: _date,
      slot: BookingSlot.night,
      excludingBookingId: widget.existingBooking?.id,
    );
    final selectedConflict = _status == BookingStatus.cancelled
        ? null
        : (_slot == BookingSlot.day ? dayConflict : nightConflict);

    final parsedBase =
        double.tryParse(_baseAmountController.text.trim()) ?? 0.0;
    final foodTotal = _foodChargesTotal;
    final extraTotal = _extraChargesTotal;
    final parsedTotal = parsedBase + foodTotal + extraTotal;
    final parsedPaid = _isEditing
        ? widget.existingBooking!.paidAmount
        : (double.tryParse(_initialAdvanceController.text.trim()) ?? 0.0);
    final previewRemaining =
        (parsedTotal - parsedPaid) < 0 ? 0.0 : (parsedTotal - parsedPaid);

    return Scaffold(
      appBar: AppBar(
        title: Text(
          _isEditing ? strings.editBookingTitle : strings.addBookingTitle,
        ),
        actions: const [LanguageToggleButton()],
      ),
      body: Center(
        child: ConstrainedBox(
          constraints: const BoxConstraints(maxWidth: 760),
          child: Form(
            key: _formKey,
            child: ListView(
              padding: const EdgeInsets.all(16),
              children: [
                // 1. Date & Slot Availability Card
                Card(
                  child: Padding(
                    padding: const EdgeInsets.all(16),
                    child: Column(
                      crossAxisAlignment: CrossAxisAlignment.start,
                      children: [
                        Text(
                          strings.bookingDateLabel,
                          style: theme.textTheme.titleSmall?.copyWith(
                            fontWeight: FontWeight.w700,
                          ),
                        ),
                        const SizedBox(height: 10),
                        InkWell(
                          onTap: _pickBookingDate,
                          borderRadius: BorderRadius.circular(12),
                          child: InputDecorator(
                            decoration: InputDecoration(
                              prefixIcon: const Icon(
                                Icons.calendar_month_rounded,
                              ),
                              suffixIcon: const Icon(Icons.edit_calendar_rounded),
                            ),
                            child: Text(
                              '${strings.formatDateWithWeekday(_date)} (${strings.formatRelativeTag(_date)})',
                              style: const TextStyle(fontWeight: FontWeight.w600),
                            ),
                          ),
                        ),
                        const SizedBox(height: 16),
                        Text(
                          strings.selectSlotLabel,
                          style: theme.textTheme.titleSmall?.copyWith(
                            fontWeight: FontWeight.w700,
                          ),
                        ),
                        const SizedBox(height: 10),
                        Row(
                          children: [
                            Expanded(
                              child: _SlotChoiceCard(
                                slot: BookingSlot.day,
                                title: strings.daySlot,
                                timing: state.settings.daySlotTiming,
                                defaultRate: state.settings.defaultDayPrice,
                                isSelected: _slot == BookingSlot.day,
                                conflictBooking: dayConflict,
                                onTap: () => setState(() {
                                  _slot = BookingSlot.day;
                                  if (!_isEditing && !_userEditedBaseRate) {
                                    _baseAmountController.text = state
                                        .settings
                                        .defaultDayPrice
                                        .toStringAsFixed(0);
                                  }
                                }),
                              ),
                            ),
                            const SizedBox(width: 12),
                            Expanded(
                              child: _SlotChoiceCard(
                                slot: BookingSlot.night,
                                title: strings.nightSlot,
                                timing: state.settings.nightSlotTiming,
                                defaultRate: state.settings.defaultNightPrice,
                                isSelected: _slot == BookingSlot.night,
                                conflictBooking: nightConflict,
                                onTap: () => setState(() {
                                  _slot = BookingSlot.night;
                                  if (!_isEditing && !_userEditedBaseRate) {
                                    _baseAmountController.text = state
                                        .settings
                                        .defaultNightPrice
                                        .toStringAsFixed(0);
                                  }
                                }),
                              ),
                            ),
                          ],
                        ),
                        if (selectedConflict != null) ...[
                          const SizedBox(height: 12),
                          Container(
                            padding: const EdgeInsets.all(12),
                            decoration: BoxDecoration(
                              color: theme.colorScheme.errorContainer,
                              borderRadius: BorderRadius.circular(12),
                              border: Border.all(
                                color: theme.colorScheme.error.withAlpha(120),
                              ),
                            ),
                            child: Row(
                              crossAxisAlignment: CrossAxisAlignment.start,
                              children: [
                                Icon(
                                  Icons.warning_amber_rounded,
                                  color: theme.colorScheme.error,
                                ),
                                const SizedBox(width: 10),
                                Expanded(
                                  child: Column(
                                    crossAxisAlignment:
                                        CrossAxisAlignment.start,
                                    children: [
                                      Text(
                                        strings.slotConflictTitle,
                                        style: TextStyle(
                                          fontWeight: FontWeight.w700,
                                          color: theme
                                              .colorScheme.onErrorContainer,
                                        ),
                                      ),
                                      const SizedBox(height: 2),
                                      Text(
                                        strings.slotConflictDescription(
                                          selectedConflict.customerName,
                                          _slot,
                                        ),
                                        style: TextStyle(
                                          fontSize: 12.5,
                                          color: theme
                                              .colorScheme.onErrorContainer,
                                        ),
                                      ),
                                    ],
                                  ),
                                ),
                              ],
                            ),
                          ),
                        ],
                      ],
                    ),
                  ),
                ),

                const SizedBox(height: 14),

                // 2. Customer & Event Info Card
                Card(
                  child: Padding(
                    padding: const EdgeInsets.all(16),
                    child: Column(
                      crossAxisAlignment: CrossAxisAlignment.start,
                      children: [
                        Text(
                          strings.customerInfo,
                          style: theme.textTheme.titleSmall?.copyWith(
                            fontWeight: FontWeight.w700,
                          ),
                        ),
                        const SizedBox(height: 12),
                        TextFormField(
                          controller: _customerController,
                          textCapitalization: TextCapitalization.words,
                          decoration: InputDecoration(
                            labelText: strings.customerNameLabel,
                            hintText: strings.customerNameHint,
                            prefixIcon: const Icon(Icons.person_outline_rounded),
                          ),
                          validator: (v) => (v == null || v.trim().isEmpty)
                              ? strings.errorRequired
                              : null,
                        ),
                        const SizedBox(height: 12),
                        LayoutBuilder(
                          builder: (context, constraints) {
                            final isWide = constraints.maxWidth > 500;
                            final phoneField = TextFormField(
                              controller: _phoneController,
                              keyboardType: TextInputType.phone,
                              decoration: InputDecoration(
                                labelText: strings.phoneNumberLabel,
                                hintText: strings.phoneNumberHint,
                                prefixIcon: const Icon(Icons.phone_outlined),
                              ),
                              validator: (v) {
                                final digits = (v ?? '').replaceAll(
                                  RegExp(r'\D'),
                                  '',
                                );
                                if (digits.length < 10) {
                                  return strings.errorInvalidPhone;
                                }
                                return null;
                              },
                            );
                            final altPhoneField = TextFormField(
                              controller: _altPhoneController,
                              keyboardType: TextInputType.phone,
                              decoration: InputDecoration(
                                labelText:
                                    '${strings.alternatePhoneLabel} (${strings.optional})',
                                hintText: strings.alternatePhoneHint,
                                prefixIcon: const Icon(
                                  Icons.phone_forwarded_outlined,
                                ),
                              ),
                            );
                            if (isWide) {
                              return Row(
                                children: [
                                  Expanded(child: phoneField),
                                  const SizedBox(width: 12),
                                  Expanded(child: altPhoneField),
                                ],
                              );
                            }
                            return Column(
                              children: [
                                phoneField,
                                const SizedBox(height: 12),
                                altPhoneField,
                              ],
                            );
                          },
                        ),
                        const SizedBox(height: 12),
                        LayoutBuilder(
                          builder: (context, constraints) {
                            final isWide = constraints.maxWidth > 500;
                            final eventDropdown =
                                DropdownButtonFormField<EventType>(
                              initialValue: _eventType,
                              isExpanded: true,
                              decoration: InputDecoration(
                                labelText: strings.eventTypeLabelTitle,
                                prefixIcon: const Icon(
                                  Icons.celebration_outlined,
                                ),
                              ),
                              items: EventType.values
                                  .map(
                                    (e) => DropdownMenuItem(
                                      value: e,
                                      child: Text(
                                        strings.eventTypeLabel(e),
                                        overflow: TextOverflow.ellipsis,
                                      ),
                                    ),
                                  )
                                  .toList(),
                              onChanged: (value) {
                                if (value != null) {
                                  setState(() => _eventType = value);
                                }
                              },
                            );
                            final statusDropdown =
                                DropdownButtonFormField<BookingStatus>(
                              initialValue: _status,
                              isExpanded: true,
                              decoration: InputDecoration(
                                labelText: strings.updateStatusTitle,
                                prefixIcon: const Icon(Icons.flag_outlined),
                              ),
                              items: BookingStatus.values
                                  .map(
                                    (s) => DropdownMenuItem(
                                      value: s,
                                      child: Text(
                                        strings.bookingStatusLabel(s),
                                        overflow: TextOverflow.ellipsis,
                                      ),
                                    ),
                                  )
                                  .toList(),
                              onChanged: (value) {
                                if (value != null) {
                                  setState(() => _status = value);
                                }
                              },
                            );
                            if (isWide) {
                              return Row(
                                children: [
                                  Expanded(child: eventDropdown),
                                  const SizedBox(width: 12),
                                  Expanded(child: statusDropdown),
                                ],
                              );
                            }
                            return Column(
                              children: [
                                eventDropdown,
                                const SizedBox(height: 12),
                                statusDropdown,
                              ],
                            );
                          },
                        ),
                        const SizedBox(height: 12),
                        TextFormField(
                          controller: _addressController,
                          decoration: InputDecoration(
                            labelText:
                                '${strings.addressLabel} (${strings.optional})',
                            hintText: strings.addressHint,
                            prefixIcon: const Icon(Icons.location_on_outlined),
                          ),
                        ),
                      ],
                    ),
                  ),
                ),

                const SizedBox(height: 14),

                // 3. Pricing & Initial Advance Card
                Card(
                  child: Padding(
                    padding: const EdgeInsets.all(16),
                    child: Column(
                      crossAxisAlignment: CrossAxisAlignment.start,
                      children: [
                        Text(
                          strings.paymentSummaryTitle,
                          style: theme.textTheme.titleSmall?.copyWith(
                            fontWeight: FontWeight.w700,
                          ),
                        ),
                        const SizedBox(height: 10),
                        Text(
                          strings.bookingModeLabel,
                          style: TextStyle(
                            fontSize: 12,
                            fontWeight: FontWeight.w600,
                            color: Colors.grey.shade700,
                          ),
                        ),
                        const SizedBox(height: 6),
                        SizedBox(
                          width: double.infinity,
                          child: SegmentedButton<BookingType>(
                            segments: [
                              ButtonSegment<BookingType>(
                                value: BookingType.rental,
                                icon: const Icon(Icons.villa_outlined, size: 17),
                                label: Text(strings.rentalModeLabel),
                              ),
                              ButtonSegment<BookingType>(
                                value: BookingType.package,
                                icon: const Icon(
                                  Icons.restaurant_menu_rounded,
                                  size: 17,
                                ),
                                label: Text(strings.packageModeLabel),
                              ),
                            ],
                            selected: {_bookingType},
                            onSelectionChanged: (sel) {
                              setState(() => _bookingType = sel.first);
                            },
                          ),
                        ),
                        const SizedBox(height: 12),
                        TextFormField(
                          controller: _baseAmountController,
                          keyboardType: const TextInputType.numberWithOptions(
                            decimal: true,
                          ),
                          inputFormatters: [
                            FilteringTextInputFormatter.allow(RegExp(r'[0-9.]')),
                          ],
                          onChanged: (_) => _userEditedBaseRate = true,
                          decoration: InputDecoration(
                            labelText: strings.baseLawnAmountLabel,
                            prefixText: '₹ ',
                            prefixIcon: const Icon(
                              Icons.currency_rupee_rounded,
                            ),
                          ),
                          validator: (v) {
                            final val = double.tryParse(v?.trim() ?? '');
                            if (val == null || val <= 0) {
                              return strings.errorInvalidAmount;
                            }
                            if (_isEditing &&
                                (val + _foodChargesTotal + _extraChargesTotal) <
                                    widget.existingBooking!.paidAmount) {
                              return strings.errorAmountBelowPaid;
                            }
                            return null;
                          },
                        ),
                        if (_bookingType == BookingType.package) ...[
                          const SizedBox(height: 14),
                          Container(
                            padding: const EdgeInsets.all(12),
                            decoration: BoxDecoration(
                              color: const Color(0xFFFFFBEB),
                              borderRadius: BorderRadius.circular(12),
                              border: Border.all(
                                color: const Color(0xFFFDE68A),
                              ),
                            ),
                            child: Column(
                              crossAxisAlignment: CrossAxisAlignment.start,
                              children: [
                                Row(
                                  children: [
                                    const Icon(
                                      Icons.restaurant_menu_rounded,
                                      size: 17,
                                      color: Color(0xFFB45309),
                                    ),
                                    const SizedBox(width: 6),
                                    Expanded(
                                      child: Text(
                                        strings.foodCateringSection,
                                        style: const TextStyle(
                                          fontWeight: FontWeight.w700,
                                          fontSize: 13.5,
                                          color: Color(0xFF92400E),
                                        ),
                                      ),
                                    ),
                                  ],
                                ),
                                const SizedBox(height: 10),
                                Row(
                                  children: [
                                    Expanded(
                                      child: TextFormField(
                                        controller: _guestCountController,
                                        keyboardType: TextInputType.number,
                                        inputFormatters: [
                                          FilteringTextInputFormatter.digitsOnly,
                                        ],
                                        decoration: InputDecoration(
                                          labelText: strings.guestCountLabel,
                                          prefixIcon: const Icon(
                                            Icons.groups_outlined,
                                            size: 18,
                                          ),
                                          filled: true,
                                          fillColor: Colors.white,
                                        ),
                                        validator: (v) {
                                          if (_bookingType !=
                                              BookingType.package) {
                                            return null;
                                          }
                                          final val =
                                              int.tryParse(v?.trim() ?? '');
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
                                        controller: _perPlateRateController,
                                        keyboardType: const TextInputType
                                            .numberWithOptions(decimal: true),
                                        inputFormatters: [
                                          FilteringTextInputFormatter.allow(
                                            RegExp(r'[0-9.]'),
                                          ),
                                        ],
                                        decoration: InputDecoration(
                                          labelText: strings.perPlateRateLabel,
                                          prefixText: '₹ ',
                                          filled: true,
                                          fillColor: Colors.white,
                                        ),
                                        validator: (v) {
                                          if (_bookingType !=
                                              BookingType.package) {
                                            return null;
                                          }
                                          final val =
                                              double.tryParse(v?.trim() ?? '');
                                          if (val == null || val <= 0) {
                                            return strings.errorInvalidAmount;
                                          }
                                          return null;
                                        },
                                      ),
                                    ),
                                  ],
                                ),
                                const SizedBox(height: 10),
                                TextFormField(
                                  controller: _foodDetailsController,
                                  decoration: InputDecoration(
                                    labelText:
                                        '${strings.foodDetailsLabel} (${strings.optional})',
                                    hintText: strings.foodDetailsHint,
                                    filled: true,
                                    fillColor: Colors.white,
                                  ),
                                ),
                                if (foodTotal > 0) ...[
                                  const SizedBox(height: 8),
                                  Row(
                                    mainAxisAlignment:
                                        MainAxisAlignment.spaceBetween,
                                    children: [
                                      Expanded(
                                        child: Text(
                                          strings.foodChargesLabel,
                                          style: const TextStyle(
                                            fontWeight: FontWeight.w700,
                                            fontSize: 12.5,
                                            color: Color(0xFF92400E),
                                          ),
                                        ),
                                      ),
                                      const SizedBox(width: 8),
                                      Text(
                                        strings.formatCurrency(foodTotal),
                                        style: const TextStyle(
                                          fontWeight: FontWeight.w800,
                                          fontSize: 14.5,
                                          color: Color(0xFFB45309),
                                        ),
                                      ),
                                    ],
                                  ),
                                ],
                              ],
                            ),
                          ),
                        ],
                        if (!_isEditing) ...[
                          const SizedBox(height: 8),
                          Align(
                            alignment: Alignment.centerLeft,
                            child: ActionChip(
                              avatar: const Icon(
                                Icons.flash_on_rounded,
                                size: 16,
                              ),
                              label: Text(
                                strings.useDefaultRateLabel(
                                  _slot == BookingSlot.day
                                      ? state.settings.defaultDayPrice
                                      : state.settings.defaultNightPrice,
                                ),
                              ),
                              onPressed: () {
                                final rate = _slot == BookingSlot.day
                                    ? state.settings.defaultDayPrice
                                    : state.settings.defaultNightPrice;
                                setState(() {
                                  _userEditedBaseRate = false;
                                  _baseAmountController.text =
                                      rate.toStringAsFixed(0);
                                });
                              },
                            ),
                          ),
                        ],
                        const SizedBox(height: 14),
                        Row(
                          mainAxisAlignment: MainAxisAlignment.spaceBetween,
                          children: [
                            Expanded(
                              child: Text(
                                strings.extraChargesLabel,
                                style: theme.textTheme.titleSmall?.copyWith(
                                  fontWeight: FontWeight.w700,
                                ),
                              ),
                            ),
                            OutlinedButton.icon(
                              onPressed: () => _showExtraItemDialog(),
                              icon: const Icon(Icons.add_rounded, size: 18),
                              label: Text(strings.addExtraItem),
                            ),
                          ],
                        ),
                        const SizedBox(height: 8),
                        if (_extraItems.isEmpty)
                          Container(
                            width: double.infinity,
                            padding: const EdgeInsets.all(12),
                            decoration: BoxDecoration(
                              color: const Color(0xFFF8FAFC),
                              borderRadius: BorderRadius.circular(10),
                              border: Border.all(color: Colors.grey.shade200),
                            ),
                            child: Text(
                              strings.noExtraItemsHint,
                              style: TextStyle(
                                fontSize: 12.5,
                                color: Colors.grey.shade600,
                              ),
                            ),
                          )
                        else ...[
                          ...List.generate(_extraItems.length, (i) {
                            final item = _extraItems[i];
                            return ExtraItemRow(
                              item: item,
                              onIncrement: () => _adjustExtraItemQty(i, 1),
                              onDecrement: item.quantity > 1
                                  ? () => _adjustExtraItemQty(i, -1)
                                  : null,
                              onEdit: () => _showExtraItemDialog(
                                existing: item,
                                editIndex: i,
                              ),
                              onDelete: () async {
                                final confirmed =
                                    await showDualDeleteConfirmation(
                                  context,
                                  title: strings.delete,
                                  message: strings.confirmPermanentDeleteMessage,
                                  itemName: item.content,
                                );
                                if (confirmed && mounted) {
                                  setState(() => _extraItems.removeAt(i));
                                }
                              },
                            );
                          }),
                        ],
                        const SizedBox(height: 12),
                        Container(
                          width: double.infinity,
                          padding: const EdgeInsets.symmetric(
                            horizontal: 12,
                            vertical: 10,
                          ),
                          decoration: BoxDecoration(
                            color: const Color(0xFFECFDF5),
                            borderRadius: BorderRadius.circular(12),
                            border: Border.all(
                              color: theme.colorScheme.primary.withAlpha(80),
                            ),
                          ),
                          child: Column(
                            crossAxisAlignment: CrossAxisAlignment.start,
                            children: [
                              Row(
                                mainAxisAlignment:
                                    MainAxisAlignment.spaceBetween,
                                children: [
                                  Expanded(
                                    child: Text(
                                      strings.totalPayableHeading,
                                      style: const TextStyle(
                                        fontWeight: FontWeight.w700,
                                        fontSize: 13.5,
                                      ),
                                    ),
                                  ),
                                  Text(
                                    strings.formatCurrency(parsedTotal),
                                    style: TextStyle(
                                      fontWeight: FontWeight.w900,
                                      fontSize: 17,
                                      color: theme.colorScheme.primary,
                                    ),
                                  ),
                                ],
                              ),
                              if (foodTotal > 0 || extraTotal > 0) ...[
                                const SizedBox(height: 3),
                                Text(
                                  [
                                    '${strings.baseLawnRentLine}: ${strings.formatCurrency(parsedBase)}',
                                    if (foodTotal > 0)
                                      '${strings.foodChargesLabel}: ${strings.formatCurrency(foodTotal)}',
                                    if (extraTotal > 0)
                                      '${strings.extraChargesLabel}: ${strings.formatCurrency(extraTotal)}',
                                  ].join(' + '),
                                  style: TextStyle(
                                    fontSize: 11.5,
                                    color: Colors.grey.shade700,
                                    fontWeight: FontWeight.w600,
                                  ),
                                ),
                              ],
                            ],
                          ),
                        ),
                        if (!_isEditing) ...[
                          const SizedBox(height: 12),
                          LayoutBuilder(
                            builder: (context, constraints) {
                              final isWide = constraints.maxWidth > 500;
                              final advAmountField = TextFormField(
                                controller: _initialAdvanceController,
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
                                  labelText: strings.initialAdvanceLabel,
                                  prefixText: '₹ ',
                                  prefixIcon: const Icon(Icons.payments_outlined),
                                ),
                                validator: (v) {
                                  final txt = v?.trim() ?? '';
                                  final adv = double.tryParse(txt);
                                  if (txt.isEmpty || adv == null || adv <= 0) {
                                    return strings.errorAdvanceRequired;
                                  }
                                  final base = double.tryParse(
                                        _baseAmountController.text.trim(),
                                      ) ??
                                      0.0;
                                  final grandTotal = base +
                                      _foodChargesTotal +
                                      _extraChargesTotal;
                                  if (grandTotal > 0 && adv > grandTotal) {
                                    return strings.errorAdvanceExceedsTotal;
                                  }
                                  return null;
                                },
                              );
                              final modeField =
                                  DropdownButtonFormField<PaymentMode>(
                                initialValue: _advanceMode,
                                isExpanded: true,
                                decoration: InputDecoration(
                                  labelText: strings.paymentModeTitle,
                                ),
                                items: PaymentMode.values
                                    .map(
                                      (m) => DropdownMenuItem(
                                        value: m,
                                        child: Text(
                                          strings.paymentModeLabel(m),
                                          overflow: TextOverflow.ellipsis,
                                        ),
                                      ),
                                    )
                                    .toList(),
                                onChanged: (val) {
                                  if (val != null) {
                                    setState(() => _advanceMode = val);
                                  }
                                },
                              );
                              if (isWide) {
                                return Row(
                                  children: [
                                    Expanded(child: advAmountField),
                                    const SizedBox(width: 12),
                                    Expanded(child: modeField),
                                  ],
                                );
                              }
                              return Column(
                                children: [
                                  advAmountField,
                                  const SizedBox(height: 12),
                                  modeField,
                                ],
                              );
                            },
                          ),
                          const SizedBox(height: 10),
                          InkWell(
                            onTap: _pickAdvanceDate,
                            borderRadius: BorderRadius.circular(12),
                            child: InputDecorator(
                              decoration: InputDecoration(
                                labelText: strings.advanceDateLabel,
                                prefixIcon: const Icon(
                                  Icons.event_note_rounded,
                                ),
                              ),
                              child: Text(strings.formatDate(_advanceDate)),
                            ),
                          ),
                        ],

                        const SizedBox(height: 14),
                        Container(
                          padding: const EdgeInsets.all(12),
                          decoration: BoxDecoration(
                            color: theme.colorScheme.primaryContainer
                                .withAlpha(90),
                            borderRadius: BorderRadius.circular(12),
                          ),
                          child: Column(
                            children: [
                              if (extraTotal > 0) ...[
                                Wrap(
                                  spacing: 12,
                                  runSpacing: 4,
                                  alignment: WrapAlignment.spaceBetween,
                                  children: [
                                    Text(
                                      '${strings.baseLawnAmountLabel}: ${strings.formatCurrency(parsedBase)}',
                                      style: TextStyle(
                                        fontSize: 12,
                                        color: Colors.grey.shade700,
                                        fontWeight: FontWeight.w500,
                                      ),
                                    ),
                                    Text(
                                      '+ ${strings.extraChargesLabel}: ${strings.formatCurrency(extraTotal)}',
                                      style: TextStyle(
                                        fontSize: 12,
                                        color: theme.colorScheme.primary,
                                        fontWeight: FontWeight.w700,
                                      ),
                                    ),
                                  ],
                                ),
                                const Divider(height: 14),
                              ],
                              Row(
                                children: [
                                  Expanded(
                                    child: _PreviewStat(
                                      label: extraTotal > 0
                                          ? strings.grandTotalLabel
                                          : strings.totalLabel,
                                      value:
                                          strings.formatCurrency(parsedTotal),
                                      color: const Color(0xFF1F2937),
                                    ),
                                  ),
                                  const SizedBox(width: 8),
                                  Expanded(
                                    child: _PreviewStat(
                                      label: strings.paidLabel,
                                      value: strings.formatCurrency(parsedPaid),
                                      color: AppTheme.paidFg,
                                    ),
                                  ),
                                  const SizedBox(width: 8),
                                  Expanded(
                                    child: _PreviewStat(
                                      label: strings.remainingLabel,
                                      value: strings.formatCurrency(
                                        previewRemaining,
                                      ),
                                      color: previewRemaining > 0
                                          ? AppTheme.pendingFg
                                          : AppTheme.paidFg,
                                    ),
                                  ),
                                ],
                              ),
                            ],
                          ),
                        ),
                      ],
                    ),
                  ),
                ),

                const SizedBox(height: 20),

                FilledButton.icon(
                  onPressed: (selectedConflict != null || _isSubmitting)
                      ? null
                      : _saveBooking,
                  icon: _isSubmitting
                      ? const SizedBox(
                          width: 18,
                          height: 18,
                          child: CircularProgressIndicator(
                            strokeWidth: 2,
                            color: Colors.white,
                          ),
                        )
                      : const Icon(Icons.check_circle_outline_rounded),
                  label: Text(
                    _isEditing
                        ? strings.updateBookingButton
                        : strings.saveBookingButton,
                  ),
                ),
                const SizedBox(height: 24),
              ],
            ),
          ),
        ),
      ),
    );
  }
}

class _SlotChoiceCard extends StatelessWidget {
  const _SlotChoiceCard({
    required this.slot,
    required this.title,
    required this.timing,
    required this.defaultRate,
    required this.isSelected,
    required this.conflictBooking,
    required this.onTap,
  });

  final BookingSlot slot;
  final String title;
  final String timing;
  final double defaultRate;
  final bool isSelected;
  final Booking? conflictBooking;
  final VoidCallback onTap;

  @override
  Widget build(BuildContext context) {
    final strings = AppScope.of(context).strings;
    final theme = Theme.of(context);
    final isDay = slot == BookingSlot.day;
    final hasConflict = conflictBooking != null;

    final accentColor = hasConflict
        ? theme.colorScheme.error
        : (isDay ? AppTheme.daySlotBorder : AppTheme.nightSlotBorder);

    return Material(
      color: isSelected
          ? accentColor.withAlpha(28)
          : (hasConflict ? Colors.red.shade50 : Colors.grey.shade50),
      borderRadius: BorderRadius.circular(14),
      child: InkWell(
        onTap: onTap,
        borderRadius: BorderRadius.circular(14),
        child: Container(
          padding: const EdgeInsets.all(12),
          decoration: BoxDecoration(
            borderRadius: BorderRadius.circular(14),
            border: Border.all(
              color: isSelected ? accentColor : Colors.grey.shade300,
              width: isSelected ? 2 : 1,
            ),
          ),
          child: Column(
            crossAxisAlignment: CrossAxisAlignment.start,
            children: [
              Row(
                children: [
                  Icon(
                    isDay
                        ? Icons.wb_sunny_rounded
                        : Icons.nightlight_round,
                    size: 18,
                    color: hasConflict
                        ? theme.colorScheme.error
                        : (isDay
                              ? AppTheme.daySlotFg
                              : AppTheme.nightSlotFg),
                  ),
                  const SizedBox(width: 6),
                  Expanded(
                    child: Text(
                      title,
                      style: const TextStyle(
                        fontWeight: FontWeight.w700,
                        fontSize: 14,
                      ),
                    ),
                  ),
                  if (isSelected)
                    Icon(
                      Icons.check_circle_rounded,
                      size: 18,
                      color: accentColor,
                    ),
                ],
              ),
              const SizedBox(height: 4),
              Text(
                timing,
                style: TextStyle(fontSize: 11.5, color: Colors.grey.shade700),
              ),
              const SizedBox(height: 4),
              Text(
                strings.basicRatePillLabel(defaultRate),
                maxLines: 1,
                overflow: TextOverflow.ellipsis,
                style: TextStyle(
                  fontSize: 11.5,
                  fontWeight: FontWeight.w700,
                  color: theme.colorScheme.primary,
                ),
              ),
              const SizedBox(height: 4),
              Text(
                hasConflict
                    ? '${strings.booked}: ${conflictBooking!.customerName}'
                    : strings.available,
                maxLines: 1,
                overflow: TextOverflow.ellipsis,
                style: TextStyle(
                  fontSize: 11.5,
                  fontWeight: FontWeight.w700,
                  color: hasConflict
                      ? theme.colorScheme.error
                      : AppTheme.paidFg,
                ),
              ),
            ],
          ),
        ),
      ),
    );
  }
}

class _PreviewStat extends StatelessWidget {
  const _PreviewStat({
    required this.label,
    required this.value,
    required this.color,
  });

  final String label;
  final String value;
  final Color color;

  @override
  Widget build(BuildContext context) {
    return Column(
      crossAxisAlignment: CrossAxisAlignment.start,
      children: [
        Text(
          label,
          style: TextStyle(fontSize: 11.5, color: Colors.grey.shade700),
        ),
        const SizedBox(height: 2),
        Text(
          value,
          style: TextStyle(
            fontSize: 14.5,
            fontWeight: FontWeight.w800,
            color: color,
          ),
        ),
      ],
    );
  }
}
