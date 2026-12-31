import 'package:hotel_manager/core/models/user_model.dart';
import 'package:hotel_manager/features/dashboard/ui/dashboard_screen.dart';
import 'package:hotel_manager/features/staff_mgmt/ui/user_management_screen.dart';
import 'package:hotel_manager/features/rooms/ui/rooms_screen.dart';
import 'package:hotel_manager/features/inventory/stock/presentation/inventory_screen.dart';
import 'package:hotel_manager/features/orders/presentation/order_taking/ui/order_taking_screen.dart';
import 'package:hotel_manager/features/orders/presentation/kitchen/ui/kitchen_screen.dart';
import 'package:hotel_manager/features/checklists/ui/checklist_list_screen.dart';
import 'package:hotel_manager/features/attendance/ui/attendance_screen.dart';
import 'package:hotel_manager/features/incidents/ui/incident_management_screen.dart';
import 'package:hotel_manager/features/performance/ui/employee_performance_screen.dart';
import 'package:hotel_manager/features/audit/ui/audit_log_screen.dart';
import 'package:hotel_manager/features/rooms/ui/booking_history_screen.dart';
import 'package:hotel_manager/features/table_mgmt/ui/table_dashboard_screen.dart';
import 'package:hotel_manager/features/orders/presentation/kitchen/ui/kds_analytics_screen.dart';
import 'package:hotel_manager/features/billing/ui/billing_screen.dart';
import 'package:hotel_manager/features/billing/ui/discount_report_screen.dart';
import 'package:hotel_manager/features/orders/presentation/order_history/ui/order_history_screen.dart';
import 'package:hotel_manager/features/staff_mgmt/ui/customer_analytics_screen.dart';
import 'package:hotel_manager/features/offers/presentation/screens/offer_management_screen.dart';
import 'package:hotel_manager/features/loyalty/presentation/screens/loyalty_management_screen.dart';
import 'package:hotel_manager/features/settings/presentation/settings_screen.dart';
import 'package:hotel_manager/features/notifications/presentation/notification_screen.dart';
import 'package:hotel_manager/features/staff_mgmt/ui/owner_management_screen.dart';
import 'package:hotel_manager/features/staff_mgmt/ui/create_owner_screen.dart';
import 'package:hotel_manager/features/staff_mgmt/ui/edit_owner_screen.dart';
import 'package:hotel_manager/features/dashboard/ui/super_admin_dashboard_screen.dart';

class RoleGuard {
  /// Roles permitted to view/manage other employees' attendance.
  static const List<UserRole> attendanceAdminRoles = [
    UserRole.superAdmin,
    UserRole.owner,
    UserRole.manager,
  ];

