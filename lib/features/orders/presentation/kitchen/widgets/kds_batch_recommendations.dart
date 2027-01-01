import 'package:flutter/material.dart';
import 'package:flutter_bloc/flutter_bloc.dart';
import 'package:hotel_manager/core/models/models.dart';
import 'package:hotel_manager/features/orders/logic/order_cubit.dart';
import 'package:hotel_manager/theme/status_colors.dart';

/// Individual order item reference inside a [KdsBatchGroup].
typedef KdsBatchEntry = ({String orderId, String itemId, KdsStatus kdsStatus});

/// Aggregated dish demand across active open orders for batch cooking.
class KdsBatchGroup {
  final String key;
  final String displayName;
  int totalQty = 0;
  final Set<String> _orderIds = {};
  final List<String> tableLabels = [];
  final List<KdsBatchEntry> entries = [];

  KdsBatchGroup(this.key, this.displayName);

  List<String> get orderIds => _orderIds.toList();
  int get orderCount => _orderIds.length;
  bool get isBatchable => orderCount >= 2;
  bool get allPreparing =>
      entries.isNotEmpty &&
      entries.every((e) => e.kdsStatus == KdsStatus.preparing);

  void addOrderTable(String orderId, String tableLabel) {
    if (_orderIds.add(orderId)) tableLabels.add(tableLabel);
  }
}

/// Groups active items (`pending`, `fired`, `preparing`) across open orders by
/// normalized dish name, sorted by `orderCount` then `totalQty`.
List<KdsBatchGroup> aggregateBatchItems(List<Order> orders) {
  final map = <String, KdsBatchGroup>{};
  for (final order in orders) {
    final label = order.tableNumber.trim().isEmpty
        ? 'Takeaway'
        : order.tableNumber.trim();
    for (final item in order.items) {
      if (item.kdsStatus != KdsStatus.pending &&
          item.kdsStatus != KdsStatus.fired &&
          item.kdsStatus != KdsStatus.preparing) {
        continue;
      }
      final name = item.name.trim();
      final key = name.toLowerCase();
      if (key.isEmpty) continue;
      final group = map.putIfAbsent(key, () => KdsBatchGroup(key, name));
      group.totalQty += item.quantity;
      group.addOrderTable(order.id, label);
      group.entries.add((
        orderId: order.id,
        itemId: item.id,
        kdsStatus: item.kdsStatus,
      ));
    }
  }
  return map.values.toList()
    ..sort((a, b) {
      final byOrders = b.orderCount.compareTo(a.orderCount);
      if (byOrders != 0) return byOrders;
      final byQty = b.totalQty.compareTo(a.totalQty);
      return byQty != 0 ? byQty : a.displayName.compareTo(b.displayName);
    });
}

/// Horizontal "Batch Cook Together" strip for high-speed KDS dish batching.
class KdsBatchRecommendations extends StatefulWidget {
  final List<Order> orders;
  const KdsBatchRecommendations({super.key, required this.orders});

  @override
  State<KdsBatchRecommendations> createState() =>
      _KdsBatchRecommendationsState();
}

class _KdsBatchRecommendationsState extends State<KdsBatchRecommendations> {
  bool _showUnique = false;

  Future<void> _runBatchAction(KdsBatchGroup group) async {
    final cubit = context.read<OrderCubit>();
    final markReady = group.allPreparing;
    final target = markReady ? KdsStatus.ready : KdsStatus.preparing;

    final byOrder = <String, List<String>>{};
    for (final e in group.entries) {
      final match = markReady
          ? e.kdsStatus == KdsStatus.preparing
          : e.kdsStatus == KdsStatus.pending || e.kdsStatus == KdsStatus.fired;
      if (match) byOrder.putIfAbsent(e.orderId, () => []).add(e.itemId);
    }
    if (byOrder.isEmpty) return;

    await Future.wait(
      byOrder.entries.map(
        (e) => cubit.batchUpdateItemKdsStatus(e.key, e.value, target),
      ),
    );
    if (!mounted) return;
    final msg = markReady
        ? 'Marked ${group.totalQty}× ${group.displayName} ready across ${group.orderCount} orders'
        : 'Started ${group.totalQty}× ${group.displayName} across ${group.orderCount} orders';
    ScaffoldMessenger.of(context)
      ..hideCurrentSnackBar()
      ..showSnackBar(
        SnackBar(
          content: Text(msg),
          behavior: SnackBarBehavior.floating,
          duration: const Duration(seconds: 2),
        ),
      );
  }

