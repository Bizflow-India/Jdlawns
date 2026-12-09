import 'package:flutter/material.dart';
import 'package:flutter/services.dart';

import '../app_state.dart';
import '../core/theme/app_theme.dart';
import '../widgets/badges.dart';
import '../widgets/dual_delete_dialog.dart';

/// Daily Staff & Attendance management screen for JD Lawns.
///
/// Supports adding, editing, and dual-confirm deleting staff members, plus
/// marking Present / Half Day / Absent attendance for any date with live
/// daily payable wage totals.
class StaffAttendanceScreen extends StatelessWidget {
  const StaffAttendanceScreen({super.key});

  Future<void> _showStaffFormDialog(
    BuildContext context, {
    StaffMember? existing,
  }) {
    return showDialog<void>(
      context: context,
      builder: (_) => _StaffFormDialog(existing: existing),
    );
  }

  Future<void> _confirmDeleteStaff(
    BuildContext context,
    StaffMember member,
  ) async {
    final state = AppScope.read(context);
    final strings = state.strings;
    final confirmed = await showDualDeleteConfirmation(
      context,
      title: strings.delete,
      message: strings.confirmPermanentDeleteMessage,
      itemName: '${member.name} (${member.role})',
    );
    if (!confirmed || !context.mounted) return;
    await state.deleteStaffMember(member.id);
    if (context.mounted) {
      ScaffoldMessenger.of(context).showSnackBar(
        SnackBar(content: Text(strings.staffDeletedSuccess)),
      );
    }
  }

