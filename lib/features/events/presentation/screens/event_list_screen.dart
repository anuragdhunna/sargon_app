import 'package:flutter/material.dart';
import 'package:flutter_bloc/flutter_bloc.dart';
import 'package:go_router/go_router.dart';
import 'package:intl/intl.dart';
import '../../../../component/cards/app_card.dart';
import '../../../../component/inputs/premium_search_bar.dart';
import '../../../../component/states/empty_state.dart';
import '../../../../core/localization/app_language_cubit.dart';
import '../../../../core/localization/app_strings.dart';
import '../../../../core/models/event_models.dart';
import '../../../../theme/app_design.dart';
import '../../logic/event_cubit.dart';

class EventListScreen extends StatefulWidget {
  const EventListScreen({super.key});

  @override
  State<EventListScreen> createState() => _EventListScreenState();
}

class _EventListScreenState extends State<EventListScreen> {
  String _searchQuery = '';
  EventStatus? _selectedStatus;

  @override
  void initState() {
    super.initState();
    _loadData();
  }

  void _loadData() {
    final cubit = context.read<EventCubit>();
    cubit.streamEvents();
    cubit.streamHalls();
  }

  List<PrivateEvent> _filterEvents(List<PrivateEvent> events) {
    final query = _searchQuery.trim().toLowerCase();
    return events.where((event) {
      if (_selectedStatus != null && event.status != _selectedStatus) {
        return false;
      }
      if (query.isEmpty) return true;
      final nameMatch = event.name.toLowerCase().contains(query);
      final guestMatch = event.guestName.toLowerCase().contains(query);
      final typeMatch =
          event.eventType?.toLowerCase().contains(query) ?? false;
      return nameMatch || guestMatch || typeMatch;
    }).toList();
  }

  @override
  Widget build(BuildContext context) {
    final lang = AppStrings.langOf(context);
    return Scaffold(
      backgroundColor: AppDesign.neutral50,
      appBar: AppBar(
        title: Text(AppStrings.t(lang, 'eventsTitle')),
        actions: [
          IconButton(
            tooltip: 'Calendar',
            icon: const Icon(Icons.calendar_month),
            onPressed: () => context.push('/events/calendar'),
          ),
          IconButton(
            tooltip: 'Hall Management',
            icon: const Icon(Icons.meeting_room_outlined),
            onPressed: () => context.push('/settings/halls'),
          ),
          IconButton(
            tooltip: 'Reports',
            icon: const Icon(Icons.bar_chart_rounded),
            onPressed: () => context.push('/events/reports'),
          ),
        ],
      ),
      body: Column(
        children: [
          _buildSearchAndFilters(lang),
          Expanded(
            child: BlocBuilder<EventCubit, EventState>(
              builder: (context, state) {
                if (state.status == EventStatusType.loading &&
                    state.events.isEmpty) {
                  return const Center(child: CircularProgressIndicator());
                }

                if (state.status == EventStatusType.error &&
                    state.events.isEmpty) {
                  return _buildErrorState(state.message, lang);
                }

                if (state.events.isEmpty) {
                  return EmptyState(
                    icon: Icons.event_available,
                    title: AppStrings.t(lang, 'noEvents'),
                    message:
                        'Create your first event to manage halls, catering, and billing.',
                    actionLabel: AppStrings.t(lang, 'newEvent'),
                    onAction: () => context.push('/events/create'),
                  );
                }

                final filteredEvents = _filterEvents(state.events);
                if (filteredEvents.isEmpty) {
                  return EmptyState(
                    icon: Icons.search_off_rounded,
                    title: 'No matching events',
                    message: AppStrings.t(lang, 'adjustSearchOrFilters'),
                    actionLabel: AppStrings.t(lang, 'clearFilters'),
                    onAction: () => setState(() {
                      _searchQuery = '';
                      _selectedStatus = null;
                    }),
                  );
                }

                return ListView.separated(
                  padding: const EdgeInsets.fromLTRB(16, 8, 16, 88),
                  itemCount: filteredEvents.length,
                  separatorBuilder: (_, _) => const SizedBox(height: 12),
                  itemBuilder: (context, index) {
                    return _EventCard(
                      event: filteredEvents[index],
                      halls: state.halls,
                    );
                  },
                );
              },
            ),
          ),
        ],
      ),
      floatingActionButton: FloatingActionButton.extended(
        onPressed: () => context.push('/events/create'),
        backgroundColor: AppDesign.primaryStart,
        icon: const Icon(Icons.add, color: Colors.white),
        label: Text(
          AppStrings.t(lang, 'newEvent'),
          style: const TextStyle(color: Colors.white),
        ),
      ),
    );
  }

