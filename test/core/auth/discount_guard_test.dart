import 'package:flutter_test/flutter_test.dart';
import 'package:hotel_manager/core/auth/discount_guard.dart';
import 'package:hotel_manager/core/models/user_model.dart';

void main() {
  group('DiscountGuard.maxAllowedPercent', () {
    test('returns default thresholds by role', () {
      expect(DiscountGuard.maxAllowedPercent(UserRole.waiter), 5);
      expect(DiscountGuard.maxAllowedPercent(UserRole.frontDesk), 5);
      expect(DiscountGuard.maxAllowedPercent(UserRole.manager), 15);
      expect(DiscountGuard.maxAllowedPercent(UserRole.owner), 100);
      expect(DiscountGuard.maxAllowedPercent(UserRole.superAdmin), 100);
      expect(DiscountGuard.maxAllowedPercent(UserRole.chef), 0);
    });

    test('supports custom thresholds', () {
      expect(
        DiscountGuard.maxAllowedPercent(
          UserRole.waiter,
          waiterMax: 8,
          managerMax: 25,
        ),
        8,
      );
      expect(
        DiscountGuard.maxAllowedPercent(
          UserRole.manager,
          waiterMax: 8,
          managerMax: 25,
        ),
        25,
      );
      expect(
        DiscountGuard.maxAllowedPercent(
          UserRole.owner,
          waiterMax: 8,
          managerMax: 25,
        ),
        100,
      );
    });
  });

  group('DiscountGuard.canApplyPercent', () {
    test('enforces role boundary checks', () {
      expect(DiscountGuard.canApplyPercent(UserRole.waiter, 5), isTrue);
      expect(DiscountGuard.canApplyPercent(UserRole.waiter, 5.1), isFalse);
      expect(DiscountGuard.canApplyPercent(UserRole.manager, 15), isTrue);
      expect(DiscountGuard.canApplyPercent(UserRole.manager, 15.1), isFalse);
      expect(DiscountGuard.canApplyPercent(UserRole.owner, 50), isTrue);
      expect(DiscountGuard.canApplyPercent(UserRole.owner, -1), isFalse);
    });
  });

  group('DiscountGuard.requiredApproverLabel', () {
    test('returns lowest approver label for percent', () {
      expect(
        DiscountGuard.requiredApproverLabel(5),
        'Waiter / Front Desk',
      );
      expect(
        DiscountGuard.requiredApproverLabel(15),
        'Manager',
      );
      expect(
        DiscountGuard.requiredApproverLabel(15.1),
        'Owner / Super Admin',
      );
    });
  });
}
