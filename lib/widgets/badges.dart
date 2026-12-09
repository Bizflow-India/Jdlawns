import 'package:flutter/material.dart';

import '../app_state.dart';
import '../core/theme/app_theme.dart';

/// Compact badge showing whether a booking occupies the Day or Night slot.
class SlotBadge extends StatelessWidget {
  const SlotBadge({
    super.key,
    required this.slot,
    this.compact = false,
    this.stringsOverride,
  });

  final BookingSlot slot;
  final bool compact;
  final AppStrings? stringsOverride;

  @override
  Widget build(BuildContext context) {
    final strings = stringsOverride ?? AppScope.of(context).strings;
    final isDay = slot == BookingSlot.day;
    final fg = isDay ? AppTheme.daySlotFg : AppTheme.nightSlotFg;
    final bg = isDay ? AppTheme.daySlotBg : AppTheme.nightSlotBg;

    return Container(
      padding: EdgeInsets.symmetric(
        horizontal: compact ? 8 : 10,
        vertical: compact ? 3 : 5,
      ),
      decoration: BoxDecoration(
        color: bg,
        borderRadius: BorderRadius.circular(20),
        border: Border.all(
          color: (isDay ? AppTheme.daySlotBorder : AppTheme.nightSlotBorder)
              .withAlpha(110),
        ),
      ),
      child: Row(
        mainAxisSize: MainAxisSize.min,
        children: [
          Icon(
            isDay ? Icons.wb_sunny_rounded : Icons.nightlight_round,
            size: compact ? 13 : 15,
            color: fg,
          ),
          const SizedBox(width: 4),
          Text(
            compact ? strings.slotShortLabel(slot) : strings.slotLabel(slot),
            style: TextStyle(
              fontSize: compact ? 11.5 : 12,
              fontWeight: FontWeight.w700,
              color: fg,
            ),
          ),
        ],
      ),
    );
  }
}

/// Badge indicating lifecycle status of a booking.
class StatusBadge extends StatelessWidget {
  const StatusBadge({super.key, required this.status});

  final BookingStatus status;

  @override
  Widget build(BuildContext context) {
    final strings = AppScope.of(context).strings;
    final (Color fg, Color bg, IconData icon) = switch (status) {
      BookingStatus.confirmed => (
          AppTheme.paidFg,
          AppTheme.paidBg,
          Icons.check_circle_outline_rounded,
        ),
      BookingStatus.tentative => (
          AppTheme.tentativeFg,
          AppTheme.tentativeBg,
          Icons.schedule_rounded,
        ),
      BookingStatus.completed => (
          const Color(0xFF0369A1),
          const Color(0xFFE0F2FE),
          Icons.verified_rounded,
        ),
      BookingStatus.cancelled => (
          AppTheme.cancelledFg,
          AppTheme.cancelledBg,
          Icons.cancel_outlined,
        ),
    };

    return Container(
      padding: const EdgeInsets.symmetric(horizontal: 9, vertical: 4),
      decoration: BoxDecoration(
        color: bg,
        borderRadius: BorderRadius.circular(20),
      ),
      child: Row(
        mainAxisSize: MainAxisSize.min,
        children: [
          Icon(icon, size: 13, color: fg),
          const SizedBox(width: 4),
          Text(
            strings.bookingStatusLabel(status),
            style: TextStyle(
              fontSize: 11.5,
              fontWeight: FontWeight.w600,
              color: fg,
            ),
          ),
        ],
      ),
    );
  }
}

/// Badge highlighting whether a booking is Fully Paid or has a Pending Balance.
class PaymentStatusBadge extends StatelessWidget {
  const PaymentStatusBadge({super.key, required this.booking});

  final Booking booking;

  @override
  Widget build(BuildContext context) {
    if (!booking.isActive) return const SizedBox.shrink();
    final strings = AppScope.of(context).strings;
    final paid = booking.isFullyPaid;
    final fg = paid ? AppTheme.paidFg : AppTheme.pendingFg;
    final bg = paid ? AppTheme.paidBg : AppTheme.pendingBg;

    return Container(
      padding: const EdgeInsets.symmetric(horizontal: 9, vertical: 4),
      decoration: BoxDecoration(
        color: bg,
        borderRadius: BorderRadius.circular(20),
      ),
      child: Row(
        mainAxisSize: MainAxisSize.min,
        children: [
          Icon(
            paid ? Icons.task_alt_rounded : Icons.pending_actions_rounded,
            size: 13,
            color: fg,
          ),
          const SizedBox(width: 4),
          Text(
            paid ? strings.fullyPaidBadge : strings.paymentPendingBadge,
            style: TextStyle(
              fontSize: 11.5,
              fontWeight: FontWeight.w600,
              color: fg,
            ),
          ),
        ],
      ),
    );
  }
}

/// Bilingual toggle button placed in the AppBar to switch between EN & मराठी.
class LanguageToggleButton extends StatelessWidget {
  const LanguageToggleButton({super.key});

  @override
  Widget build(BuildContext context) {
    final state = AppScope.of(context);
    final strings = state.strings;
    final theme = Theme.of(context);

    return Tooltip(
      message: strings.switchLanguageTooltip,
      child: Padding(
        padding: const EdgeInsets.symmetric(horizontal: 6, vertical: 8),
        child: Material(
          color: Colors.white,
          borderRadius: BorderRadius.circular(24),
          child: InkWell(
            key: const ValueKey('language_toggle_button'),
            borderRadius: BorderRadius.circular(24),
            onTap: state.toggleLanguage,
            child: Container(
              padding: const EdgeInsets.symmetric(horizontal: 11, vertical: 6),
              decoration: BoxDecoration(
                borderRadius: BorderRadius.circular(24),
                border: Border.all(color: Colors.grey.shade300),
              ),
              child: Row(
                mainAxisSize: MainAxisSize.min,
                children: [
                  Text(
                    strings.currentLanguageBadge,
                    style: TextStyle(
                      fontSize: 12.5,
                      fontWeight: FontWeight.w700,
                      color: theme.colorScheme.onSurface,
                    ),
                  ),
                  const SizedBox(width: 3),
                  Icon(
                    Icons.keyboard_arrow_down_rounded,
                    size: 16,
                    color: Colors.grey.shade700,
                  ),
                ],
              ),
            ),
          ),
        ),
      ),
    );
  }
}
