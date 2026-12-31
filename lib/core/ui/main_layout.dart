import 'dart:math' as math;

import 'package:flutter/material.dart';
import 'package:flutter_bloc/flutter_bloc.dart';
import 'package:go_router/go_router.dart';
import 'package:hotel_manager/component/dialogs/confirmation_dialog.dart';
import 'package:hotel_manager/features/auth/logic/auth_cubit.dart';
import 'package:hotel_manager/features/auth/logic/auth_state.dart';
import 'package:hotel_manager/core/auth/role_guard.dart';
import 'package:hotel_manager/core/models/models.dart';
import 'package:hotel_manager/core/services/database_service.dart';
import 'package:hotel_manager/core/constants/app_features.dart';
import 'package:hotel_manager/core/localization/app_language_cubit.dart';
import 'package:hotel_manager/core/widgets/screen_guide_button.dart';
import 'package:hotel_manager/features/billing/ui/billing_screen.dart';
import 'package:hotel_manager/features/dashboard/ui/dashboard_screen.dart';
import 'package:hotel_manager/features/dashboard/ui/super_admin_dashboard_screen.dart';
import 'package:hotel_manager/features/loyalty/presentation/screens/loyalty_management_screen.dart';
import 'package:hotel_manager/features/offers/presentation/screens/offer_management_screen.dart';
import 'package:hotel_manager/features/staff_mgmt/ui/user_management_screen.dart';
import 'package:hotel_manager/features/staff_mgmt/ui/customer_analytics_screen.dart';
import 'package:hotel_manager/features/rooms/ui/rooms_screen.dart';
import 'package:hotel_manager/features/inventory/stock/presentation/inventory_screen.dart';
import 'package:hotel_manager/features/staff_mgmt/ui/owner_management_screen.dart';
import 'package:hotel_manager/features/orders/logic/order_cubit.dart';
import 'package:hotel_manager/features/orders/presentation/order_taking/ui/order_taking_screen.dart';
import 'package:hotel_manager/features/orders/presentation/kitchen/ui/kitchen_screen.dart';
import 'package:hotel_manager/features/orders/presentation/order_history/ui/order_history_screen.dart';
import 'package:hotel_manager/features/checklists/ui/checklist_list_screen.dart';
import 'package:hotel_manager/features/attendance/ui/attendance_screen.dart';
import 'package:hotel_manager/features/incidents/ui/incident_management_screen.dart';
import 'package:hotel_manager/features/performance/ui/employee_performance_screen.dart';
import 'package:hotel_manager/features/audit/ui/audit_log_screen.dart';
import 'package:hotel_manager/features/auth/ui/login_screen.dart';
import 'package:hotel_manager/features/table_mgmt/ui/table_dashboard_screen.dart';
import 'package:hotel_manager/features/orders/presentation/kitchen/ui/kds_analytics_screen.dart';

class MainLayout extends StatelessWidget {
  final Widget child;
  final String location;

  const MainLayout({super.key, required this.child, required this.location});

  @override
  Widget build(BuildContext context) {
    return BlocProvider(
      create: (_) => AppLanguageCubit(),
      child: _MainLayoutBody(location: location, child: child),
    );
  }
}

class _MainLayoutBody extends StatelessWidget {
  final Widget child;
  final String location;

  const _MainLayoutBody({required this.child, required this.location});

