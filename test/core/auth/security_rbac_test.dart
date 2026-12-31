import 'package:flutter_test/flutter_test.dart';
import 'package:hotel_manager/core/auth/role_guard.dart';
import 'package:hotel_manager/core/models/user_model.dart';
import 'package:hotel_manager/features/dashboard/ui/super_admin_dashboard_screen.dart';
import 'package:hotel_manager/features/staff_mgmt/ui/create_owner_screen.dart';
import 'package:hotel_manager/features/staff_mgmt/ui/edit_owner_screen.dart';
import 'package:hotel_manager/features/staff_mgmt/ui/owner_management_screen.dart';
import 'package:hotel_manager/features/staff_mgmt/ui/user_management_screen.dart';
import 'package:hotel_manager/features/table_mgmt/ui/table_dashboard_screen.dart';

void main() {
  group('Security RBAC invariants', () {
    const lowPrivilegeRoles = [
      UserRole.waiter,
      UserRole.chef,
      UserRole.housekeeping,
      UserRole.maintenance,
      UserRole.security,
      UserRole.staff,
    ];

    const restrictedAdminRoutes = [
      SuperAdminDashboardScreen.routeName,
      OwnerManagementScreen.routeName,
      CreateOwnerScreen.routeName,
      EditOwnerScreen.routeName,
      '/settings/users',
    ];

    test('low-privilege roles cannot access admin or user-settings routes', () {
      for (final role in lowPrivilegeRoles) {
        for (final route in restrictedAdminRoutes) {
          expect(
            RoleGuard.canAccess(role, route),
            isFalse,
            reason: '$role must not access $route',
          );
        }
        expect(
          RoleGuard.canAccess(role, UserManagementScreen.routeName),
          isFalse,
          reason: '$role must not access ${UserManagementScreen.routeName}',
        );
      }
    });

    test('manager cannot access super-admin dashboard or owners', () {
      expect(
        RoleGuard.canAccess(UserRole.manager, SuperAdminDashboardScreen.routeName),
        isFalse,
      );
      expect(
        RoleGuard.canAccess(UserRole.manager, OwnerManagementScreen.routeName),
        isFalse,
      );
    });

    test('owner cannot access super-admin dashboard or owners', () {
      expect(
        RoleGuard.canAccess(UserRole.owner, SuperAdminDashboardScreen.routeName),
        isFalse,
      );
      expect(
        RoleGuard.canAccess(UserRole.owner, OwnerManagementScreen.routeName),
        isFalse,
      );
    });

    test('waiter default route is TableDashboardScreen (/tables)', () {
      expect(
        RoleGuard.getDefaultRoute(UserRole.waiter),
        TableDashboardScreen.routeName,
      );
      expect(TableDashboardScreen.routeName, '/tables');
    });
  });
}