  @override
  Widget build(BuildContext context) {
    final state = AppScope.of(context);
    final strings = state.strings;
    final theme = Theme.of(context);
    final date = state.attendanceDate;
    final staffList = state.staffMembers;
    final attendance = state.attendanceByStaffId;

    var presentCount = 0;
    var halfDayCount = 0;
    var absentCount = 0;
    var payableWages = 0.0;

    for (final member in staffList) {
      final st = attendance[member.id];
      if (st == AttendanceStatus.present) {
        presentCount++;
        payableWages += member.dailyWage;
      } else if (st == AttendanceStatus.halfDay) {
        halfDayCount++;
        payableWages += member.dailyWage * 0.5;
      } else if (st == AttendanceStatus.absent) {
        absentCount++;
      }
    }

    return Scaffold(
      appBar: AppBar(
        title: Text(strings.staffAttendanceTitle),
        actions: [
          const Padding(
            padding: EdgeInsets.only(right: 8),
            child: LanguageToggleButton(),
          ),
        ],
      ),
      floatingActionButton: FloatingActionButton.extended(
        onPressed: () => _showStaffFormDialog(context),
        icon: const Icon(Icons.person_add_alt_1_rounded),
        label: Text(strings.addStaffTitle),
      ),
      body: Center(
        child: ConstrainedBox(
          constraints: const BoxConstraints(maxWidth: 760),
          child: ListView(
            padding: const EdgeInsets.fromLTRB(16, 12, 16, 96),
            children: [
              // Date Switcher Card
              Card(
                child: Padding(
                  padding: const EdgeInsets.symmetric(
                    horizontal: 12,
                    vertical: 10,
                  ),
                  child: Row(
                    children: [
                      IconButton.outlined(
                        visualDensity: VisualDensity.compact,
                        onPressed: () => state.loadAttendanceForDate(
                          date.subtract(const Duration(days: 1)),
                        ),
                        icon: const Icon(Icons.chevron_left_rounded),
                      ),
                      Expanded(
                        child: InkWell(
                          borderRadius: BorderRadius.circular(10),
                          onTap: () async {
                            final picked = await showDatePicker(
                              context: context,
                              initialDate: date,
                              firstDate: DateTime(2020),
                              lastDate: DateTime(2035),
                            );
                            if (picked != null) {
                              await state.loadAttendanceForDate(picked);
                            }
                          },
                          child: Column(
                            children: [
                              Text(
                                strings.formatDateWithWeekday(date),
                                style: const TextStyle(
                                  fontWeight: FontWeight.w800,
                                  fontSize: 14.5,
                                ),
                              ),
                              Text(
                                strings.formatRelativeTag(date),
                                style: TextStyle(
                                  fontSize: 11.5,
                                  color: theme.colorScheme.primary,
                                  fontWeight: FontWeight.w600,
                                ),
                              ),
                            ],
                          ),
                        ),
                      ),
                      IconButton.outlined(
                        visualDensity: VisualDensity.compact,
                        onPressed: () => state.loadAttendanceForDate(
                          date.add(const Duration(days: 1)),
                        ),
                        icon: const Icon(Icons.chevron_right_rounded),
                      ),
                    ],
                  ),
                ),
              ),

              const SizedBox(height: 10),

              // Summary Strip
              Card(
                color: const Color(0xFFF0FDF4),
                child: Padding(
                  padding: const EdgeInsets.all(12),
                  child: Row(
                    children: [
                      Expanded(
                        child: _StatPill(
                          label: strings.presentLabel,
                          value: '$presentCount',
                          color: AppTheme.paidFg,
                        ),
                      ),
                      Expanded(
                        child: _StatPill(
                          label: strings.halfDayLabel,
                          value: '$halfDayCount',
                          color: AppTheme.pendingFg,
                        ),
                      ),
                      Expanded(
                        child: _StatPill(
                          label: strings.absentLabel,
                          value: '$absentCount',
                          color: theme.colorScheme.error,
                        ),
                      ),
                      Expanded(
                        flex: 2,
                        child: _StatPill(
                          label: strings.todayWagesLabel,
                          value: strings.formatCurrency(payableWages),
                          color: theme.colorScheme.primary,
                        ),
                      ),
                    ],
                  ),
                ),
              ),

              const SizedBox(height: 12),

              if (staffList.isEmpty)
                Card(
                  child: Padding(
                    padding: const EdgeInsets.all(24),
                    child: Column(
                      children: [
                        Icon(
                          Icons.groups_outlined,
                          size: 40,
                          color: Colors.grey.shade400,
                        ),
                        const SizedBox(height: 10),
                        Text(
                          strings.noStaffYet,
                          textAlign: TextAlign.center,
                          style: TextStyle(color: Colors.grey.shade600),
                        ),
                      ],
                    ),
                  ),
                )
              else
                ...staffList.map((member) {
                  final currentStatus = attendance[member.id];
                  return Card(
                    margin: const EdgeInsets.only(bottom: 10),
                    child: Padding(
                      padding: const EdgeInsets.all(12),
                      child: Column(
                        crossAxisAlignment: CrossAxisAlignment.start,
                        children: [
                          Row(
                            children: [
                              CircleAvatar(
                                radius: 18,
                                backgroundColor:
                                    theme.colorScheme.primaryContainer,
                                child: Text(
                                  member.name.isNotEmpty
                                      ? member.name[0].toUpperCase()
                                      : 'S',
                                  style: TextStyle(
                                    fontWeight: FontWeight.w800,
                                    color: theme.colorScheme.primary,
                                  ),
                                ),
                              ),
                              const SizedBox(width: 10),
                              Expanded(
                                child: Column(
                                  crossAxisAlignment: CrossAxisAlignment.start,
                                  children: [
                                    Text(
                                      member.name,
                                      style: const TextStyle(
                                        fontWeight: FontWeight.w800,
                                        fontSize: 14.5,
                                      ),
                                    ),
                                    Text(
                                      [
                                        if (member.role.isNotEmpty) member.role,
                                        if (member.dailyWage > 0)
                                          '${strings.formatCurrency(member.dailyWage)}/day',
                                        if (member.phone.isNotEmpty)
                                          member.phone,
                                      ].join(' • '),
                                      style: TextStyle(
                                        fontSize: 12,
                                        color: Colors.grey.shade600,
                                      ),
                                    ),
                                  ],
                                ),
                              ),
                              IconButton(
                                visualDensity: VisualDensity.compact,
                                icon: const Icon(Icons.edit_outlined, size: 18),
                                tooltip: strings.editStaffTitle,
                                onPressed: () => _showStaffFormDialog(
                                  context,
                                  existing: member,
                                ),
                              ),
                              IconButton(
                                visualDensity: VisualDensity.compact,
                                icon: Icon(
                                  Icons.delete_outline_rounded,
                                  size: 18,
                                  color: theme.colorScheme.error,
                                ),
                                tooltip: strings.delete,
                                onPressed: () =>
                                    _confirmDeleteStaff(context, member),
                              ),
                            ],
                          ),
                          const SizedBox(height: 10),
                          Row(
                            children: [
                              Expanded(
                                child: _AttendanceChoice(
                                  label: strings.presentLabel,
                                  selected:
                                      currentStatus == AttendanceStatus.present,
                                  activeColor: AppTheme.paidFg,
                                  activeBg: AppTheme.paidBg,
                                  onTap: () => state.markStaffAttendance(
                                    member,
                                    date,
                                    AttendanceStatus.present,
                                  ),
                                ),
                              ),
                              const SizedBox(width: 6),
                              Expanded(
                                child: _AttendanceChoice(
                                  label: strings.halfDayLabel,
                                  selected:
                                      currentStatus == AttendanceStatus.halfDay,
                                  activeColor: AppTheme.pendingFg,
                                  activeBg: AppTheme.pendingBg,
                                  onTap: () => state.markStaffAttendance(
                                    member,
                                    date,
                                    AttendanceStatus.halfDay,
                                  ),
                                ),
                              ),
                              const SizedBox(width: 6),
                              Expanded(
                                child: _AttendanceChoice(
                                  label: strings.absentLabel,
                                  selected:
                                      currentStatus == AttendanceStatus.absent,
                                  activeColor: theme.colorScheme.error,
                                  activeBg: const Color(0xFFFEE2E2),
                                  onTap: () => state.markStaffAttendance(
                                    member,
                                    date,
                                    AttendanceStatus.absent,
                                  ),
                                ),
                              ),
                            ],
                          ),
                        ],
                      ),
                    ),
                  );
                }),
            ],
          ),
        ),
      ),
    );
  }
}