  @override
  Widget build(BuildContext context) {
    final isDesktop = MediaQuery.of(context).size.width > 800;
    final lang = context.watch<AppLanguageCubit>().state;

    // Get current auth state
    final authState = context.watch<AuthCubit>().state;
    // Allow unauthenticated public QR guest feedback without loading the staff shell.
    if (location.split('?').first == '/feedback' && authState is! AuthVerified) {
      return child;
    }
    final UserRole role = (authState is AuthVerified)
        ? authState.role
        : UserRole.staff;
    final String hotelId = (authState is AuthVerified) ? authState.hotelId : '';
    final isSuperAdmin = role == UserRole.superAdmin;

    if (isSuperAdmin) {
      final destinations = _getDestinationsForRole(role);
      return _buildScaffold(context, destinations, location, isDesktop, lang);
    }

    if (hotelId.isEmpty) {
      return const Scaffold(body: Center(child: CircularProgressIndicator()));
    }

    return StreamBuilder<Hotel?>(
      stream: context.read<DatabaseService>().streamHotel(hotelId),
      builder: (context, snapshot) {
        if (snapshot.connectionState == ConnectionState.waiting) {
          return const Scaffold(
            body: Center(child: CircularProgressIndicator()),
          );
        }

        final hotel = snapshot.data;
        final enabledFeatures = hotel?.enabledFeatures ?? const <String>[];

        final allDestinations = _getDestinationsForRole(role);
        final filteredDestinations = _filterDestinations(
          allDestinations,
          enabledFeatures,
          role,
        );

        if (filteredDestinations.isEmpty) {
          return Scaffold(
            body: SafeArea(
              child: Center(
                child: Column(
                  mainAxisAlignment: MainAxisAlignment.center,
                  children: [
                    const Icon(Icons.block, size: 64, color: Colors.red),
                    const SizedBox(height: 16),
                    Text(translateShellText('noFeatures', lang)),
                    const SizedBox(height: 16),
                    ElevatedButton(
                      onPressed: () {
                        context.read<AuthCubit>().logout();
                        context.go(LoginScreen.routeName);
                      },
                      child: Text(translateShellText('logoutTitle', lang)),
                    ),
                  ],
                ),
              ),
            ),
          );
        }

        return _buildScaffold(
          context,
          filteredDestinations,
          location,
          isDesktop,
          lang,
        );
      },
    );
  }

  List<NavDestination> _filterDestinations(
    List<NavDestination> items,
    List<String> features,
    UserRole role,
  ) {
    final roleFiltered = items
        .where((item) => RoleGuard.canAccess(role, item.route))
        .toList();
    if (role == UserRole.superAdmin || features.isEmpty) {
      return roleFiltered;
    }
    final featureFiltered = roleFiltered.where((item) {
      final featureKey = _getFeatureKeyForRoute(item.route);
      if (featureKey == null ||
          featureKey == AppFeatures.checklists ||
          featureKey == AppFeatures.incidents ||
          featureKey == AppFeatures.attendance) {
        return true; // Keep base & core operational items accessible
      }
      return features.contains(featureKey);
    }).toList();
    return featureFiltered.isEmpty ? roleFiltered : featureFiltered;
  }

  String? _getFeatureKeyForRoute(String route) {
    if (route.startsWith(DashboardScreen.routeName)) {
      return AppFeatures.dashboard;
    }
    if (route.startsWith(TableDashboardScreen.routeName)) {
      return AppFeatures.floorView;
    }
    if (route.startsWith(UserManagementScreen.routeName)) {
      return AppFeatures.staff;
    }
    if (route.startsWith(CustomerAnalyticsScreen.routeName)) {
      return AppFeatures.customers;
    }
    if (route.startsWith(RoomsScreen.routeName)) return AppFeatures.rooms;
    if (route.startsWith('/events')) return AppFeatures.events;
    if (route.startsWith(InventoryScreen.routeName)) {
      return AppFeatures.inventory;
    }
    if (route.startsWith(OrderTakingScreen.routeName)) {
      return AppFeatures.orders;
    }
    if (route.startsWith(KitchenScreen.routeName)) return AppFeatures.kds;
    if (route.startsWith(OrderHistoryScreen.routeName)) {
      return AppFeatures.orderHistory;
    }
    if (route.startsWith(ChecklistListScreen.routeName)) {
      return AppFeatures.checklists;
    }
    if (route.startsWith(AttendanceScreen.routeName)) {
      return AppFeatures.attendance;
    }
    if (route.startsWith(IncidentManagementScreen.routeName)) {
      return AppFeatures.incidents;
    }
    if (route.startsWith(EmployeePerformanceScreen.routeName)) {
      return AppFeatures.performance;
    }
    if (route.startsWith(AuditLogScreen.routeName)) {
      return AppFeatures.auditLogs;
    }
    if (route.startsWith(OfferManagementScreen.routeName)) {
      return AppFeatures.offers;
    }
    if (route.startsWith(LoyaltyManagementScreen.routeName)) {
      return AppFeatures.loyalty;
    }
    if (route.startsWith(KdsAnalyticsScreen.routeName)) return AppFeatures.kds;
    return null;
  }

