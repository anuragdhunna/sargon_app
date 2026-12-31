import 'dart:async';
import 'package:flutter/material.dart';
import 'package:flutter_bloc/flutter_bloc.dart';
import 'package:hotel_manager/core/models/models.dart';
import 'package:hotel_manager/features/auth/logic/auth_cubit.dart';
import 'package:hotel_manager/features/auth/logic/auth_state.dart';
import 'package:hotel_manager/features/orders/logic/order_cubit.dart';
import 'package:hotel_manager/theme/app_design.dart';

enum _KdsItemAction { modifyNotes, remake, cancel }

class KdsItemRow extends StatefulWidget {
  final String orderId;
  final OrderItem item;

  const KdsItemRow({super.key, required this.orderId, required this.item});

  @override
  State<KdsItemRow> createState() => _KdsItemRowState();
}

class _KdsItemRowState extends State<KdsItemRow> {
  Timer? _slaTimer;

  OrderItem get item => widget.item;
  String get orderId => widget.orderId;

  bool get _needsSlaTimer =>
      item.kdsStatus == KdsStatus.fired ||
      item.kdsStatus == KdsStatus.preparing;

  @override
  void initState() {
    super.initState();
    _syncTimer();
  }

  @override
  void didUpdateWidget(covariant KdsItemRow oldWidget) {
    super.didUpdateWidget(oldWidget);
    _syncTimer();
  }

  void _syncTimer() {
    if (_needsSlaTimer && _slaTimer == null) {
      _slaTimer = Timer.periodic(const Duration(seconds: 15), (_) {
        if (mounted) setState(() {});
      });
    } else if (!_needsSlaTimer && _slaTimer != null) {
      _slaTimer?.cancel();
      _slaTimer = null;
    }
  }

  @override
  void dispose() {
    _slaTimer?.cancel();
    super.dispose();
  }

  @override
  Widget build(BuildContext context) {
    final bool isDelayed = item.isDelayed;
    final bool isCancelled = item.kdsStatus == KdsStatus.cancelled;

    return Opacity(
      opacity: isCancelled ? 0.5 : 1.0,
      child: Padding(
        padding: const EdgeInsets.symmetric(vertical: 4),
        child: Column(
          crossAxisAlignment: CrossAxisAlignment.start,
          children: [
            Row(
              children: [
                Text(
                  '${item.quantity}x',
                  style: const TextStyle(
                    fontWeight: FontWeight.bold,
                    fontSize: 16,
                  ),
                ),
                const SizedBox(width: 8),
                Expanded(
                  child: Text(
                    item.name,
                    style: TextStyle(
                      fontSize: 16,
                      fontWeight: FontWeight.w500,
                      decoration: isCancelled
                          ? TextDecoration.lineThrough
                          : null,
                    ),
                  ),
                ),
                if (isDelayed)
                  const Icon(
                    Icons.timer_outlined,
                    color: Colors.orange,
                    size: 18,
                  ),
                const SizedBox(width: 4),
                _buildStatusAction(context),
                if (!isCancelled) _buildOverflowMenu(context),
              ],
            ),
            if (item.notes != null)
              Padding(
                padding: const EdgeInsets.only(left: 32, top: 2),
                child: Text(
                  item.notes!,
                  style: TextStyle(
                    color: Colors.red.shade700,
                    fontSize: 13,
                    fontWeight: FontWeight.bold,
                  ),
                ),
              ),
            if (item.kdsStatus == KdsStatus.fired ||
                item.kdsStatus == KdsStatus.preparing)
              Padding(
                padding: const EdgeInsets.only(left: 32, top: 8),
                child: LinearProgressIndicator(
                  value: _calculateProgress(),
                  backgroundColor: AppDesign.neutral100,
                  color: isDelayed ? Colors.orange : Colors.blue,
                ),
              ),
          ],
        ),
      ),
    );
  }

  Widget _buildOverflowMenu(BuildContext context) {
    return PopupMenuButton<_KdsItemAction>(
      padding: EdgeInsets.zero,
      iconSize: 18,
      constraints: const BoxConstraints(minWidth: 24, minHeight: 24),
      tooltip: 'Item actions',
      onSelected: (action) => _handleMenuAction(context, action),
      itemBuilder: (_) => const [
        PopupMenuItem(
          value: _KdsItemAction.modifyNotes,
          child: Text('Modify Notes'),
        ),
        PopupMenuItem(
          value: _KdsItemAction.remake,
          child: Text('Remake Item'),
        ),
        PopupMenuItem(
          value: _KdsItemAction.cancel,
          child: Text('Cancel Item'),
        ),
      ],
    );
  }