class _StatPill extends StatelessWidget {
  const _StatPill({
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
      children: [
        Text(
          value,
          style: TextStyle(
            fontWeight: FontWeight.w800,
            fontSize: 15,
            color: color,
          ),
        ),
        Text(
          label,
          maxLines: 1,
          overflow: TextOverflow.ellipsis,
          style: TextStyle(
            fontSize: 11,
            color: Colors.grey.shade700,
            fontWeight: FontWeight.w600,
          ),
        ),
      ],
    );
  }
}

class _AttendanceChoice extends StatelessWidget {
  const _AttendanceChoice({
    required this.label,
    required this.selected,
    required this.activeColor,
    required this.activeBg,
    required this.onTap,
  });

  final String label;
  final bool selected;
  final Color activeColor;
  final Color activeBg;
  final VoidCallback onTap;

  @override
  Widget build(BuildContext context) {
    return Material(
      color: selected ? activeBg : Colors.grey.shade100,
      borderRadius: BorderRadius.circular(10),
      child: InkWell(
        borderRadius: BorderRadius.circular(10),
        onTap: onTap,
        child: Container(
          padding: const EdgeInsets.symmetric(vertical: 8, horizontal: 4),
          alignment: Alignment.center,
          decoration: BoxDecoration(
            borderRadius: BorderRadius.circular(10),
            border: Border.all(
              color: selected ? activeColor : Colors.grey.shade300,
              width: selected ? 1.5 : 1,
            ),
          ),
          child: Text(
            label,
            maxLines: 1,
            overflow: TextOverflow.ellipsis,
            style: TextStyle(
              fontSize: 12,
              fontWeight: selected ? FontWeight.w800 : FontWeight.w600,
              color: selected ? activeColor : Colors.grey.shade700,
            ),
          ),
        ),
      ),
    );
  }
}

class _StaffFormDialog extends StatefulWidget {
  const _StaffFormDialog({this.existing});

  final StaffMember? existing;

  @override
  State<_StaffFormDialog> createState() => _StaffFormDialogState();
}