  Widget _buildScaffold(
    BuildContext context,
    List<NavDestination> destinations,
    String location,
    bool isDesktop,
    AppLanguage lang,
  ) {
    final selectedIndex = _getSelectedIndex(location, destinations);
    final readyCount = _getReadyOrderCount(context);

    return Scaffold(
      body: SafeArea(
        bottom: isDesktop,
        child: Row(
          children: [
            if (isDesktop)
              ConstrainedBox(
                constraints: const BoxConstraints(minWidth: 72, maxWidth: 100),
                child: SingleChildScrollView(
                  child: ConstrainedBox(
                    constraints: BoxConstraints(
                      minHeight: MediaQuery.of(context).size.height,
                    ),
                    child: IntrinsicHeight(
                      child: NavigationRail(
                        selectedIndex: selectedIndex,
                        onDestinationSelected: (index) =>
                            _onItemTapped(index, context, destinations),
                        labelType: NavigationRailLabelType.all,
                        destinations: destinations
                            .map(
                              (d) => NavigationRailDestination(
                                icon: _buildNavIcon(d, readyCount),
                                label: Text(translateNavLabel(d.label, lang)),
                              ),
                            )
                            .toList(),
                        trailing: Expanded(
                          child: Align(
                            alignment: Alignment.bottomCenter,
                            child: Padding(
                              padding: const EdgeInsets.only(bottom: 16.0),
                              child: IconButton(
                                icon: const Icon(Icons.logout),
                                tooltip:
                                    translateShellText('logoutTitle', lang),
                                onPressed: () =>
                                    _confirmAndLogout(context, lang),
                              ),
                            ),
                          ),
                        ),
                      ),
                    ),
                  ),
                ),
              ),
            if (isDesktop) const VerticalDivider(thickness: 1, width: 1),
            Expanded(
              child: Stack(
                children: [
                  Positioned.fill(child: child),
                  Positioned.fill(
                    child: _DraggableScreenGuide(
                      route: location,
                      isDesktop: isDesktop,
                      bottomOffset: _mobileGuideBottomOffset(location),
                    ),
                  ),
                ],
              ),
            ),
          ],
        ),
      ),
      bottomNavigationBar: isDesktop
          ? null
          : _buildBottomNav(
              context,
              destinations,
              selectedIndex,
              readyCount,
              lang,
            ),
    );
  }

  /// Lifts the mobile [ScreenGuideButton] above route-level FABs and bottom
  /// action bars (e.g. cart button on [OrderTakingScreen]) so they never overlap.
  double _mobileGuideBottomOffset(String location) {
    const fabRoutes = <String>[
      OrderTakingScreen.routeName,
      CustomerAnalyticsScreen.routeName,
      OwnerManagementScreen.routeName,
      InventoryScreen.routeName,
      BillingScreen.routeName,
      '/events',
      '/settings/halls',
      '/reservations',
      '/food-costing',
      '/shift-closing',
      '/feedback',
    ];
    final hasBottomControl = fabRoutes.any((r) => location.startsWith(r));
    return hasBottomControl ? 88.0 : 14.0;
  }

  Future<void> _confirmAndLogout(
    BuildContext context,
    AppLanguage lang,
  ) async {
    final confirmed =
        await showDialog<bool>(
          context: context,
          builder: (_) => ConfirmationDialog(
            title: translateShellText('logoutTitle', lang),
            message: translateShellText('logoutMsg', lang),
            confirmText: translateShellText('logoutTitle', lang),
            icon: const Icon(
              Icons.logout,
              size: 48,
              color: Colors.orange,
            ),
          ),
        ) ??
        false;

    if (confirmed && context.mounted) {
      context.read<AuthCubit>().logout();
      context.go(LoginScreen.routeName);
    }
  }