  Future<void> _handleMenuAction(
    BuildContext context,
    _KdsItemAction action,
  ) async {
    final (title, hint, confirmLabel) = switch (action) {
      _KdsItemAction.modifyNotes => (
        'Modify Notes',
        'Updated cooking instruction',
        'Save',
      ),
      _KdsItemAction.remake => ('Remake Item', 'Reason for remake', 'Remake'),
      _KdsItemAction.cancel => ('Cancel Item', 'Reason for void', 'Cancel Item'),
    };

    final input = await _showReasonDialog(
      context,
      title: title,
      hint: hint,
      confirmLabel: confirmLabel,
      isDestructive: action == _KdsItemAction.cancel,
    );
    if (input == null || !context.mounted) return;

    final performedBy = _currentUserId(context);
    final cubit = context.read<OrderCubit>();

    switch (action) {
      case _KdsItemAction.modifyNotes:
        await cubit.modifyOrderItemNotes(
          orderId: orderId,
          itemId: item.id,
          newNotes: input,
          performedBy: performedBy,
        );
      case _KdsItemAction.remake:
        await cubit.remakeOrderItem(
          orderId: orderId,
          itemId: item.id,
          reason: input,
          performedBy: performedBy,
        );
      case _KdsItemAction.cancel:
        await cubit.cancelOrderItem(
          orderId: orderId,
          itemId: item.id,
          reason: input,
          performedBy: performedBy,
        );
    }
  }

  String _currentUserId(BuildContext context) {
    try {
      final authState = context.read<AuthCubit>().state;
      if (authState is AuthVerified) return authState.userId;
    } catch (_) {}
    return 'kitchen_staff';
  }

  Future<String?> _showReasonDialog(
    BuildContext context, {
    required String title,
    required String hint,
    required String confirmLabel,
    bool isDestructive = false,
  }) async {
    final controller = TextEditingController();
    final result = await showDialog<String>(
      context: context,
      builder: (ctx) => AlertDialog(
        title: Text(title),
        content: TextField(
          controller: controller,
          autofocus: true,
          maxLines: 2,
          decoration: InputDecoration(
            hintText: hint,
            border: const OutlineInputBorder(),
          ),
        ),
        actions: [
          TextButton(
            onPressed: () => Navigator.of(ctx).pop(),
            child: const Text('Close'),
          ),
          ElevatedButton(
            style: isDestructive
                ? ElevatedButton.styleFrom(
                    backgroundColor: Colors.red,
                    foregroundColor: Colors.white,
                  )
                : null,
            onPressed: () {
              final text = controller.text.trim();
              if (text.isEmpty) return;
              Navigator.of(ctx).pop(text);
            },
            child: Text(confirmLabel),
          ),
        ],
      ),
    );
    controller.dispose();
    return result;
  }

  double _calculateProgress() {
    if (item.firedAt == null) return 0;
    final elapsed = DateTime.now().difference(item.firedAt!).inMinutes;
    final progress = elapsed / item.expectedPrepTimeMinutes;
    return progress.clamp(0.0, 1.0);
  }

  Widget _buildStatusAction(BuildContext context) {
    if (item.kdsStatus == KdsStatus.cancelled) {
      return const Text(
        'VOID',
        style: TextStyle(
          color: Colors.red,
          fontWeight: FontWeight.bold,
          fontSize: 10,
        ),
      );
    }
    if (item.kdsStatus == KdsStatus.served) {
      return const Icon(Icons.check_circle, color: Colors.green, size: 20);
    }
    if (item.kdsStatus == KdsStatus.pending) {
      return TextButton(
        style: TextButton.styleFrom(
          backgroundColor: AppDesign.neutral200,
          padding: const EdgeInsets.symmetric(horizontal: 8, vertical: 4),
          minimumSize: const Size(60, 30),
        ),
        onPressed: () {
          context.read<OrderCubit>().fireCourse(orderId, item.course);
        },
        child: const Text(
          'FIRE',
          style: TextStyle(fontSize: 10, fontWeight: FontWeight.bold),
        ),
      );
    }

    String label;
    Color color;
    KdsStatus nextStatus;

    switch (item.kdsStatus) {
      case KdsStatus.fired:
        label = 'PREP';
        color = Colors.blue;
        nextStatus = KdsStatus.preparing;
        break;
      case KdsStatus.preparing:
        label = 'READY';
        color = Colors.orange;
        nextStatus = KdsStatus.ready;
        break;
      case KdsStatus.ready:
        label = 'SERVE';
        color = Colors.green;
        nextStatus = KdsStatus.served;
        break;
      default:
        return const SizedBox.shrink();
    }

    return ElevatedButton(
      style: ElevatedButton.styleFrom(
        backgroundColor: color,
        foregroundColor: Colors.white,
        padding: const EdgeInsets.symmetric(horizontal: 8, vertical: 4),
        minimumSize: const Size(60, 30),
        elevation: 0,
        shape: RoundedRectangleBorder(borderRadius: BorderRadius.circular(4)),
      ),
      onPressed: () {
        context.read<OrderCubit>().updateItemKdsStatus(
          orderId,
          item.id,
          nextStatus,
        );
      },
      child: Text(
        label,
        style: const TextStyle(fontSize: 10, fontWeight: FontWeight.bold),
      ),
    );
  }
}
