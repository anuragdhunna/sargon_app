import 'package:flutter/material.dart';
import 'package:flutter_bloc/flutter_bloc.dart';
import 'package:hotel_manager/component/cards/app_card.dart';
import 'package:hotel_manager/component/inputs/app_text_field.dart';
import 'package:hotel_manager/core/models/models.dart';
import 'package:hotel_manager/features/auth/logic/auth_cubit.dart';
import 'package:hotel_manager/features/auth/logic/auth_state.dart';
import 'package:hotel_manager/features/staff_mgmt/logic/customer_cubit.dart';
import 'package:hotel_manager/features/staff_mgmt/ui/widgets/add_customer_dialog.dart';
import 'package:hotel_manager/features/staff_mgmt/ui/widgets/customer_analytics_cards.dart';
import 'package:hotel_manager/theme/app_design.dart';
import 'package:intl/intl.dart';

/// Screen providing high-level customer insights, metrics, and search
class CustomerAnalyticsScreen extends StatefulWidget {
  const CustomerAnalyticsScreen({super.key});

  static const String routeName = '/customers';

  @override
  State<CustomerAnalyticsScreen> createState() =>
      _CustomerAnalyticsScreenState();
}

class _CustomerAnalyticsScreenState extends State<CustomerAnalyticsScreen> {
  String _searchQuery = '';
  String _sortBy = 'Spent'; // Spent, Last Visit, Bookings, Name

  @override
  void initState() {
    super.initState();
    WidgetsBinding.instance.addPostFrameCallback((_) {
      if (!mounted) return;
      final customerCubit = context.read<CustomerCubit>();
      if (customerCubit.state is CustomerInitial) {
        final authState = context.read<AuthCubit>().state;
        if (authState is AuthVerified) {
          customerCubit.loadCustomers(authState.hotelId);
        }
      }
    });
  }

  @override
  Widget build(BuildContext context) {
    final bool isMobile = MediaQuery.sizeOf(context).width < 600;

    return Scaffold(
      backgroundColor: AppDesign.neutral50,
      appBar: AppBar(
        title: Text(
          isMobile ? 'Customers' : 'Customer Insights & Analytics',
          overflow: TextOverflow.ellipsis,
        ),
        backgroundColor: Colors.white,
        elevation: 0,
        actions: [_buildSortAction(isMobile), SizedBox(width: isMobile ? 8 : 16)],
      ),
      floatingActionButton: FloatingActionButton.extended(
        onPressed: () => _showAddCustomerDialog(context),
        label: const Text('Add Customer'),
        icon: const Icon(Icons.add),
        backgroundColor: AppDesign.primaryStart,
        foregroundColor: Colors.white,
      ),
      body: SafeArea(
        child: BlocBuilder<CustomerCubit, CustomerState>(
          builder: (context, state) {
            if (state is CustomerInitial || state is CustomerLoading) {
              return const Center(child: CircularProgressIndicator());
            }

            if (state is CustomerError) {
              return _buildErrorState(context, state.message);
            }

            if (state is CustomerLoaded) {
              final List<Customer> filteredCustomers = _filterAndSort(
                state.customers,
              );

              return LayoutBuilder(
                builder: (context, constraints) {
                  final double width = constraints.maxWidth;
                  final double horizontalPadding = width < 600 ? 16 : 24;

                  return CustomScrollView(
                    slivers: [
                      SliverToBoxAdapter(
                        child: _buildSummaryHeader(state.customers, width),
                      ),
                      SliverToBoxAdapter(
                        child: _buildSearchSection(horizontalPadding),
                      ),
                      if (filteredCustomers.isEmpty)
                        SliverFillRemaining(
                          hasScrollBody: false,
                          child: Padding(
                            padding: EdgeInsets.fromLTRB(
                              horizontalPadding,
                              24,
                              horizontalPadding,
                              96,
                            ),
                            child: Center(
                              child: Text(
                                state.customers.isEmpty
                                    ? 'No customers yet. Add one or create a reservation, waitlist entry, or event with a phone number.'
                                    : 'No customers match "$_searchQuery".',
                                textAlign: TextAlign.center,
                              ),
                            ),
                          ),
                        )
                      else
                        _buildCustomerSliverGrid(
                          filteredCustomers,
                          width,
                          horizontalPadding,
                        ),
                    ],
                  );
                },
              );
            }

            return const SizedBox.shrink();
          },
        ),
      ),
    );
  }