  Widget _buildBottomNav(
    BuildContext context,
    List<NavDestination> destinations,
    int selectedIndex,
    int readyCount,
    AppLanguage lang,
  ) {
    final theme = Theme.of(context);
    final colors = theme.colorScheme;
    final hasOverflow = destinations.length > 4;
    final primary = hasOverflow
        ? destinations.take(4).toList()
        : destinations;
    final overflow = hasOverflow
        ? destinations.skip(4).toList()
        : const <NavDestination>[];
    final currentIndex = hasOverflow && selectedIndex >= 4
        ? 4
        : (selectedIndex < 0 ? 0 : selectedIndex);
    final overflowHasReady =
        readyCount > 0 &&
        overflow.any((d) => d.route == OrderHistoryScreen.routeName);

    Widget activePill(Widget icon) => Container(
      padding: const EdgeInsets.symmetric(horizontal: 14, vertical: 5),
      decoration: BoxDecoration(
        color: colors.primary.withValues(alpha: 0.14),
        borderRadius: BorderRadius.circular(14),
      ),
      child: icon,
    );

    final moreIcon = overflowHasReady
        ? Badge(
            label: Text(readyCount.toString()),
            backgroundColor: Colors.green,
            textColor: Colors.white,
            child: const Icon(Icons.apps_rounded),
          )
        : const Icon(Icons.apps_rounded);

    return BottomNavigationBar(
      currentIndex: currentIndex,
      type: BottomNavigationBarType.fixed,
      showUnselectedLabels: true,
      backgroundColor: colors.surface,
      selectedItemColor: colors.primary,
      unselectedItemColor: colors.onSurfaceVariant,
      selectedIconTheme: IconThemeData(color: colors.primary),
      unselectedIconTheme: IconThemeData(color: colors.onSurfaceVariant),
      selectedLabelStyle: const TextStyle(fontWeight: FontWeight.w700),
      unselectedLabelStyle: const TextStyle(fontWeight: FontWeight.w500),
      onTap: (index) {
        if (index == primary.length) {
          if (hasOverflow) {
            _showMoreSheet(
              context,
              overflow,
              selectedIndex - 4,
              readyCount,
              lang,
            );
          } else {
            _confirmAndLogout(context, lang);
          }
        } else {
          _onItemTapped(index, context, primary);
        }
      },
      items: [
        ...primary.map(
          (d) => BottomNavigationBarItem(
            icon: _buildNavIcon(d, readyCount),
            activeIcon: activePill(_buildNavIcon(d, readyCount)),
            label: translateNavLabel(d.label, lang),
          ),
        ),
        if (hasOverflow)
          BottomNavigationBarItem(
            icon: moreIcon,
            activeIcon: activePill(moreIcon),
            label: translateNavLabel('More', lang),
          )
        else
          BottomNavigationBarItem(
            icon: Icon(Icons.logout, color: colors.error),
            label: translateNavLabel('Logout', lang),
          ),
      ],
    );
  }