class _StaffFormDialogState extends State<_StaffFormDialog> {
  final _formKey = GlobalKey<FormState>();
  late final TextEditingController _nameCtrl;
  late final TextEditingController _roleCtrl;
  late final TextEditingController _phoneCtrl;
  late final TextEditingController _wageCtrl;
  bool _isSaving = false;

  @override
  void initState() {
    super.initState();
    final existing = widget.existing;
    _nameCtrl = TextEditingController(text: existing?.name ?? '');
    _roleCtrl = TextEditingController(text: existing?.role ?? '');
    _phoneCtrl = TextEditingController(text: existing?.phone ?? '');
    _wageCtrl = TextEditingController(
      text: (existing != null && existing.dailyWage > 0)
          ? existing.dailyWage.toStringAsFixed(0)
          : '',
    );
  }

  @override
  void dispose() {
    _nameCtrl.dispose();
    _roleCtrl.dispose();
    _phoneCtrl.dispose();
    _wageCtrl.dispose();
    super.dispose();
  }

  @override
  Widget build(BuildContext context) {
    final state = AppScope.read(context);
    final strings = state.strings;
    final existing = widget.existing;

    return AlertDialog(
      title: Text(
        existing == null ? strings.addStaffTitle : strings.editStaffTitle,
      ),
      content: Form(
        key: _formKey,
        child: SingleChildScrollView(
          child: Column(
            mainAxisSize: MainAxisSize.min,
            children: [
              TextFormField(
                controller: _nameCtrl,
                textCapitalization: TextCapitalization.words,
                decoration: InputDecoration(
                  labelText: strings.staffNameLabel,
                  prefixIcon: const Icon(Icons.person_outline_rounded),
                ),
                validator: (v) => (v == null || v.trim().isEmpty)
                    ? strings.errorRequired
                    : null,
              ),
              const SizedBox(height: 10),
              TextFormField(
                controller: _roleCtrl,
                textCapitalization: TextCapitalization.words,
                decoration: InputDecoration(
                  labelText: strings.staffRoleLabel,
                  hintText: strings.staffRoleHint,
                  prefixIcon: const Icon(Icons.work_outline_rounded),
                ),
              ),
              const SizedBox(height: 10),
              TextFormField(
                controller: _phoneCtrl,
                keyboardType: TextInputType.phone,
                inputFormatters: [
                  FilteringTextInputFormatter.allow(RegExp(r'[0-9+\s-]')),
                ],
                decoration: InputDecoration(
                  labelText: '${strings.phoneLabel} (${strings.optional})',
                  prefixIcon: const Icon(Icons.phone_outlined),
                ),
              ),
              const SizedBox(height: 10),
              TextFormField(
                controller: _wageCtrl,
                keyboardType: const TextInputType.numberWithOptions(
                  decimal: true,
                ),
                inputFormatters: [
                  FilteringTextInputFormatter.allow(RegExp(r'[0-9.]')),
                ],
                decoration: InputDecoration(
                  labelText: strings.dailyWageLabel,
                  prefixText: '₹ ',
                  prefixIcon: const Icon(Icons.currency_rupee_rounded),
                ),
                validator: (v) {
                  final txt = v?.trim() ?? '';
                  if (txt.isEmpty) return null;
                  final val = double.tryParse(txt);
                  if (val == null || val < 0) {
                    return strings.errorNegativeAmount;
                  }
                  return null;
                },
              ),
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
                  final member = StaffMember(
                    id: existing?.id ??
                        'stf_${DateTime.now().microsecondsSinceEpoch}',
                    name: _nameCtrl.text.trim(),
                    role: _roleCtrl.text.trim(),
                    phone: _phoneCtrl.text.trim(),
                    dailyWage: double.tryParse(_wageCtrl.text.trim()) ?? 0.0,
                  );
                  setState(() => _isSaving = true);
                  try {
                    await state.saveStaffMember(member);
                    if (!mounted) return;
                    navigator.pop();
                    messenger.showSnackBar(
                      SnackBar(content: Text(strings.staffSavedSuccess)),
                    );
                  } finally {
                    if (mounted) setState(() => _isSaving = false);
                  }
                },
          child: Text(strings.save),
        ),
      ],
    );
  }
}