  Widget _buildSearchAndFilters(AppLanguage lang) {
    return Container(
      color: Colors.white,
      padding: const EdgeInsets.fromLTRB(16, 12, 16, 8),
      child: Column(
        children: [
          PremiumSearchBar(
            hintText: AppStrings.t(lang, 'searchEvents'),
            debounce: const Duration(milliseconds: 250),
            onSearch: (query) => setState(() => _searchQuery = query),
          ),
          const SizedBox(height: 10),
          SizedBox(
            height: 36,
            child: ListView(
              scrollDirection: Axis.horizontal,
              children: [
                _buildFilterChip(label: AppStrings.t(lang, 'all'), status: null),
                ...EventStatus.values.map(
                  (status) => _buildFilterChip(
                    label: _formatStatusLabel(status),
                    status: status,
                  ),
                ),
              ],
            ),
          ),
        ],
      ),
    );
  }

  Widget _buildFilterChip({required String label, EventStatus? status}) {
    final isSelected = _selectedStatus == status;
    return Padding(
      padding: const EdgeInsets.only(right: 8),
      child: ChoiceChip(
        label: Text(label),
        selected: isSelected,
        onSelected: (_) => setState(() => _selectedStatus = status),
        selectedColor: AppDesign.primaryStart.withValues(alpha: 0.14),
        labelStyle: TextStyle(
          fontSize: 12,
          fontWeight: isSelected ? FontWeight.bold : FontWeight.w500,
          color: isSelected ? AppDesign.primaryStart : AppDesign.neutral700,
        ),
        side: BorderSide(
          color: isSelected ? AppDesign.primaryStart : AppDesign.neutral200,
        ),
        visualDensity: VisualDensity.compact,
      ),
    );
  }

  Widget _buildErrorState(String? message, AppLanguage lang) {
    return Center(
      child: Padding(
        padding: const EdgeInsets.all(24),
        child: Column(
          mainAxisAlignment: MainAxisAlignment.center,
          children: [
            Icon(Icons.error_outline, size: 56, color: AppDesign.error),
            const SizedBox(height: 12),
            Text(
              'Unable to load events',
              style: AppDesign.titleMedium.copyWith(
                fontWeight: FontWeight.bold,
              ),
              textAlign: TextAlign.center,
            ),
            const SizedBox(height: 8),
            Text(
              message?.isNotEmpty == true
                  ? message!
                  : 'Something went wrong while fetching events. Please try again.',
              style: AppDesign.bodyMedium.copyWith(color: AppDesign.neutral600),
              textAlign: TextAlign.center,
            ),
            const SizedBox(height: 16),
            FilledButton.icon(
              onPressed: _loadData,
              icon: const Icon(Icons.refresh),
              label: Text(AppStrings.t(lang, 'retry')),
            ),
          ],
        ),
      ),
    );
  }

  String _formatStatusLabel(EventStatus status) {
    final name = status.name;
    return name[0].toUpperCase() + name.substring(1);
  }
}

class _EventCard extends StatelessWidget {
  final PrivateEvent event;
  final List<Hall> halls;

  const _EventCard({required this.event, required this.halls});