  void _showMoreSheet(
    BuildContext context,
    List<NavDestination> overflow,
    int activeOverflowIndex,
    int readyCount,
    AppLanguage lang,
  ) {
    final theme = Theme.of(context);
    final colors = theme.colorScheme;

    showModalBottomSheet<void>(
      context: context,
      isScrollControlled: true,
      useSafeArea: true,
      showDragHandle: true,
      backgroundColor: colors.surface,
      shape: const RoundedRectangleBorder(
        borderRadius: BorderRadius.vertical(top: Radius.circular(24)),
      ),
      builder: (sheetContext) => SafeArea(
        top: false,
        child: ConstrainedBox(
          constraints: BoxConstraints(
            maxHeight: MediaQuery.of(sheetContext).size.height * 0.65,
          ),
          child: Padding(
            padding: const EdgeInsets.fromLTRB(16, 0, 16, 16),
            child: Column(
              mainAxisSize: MainAxisSize.min,
              crossAxisAlignment: CrossAxisAlignment.start,
              children: [
                Padding(
                  padding: const EdgeInsets.only(left: 4, bottom: 12),
                  child: Text(
                    translateNavLabel('More', lang),
                    style: theme.textTheme.titleMedium?.copyWith(
                      fontWeight: FontWeight.w700,
                      color: colors.onSurface,
                    ),
                  ),
                ),
                Flexible(
                  child: GridView.builder(
                    shrinkWrap: true,
                    itemCount: overflow.length,
                    gridDelegate:
                        const SliverGridDelegateWithFixedCrossAxisCount(
                      crossAxisCount: 3,
                      crossAxisSpacing: 10,
                      mainAxisSpacing: 10,
                      childAspectRatio: 1.0,
                    ),
                    itemBuilder: (_, index) {
                      final dest = overflow[index];
                      final isActive = index == activeOverflowIndex;
                      final showReady =
                          dest.route == OrderHistoryScreen.routeName &&
                          readyCount > 0;
                      return Material(
                        color: isActive
                            ? colors.primaryContainer.withValues(alpha: 0.45)
                            : colors.surfaceContainerHighest.withValues(
                                alpha: 0.35,
                              ),
                        shape: RoundedRectangleBorder(
                          borderRadius: BorderRadius.circular(14),
                          side: BorderSide(
                            color: isActive
                                ? colors.primary
                                : colors.outlineVariant.withValues(alpha: 0.4),
                            width: isActive ? 1.5 : 1,
                          ),
                        ),
                        child: InkWell(
                          borderRadius: BorderRadius.circular(14),
                          onTap: () {
                            Navigator.of(sheetContext).pop();
                            if (context.mounted) context.go(dest.route);
                          },
                          child: Padding(
                            padding: const EdgeInsets.symmetric(
                              horizontal: 6,
                              vertical: 8,
                            ),
                            child: Column(
                              mainAxisAlignment: MainAxisAlignment.center,
                              children: [
                                Stack(
                                  clipBehavior: Clip.none,
                                  children: [
                                    Icon(
                                      dest.icon,
                                      size: 24,
                                      color: isActive
                                          ? colors.primary
                                          : colors.onSurfaceVariant,
                                    ),
                                    if (showReady)
                                      Positioned(
                                        top: -6,
                                        right: -18,
                                        child: Container(
                                          padding: const EdgeInsets.symmetric(
                                            horizontal: 4,
                                            vertical: 1,
                                          ),
                                          decoration: BoxDecoration(
                                            color: Colors.green,
                                            borderRadius:
                                                BorderRadius.circular(8),
                                          ),
                                          child: Text(
                                            '$readyCount READY',
                                            style: const TextStyle(
                                              color: Colors.white,
                                              fontSize: 8,
                                              fontWeight: FontWeight.w700,
                                            ),
                                          ),
                                        ),
                                      ),
                                  ],
                                ),
                                const SizedBox(height: 8),
                                Text(
                                  translateNavLabel(dest.label, lang),
                                  textAlign: TextAlign.center,
                                  maxLines: 2,
                                  style: theme.textTheme.labelSmall?.copyWith(
                                    fontWeight: isActive
                                        ? FontWeight.w700
                                        : FontWeight.w500,
                                    color: isActive
                                        ? colors.primary
                                        : colors.onSurface,
                                  ),
                                ),
                              ],
                            ),
                          ),
                        ),
                      );
                    },
                  ),
                ),
                const SizedBox(height: 12),
                const Divider(height: 1),
                const SizedBox(height: 8),
                Material(
                  color: colors.errorContainer.withValues(alpha: 0.25),
                  borderRadius: BorderRadius.circular(12),
                  child: ListTile(
                    shape: RoundedRectangleBorder(
                      borderRadius: BorderRadius.circular(12),
                    ),
                    leading: Icon(Icons.logout, color: colors.error),
                    title: Text(
                      translateNavLabel('Logout', lang),
                      style: theme.textTheme.bodyMedium?.copyWith(
                        fontWeight: FontWeight.w600,
                        color: colors.error,
                      ),
                    ),
                    onTap: () {
                      Navigator.of(sheetContext).pop();
                      if (context.mounted) {
                        _confirmAndLogout(context, lang);
                      }
                    },
                  ),
                ),
              ],
            ),
          ),
        ),
      ),
    );
  }

