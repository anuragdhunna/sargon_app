import '../models/user_model.dart';

/// Pure helper enforcing role-based discount approval thresholds.
class DiscountGuard {
  const DiscountGuard._();

  /// Returns the maximum discount percentage [role] may apply directly.
  static double maxAllowedPercent(
    UserRole role, {
    double waiterMax = 5,
    double managerMax = 15,
  }) {
    return switch (role) {
      UserRole.superAdmin || UserRole.owner => 100,
      UserRole.manager => managerMax,
      UserRole.waiter || UserRole.frontDesk => waiterMax,
      _ => 0,
    };
  }

  /// Returns `true` when [role] is allowed to apply [percent] without approval.
  static bool canApplyPercent(
    UserRole role,
    double percent, {
    double waiterMax = 5,
    double managerMax = 15,
  }) {
    if (percent < 0) return false;
    return percent <=
        maxAllowedPercent(
          role,
          waiterMax: waiterMax,
          managerMax: managerMax,
        );
  }

  /// Returns a human-readable label for the lowest role that can approve [percent].
  static String requiredApproverLabel(
    double percent, {
    double waiterMax = 5,
    double managerMax = 15,
  }) {
    if (percent <= waiterMax) return 'Waiter / Front Desk';
    if (percent <= managerMax) return 'Manager';
    return 'Owner / Super Admin';
  }
}