  Widget _buildErrorState(BuildContext context, String message) {
    return Center(
      child: Padding(
        padding: const EdgeInsets.all(24),
        child: Column(
          mainAxisSize: MainAxisSize.min,
          children: [
            Text('Failed to load customers: $message', textAlign: TextAlign.center),
            const SizedBox(height: 12),
            ElevatedButton.icon(
              onPressed: () {
                final authState = context.read<AuthCubit>().state;
                if (authState is AuthVerified) {
                  context.read<CustomerCubit>().loadCustomers(authState.hotelId);
                }
              },
              icon: const Icon(Icons.refresh),
              label: const Text('Retry'),
            ),
          ],
        ),
      ),
    );
  }

  Widget _buildSummaryHeader(List<Customer> customers, double width) {
    final double totalSpent = customers.fold(0.0, (sum, c) => sum + c.totalSpent);
    final int totalBookings = customers.fold(0, (sum, c) => sum + c.totalBookings);
    final Customer? topCustomer = customers.isEmpty
        ? null
        : customers.reduce((a, b) => a.totalSpent > b.totalSpent ? a : b);
    final String revenue = '₹${NumberFormat('#,##,###').format(totalSpent)}';
    final bool isNarrow = width < 700;

    return Container(
      padding: EdgeInsets.all(isNarrow ? 16 : 24),
      decoration: const BoxDecoration(
        color: Colors.white,
        border: Border(bottom: BorderSide(color: AppDesign.neutral200)),
      ),
      child: isNarrow
          ? Column(
              children: [
                Row(
                  children: [
                    Expanded(
                      child: _buildCompactKpiCard(
                        label: 'Total Customers',
                        value: customers.length.toString(),
                        icon: Icons.people_alt_rounded,
                        color: Colors.blue,
                      ),
                    ),
                    const SizedBox(width: 12),
                    Expanded(
                      child: _buildCompactKpiCard(
                        label: 'Lifetime Revenue',
                        value: revenue,
                        icon: Icons.account_balance_wallet_rounded,
                        color: Colors.green,
                      ),
                    ),
                  ],
                ),
                const SizedBox(height: 12),
                Row(
                  children: [
                    Expanded(
                      child: _buildCompactKpiCard(
                        label: 'Total Stays',
                        value: totalBookings.toString(),
                        icon: Icons.bed_rounded,
                        color: Colors.orange,
                      ),
                    ),
                    const SizedBox(width: 12),
                    Expanded(
                      child: _buildCompactKpiCard(
                        label: 'Top Customer',
                        value: topCustomer?.name ?? '—',
                        subValue: topCustomer != null
                            ? 'Spent ₹${NumberFormat('#,##,###').format(topCustomer.totalSpent)}'
                            : null,
                        icon: Icons.workspace_premium_rounded,
                        color: Colors.amber,
                      ),
                    ),
                  ],
                ),
              ],
            )
          : Row(
              children: [
                SummaryCard(
                  label: 'Total Customers',
                  value: customers.length.toString(),
                  icon: Icons.people_alt_rounded,
                  color: Colors.blue,
                ),
                const SizedBox(width: 24),
                SummaryCard(
                  label: 'Lifetime Revenue',
                  value: revenue,
                  icon: Icons.account_balance_wallet_rounded,
                  color: Colors.green,
                ),
                const SizedBox(width: 24),
                SummaryCard(
                  label: 'Total Stays',
                  value: totalBookings.toString(),
                  icon: Icons.bed_rounded,
                  color: Colors.orange,
                ),
                if (topCustomer != null) ...[
                  const SizedBox(width: 24),
                  SummaryCard(
                    label: 'Top Customer',
                    value: topCustomer.name,
                    subValue: 'Spent ₹${topCustomer.totalSpent.toInt()}',
                    icon: Icons.workspace_premium_rounded,
                    color: Colors.amber,
                  ),
                ],
              ],
            ),
    );
  }

  Widget _buildCompactKpiCard({
    required String label,
    required String value,
    String? subValue,
    required IconData icon,
    required Color color,
  }) {
    return AppCard(
      padding: const EdgeInsets.all(12),
      child: Column(
        crossAxisAlignment: CrossAxisAlignment.start,
        mainAxisSize: MainAxisSize.min,
        children: [
          Row(
            children: [
              Container(
                padding: const EdgeInsets.all(6),
                decoration: BoxDecoration(
                  color: color.withValues(alpha: 0.1),
                  borderRadius: BorderRadius.circular(8),
                ),
                child: Icon(icon, color: color, size: 18),
              ),
              const SizedBox(width: 8),
              Expanded(
                child: Text(
                  label,
                  style: AppDesign.bodySmall.copyWith(
                    color: AppDesign.neutral500,
                    fontSize: 11,
                  ),
                  maxLines: 1,
                  overflow: TextOverflow.ellipsis,
                ),
              ),
            ],
          ),
          const SizedBox(height: 8),
          Text(
            value,
            style: AppDesign.titleLarge.copyWith(
              fontWeight: FontWeight.bold,
              fontSize: 16,
            ),
            maxLines: 1,
            overflow: TextOverflow.ellipsis,
          ),
          if (subValue != null) ...[
            const SizedBox(height: 2),
            Text(
              subValue,
              style: AppDesign.bodySmall.copyWith(color: color, fontSize: 11),
              maxLines: 1,
              overflow: TextOverflow.ellipsis,
            ),
          ],
        ],
      ),
    );
  }