  int _getReadyOrderCount(BuildContext context) {
    try {
      final orderState = context.watch<OrderCubit>().state;
      if (orderState is OrderLoaded) {
        return orderState.orders
            .where((o) => o.status == OrderStatus.ready)
            .length;
      }
    } catch (_) {
      // OrderCubit may not be mounted in isolated contexts.
    }
    return 0;
  }

  Widget _buildNavIcon(NavDestination destination, int readyCount) {
    final isOrdersHistory = destination.route == OrderHistoryScreen.routeName;
    if (isOrdersHistory && readyCount > 0) {
      return Badge(
        label: Text(readyCount.toString()),
        backgroundColor: Colors.green,
        textColor: Colors.white,
        child: Icon(destination.icon),
      );
    }
    return Icon(destination.icon);
  }

  List<NavDestination> _getDestinationsForRole(UserRole role) {
    switch (role) {
      case UserRole.superAdmin:
      case UserRole.owner:
      case UserRole.manager:
        return [
          if (role == UserRole.superAdmin)
            const NavDestination(
              icon: Icons.dashboard,
              label: 'Super Admin',
              route: SuperAdminDashboardScreen.routeName,
            ),
          if (role == UserRole.superAdmin)
            const NavDestination(
              icon: Icons.business_center,
              label: 'Owners',
              route: OwnerManagementScreen.routeName,
            ),
          if (role != UserRole.superAdmin)
            const NavDestination(
              icon: Icons.dashboard,
              label: 'Dashboard',
              route: DashboardScreen.routeName,
            ),
          const NavDestination(
            icon: Icons.table_chart,
            label: 'Floor View',
            route: TableDashboardScreen.routeName,
          ),
          const NavDestination(
            icon: Icons.people,
            label: 'Staff',
            route: UserManagementScreen.routeName,
          ),
          const NavDestination(
            icon: Icons.analytics_outlined,
            label: 'Customers',
            route: CustomerAnalyticsScreen.routeName,
          ),
          const NavDestination(
            icon: Icons.bed,
            label: 'Rooms',
            route: RoomsScreen.routeName,
          ),
          const NavDestination(
            icon: Icons.event,
            label: 'Events',
            route: '/events',
          ),
          const NavDestination(
            icon: Icons.inventory,
            label: 'Inventory',
            route: InventoryScreen.routeName,
          ),
          const NavDestination(
            icon: Icons.restaurant,
            label: 'Order',
            route: OrderTakingScreen.routeName,
          ),
          const NavDestination(
            icon: Icons.kitchen,
            label: 'Kitchen',
            route: KitchenScreen.routeName,
          ),
          const NavDestination(
            icon: Icons.history,
            label: 'Order History',
            route: OrderHistoryScreen.routeName,
          ),
          const NavDestination(
            icon: Icons.bar_chart,
            label: 'KDS Performance',
            route: KdsAnalyticsScreen.routeName,
          ),
          const NavDestination(
            icon: Icons.checklist,
            label: 'Checklists',
            route: ChecklistListScreen.routeName,
          ),
          const NavDestination(
            icon: Icons.access_time,
            label: 'Attendance',
            route: AttendanceScreen.routeName,
          ),
          const NavDestination(
            icon: Icons.report_problem,
            label: 'Incidents',
            route: IncidentManagementScreen.routeName,
          ),
          const NavDestination(
            icon: Icons.analytics,
            label: 'Performance',
            route: EmployeePerformanceScreen.routeName,
          ),
          const NavDestination(
            icon: Icons.history,
            label: 'Audit Logs',
            route: AuditLogScreen.routeName,
          ),
          const NavDestination(
            icon: Icons.local_offer,
            label: 'Offers',
            route: OfferManagementScreen.routeName,
          ),
          const NavDestination(
            icon: Icons.star,
            label: 'Loyalty',
            route: LoyaltyManagementScreen.routeName,
          ),
          const NavDestination(
            icon: Icons.event_seat,
            label: 'Reservations',
            route: '/reservations',
          ),
          const NavDestination(
            icon: Icons.calculate_outlined,
            label: 'Food Costing',
            route: '/food-costing',
          ),
          const NavDestination(
            icon: Icons.point_of_sale,
            label: 'Shift Closing',
            route: '/shift-closing',
          ),
          const NavDestination(
            icon: Icons.rate_review_outlined,
            label: 'Feedback',
            route: '/feedback',
          ),
        ];
      case UserRole.frontDesk:
        return const [
          NavDestination(
            icon: Icons.bed,
            label: 'Rooms',
            route: RoomsScreen.routeName,
          ),
          NavDestination(
            icon: Icons.table_restaurant,
            label: 'Tables',
            route: TableDashboardScreen.routeName,
          ),
          NavDestination(
            icon: Icons.restaurant_menu,
            label: 'Order',
            route: OrderTakingScreen.routeName,
          ),
          NavDestination(
            icon: Icons.receipt_long,
            label: 'Billing',
            route: BillingScreen.routeName,
          ),
          NavDestination(
            icon: Icons.history,
            label: 'Orders',
            route: OrderHistoryScreen.routeName,
          ),
          NavDestination(
            icon: Icons.event,
            label: 'Events',
            route: '/events',
          ),
          NavDestination(
            icon: Icons.analytics_outlined,
            label: 'Customers',
            route: CustomerAnalyticsScreen.routeName,
          ),
          NavDestination(
            icon: Icons.access_time,
            label: 'Attendance',
            route: AttendanceScreen.routeName,
          ),
          NavDestination(
            icon: Icons.event_seat,
            label: 'Reservations',
            route: '/reservations',
          ),
          NavDestination(
            icon: Icons.point_of_sale,
            label: 'Shift Closing',
            route: '/shift-closing',
          ),
          NavDestination(
            icon: Icons.rate_review_outlined,
            label: 'Feedback',
            route: '/feedback',
          ),
        ];
      case UserRole.housekeeping:
        return const [
          NavDestination(
            icon: Icons.checklist,
            label: 'My Tasks',
            route: ChecklistListScreen.routeName,
          ),
          NavDestination(
            icon: Icons.report_problem,
            label: 'Incidents',
            route: IncidentManagementScreen.routeName,
          ),
          NavDestination(
            icon: Icons.access_time,
            label: 'Attendance',
            route: AttendanceScreen.routeName,
          ),
        ];
      case UserRole.waiter:
        return const [
          NavDestination(
            icon: Icons.table_restaurant,
            label: 'Tables',
            route: TableDashboardScreen.routeName,
          ),
          NavDestination(
            icon: Icons.restaurant_menu,
            label: 'Order',
            route: OrderTakingScreen.routeName,
          ),
          NavDestination(
            icon: Icons.history,
            label: 'Orders',
            route: OrderHistoryScreen.routeName,
          ),
          NavDestination(
            icon: Icons.receipt_long,
            label: 'Billing',
            route: BillingScreen.routeName,
          ),
          NavDestination(
            icon: Icons.access_time,
            label: 'Attendance',
            route: AttendanceScreen.routeName,
          ),
          NavDestination(
            icon: Icons.event_seat,
            label: 'Reservations',
            route: '/reservations',
          ),
          NavDestination(
            icon: Icons.point_of_sale,
            label: 'Shift Closing',
            route: '/shift-closing',
          ),
        ];
      case UserRole.chef:
        return const [
          NavDestination(
            icon: Icons.kitchen,
            label: 'KDS',
            route: KitchenScreen.routeName,
          ),
          NavDestination(
            icon: Icons.inventory,
            label: 'Inventory',
            route: InventoryScreen.routeName,
          ),
          NavDestination(
            icon: Icons.calculate_outlined,
            label: 'Food Costing',
            route: '/food-costing',
          ),
          NavDestination(
            icon: Icons.checklist,
            label: 'Checklists',
            route: ChecklistListScreen.routeName,
          ),
          NavDestination(
            icon: Icons.report_problem,
            label: 'Incidents',
            route: IncidentManagementScreen.routeName,
          ),
          NavDestination(
            icon: Icons.access_time,
            label: 'Attendance',
            route: AttendanceScreen.routeName,
          ),
        ];
      case UserRole.maintenance:
      case UserRole.security:
      case UserRole.staff:
        return const [
          NavDestination(
            icon: Icons.checklist,
            label: 'My Tasks',
            route: ChecklistListScreen.routeName,
          ),
          NavDestination(
            icon: Icons.report_problem,
            label: 'Incidents',
            route: IncidentManagementScreen.routeName,
          ),
          NavDestination(
            icon: Icons.access_time,
            label: 'Attendance',
            route: AttendanceScreen.routeName,
          ),
        ];
    }
  }

