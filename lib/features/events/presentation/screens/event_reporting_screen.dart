import 'package:flutter/material.dart';
import 'package:flutter_bloc/flutter_bloc.dart';
import '../../../../theme/app_design.dart';
import '../../../../component/cards/app_card.dart';
import '../../logic/event_cubit.dart';
import '../../../../core/models/event_models.dart';

class EventReportingScreen extends StatelessWidget {
  const EventReportingScreen({super.key});

  @override
  Widget build(BuildContext context) {
    return Scaffold(
      backgroundColor: AppDesign.neutral50,
      appBar: AppBar(title: const Text('Event Reports')),
      body: BlocBuilder<EventCubit, EventState>(
        builder: (context, state) {
          final events = state.events
              .where((e) => e.status != EventStatus.archived)
              .toList();
          final now = DateTime.now();
          final today = DateTime(now.year, now.month, now.day);

          final billedEvents = events
              .where(
                (e) =>
                    e.status == EventStatus.billed ||
                    e.status == EventStatus.closed,
              )
              .toList();

          final confirmedRevenue = billedEvents.fold<double>(
            0.0,
            (sum, e) => sum + e.pricing.computeSubtotal(e.expectedPax),
          );

          final upcomingCount = events.where((e) {
            final eventDay = DateTime(e.date.year, e.date.month, e.date.day);
            return (e.status == EventStatus.confirmed ||
                    e.status == EventStatus.live) &&
                !eventDay.isBefore(today);
          }).length;

          final draftCount = events
              .where((e) => e.status == EventStatus.draft)
              .length;

          final totalPax = events.fold<int>(0, (sum, e) => sum + e.expectedPax);

          return ListView(
            padding: const EdgeInsets.all(16),
            children: [
              _buildStatsGrid(
                revenue: confirmedRevenue,
                hostedCount: billedEvents.length,
                upcomingCount: upcomingCount,
                totalPax: totalPax,
                draftCount: draftCount,
              ),
              const SizedBox(height: 24),
              _buildBreakdownCard(events),
              const SizedBox(height: 24),
              _buildOperationalStats(state.halls, events),
            ],
          );
        },
      ),
    );
  }

  Widget _buildStatsGrid({
    required double revenue,
    required int hostedCount,
    required int upcomingCount,
    required int totalPax,
    required int draftCount,
  }) {
    return GridView.count(
      shrinkWrap: true,
      physics: const NeverScrollableScrollPhysics(),
      crossAxisCount: 2,
      crossAxisSpacing: 16,
      mainAxisSpacing: 16,
      childAspectRatio: 1.5,
      children: [
        _buildStatCard(
          'Confirmed Revenue',
          '₹ ${revenue.toStringAsFixed(0)}',
          Icons.payments,
          Colors.green,
        ),
        _buildStatCard(
          'Events Hosted',
          hostedCount.toString(),
          Icons.event_available,
          Colors.blue,
        ),
        _buildStatCard(
          'Upcoming',
          upcomingCount.toString(),
          Icons.upcoming,
          Colors.orange,
        ),
        _buildStatCard(
          'Total Pax ($draftCount drafts)',
          totalPax.toString(),
          Icons.groups,
          Colors.purple,
        ),
      ],
    );
  }

  Widget _buildStatCard(
    String label,
    String value,
    IconData icon,
    Color color,
  ) {
    return AppCard(
      color: color.withValues(alpha: 0.05),
      child: Column(
        mainAxisAlignment: MainAxisAlignment.center,
        children: [
          Icon(icon, color: color, size: 24),
          const SizedBox(height: 8),
          Text(
            value,
            style: AppDesign.titleLarge.copyWith(
              fontWeight: FontWeight.bold,
              color: color,
            ),
          ),
          Text(label, style: AppDesign.bodySmall, textAlign: TextAlign.center),
        ],
      ),
    );
  }

  Widget _buildBreakdownCard(List<PrivateEvent> events) {
    final typeCounts = <String, int>{};
    for (final e in events) {
      final type = e.eventType?.trim();
      if (type != null && type.isNotEmpty) {
        typeCounts[type] = (typeCounts[type] ?? 0) + 1;
      }
    }
    final topTypes = typeCounts.entries.toList()
      ..sort((a, b) => b.value.compareTo(a.value));

    final statusCounts = <EventStatus, int>{};
    for (final e in events) {
      statusCounts[e.status] = (statusCounts[e.status] ?? 0) + 1;
    }

    return AppCard(
      child: Column(
        crossAxisAlignment: CrossAxisAlignment.start,
        children: [
          Text(
            'Status Breakdown',
            style: AppDesign.titleMedium.copyWith(fontWeight: FontWeight.bold),
          ),
          const SizedBox(height: 12),
          if (events.isEmpty)
            const Text('No events available yet.')
          else
            ...statusCounts.entries.map((entry) {
              final ratio = entry.value / events.length;
              return Padding(
                padding: const EdgeInsets.only(bottom: 10),
                child: Column(
                  crossAxisAlignment: CrossAxisAlignment.start,
                  children: [
                    Row(
                      mainAxisAlignment: MainAxisAlignment.spaceBetween,
                      children: [
                        Text(entry.key.name.toUpperCase()),
                        Text(
                          '${entry.value}',
                          style: AppDesign.bodySmall.copyWith(
                            fontWeight: FontWeight.bold,
                          ),
                        ),
                      ],
                    ),
                    const SizedBox(height: 4),
                    LinearProgressIndicator(value: ratio),
                  ],
                ),
              );
            }),
          if (topTypes.isNotEmpty) ...[
            const Divider(height: 24),
            Text(
              'Top Event Types',
              style: AppDesign.titleMedium.copyWith(
                fontWeight: FontWeight.bold,
              ),
            ),
            const SizedBox(height: 8),
            ...topTypes
                .take(5)
                .map(
                  (entry) => Padding(
                    padding: const EdgeInsets.only(bottom: 6),
                    child: Row(
                      children: [
                        Expanded(child: Text(entry.key)),
                        Text(
                          '${entry.value} events',
                          style: AppDesign.bodySmall,
                        ),
                      ],
                    ),
                  ),
                ),
          ],
        ],
      ),
    );
  }

  Widget _buildOperationalStats(List<Hall> halls, List<PrivateEvent> events) {
    return AppCard(
      child: Column(
        crossAxisAlignment: CrossAxisAlignment.start,
        children: [
          Text(
            'Hall Utilization',
            style: AppDesign.titleMedium.copyWith(fontWeight: FontWeight.bold),
          ),
          const SizedBox(height: 16),
          ...halls.map((h) {
            final hallEvents = events
                .where((e) => e.hallIds.contains(h.id))
                .length;
            return Padding(
              padding: const EdgeInsets.only(bottom: 8),
              child: Row(
                children: [
                  Text(h.name),
                  const Spacer(),
                  Text('$hallEvents events', style: AppDesign.bodySmall),
                ],
              ),
            );
          }),
        ],
      ),
    );
  }
}
