import 'package:flutter_test/flutter_test.dart';
import 'package:hotel_manager/core/auth/role_guard.dart';
import 'package:hotel_manager/core/models/user_model.dart';
import 'package:hotel_manager/features/billing/ui/billing_screen.dart';
import 'package:hotel_manager/features/checklists/ui/checklist_list_screen.dart';
import 'package:hotel_manager/features/dashboard/ui/dashboard_screen.dart';
import 'package:hotel_manager/features/dashboard/ui/super_admin_dashboard_screen.dart';
import 'package:hotel_manager/features/incidents/ui/incident_management_screen.dart';
import 'package:hotel_manager/features/notifications/presentation/notification_screen.dart';
import 'package:hotel_manager/features/offers/presentation/screens/offer_management_screen.dart';
import 'package:hotel_manager/features/orders/presentation/kitchen/ui/kitchen_screen.dart';
import 'package:hotel_manager/features/orders/presentation/order_history/ui/order_history_screen.dart';
import 'package:hotel_manager/features/orders/presentation/order_taking/ui/order_taking_screen.dart';
import 'package:hotel_manager/features/rooms/ui/rooms_screen.dart';
import 'package:hotel_manager/features/settings/presentation/settings_screen.dart';
import 'package:hotel_manager/features/staff_mgmt/ui/create_owner_screen.dart';
import 'package:hotel_manager/features/staff_mgmt/ui/edit_owner_screen.dart';
import 'package:hotel_manager/features/staff_mgmt/ui/owner_management_screen.dart';
import 'package:hotel_manager/features/table_mgmt/ui/table_dashboard_screen.dart';

void main() {
  group('RoleGuard.canAccess', () {
    const superAdminOnlyRoutes = [
      SuperAdminDashboardScreen.routeName,
      OwnerManagementScreen.routeName,
      CreateOwnerScreen.routeName,
      EditOwnerScreen.routeName,
    ];

    test('superAdmin can access all superAdmin-only routes', () {
      for (final route in superAdminOnlyRoutes) {
        expect(RoleGuard.canAccess(UserRole.superAdmin, route), isTrue);
      }
    });

    test('owner and non-superAdmin roles are blocked from superAdmin routes', () {
      for (final role in UserRole.values.where((r) => r != UserRole.superAdmin)) {
        for (final route in superAdminOnlyRoutes) {
          expect(
            RoleGuard.canAccess(role, route),
            isFalse,
            reason: '$role should not access $route',
          );
        }
      }
    });

    test('every role can access its own default route (no logout loop)', () {
      for (final role in UserRole.values) {
        final defaultRoute = RoleGuard.getDefaultRoute(role);
        expect(
          RoleGuard.canAccess(role, defaultRoute),
          isTrue,
          reason: '$role must be able to access default route $defaultRoute',
        );
      }
    });

    test('maintenance, security, and staff can access /checklists and /incidents', () {
      for (final role in [
        UserRole.maintenance,
        UserRole.security,
        UserRole.staff,
      ]) {
        expect(
          RoleGuard.canAccess(role, ChecklistListScreen.routeName),
          isTrue,
        );
        expect(
          RoleGuard.canAccess(role, IncidentManagementScreen.routeName),
          isTrue,
        );
        expect(
          RoleGuard.canAccess(role, '${ChecklistListScreen.routeName}/create'),
          isFalse,
        );
      }
    });

    test('role-specific route access matches RBAC rules', () {
      expect(RoleGuard.canAccess(UserRole.manager, SettingsScreen.routeName), isTrue);
      expect(RoleGuard.canAccess(UserRole.manager, OfferManagementScreen.routeName), isTrue);
      expect(RoleGuard.canAccess(UserRole.waiter, OrderTakingScreen.routeName), isTrue);
      expect(RoleGuard.canAccess(UserRole.waiter, OrderHistoryScreen.routeName), isTrue);
      expect(RoleGuard.canAccess(UserRole.waiter, TableDashboardScreen.routeName), isTrue);
      expect(RoleGuard.canAccess(UserRole.waiter, BillingScreen.routeName), isTrue);
      expect(RoleGuard.canAccess(UserRole.waiter, KitchenScreen.routeName), isFalse);
      expect(RoleGuard.canAccess(UserRole.frontDesk, RoomsScreen.routeName), isTrue);
      expect(RoleGuard.canAccess(UserRole.frontDesk, DashboardScreen.routeName), isFalse);
      expect(RoleGuard.canAccess(UserRole.frontDesk, '/events'), isTrue);
      expect(RoleGuard.canAccess(UserRole.frontDesk, '/folio/bk_1'), isTrue);
      expect(RoleGuard.canAccess(UserRole.chef, KitchenScreen.routeName), isTrue);
      expect(RoleGuard.canAccess(UserRole.chef, BillingScreen.routeName), isFalse);
      expect(RoleGuard.canAccess(UserRole.housekeeping, ChecklistListScreen.routeName), isTrue);
      expect(RoleGuard.canAccess(UserRole.housekeeping, SettingsScreen.routeName), isFalse);
    });

    test('all roles can access notifications', () {
      for (final role in UserRole.values) {
        expect(
          RoleGuard.canAccess(role, NotificationScreen.routeName),
          isTrue,
        );
      }
    });
  });
}