  int _getSelectedIndex(String location, List<NavDestination> destinations) {
    // Exact match first
    for (int i = 0; i < destinations.length; i++) {
      if (location == destinations[i].route) return i;
    }

    // Prefix match with separator check
    for (int i = 0; i < destinations.length; i++) {
      final route = destinations[i].route;
      if (location.startsWith(route)) {
        // Ensure it's a full path segment match (e.g., /orders/1 matches /orders, but /order-history doesn't match /order)
        if (location.length == route.length ||
            location[route.length] == '/' ||
            location[route.length] == '?') {
          return i;
        }
      }
    }
    return 0;
  }

  void _onItemTapped(
    int index,
    BuildContext context,
    List<NavDestination> destinations,
  ) {
    if (index >= 0 && index < destinations.length) {
      context.go(destinations[index].route);
    }
  }
}

class NavDestination {
  final IconData icon;
  final String label;
  final String route;

  const NavDestination({
    required this.icon,
    required this.label,
    required this.route,
  });
}

class _DraggableScreenGuide extends StatefulWidget {
  const _DraggableScreenGuide({
    required this.route,
    required this.isDesktop,
    required this.bottomOffset,
  });

  final String route;
  final bool isDesktop;
  final double bottomOffset;

  @override
  State<_DraggableScreenGuide> createState() => _DraggableScreenGuideState();
}

