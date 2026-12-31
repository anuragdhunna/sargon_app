import '/core/models/models.dart';
import 'package:intl/intl.dart';

class HappyHourService {
  /// Checks if a happy hour is active for a given item at a specific time
  static HappyHour? getActiveHappyHour(
    List<HappyHour> happyHours,
    MenuItem item,
    DateTime time,
  ) {
    final String currentDay = DateFormat('EEEE').format(time);
    final String currentTimeStr = DateFormat('HH:mm').format(time);

    List<HappyHour> applicableHH = happyHours.where((hh) {
      if (!hh.isActive) return false;

      // Day check
      if (!hh.applicableDays.contains(currentDay)) return false;

      // Time check (supports overnight windows where startTime > endTime)
      final bool isOvernight = hh.startTime.compareTo(hh.endTime) > 0;
      final bool inTimeRange = isOvernight
          ? (currentTimeStr.compareTo(hh.startTime) >= 0 ||
                currentTimeStr.compareTo(hh.endTime) <= 0)
          : (currentTimeStr.compareTo(hh.startTime) >= 0 &&
                currentTimeStr.compareTo(hh.endTime) <= 0);
      if (!inTimeRange) {
        return false;
      }

      // Item/Category filter
      final bool itemMatched =
          hh.applicableItemIds.isEmpty ||
          hh.applicableItemIds.contains(item.id);
      final bool categoryMatched =
          hh.applicableCategoryIds.isEmpty ||
          hh.applicableCategoryIds.contains(item.category.name);

      return itemMatched && categoryMatched;
    }).toList();

    if (applicableHH.isEmpty) return null;

    // Resolve by priority
    applicableHH.sort((a, b) => b.priority.compareTo(a.priority));
    return applicableHH.first;
  }

  /// Apply happy hour discount to an OrderItem
  static OrderItem applyHappyHour(OrderItem item, HappyHour? hh) {
    if (hh == null) return item;

    double perUnitDiscount = 0.0;
    if (hh.discountType == DiscountType.percent) {
      perUnitDiscount = item.price * (hh.discountValue / 100);
    } else {
      perUnitDiscount = hh.discountValue;
    }
    final double discountAmount = perUnitDiscount * item.quantity;

    return item.copyWith(
      discountAmount: discountAmount,
      discountType: Optional(hh.discountType),
      notes: Optional(
        '${item.notes != null ? '${item.notes}; ' : ''}Happy Hour: ${hh.name}',
      ),
    );
  }
}