  /// Check if a user role has access to a specific route
  static bool canAccess(UserRole role, String route) {
    // Handle attendance routes explicitly so policy is single-source-of-truth.
    if (route == AttendanceScreen.routeName ||
        route == '/attendance/calendar') {
      return true;
    }
    if (route == '/attendance/live' || route == '/attendance/reports') {
      return attendanceAdminRoles.contains(role);
    }
    if (route.startsWith('${AttendanceScreen.routeName}/')) {
      return attendanceAdminRoles.contains(role);
    }

    // Owner and Super Admin have access to everything except superAdmin-only screens for owner
    if (role == UserRole.superAdmin) return true;

    if (route == SuperAdminDashboardScreen.routeName ||
        route == OwnerManagementScreen.routeName ||
        route == CreateOwnerScreen.routeName ||
        route == EditOwnerScreen.routeName) {
      return false;
    }

    if (role == UserRole.owner) return true;

    if (route.startsWith(ChecklistListScreen.routeName)) {
      if (route == ChecklistListScreen.routeName) {
        return [
          UserRole.manager,
          UserRole.chef,
          UserRole.housekeeping,
          UserRole.maintenance,
          UserRole.security,
          UserRole.staff,
        ].contains(role);
      }
      // Create/Edit - Manager only
      return role == UserRole.manager;
    }

    if (route == SettingsScreen.routeName ||
        route.startsWith('${SettingsScreen.routeName}/')) {
      return role == UserRole.manager;
    }

    if (route == '/events' || route.startsWith('/events/')) {
      return [UserRole.manager, UserRole.frontDesk].contains(role);
    }

    switch (route) {
      // Dashboard - Manager only (Owner/SuperAdmin already returned true above)
      case DashboardScreen.routeName:
        return role == UserRole.manager;

      // Staff Management - Manager
      case UserManagementScreen.routeName:
        return role == UserRole.manager;

      // Customers - Manager, FrontDesk
      case CustomerAnalyticsScreen.routeName:
        return [UserRole.manager, UserRole.frontDesk].contains(role);

      // Inventory - Manager, Chef (NOT Housekeeping)
      case InventoryScreen.routeName:
        return [
          UserRole.manager,
          UserRole.chef,
        ].contains(role);

      // Order Taking - Manager, Waiter, FrontDesk
      case OrderTakingScreen.routeName:
        return [
          UserRole.manager,
          UserRole.waiter,
          UserRole.frontDesk,
        ].contains(role);

      // Order History - Manager, Waiter, FrontDesk
      case OrderHistoryScreen.routeName:
        return [
          UserRole.manager,
          UserRole.waiter,
          UserRole.frontDesk,
        ].contains(role);

      // Kitchen Display - Manager, Chef
      case KitchenScreen.routeName:
        return [UserRole.manager, UserRole.chef].contains(role);

      // Incidents - Manager, Chef, Housekeeping, Maintenance, Security, Staff
      case IncidentManagementScreen.routeName:
        return [
          UserRole.manager,
          UserRole.chef,
          UserRole.housekeeping,
          UserRole.maintenance,
          UserRole.security,
          UserRole.staff,
        ].contains(role);

      // Room Management - Front Desk, Manager
      case RoomsScreen.routeName:
      case BookingHistoryScreen.routeName:
        return [UserRole.manager, UserRole.frontDesk].contains(role);

      // Performance - Manager only
      case EmployeePerformanceScreen.routeName:
        return role == UserRole.manager;

      // Audit Logs & Discount Reports - Manager
      case AuditLogScreen.routeName:
      case DiscountReportScreen.routeName:
        return role == UserRole.manager;

      // Offers & Loyalty - Manager
      case OfferManagementScreen.routeName:
      case LoyaltyManagementScreen.routeName:
        return role == UserRole.manager;

      // Notifications - all authenticated roles
      case NotificationScreen.routeName:
        return true;

      case TableDashboardScreen.routeName:
        return [
          UserRole.manager,
          UserRole.waiter,
          UserRole.frontDesk,
        ].contains(role);

      case KdsAnalyticsScreen.routeName:
        return [UserRole.manager, UserRole.chef].contains(role);

      case BillingScreen.routeName:
        return [
          UserRole.manager,
          UserRole.waiter,
          UserRole.frontDesk,
        ].contains(role);

      case '/reservations':
      case '/shift-closing':
        return [
          UserRole.manager,
          UserRole.frontDesk,
          UserRole.waiter,
        ].contains(role);

      case '/food-costing':
        return [
          UserRole.manager,
          UserRole.chef,
        ].contains(role);

      case '/feedback':
        return [
          UserRole.manager,
          UserRole.frontDesk,
        ].contains(role);

      default:
        // Folio route uses parameters, need prefix check
        if (route.startsWith('/folio/')) {
          return [
            UserRole.manager,
            UserRole.frontDesk,
          ].contains(role);
        }
        return false;
    }
  }

  /// Get the default route for a role (where they should land after login)
  static String getDefaultRoute(UserRole role) {
    switch (role) {
      case UserRole.superAdmin:
        return SuperAdminDashboardScreen.routeName;
      case UserRole.owner:
      case UserRole.manager:
        return DashboardScreen.routeName;
      case UserRole.frontDesk:
        return RoomsScreen.routeName;
      case UserRole.waiter:
        return TableDashboardScreen.routeName;
      case UserRole.chef:
        return KitchenScreen.routeName;
      case UserRole.housekeeping:
      case UserRole.maintenance:
      case UserRole.security:
      case UserRole.staff:
        return ChecklistListScreen.routeName;
    }
  }
}