  @override
  Widget build(BuildContext context) {
    final scheme = Theme.of(context).colorScheme;
    final allGroups = aggregateBatchItems(widget.orders);
    final batchItems = allGroups.where((g) => g.isBatchable).toList();
    final uniqueItems = allGroups.where((g) => !g.isBatchable).toList();

    if (batchItems.isEmpty) {
      return Container(
        width: double.infinity,
        color: scheme.surfaceContainerLow,
        padding: const EdgeInsets.symmetric(horizontal: 16, vertical: 6),
        child: Text(
          'No shared items to batch',
          style: TextStyle(fontSize: 12, color: scheme.onSurfaceVariant),
        ),
      );
    }

    return Container(
      width: double.infinity,
      decoration: BoxDecoration(
        color: scheme.surfaceContainerLow,
        border: Border(bottom: BorderSide(color: scheme.outlineVariant)),
      ),
      padding: const EdgeInsets.fromLTRB(16, 8, 16, 10),
      child: Column(
        crossAxisAlignment: CrossAxisAlignment.start,
        mainAxisSize: MainAxisSize.min,
        children: [
          Row(
            children: [
              Icon(Icons.layers_rounded, size: 16, color: scheme.primary),
              const SizedBox(width: 6),
              Text(
                'Batch Cook Together',
                style: TextStyle(
                  fontSize: 13,
                  fontWeight: FontWeight.w700,
                  color: scheme.onSurface,
                ),
              ),
              const Spacer(),
              if (uniqueItems.isNotEmpty)
                InkWell(
                  borderRadius: BorderRadius.circular(12),
                  onTap: () => setState(() => _showUnique = !_showUnique),
                  child: Padding(
                    padding: const EdgeInsets.symmetric(horizontal: 8, vertical: 2),
                    child: Text(
                      '${uniqueItems.length} single-order ${_showUnique ? '▲' : '▼'}',
                      style: TextStyle(
                        fontSize: 11,
                        fontWeight: FontWeight.w600,
                        color: scheme.onSurfaceVariant,
                      ),
                    ),
                  ),
                ),
            ],
          ),
          const SizedBox(height: 8),
          SizedBox(
            height: 76,
            child: ListView.separated(
              scrollDirection: Axis.horizontal,
              itemCount: batchItems.length,
              separatorBuilder: (_, _) => const SizedBox(width: 10),
              itemBuilder: (_, i) => _BatchCard(
                group: batchItems[i],
                onAction: () => _runBatchAction(batchItems[i]),
              ),
            ),
          ),
          if (_showUnique && uniqueItems.isNotEmpty) ...[
            const SizedBox(height: 6),
            Wrap(
              spacing: 6,
              runSpacing: 4,
              children: uniqueItems
                  .map((g) => Chip(
                        visualDensity: VisualDensity.compact,
                        materialTapTargetSize: MaterialTapTargetSize.shrinkWrap,
                        label: Text(
                          '${g.totalQty}× ${g.displayName} (${g.tableLabels.first})',
                          style: const TextStyle(fontSize: 11),
                        ),
                      ))
                  .toList(),
            ),
          ],
        ],
      ),
    );
  }
}

class _BatchCard extends StatelessWidget {
  final KdsBatchGroup group;
  final VoidCallback onAction;

  const _BatchCard({required this.group, required this.onAction});

  @override
  Widget build(BuildContext context) {
    final scheme = Theme.of(context).colorScheme;
    final markReady = group.allPreparing;
    return Container(
      padding: const EdgeInsets.symmetric(horizontal: 12, vertical: 8),
      decoration: BoxDecoration(
        color: scheme.surface,
        borderRadius: BorderRadius.circular(12),
        border: Border.all(color: scheme.primary.withValues(alpha: 0.35)),
      ),
      child: Row(
        mainAxisSize: MainAxisSize.min,
        children: [
          Column(
            crossAxisAlignment: CrossAxisAlignment.start,
            mainAxisAlignment: MainAxisAlignment.center,
            children: [
              Text(
                '${group.totalQty}× ${group.displayName}',
                style: TextStyle(fontSize: 13, fontWeight: FontWeight.w800, color: scheme.onSurface),
              ),
              const SizedBox(height: 2),
              Text(
                '${group.orderCount} orders • ${group.tableLabels.join(', ')}',
                style: TextStyle(fontSize: 11, color: scheme.onSurfaceVariant),
              ),
            ],
          ),
          const SizedBox(width: 12),
          FilledButton(
            style: FilledButton.styleFrom(
              backgroundColor: kdsStatusColor(markReady ? KdsStatus.ready : KdsStatus.preparing),
              foregroundColor: Colors.white,
              padding: const EdgeInsets.symmetric(horizontal: 12, vertical: 8),
              minimumSize: const Size(0, 34),
              textStyle: const TextStyle(fontSize: 12, fontWeight: FontWeight.w700),
            ),
            onPressed: onAction,
            child: Text(markReady ? 'Ready All' : 'Start All'),
          ),
        ],
      ),
    );
  }
}