  @override
  Widget build(BuildContext context) {
    final hallNames = halls
        .where((h) => event.hallIds.contains(h.id))
        .map((h) => h.name)
        .toList();
    if (event.customVenueName != null &&
        event.customVenueName!.trim().isNotEmpty) {
      hallNames.add(event.customVenueName!.trim());
    }
    final venueText =
        hallNames.isEmpty ? 'No halls assigned' : hallNames.join(', ');
    final foodLabel = _formatFoodSource(event.foodSource);

    return AppCard(
      child: InkWell(
        onTap: () => context.push('/events/details', extra: event),
        child: Padding(
          padding: const EdgeInsets.all(16),
          child: Column(
            crossAxisAlignment: CrossAxisAlignment.start,
            children: [
              Row(
                crossAxisAlignment: CrossAxisAlignment.start,
                children: [
                  Expanded(
                    child: Text(
                      event.name,
                      style: AppDesign.titleLarge.copyWith(
                        fontWeight: FontWeight.bold,
                      ),
                      maxLines: 2,
                      overflow: TextOverflow.ellipsis,
                    ),
                  ),
                  const SizedBox(width: 8),
                  _buildStatusChip(event.status),
                ],
              ),
              const SizedBox(height: 8),
              Wrap(
                spacing: 6,
                runSpacing: 6,
                children: [
                  if (event.eventType != null &&
                      event.eventType!.trim().isNotEmpty)
                    _buildMetaBadge(
                      Icons.celebration_outlined,
                      event.eventType!.trim(),
                      AppDesign.primaryStart,
                    ),
                  if (foodLabel != null)
                    _buildMetaBadge(
                      Icons.restaurant_outlined,
                      foodLabel,
                      Colors.teal,
                    ),
                  _buildMetaBadge(
                    Icons.calendar_today,
                    DateFormat('MMM dd, yyyy').format(event.date),
                    AppDesign.neutral700,
                  ),
                  _buildMetaBadge(
                    Icons.group_outlined,
                    '${event.expectedPax} pax',
                    AppDesign.neutral700,
                  ),
                ],
              ),
              const SizedBox(height: 10),
              Row(
                children: [
                  Icon(
                    Icons.person_outline,
                    size: 16,
                    color: AppDesign.neutral600,
                  ),
                  const SizedBox(width: 4),
                  Expanded(
                    child: Text(
                      event.guestName,
                      style: AppDesign.bodyMedium,
                      overflow: TextOverflow.ellipsis,
                    ),
                  ),
                  const SizedBox(width: 12),
                  Icon(
                    Icons.access_time,
                    size: 16,
                    color: AppDesign.neutral600,
                  ),
                  const SizedBox(width: 4),
                  Text(
                    '${event.startTime} - ${event.endTime}',
                    style: AppDesign.bodyMedium,
                  ),
                ],
              ),
              const Divider(height: 20),
              Row(
                children: [
                  Icon(Icons.business, size: 16, color: AppDesign.neutral600),
                  const SizedBox(width: 4),
                  Expanded(
                    child: Text(
                      venueText,
                      style: AppDesign.bodyMedium,
                      overflow: TextOverflow.ellipsis,
                    ),
                  ),
                ],
              ),
            ],
          ),
        ),
      ),
    );
  }

  Widget _buildMetaBadge(IconData icon, String label, Color color) {
    return Container(
      padding: const EdgeInsets.symmetric(horizontal: 8, vertical: 3),
      decoration: BoxDecoration(
        color: color.withValues(alpha: 0.08),
        borderRadius: BorderRadius.circular(8),
      ),
      child: Row(
        mainAxisSize: MainAxisSize.min,
        children: [
          Icon(icon, size: 12, color: color),
          const SizedBox(width: 4),
          Text(
            label,
            style: TextStyle(
              color: color,
              fontSize: 11,
              fontWeight: FontWeight.w600,
            ),
          ),
        ],
      ),
    );
  }

  String? _formatFoodSource(String? foodSource) {
    switch (foodSource) {
      case 'inHouse':
        return 'In-House';
      case 'outside':
        return 'Outside';
      case 'mixed':
        return 'Mixed';
      case 'none':
        return 'Venue Only';
      default:
        return null;
    }
  }

  Widget _buildStatusChip(EventStatus status) {
    Color color;
    switch (status) {
      case EventStatus.draft:
        color = Colors.grey;
        break;
      case EventStatus.confirmed:
        color = Colors.blue;
        break;
      case EventStatus.live:
        color = Colors.green;
        break;
      case EventStatus.closed:
        color = Colors.orange;
        break;
      case EventStatus.billed:
        color = Colors.purple;
        break;
      case EventStatus.archived:
        color = Colors.blueGrey;
        break;
    }

    return Container(
      padding: const EdgeInsets.symmetric(horizontal: 10, vertical: 4),
      decoration: BoxDecoration(
        color: color.withValues(alpha: 0.1),
        borderRadius: BorderRadius.circular(12),
        border: Border.all(color: color),
      ),
      child: Text(
        status.name.toUpperCase(),
        style: TextStyle(
          color: color,
          fontSize: 10,
          fontWeight: FontWeight.bold,
        ),
      ),
    );
  }
}