class _DraggableScreenGuideState extends State<_DraggableScreenGuide> {
  static const double _guideWidth = 96.0;
  static const double _guideHeight = 40.0;
  static const double _edgePadding = 8.0;

  Offset? _guideOffset;

  @override
  Widget build(BuildContext context) {
    return LayoutBuilder(
      builder: (context, constraints) {
        final maxLeft = math.max(
          _edgePadding,
          constraints.maxWidth - _guideWidth - _edgePadding,
        );
        final maxTop = math.max(
          _edgePadding,
          constraints.maxHeight - _guideHeight - _edgePadding,
        );

        final defaultOffset = Offset(
          (constraints.maxWidth - _guideWidth - (widget.isDesktop ? 16.0 : 12.0))
              .clamp(_edgePadding, maxLeft),
          (widget.isDesktop
                  ? 12.0
                  : constraints.maxHeight - _guideHeight - widget.bottomOffset)
              .clamp(_edgePadding, maxTop),
        );

        final clampedOffset = _guideOffset == null
            ? null
            : Offset(
                _guideOffset!.dx.clamp(_edgePadding, maxLeft),
                _guideOffset!.dy.clamp(_edgePadding, maxTop),
              );

        final guide = GestureDetector(
          onPanUpdate: (details) {
            final current = clampedOffset ?? defaultOffset;
            final next = current + details.delta;
            setState(() {
              _guideOffset = Offset(
                next.dx.clamp(_edgePadding, maxLeft),
                next.dy.clamp(_edgePadding, maxTop),
              );
            });
          },
          child: ScreenGuideButton(route: widget.route),
        );

        return Stack(
          children: [
            if (clampedOffset != null)
              Positioned(
                left: clampedOffset.dx,
                top: clampedOffset.dy,
                child: guide,
              )
            else
              Positioned(
                top: widget.isDesktop ? 12 : null,
                bottom: widget.isDesktop ? null : widget.bottomOffset,
                right: widget.isDesktop ? 16 : 12,
                child: guide,
              ),
          ],
        );
      },
    );
  }
}
