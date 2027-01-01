import 'package:flutter/material.dart';
import 'package:hotel_manager/core/models/models.dart';

/// Shared semantic color mappings for domain status enums.
/// Keep status-to-color logic centralized here instead of inside screen files.
Color tableStatusColor(TableStatus status) {
  switch (status) {
    case TableStatus.available:
      return Colors.green;
    case TableStatus.occupied:
      return Colors.orange.shade700;
    case TableStatus.billed:
      return Colors.deepPurple;
    case TableStatus.cleaning:
      return Colors.blueGrey;
    case TableStatus.reserved:
      return Colors.indigo;
  }
}

Color orderStatusColor(OrderStatus status) {
  switch (status) {
    case OrderStatus.pending:
      return Colors.orange.shade700;
    case OrderStatus.cooking:
      return Colors.blue.shade700;
    case OrderStatus.ready:
      return Colors.green.shade700;
    case OrderStatus.served:
      return Colors.teal;
    case OrderStatus.cancelled:
      return Colors.red.shade600;
  }
}

Color kdsStatusColor(KdsStatus status) {
  switch (status) {
    case KdsStatus.pending:
      return Colors.blueGrey;
    case KdsStatus.fired:
      return Colors.orange.shade700;
    case KdsStatus.preparing:
      return Colors.blue.shade700;
    case KdsStatus.ready:
      return Colors.green.shade700;
    case KdsStatus.delayed:
      return Colors.deepOrange.shade700;
    case KdsStatus.served:
      return Colors.teal;
    case KdsStatus.cancelled:
      return Colors.red.shade600;
  }
}