  Widget _buildSearchSection(double horizontalPadding) {
    return Padding(
      padding: EdgeInsets.symmetric(horizontal: horizontalPadding, vertical: 16),
      child: Container(
        decoration: BoxDecoration(
          color: Colors.white,
          borderRadius: BorderRadius.circular(12),
          boxShadow: [
            BoxShadow(
              color: Colors.black.withValues(alpha: 0.05),
              blurRadius: 10,
              offset: const Offset(0, 4),
            ),
          ],
        ),
        child: AppTextField(
          hintText: 'Search by name or phone...',
          prefixIcon: Icons.search,
          onChanged: (val) => setState(() => _searchQuery = val ?? ''),
        ),
      ),
    );
  }

  Widget _buildSortAction(bool isMobile) {
    const List<String> options = ['Spent', 'Last Visit', 'Bookings', 'Name'];

    if (isMobile) {
      return PopupMenuButton<String>(
        tooltip: 'Sort customers',
        onSelected: (val) => setState(() => _sortBy = val),
        itemBuilder: (context) => options
            .map(
              (option) => PopupMenuItem<String>(
                value: option,
                child: Row(
                  children: [
                    Icon(
                      option == _sortBy ? Icons.check : Icons.sort_rounded,
                      size: 18,
                      color: option == _sortBy
                          ? AppDesign.primaryStart
                          : AppDesign.neutral500,
                    ),
                    const SizedBox(width: 8),
                    Text('Sort by $option'),
                  ],
                ),
              ),
            )
            .toList(),
        child: Padding(
          padding: const EdgeInsets.symmetric(horizontal: 8, vertical: 8),
          child: Row(
            mainAxisSize: MainAxisSize.min,
            children: [
              const Icon(Icons.sort_rounded, size: 20),
              const SizedBox(width: 4),
              Text(_sortBy, style: AppDesign.bodySmall.copyWith(fontWeight: FontWeight.w600)),
            ],
          ),
        ),
      );
    }

    return DropdownButton<String>(
      value: _sortBy,
      underline: const SizedBox(),
      icon: const Icon(Icons.sort_rounded),
      items: options
          .map((e) => DropdownMenuItem(value: e, child: Text('Sort by $e')))
          .toList(),
      onChanged: (val) {
        if (val != null) setState(() => _sortBy = val);
      },
    );
  }

  List<Customer> _filterAndSort(List<Customer> customers) {
    final String query = _searchQuery.toLowerCase();
    final List<Customer> filtered = customers.where((c) {
      return c.name.toLowerCase().contains(query) || c.phone.contains(query);
    }).toList();

    switch (_sortBy) {
      case 'Spent':
        filtered.sort((a, b) => b.totalSpent.compareTo(a.totalSpent));
        break;
      case 'Last Visit':
        filtered.sort(
          (a, b) => (b.lastVisit ?? DateTime(2000)).compareTo(
            a.lastVisit ?? DateTime(2000),
          ),
        );
        break;
      case 'Bookings':
        filtered.sort((a, b) => b.totalBookings.compareTo(a.totalBookings));
        break;
      case 'Name':
        filtered.sort((a, b) => a.name.compareTo(b.name));
        break;
    }

    return filtered;
  }

  Widget _buildCustomerSliverGrid(
    List<Customer> customers,
    double width,
    double horizontalPadding,
  ) {
    final int crossAxisCount = width < 600
        ? 1
        : width < 1000
            ? 2
            : 3;

    return SliverPadding(
      padding: EdgeInsets.fromLTRB(horizontalPadding, 8, horizontalPadding, 96),
      sliver: SliverGrid(
        gridDelegate: SliverGridDelegateWithFixedCrossAxisCount(
          crossAxisCount: crossAxisCount,
          crossAxisSpacing: 16,
          mainAxisSpacing: 16,
          mainAxisExtent: crossAxisCount == 1 ? 210 : 220,
        ),
        delegate: SliverChildBuilderDelegate(
          (context, index) => CustomerCard(customer: customers[index]),
          childCount: customers.length,
        ),
      ),
    );
  }

  void _showAddCustomerDialog(BuildContext context) {
    showDialog(
      context: context,
      builder: (_) => BlocProvider.value(
        value: context.read<CustomerCubit>(),
        child: const AddCustomerDialog(),
      ),
    );
  }
}
