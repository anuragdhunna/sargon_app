import 'package:flutter/material.dart';
import 'package:hotel_manager/core/models/models.dart';
import 'package:hotel_manager/theme/status_colors.dart';

/// Compact, scrollable single-row KPI counter strip for the Kitchen Display.
///
/// Displays live item counts across all active non-cancelled, non-served orders
/// and lets chefs tap a counter to toggle filtering tickets by that status.
class KdsSummaryStrip extends StatelessWidget {
  final List<Order> orders;
  final KdsStatus? selectedStatus;
  final ValueChanged<KdsStatus?> onStatusChanged;

  const KdsSummaryStrip({
    super.key,
    required this.orders,
    required this.selectedStatus,
    required this.onStatusChanged,
  });

  static const List<(KdsStatus, String)> _metrics = [
    (KdsStatus.pending, 'To Fire'),
    (KdsStatus.fired, 'Fired'),
    (KdsStatus.preparing, 'Preparing'),
    (KdsStatus.ready, 'Ready'),
    (KdsStatus.delayed, 'Delayed'),
  ];

  /// Returns whether [order] contains at least one active item matching [filter].
  static bool matchesFilter(Order order, KdsStatus filter) {
    return order.items.any((item) {
      if (filter == KdsStatus.delayed) {
        return item.kdsStatus != KdsStatus.cancelled &&
            item.kdsStatus != KdsStatus.served &&
            (item.isDelayed || item.kdsStatus == KdsStatus.delayed);
      }
      return item.kdsStatus == filter;
    });
  }

  Map<KdsStatus, int> _computeCounts() {
    final counts = <KdsStatus, int>{
      for (final (status, _) in _metrics) status: 0,
    };
    for (final order in orders) {
      for (final item in order.items) {
        if (item.kdsStatus == KdsStatus.cancelled ||
            item.kdsStatus == KdsStatus.served) {
          continue;
        }
        if (item.isDelayed || item.kdsStatus == KdsStatus.delayed) {
          counts[KdsStatus.delayed] = counts[KdsStatus.delayed]! + 1;
        }
        if (counts.containsKey(item.kdsStatus) &&
            item.kdsStatus != KdsStatus.delayed) {
          counts[item.kdsStatus] = counts[item.kdsStatus]! + 1;
        }
      }
    }
    return counts;
  }

  @override
  Widget build(BuildContext context) {
    final scheme = Theme.of(context).colorScheme;
    final counts = _computeCounts();
    final total = orders.length;

    return Container(
      width: double.infinity,
      decoration: BoxDecoration(
        color: scheme.surface,
        border: Border(bottom: BorderSide(color: scheme.outlineVariant)),
      ),
      padding: const EdgeInsets.symmetric(horizontal: 16, vertical: 8),
      child: SingleChildScrollView(
        scrollDirection: Axis.horizontal,
        child: Row(
          children: [
            Container(
              padding: const EdgeInsets.symmetric(horizontal: 10, vertical: 6),
              decoration: BoxDecoration(
                color: scheme.surfaceContainerHighest,
                borderRadius: BorderRadius.circular(8),
              ),
              child: Text(
                '$total active ${total == 1 ? 'order' : 'orders'}',
                style: TextStyle(
                  fontSize: 12,
                  fontWeight: FontWeight.w600,
                  color: scheme.onSurfaceVariant,
                ),
              ),
            ),
            const SizedBox(width: 10),
            for (final (status, label) in _metrics) ...[
              _StatusCounterChip(
                label: label,
                count: counts[status] ?? 0,
                color: kdsStatusColor(status),
                isSelected: selectedStatus == status,
                onTap: () =>
                    onStatusChanged(selectedStatus == status ? null : status),
              ),
              const SizedBox(width: 8),
            ],
          ],
        ),
      ),
    );
  }
}

class _StatusCounterChip extends StatelessWidget {
  final String label;
  final int count;
  final Color color;
  final bool isSelected;
  final VoidCallback onTap;

  const _StatusCounterChip({
    required this.label,
    required this.count,
    required this.color,
    required this.isSelected,
    required this.onTap,
  });

  @override
  Widget build(BuildContext context) {
    final scheme = Theme.of(context).colorScheme;
    return InkWell(
      onTap: onTap,
      borderRadius: BorderRadius.circular(10),
      child: AnimatedContainer(
        duration: const Duration(milliseconds: 160),
        padding: const EdgeInsets.symmetric(horizontal: 12, vertical: 7),
        decoration: BoxDecoration(
          color: isSelected
              ? color.withValues(alpha: 0.16)
              : scheme.surfaceContainerLowest,
          borderRadius: BorderRadius.circular(10),
          border: Border.all(
            color: isSelected ? color : scheme.outlineVariant,
            width: isSelected ? 1.8 : 1,
          ),
        ),
        child: Row(
          mainAxisSize: MainAxisSize.min,
          children: [
            Container(
              width: 8,
              height: 8,
              decoration: BoxDecoration(color: color, shape: BoxShape.circle),
            ),
            const SizedBox(width: 6),
            Text(
              label,
              style: TextStyle(
                fontSize: 12,
                fontWeight: isSelected ? FontWeight.w700 : FontWeight.w500,
                color: isSelected ? color : scheme.onSurface,
              ),
            ),
            const SizedBox(width: 6),
            Text(
              '$count',
              style: TextStyle(
                fontSize: 13,
                fontWeight: FontWeight.w800,
                color: count > 0 ? color : scheme.onSurfaceVariant,
              ),
            ),
          ],
        ),
      ),
    );
  }
}
