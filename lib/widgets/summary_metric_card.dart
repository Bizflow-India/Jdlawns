import 'package:flutter/material.dart';

import '../app_state.dart';
import '../core/theme/app_theme.dart';

/// Individual KPI summary card used on Dashboard and Reports screens.
class SummaryMetricCard extends StatelessWidget {
  const SummaryMetricCard({
    super.key,
    required this.title,
    required this.value,
    required this.icon,
    required this.accentColor,
    this.subtitle,
  });

  final String title;
  final String value;
  final IconData icon;
  final Color accentColor;
  final String? subtitle;

  @override
  Widget build(BuildContext context) {
    final textTheme = Theme.of(context).textTheme;

    return Card(
      child: Padding(
        padding: const EdgeInsets.all(14),
        child: Column(
          crossAxisAlignment: CrossAxisAlignment.start,
          mainAxisAlignment: MainAxisAlignment.spaceBetween,
          children: [
            Row(
              children: [
                Container(
                  padding: const EdgeInsets.all(8),
                  decoration: BoxDecoration(
                    color: accentColor.withAlpha(28),
                    borderRadius: BorderRadius.circular(10),
                  ),
                  child: Icon(icon, size: 18, color: accentColor),
                ),
                const SizedBox(width: 8),
                Expanded(
                  child: Text(
                    title,
                    maxLines: 2,
                    overflow: TextOverflow.ellipsis,
                    style: textTheme.bodySmall?.copyWith(
                      color: Colors.grey.shade700,
                      fontWeight: FontWeight.w600,
                    ),
                  ),
                ),
              ],
            ),
            const SizedBox(height: 10),
            FittedBox(
              fit: BoxFit.scaleDown,
              alignment: Alignment.centerLeft,
              child: Text(
                value,
                style: textTheme.titleLarge?.copyWith(
                  fontWeight: FontWeight.w800,
                  color: const Color(0xFF111827),
                ),
              ),
            ),
            if (subtitle != null && subtitle!.isNotEmpty) ...[
              const SizedBox(height: 4),
              Text(
                subtitle!,
                maxLines: 1,
                overflow: TextOverflow.ellipsis,
                style: textTheme.bodySmall?.copyWith(
                  color: Colors.grey.shade600,
                  fontSize: 11.5,
                ),
              ),
            ],
          ],
        ),
      ),
    );
  }
}

/// Responsive 6-card financial summary grid rendering all core business totals.
class FinancialSummaryGrid extends StatelessWidget {
  const FinancialSummaryGrid({
    super.key,
    required this.summary,
    this.includeEstimatedNetSubtitle = true,
  });

  final FinancialSummary summary;
  final bool includeEstimatedNetSubtitle;

  @override
  Widget build(BuildContext context) {
    final strings = AppScope.of(context).strings;
    final theme = Theme.of(context);

    final cards = [
      SummaryMetricCard(
        title: strings.totalBookings,
        value: '${summary.totalBookings}',
        subtitle: strings.dayNightSplit(
          summary.dayBookings,
          summary.nightBookings,
        ),
        icon: Icons.event_available_rounded,
        accentColor: theme.colorScheme.primary,
      ),
      SummaryMetricCard(
        title: strings.totalBookingValue,
        value: strings.formatCurrency(summary.totalBookingValue),
        icon: Icons.account_balance_wallet_rounded,
        accentColor: const Color(0xFF0369A1),
      ),
      SummaryMetricCard(
        title: strings.totalPaidCollected,
        value: strings.formatCurrency(summary.totalPaid),
        icon: Icons.payments_rounded,
        accentColor: AppTheme.paidFg,
      ),
      SummaryMetricCard(
        title: strings.totalRemainingBalance,
        value: strings.formatCurrency(summary.totalRemaining),
        icon: Icons.pending_actions_rounded,
        accentColor: AppTheme.pendingFg,
      ),
      SummaryMetricCard(
        title: strings.totalExpenses,
        value: strings.formatCurrency(summary.totalExpenses),
        icon: Icons.receipt_long_rounded,
        accentColor: const Color(0xFFB91C1C),
      ),
      SummaryMetricCard(
        title: strings.netProfit,
        value: strings.formatCurrency(summary.netCashflow),
        subtitle: includeEstimatedNetSubtitle
            ? '${strings.estimatedNet}: ${strings.formatCurrency(summary.estimatedNet)}'
            : null,
        icon: Icons.trending_up_rounded,
        accentColor: summary.netCashflow >= 0
            ? AppTheme.fullDayFg
            : const Color(0xFFB91C1C),
      ),
    ];

    return LayoutBuilder(
      builder: (context, constraints) {
        final width = constraints.maxWidth;
        final columns = width >= 960
            ? 3
            : width >= 560
            ? 3
            : 2;
        const spacing = 12.0;
        final cardWidth = (width - spacing * (columns - 1)) / columns;

        return Wrap(
          spacing: spacing,
          runSpacing: spacing,
          children: cards
              .map(
                (card) => SizedBox(
                  width: cardWidth,
                  child: card,
                ),
              )
              .toList(),
        );
      },
    );
  }
}
