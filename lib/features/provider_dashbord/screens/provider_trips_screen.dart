import 'package:flutter/material.dart';
import 'package:google_fonts/google_fonts.dart';
import 'package:flunexia_app/core/navigation/app_actions.dart';
import 'package:flunexia_app/core/services/storage_service.dart';
import 'package:flunexia_app/core/utils/need_types.dart';
import 'package:flunexia_app/core/utils/provider_service_scope.dart';
import 'package:flunexia_app/features/profile/data/profile_repository.dart';
import 'package:flunexia_app/features/provider_dashbord/data/models/provider_trips_model.dart';
import 'package:flunexia_app/features/provider_dashbord/data/provider_trips_repository.dart';
import 'package:flunexia_app/features/provider_dashbord/screens/provider_dashbord_screen.dart';
import 'package:flunexia_app/features/provider_dashbord/screens/provider_requests_screen.dart';
import 'package:flunexia_app/features/provider_dashbord/screens/provider_profile_screen.dart';
import 'package:flunexia_app/features/provider_dashbord/screens/provider_trip_details_screen.dart';

class ProviderTripsScreen extends StatefulWidget {
  const ProviderTripsScreen({super.key});

  static const String routeName = '/provider-trips';

  @override
  State<ProviderTripsScreen> createState() => _ProviderTripsScreenState();
}

class _ProviderTripsScreenState extends State<ProviderTripsScreen> {
  final _tripsRepository = ProviderTripsRepository();
  final _profileRepository = ProfileRepository();
  final _storageService = StorageService();
  final _scrollController = ScrollController();
  final _searchController = TextEditingController();

  int _navIndex = 1;
  bool _isLoading = true;
  bool _isLoadingMore = false;
  bool _hasMore = false;
  int _currentPage = 1;
  List<_AvailableTrip> _allTrips = const [];
  String? _avatarUrl;
  String? _providerType;
  String? _dateFilter;
  String? _needTypeFilter;
  String? _groupSizeFilter;

  static const _pageLimit = 20;
  static const _defaultTripImage =
      'https://images.unsplash.com/photo-1506905925346-21bda4d32df4?w=800&q=80';
  static const _defaultAvatarUrl =
      'https://images.unsplash.com/photo-1497366216548-37526070297c?w=400&q=80';

  static const _dateFilterOptions = [
    'Any Date',
    'This Week',
    'This Month',
    'Next 3 Months',
  ];

  static const _groupSizeOptions = [
    'Any Size',
    '1-10 pax',
    '11-25 pax',
    '26+ pax',
  ];

  @override
  void initState() {
    super.initState();
    _loadTrips();
    _loadAvatar();
    _scrollController.addListener(_onScroll);
    _searchController.addListener(() => setState(() {}));
  }

  @override
  void dispose() {
    _scrollController.dispose();
    _searchController.dispose();
    super.dispose();
  }

  Future<void> _loadAvatar() async {
    final cachedUser = await _storageService.getUser();
    if (mounted && cachedUser?.avatar != null && cachedUser!.avatar!.isNotEmpty) {
      setState(() => _avatarUrl = cachedUser.avatar);
    }

    try {
      final user = await _profileRepository.fetchProfile();
      if (!mounted) return;
      setState(() => _avatarUrl = user.avatar);
    } catch (_) {}
  }

  List<_AvailableTrip> get _visibleTrips {
    final query = _searchController.text.trim().toLowerCase();
    return _allTrips.where((trip) {
      if (query.isNotEmpty) {
        final matchesSearch = trip.title.toLowerCase().contains(query) ||
            trip.location.toLowerCase().contains(query) ||
            trip.serviceType.toLowerCase().contains(query) ||
            trip.needTypes.any((type) => type.toLowerCase().contains(query));
        if (!matchesSearch) return false;
      }

      if (_needTypeFilter != null) {
        final filter = _needTypeFilter!.toLowerCase();
        final matchesNeedType = trip.needTypes.any(
          (type) => type.toLowerCase() == filter,
        );
        if (!matchesNeedType) return false;
      }

      if (_groupSizeFilter != null) {
        final participants = trip.participants;
        final matchesGroupSize = switch (_groupSizeFilter) {
          '1-10 pax' => participants >= 1 && participants <= 10,
          '11-25 pax' => participants >= 11 && participants <= 25,
          '26+ pax' => participants >= 26,
          _ => true,
        };
        if (!matchesGroupSize) return false;
      }

      if (_dateFilter != null) {
        if (!_matchesDateFilter(trip.startDate, _dateFilter!)) return false;
      }

      return true;
    }).toList();
  }

  bool _matchesDateFilter(String? startDate, String filter) {
    if (startDate == null || startDate.isEmpty) return false;

    DateTime tripStart;
    try {
      tripStart = DateTime.parse(startDate);
    } catch (_) {
      return false;
    }

    final now = DateTime.now();
    final today = DateTime(now.year, now.month, now.day);
    final tripDay = DateTime(tripStart.year, tripStart.month, tripStart.day);

    switch (filter) {
      case 'This Week':
        final weekStart = today.subtract(Duration(days: today.weekday - 1));
        final weekEnd = weekStart.add(const Duration(days: 6));
        return !tripDay.isBefore(weekStart) && !tripDay.isAfter(weekEnd);
      case 'This Month':
        return tripStart.year == now.year && tripStart.month == now.month;
      case 'Next 3 Months':
        final limit = today.add(const Duration(days: 90));
        return !tripDay.isBefore(today) && !tripDay.isAfter(limit);
      default:
        return true;
    }
  }

  String get _dateChipLabel => _dateFilter ?? 'Any Date';

  String get _needTypeChipLabel => _needTypeFilter ?? 'Need Type';

  String get _groupSizeChipLabel => _groupSizeFilter ?? 'Group Size';

  bool get _hasActiveFilters =>
      _dateFilter != null ||
      _needTypeFilter != null ||
      _groupSizeFilter != null ||
      _searchController.text.trim().isNotEmpty;

  Future<void> _showDateFilterSheet() async {
    final selected = await _showFilterSheet(
      title: 'Filter by date',
      options: _dateFilterOptions,
      selected: _dateFilter ?? 'Any Date',
    );
    if (!mounted || selected == null) return;

    setState(() {
      _dateFilter = selected == 'Any Date' ? null : selected;
    });
  }

  Future<void> _showNeedTypeFilterSheet() async {
    final options = ['Any Type', ...NeedTypes.uiOptions];
    final selected = await _showFilterSheet(
      title: 'Filter by need type',
      options: options,
      selected: _needTypeFilter ?? 'Any Type',
    );
    if (!mounted || selected == null) return;

    setState(() {
      _needTypeFilter = selected == 'Any Type' ? null : selected;
    });
  }

  Future<void> _showGroupSizeFilterSheet() async {
    final selected = await _showFilterSheet(
      title: 'Filter by group size',
      options: _groupSizeOptions,
      selected: _groupSizeFilter ?? 'Any Size',
    );
    if (!mounted || selected == null) return;

    setState(() {
      _groupSizeFilter = selected == 'Any Size' ? null : selected;
    });
  }

  Future<void> _showAllFiltersSheet() async {
    await showModalBottomSheet<void>(
      context: context,
      backgroundColor: Colors.white,
      shape: const RoundedRectangleBorder(
        borderRadius: BorderRadius.vertical(top: Radius.circular(20)),
      ),
      builder: (context) {
        return SafeArea(
          child: Padding(
            padding: const EdgeInsets.fromLTRB(20, 12, 20, 20),
            child: Column(
              mainAxisSize: MainAxisSize.min,
              crossAxisAlignment: CrossAxisAlignment.start,
              children: [
                Text('Filters', style: _PTDesign.heading.copyWith(fontSize: 18)),
                const SizedBox(height: 16),
                ListTile(
                  contentPadding: EdgeInsets.zero,
                  leading: const Icon(Icons.calendar_today_outlined),
                  title: const Text('Date'),
                  subtitle: Text(_dateChipLabel),
                  trailing: const Icon(Icons.chevron_right),
                  onTap: () {
                    Navigator.pop(context);
                    _showDateFilterSheet();
                  },
                ),
                ListTile(
                  contentPadding: EdgeInsets.zero,
                  leading: const Icon(Icons.category_outlined),
                  title: const Text('Need Type'),
                  subtitle: Text(_needTypeChipLabel),
                  trailing: const Icon(Icons.chevron_right),
                  onTap: () {
                    Navigator.pop(context);
                    _showNeedTypeFilterSheet();
                  },
                ),
                ListTile(
                  contentPadding: EdgeInsets.zero,
                  leading: const Icon(Icons.groups_outlined),
                  title: const Text('Group Size'),
                  subtitle: Text(_groupSizeChipLabel),
                  trailing: const Icon(Icons.chevron_right),
                  onTap: () {
                    Navigator.pop(context);
                    _showGroupSizeFilterSheet();
                  },
                ),
                const SizedBox(height: 8),
                SizedBox(
                  width: double.infinity,
                  child: OutlinedButton(
                    onPressed: _hasActiveFilters
                        ? () {
                            setState(() {
                              _dateFilter = null;
                              _needTypeFilter = null;
                              _groupSizeFilter = null;
                              _searchController.clear();
                            });
                            Navigator.pop(context);
                          }
                        : null,
                    child: const Text('Reset filters'),
                  ),
                ),
              ],
            ),
          ),
        );
      },
    );
  }

  Future<String?> _showFilterSheet({
    required String title,
    required List<String> options,
    required String selected,
  }) {
    return showModalBottomSheet<String>(
      context: context,
      backgroundColor: Colors.white,
      shape: const RoundedRectangleBorder(
        borderRadius: BorderRadius.vertical(top: Radius.circular(20)),
      ),
      builder: (context) {
        return SafeArea(
          child: Padding(
            padding: const EdgeInsets.fromLTRB(8, 8, 8, 12),
            child: Column(
              mainAxisSize: MainAxisSize.min,
              children: [
                Padding(
                  padding: const EdgeInsets.symmetric(horizontal: 12, vertical: 8),
                  child: Align(
                    alignment: Alignment.centerLeft,
                    child: Text(
                      title,
                      style: _PTDesign.cardTitle,
                    ),
                  ),
                ),
                ...options.map(
                  (option) => ListTile(
                    title: Text(option),
                    trailing: option == selected
                        ? const Icon(Icons.check, color: _PTDesign.primary)
                        : null,
                    onTap: () => Navigator.pop(context, option),
                  ),
                ),
              ],
            ),
          ),
        );
      },
    );
  }

  void _onScroll() {
    if (!_hasMore || _isLoadingMore || _isLoading) return;
    if (_scrollController.position.pixels >=
        _scrollController.position.maxScrollExtent - 200) {
      _loadMoreTrips();
    }
  }

  Future<void> _loadTrips({bool refresh = false}) async {
    if (!refresh) setState(() => _isLoading = true);

    try {
      final providerType = await ProviderServiceScope.loadProviderType(
        storageService: _storageService,
        profileRepository: _profileRepository,
      );
      final response = await _tripsRepository.fetchTrips(
        page: 1,
        limit: _pageLimit,
      );
      if (!mounted) return;

      setState(() {
        _providerType = providerType;
        _currentPage = response.pagination.page;
        _hasMore = response.pagination.hasMore;
        _allTrips = response.trips
            .where(
              (trip) => ProviderServiceScope.tripVisibleToProvider(
                providerType: providerType,
                tripNeedTypes: trip.needTypes,
                bookingMode: trip.bookingMode,
              ),
            )
            .map((trip) => _mapTrip(trip))
            .toList();
      });
    } on ProviderTripsException catch (error) {
      if (!mounted) return;
      _showMessage(error.message);
    } catch (_) {
      if (!mounted) return;
      _showMessage('Failed to load trips. Please try again.');
    } finally {
      if (mounted) setState(() => _isLoading = false);
    }
  }

  Future<void> _loadMoreTrips() async {
    if (_isLoadingMore || !_hasMore) return;
    setState(() => _isLoadingMore = true);

    try {
      final nextPage = _currentPage + 1;
      final response = await _tripsRepository.fetchTrips(
        page: nextPage,
        limit: _pageLimit,
      );
      if (!mounted) return;

      setState(() {
        _currentPage = response.pagination.page;
        _hasMore = response.pagination.hasMore;
        _allTrips = [
          ..._allTrips,
          ...response.trips
              .where(
                (trip) => ProviderServiceScope.tripVisibleToProvider(
                  providerType: _providerType,
                  tripNeedTypes: trip.needTypes,
                  bookingMode: trip.bookingMode,
                ),
              )
              .map(_mapTrip),
        ];
      });
    } on ProviderTripsException catch (error) {
      if (!mounted) return;
      _showMessage(error.message);
    } catch (_) {
      if (!mounted) return;
      _showMessage('Failed to load more trips. Please try again.');
    } finally {
      if (mounted) setState(() => _isLoadingMore = false);
    }
  }

  void _showMessage(String message) {
    ScaffoldMessenger.of(context).showSnackBar(
      SnackBar(content: Text(message)),
    );
  }

  void _openTripDetails(String tripId) {
    Navigator.of(context).push(
      MaterialPageRoute(
        builder: (context) => ProviderTripDetailsScreen(tripId: tripId),
      ),
    );
  }

  _AvailableTrip _mapTrip(ProviderTripModel trip) {
    final badgeInfo = _resolveBadge(trip);

    return _AvailableTrip(
      id: trip.id,
      title: trip.title.isNotEmpty ? trip.title : 'Untitled Trip',
      price: _formatPrice(trip),
      organizer: trip.organizer != null
          ? '${trip.organizer!.name} (Organizer)'
          : 'Unknown Organizer',
      dates: _formatDateRange(trip.startDate, trip.endDate),
      location: trip.location.isNotEmpty ? trip.location : '—',
      groupSize: '${trip.participants} pax',
      serviceType: _formatServiceType(trip),
      badge: badgeInfo.label,
      badgeStyle: badgeInfo.style,
      imageUrl: trip.image ?? _defaultTripImage,
      needTypes: trip.needTypes,
      participants: trip.participants,
      startDate: trip.startDate,
    );
  }

  String _formatPrice(ProviderTripModel trip) {
    final amount = trip.budgetEstimate ?? trip.costPerParticipant;
    if (amount == null) return '—';

    final currency = trip.budgetCurrency ?? 'EUR';
    final symbol = _currencySymbol(currency);
    final formatted = amount == amount.roundToDouble()
        ? amount.toInt().toString()
        : amount.toStringAsFixed(2);

    if (symbol == currency) {
      return '$currency $formatted Est.';
    }
    return '$symbol$formatted Est.';
  }

  String _currencySymbol(String currency) {
    switch (currency.toUpperCase()) {
      case 'EUR':
        return '€';
      case 'USD':
        return r'$';
      case 'GBP':
        return '£';
      default:
        return currency;
    }
  }

  String _formatServiceType(ProviderTripModel trip) {
    return ProviderServiceScope.displayServiceType(
      needTypes: trip.needTypes,
      bookingMode: trip.bookingMode,
      providerType: _providerType,
    );
  }

  String _formatDateRange(String? startDate, String? endDate) {
    if (startDate == null || startDate.isEmpty) return '';
    try {
      final start = DateTime.parse(startDate);
      const months = [
        'Jan', 'Feb', 'Mar', 'Apr', 'May', 'Jun',
        'Jul', 'Aug', 'Sep', 'Oct', 'Nov', 'Dec',
      ];
      final startStr =
          '${months[start.month - 1]} ${start.day.toString().padLeft(2, '0')}';
      if (endDate != null && endDate.isNotEmpty) {
        final end = DateTime.parse(endDate);
        final endStr =
            '${months[end.month - 1]} ${end.day.toString().padLeft(2, '0')}, ${end.year}';
        return '$startStr - $endStr';
      }
      return '$startStr, ${start.year}';
    } catch (_) {
      return startDate;
    }
  }

  ({String label, _TripBadgeStyle style}) _resolveBadge(ProviderTripModel trip) {
    if (trip.createdAt != null && trip.createdAt!.isNotEmpty) {
      try {
        final created = DateTime.parse(trip.createdAt!);
        if (DateTime.now().difference(created).inDays < 7) {
          return (label: 'New', style: _TripBadgeStyle.newTrip);
        }
      } catch (_) {}
    }

    if (trip.startDate != null && trip.startDate!.isNotEmpty) {
      try {
        final start = DateTime.parse(trip.startDate!);
        final daysUntil = start.difference(DateTime.now()).inDays;
        if (daysUntil >= 0 && daysUntil <= 30) {
          return (label: 'Urgent', style: _TripBadgeStyle.urgent);
        }
      } catch (_) {}
    }

    if (ProviderServiceScope.isFullPackageBooking(
      trip.bookingMode,
      trip.needTypes,
    )) {
      return (label: 'Full Package', style: _TripBadgeStyle.flexible);
    }

    if (ProviderServiceScope.isMultipleProvidersBooking(
      trip.bookingMode,
      trip.needTypes,
    )) {
      return (label: 'Your Service', style: _TripBadgeStyle.flexible);
    }

    return (label: 'Available', style: _TripBadgeStyle.newTrip);
  }

  void _onNavSelected(int index) {
    if (index == _navIndex) return;
    if (index == 0) {
      _replaceWith(const ProviderDashboardScreen());
      return;
    }
    if (index == 2) {
      _replaceWith(const ProviderRequestsScreen());
      return;
    }
    if (index == 3) {
      _replaceWith(const ProviderProfileScreen());
      return;
    }
    setState(() => _navIndex = index);
  }

  void _replaceWith(Widget screen) {
    Navigator.of(context).pushReplacement(
      PageRouteBuilder(
        pageBuilder: (context, animation, secondaryAnimation) => screen,
        transitionDuration: Duration.zero,
        reverseTransitionDuration: Duration.zero,
      ),
    );
  }

  @override
  Widget build(BuildContext context) {
    return Scaffold(
      backgroundColor: _PTDesign.background,
      body: SafeArea(
        bottom: false,
        child: Column(
          children: [
            _ProviderTripsTopBar(avatarUrl: _avatarUrl ?? _defaultAvatarUrl),
            Expanded(
              child: _isLoading
                  ? const Center(child: CircularProgressIndicator())
                  : RefreshIndicator(
                      onRefresh: () => _loadTrips(refresh: true),
                      child: SingleChildScrollView(
                        controller: _scrollController,
                        physics: const AlwaysScrollableScrollPhysics(),
                        padding: const EdgeInsets.fromLTRB(20, 16, 20, 16),
                        child: Column(
                          crossAxisAlignment: CrossAxisAlignment.start,
                          children: [
                            Text('Available Trips', style: _PTDesign.heading),
                            const SizedBox(height: 6),
                            Text(
                              'Browse outing requests and submit your offer.',
                              style: _PTDesign.subtitle,
                            ),
                            const SizedBox(height: 20),
                            _SearchBar(controller: _searchController),
                            const SizedBox(height: 14),
                            _FilterChipsRow(
                              dateLabel: _dateChipLabel,
                              needTypeLabel: _needTypeChipLabel,
                              groupSizeLabel: _groupSizeChipLabel,
                              dateActive: _dateFilter != null,
                              needTypeActive: _needTypeFilter != null,
                              groupSizeActive: _groupSizeFilter != null,
                              filtersActive: _hasActiveFilters,
                              onDateTap: _showDateFilterSheet,
                              onNeedTypeTap: _showNeedTypeFilterSheet,
                              onGroupSizeTap: _showGroupSizeFilterSheet,
                              onFilterTap: _showAllFiltersSheet,
                            ),
                            const SizedBox(height: 20),
                            if (_visibleTrips.isEmpty)
                              Text(
                                _allTrips.isEmpty
                                    ? 'No available trips found.'
                                    : 'No trips match your filters.',
                                style: _PTDesign.subtitle,
                              )
                            else
                              ..._visibleTrips.map(
                                (trip) => Padding(
                                  padding: const EdgeInsets.only(bottom: 16),
                                  child: _TripCard(
                                    trip: trip,
                                    onViewDetails: () =>
                                        _openTripDetails(trip.id),
                                  ),
                                ),
                              ),
                            if (_isLoadingMore)
                              const Padding(
                                padding: EdgeInsets.symmetric(vertical: 16),
                                child: Center(
                                  child: CircularProgressIndicator(),
                                ),
                              ),
                            const SizedBox(height: 8),
                          ],
                        ),
                      ),
                    ),
            ),
            _PTBottomNav(
              selectedIndex: _navIndex,
              onSelected: _onNavSelected,
            ),
          ],
        ),
      ),
    );
  }
}

/// Design tokens scoped to this screen only.
class _PTDesign {
  _PTDesign._();

  static const Color background = Color(0xFFF8F9FE);
  static const Color primary = Color(0xFF2D60FF);
  static const Color textDark = Color(0xFF09101D);
  static const Color textGrey = Color(0xFF858EA9);
  static const Color border = Color(0xFFE4E7EC);
  static const Color card = Color(0xFFFFFFFF);
  static const Color navInactive = Color(0xFF98A2B3);
  static const Color tagBg = Color(0xFFF0F3FA);
  static const Color tagText = Color(0xFF667085);

  static const Color urgentBg = Color(0xFFECFDF3);
  static const Color urgentText = Color(0xFF027A48);
  static const Color flexibleBg = Color(0xFFFFF6ED);
  static const Color flexibleText = Color(0xFFB54708);

  static const double cardRadius = 24;
  static const double buttonRadius = 30;
  static const double searchRadius = 15;

  static TextStyle get brandName => GoogleFonts.inter(
        fontSize: 16,
        fontWeight: FontWeight.w700,
        color: primary,
        height: 1.2,
      );

  static TextStyle get heading => GoogleFonts.inter(
        fontSize: 26,
        fontWeight: FontWeight.w700,
        color: textDark,
        height: 1.2,
        letterSpacing: -0.3,
      );

  static TextStyle get subtitle => GoogleFonts.inter(
        fontSize: 14,
        fontWeight: FontWeight.w400,
        color: textGrey,
        height: 1.45,
      );

  static TextStyle get searchHint => GoogleFonts.inter(
        fontSize: 14,
        fontWeight: FontWeight.w400,
        color: textGrey,
        height: 1.2,
      );

  static TextStyle chipLabel(Color color, {bool active = false}) =>
      GoogleFonts.inter(
        fontSize: 13,
        fontWeight: active ? FontWeight.w600 : FontWeight.w500,
        color: color,
        height: 1.2,
      );

  static TextStyle get cardTitle => GoogleFonts.inter(
        fontSize: 16,
        fontWeight: FontWeight.w700,
        color: textDark,
        height: 1.3,
      );

  static TextStyle get cardPrice => GoogleFonts.inter(
        fontSize: 14,
        fontWeight: FontWeight.w700,
        color: primary,
        height: 1.2,
      );

  static TextStyle get detailText => GoogleFonts.inter(
        fontSize: 13,
        fontWeight: FontWeight.w400,
        color: textGrey,
        height: 1.35,
      );

  static TextStyle get tagLabel => GoogleFonts.inter(
        fontSize: 12,
        fontWeight: FontWeight.w500,
        color: tagText,
        height: 1.2,
      );

  static TextStyle badgeLabel(Color color) => GoogleFonts.inter(
        fontSize: 11,
        fontWeight: FontWeight.w600,
        color: color,
        height: 1.2,
      );

  static TextStyle get primaryBtn => GoogleFonts.inter(
        fontSize: 15,
        fontWeight: FontWeight.w600,
        color: Colors.white,
        height: 1.2,
      );

  static TextStyle navLabel(Color color, {bool active = false}) =>
      GoogleFonts.inter(
        fontSize: 11,
        fontWeight: active ? FontWeight.w600 : FontWeight.w500,
        color: color,
        height: 1.2,
      );
}

enum _TripBadgeStyle { urgent, flexible, newTrip }

class _AvailableTrip {
  const _AvailableTrip({
    required this.id,
    required this.title,
    required this.price,
    required this.organizer,
    required this.dates,
    required this.location,
    required this.groupSize,
    required this.serviceType,
    required this.badge,
    required this.badgeStyle,
    required this.imageUrl,
    required this.needTypes,
    required this.participants,
    this.startDate,
  });

  final String id;
  final String title;
  final String price;
  final String organizer;
  final String dates;
  final String location;
  final String groupSize;
  final String serviceType;
  final String badge;
  final _TripBadgeStyle badgeStyle;
  final String imageUrl;
  final List<String> needTypes;
  final int participants;
  final String? startDate;
}

class _ProviderTripsTopBar extends StatelessWidget {
  const _ProviderTripsTopBar({this.avatarUrl});

  final String? avatarUrl;

  @override
  Widget build(BuildContext context) {
    final image = avatarUrl != null && avatarUrl!.trim().isNotEmpty
        ? NetworkImage(avatarUrl!.trim())
        : null;

    return Column(
      children: [
        Padding(
          padding: const EdgeInsets.fromLTRB(20, 8, 20, 12),
          child: Row(
            children: [
              CircleAvatar(
                key: ValueKey(avatarUrl ?? ''),
                radius: 16,
                backgroundColor: const Color(0xFFE4E7EC),
                backgroundImage: image,
                child: image == null
                    ? const Icon(
                        Icons.person_outline,
                        size: 16,
                        color: _PTDesign.textGrey,
                      )
                    : null,
              ),
              const SizedBox(width: 10),
              Text('Flunexia', style: _PTDesign.brandName),
              const Spacer(),
              IconButton(
                onPressed: () => openNotifications(context),
                icon: const Icon(Icons.notifications_outlined),
                color: _PTDesign.textDark,
                iconSize: 24,
                padding: EdgeInsets.zero,
                constraints: const BoxConstraints(minWidth: 40, minHeight: 40),
              ),
            ],
          ),
        ),
        const Divider(height: 1, thickness: 1, color: _PTDesign.border),
      ],
    );
  }
}

class _SearchBar extends StatelessWidget {
  const _SearchBar({required this.controller});

  final TextEditingController controller;

  @override
  Widget build(BuildContext context) {
    return TextField(
      controller: controller,
      style: _PTDesign.searchHint.copyWith(color: _PTDesign.textDark),
      cursorColor: _PTDesign.primary,
      decoration: InputDecoration(
        hintText: 'Search destinations or types...',
        hintStyle: _PTDesign.searchHint,
        isDense: true,
        filled: true,
        fillColor: _PTDesign.card,
        prefixIcon: Icon(Icons.search, size: 20, color: _PTDesign.textGrey),
        suffixIcon: controller.text.isNotEmpty
            ? IconButton(
                onPressed: controller.clear,
                icon: Icon(Icons.close, size: 18, color: _PTDesign.textGrey),
              )
            : null,
        contentPadding: const EdgeInsets.symmetric(horizontal: 14, vertical: 14),
        enabledBorder: OutlineInputBorder(
          borderRadius: BorderRadius.circular(_PTDesign.searchRadius),
          borderSide: const BorderSide(color: _PTDesign.border),
        ),
        focusedBorder: OutlineInputBorder(
          borderRadius: BorderRadius.circular(_PTDesign.searchRadius),
          borderSide: const BorderSide(color: _PTDesign.primary, width: 1.5),
        ),
      ),
    );
  }
}

class _FilterChipsRow extends StatelessWidget {
  const _FilterChipsRow({
    required this.dateLabel,
    required this.needTypeLabel,
    required this.groupSizeLabel,
    required this.dateActive,
    required this.needTypeActive,
    required this.groupSizeActive,
    required this.filtersActive,
    required this.onDateTap,
    required this.onNeedTypeTap,
    required this.onGroupSizeTap,
    required this.onFilterTap,
  });

  final String dateLabel;
  final String needTypeLabel;
  final String groupSizeLabel;
  final bool dateActive;
  final bool needTypeActive;
  final bool groupSizeActive;
  final bool filtersActive;
  final VoidCallback onDateTap;
  final VoidCallback onNeedTypeTap;
  final VoidCallback onGroupSizeTap;
  final VoidCallback onFilterTap;

  @override
  Widget build(BuildContext context) {
    final chips = [
      _ChipData(
        label: dateLabel,
        icon: Icons.calendar_today_outlined,
        active: dateActive,
        onTap: onDateTap,
      ),
      _ChipData(
        label: needTypeLabel,
        icon: Icons.category_outlined,
        active: needTypeActive,
        onTap: onNeedTypeTap,
      ),
      _ChipData(
        label: groupSizeLabel,
        icon: Icons.groups_outlined,
        active: groupSizeActive,
        onTap: onGroupSizeTap,
      ),
    ];

    return Row(
      children: [
        Expanded(
          child: SingleChildScrollView(
            scrollDirection: Axis.horizontal,
            child: Row(
              children: List.generate(chips.length, (i) {
                final chip = chips[i];
                return Padding(
                  padding: EdgeInsets.only(right: i == chips.length - 1 ? 0 : 8),
                  child: GestureDetector(
                    onTap: chip.onTap,
                    child: Container(
                      padding: const EdgeInsets.symmetric(
                        horizontal: 14,
                        vertical: 10,
                      ),
                      decoration: BoxDecoration(
                        color: chip.active ? _PTDesign.primary : _PTDesign.card,
                        borderRadius: BorderRadius.circular(24),
                        border: Border.all(
                          color:
                              chip.active ? _PTDesign.primary : _PTDesign.border,
                        ),
                      ),
                      child: Row(
                        mainAxisSize: MainAxisSize.min,
                        children: [
                          Icon(
                            chip.icon,
                            size: 16,
                            color:
                                chip.active ? Colors.white : _PTDesign.textGrey,
                          ),
                          const SizedBox(width: 6),
                          Text(
                            chip.label,
                            style: _PTDesign.chipLabel(
                              chip.active ? Colors.white : _PTDesign.textDark,
                              active: chip.active,
                            ),
                          ),
                        ],
                      ),
                    ),
                  ),
                );
              }),
            ),
          ),
        ),
        const SizedBox(width: 8),
        GestureDetector(
          onTap: onFilterTap,
          child: Container(
            width: 40,
            height: 40,
            decoration: BoxDecoration(
              color: filtersActive ? _PTDesign.primary : _PTDesign.card,
              borderRadius: BorderRadius.circular(12),
              border: Border.all(
                color: filtersActive ? _PTDesign.primary : _PTDesign.border,
              ),
            ),
            child: Icon(
              Icons.tune,
              size: 20,
              color: filtersActive ? Colors.white : _PTDesign.textGrey,
            ),
          ),
        ),
      ],
    );
  }
}

class _ChipData {
  const _ChipData({
    required this.label,
    required this.icon,
    required this.active,
    required this.onTap,
  });

  final String label;
  final IconData icon;
  final bool active;
  final VoidCallback onTap;
}

class _TripCard extends StatelessWidget {
  const _TripCard({
    required this.trip,
    required this.onViewDetails,
  });

  final _AvailableTrip trip;
  final VoidCallback onViewDetails;

  @override
  Widget build(BuildContext context) {
    return Container(
      decoration: BoxDecoration(
        color: _PTDesign.card,
        borderRadius: BorderRadius.circular(_PTDesign.cardRadius),
        boxShadow: [
          BoxShadow(
            color: const Color(0xFF101828).withValues(alpha: 0.06),
            blurRadius: 16,
            offset: const Offset(0, 4),
          ),
        ],
      ),
      clipBehavior: Clip.antiAlias,
      child: Column(
        crossAxisAlignment: CrossAxisAlignment.start,
        children: [
          Stack(
            children: [
              AspectRatio(
                aspectRatio: 16 / 9,
                child: Image.network(
                  trip.imageUrl,
                  fit: BoxFit.cover,
                  errorBuilder: (context, error, stackTrace) => Container(
                    color: const Color(0xFFE4E7EC),
                    child: const Icon(Icons.image_outlined, size: 48),
                  ),
                ),
              ),
              Positioned(
                top: 12,
                right: 12,
                child: _TripBadge(
                  label: trip.badge,
                  style: trip.badgeStyle,
                ),
              ),
            ],
          ),
          Padding(
            padding: const EdgeInsets.all(16),
            child: Column(
              crossAxisAlignment: CrossAxisAlignment.start,
              children: [
                Row(
                  crossAxisAlignment: CrossAxisAlignment.start,
                  children: [
                    Expanded(
                      child: Text(trip.title, style: _PTDesign.cardTitle),
                    ),
                    const SizedBox(width: 8),
                    Text(trip.price, style: _PTDesign.cardPrice),
                  ],
                ),
                const SizedBox(height: 12),
                _DetailRow(
                  icon: Icons.person_outline,
                  text: trip.organizer,
                ),
                const SizedBox(height: 8),
                _DetailRow(
                  icon: Icons.calendar_today_outlined,
                  text: trip.dates,
                ),
                const SizedBox(height: 8),
                _DetailRow(
                  icon: Icons.location_on_outlined,
                  text: trip.location,
                ),
                const SizedBox(height: 14),
                Row(
                  children: [
                    _TagChip(
                      icon: Icons.groups_outlined,
                      label: trip.groupSize,
                    ),
                    const SizedBox(width: 8),
                    _TagChip(
                      icon: trip.serviceType == 'Transport'
                          ? Icons.directions_bus_outlined
                          : Icons.work_outline,
                      label: trip.serviceType,
                    ),
                  ],
                ),
                const SizedBox(height: 16),
                SizedBox(
                  width: double.infinity,
                  height: 48,
                  child: ElevatedButton(
                    onPressed: onViewDetails,
                    style: ElevatedButton.styleFrom(
                      backgroundColor: _PTDesign.primary,
                      foregroundColor: Colors.white,
                      elevation: 0,
                      shadowColor: Colors.transparent,
                      shape: RoundedRectangleBorder(
                        borderRadius:
                            BorderRadius.circular(_PTDesign.buttonRadius),
                      ),
                    ),
                    child: Text('View Details', style: _PTDesign.primaryBtn),
                  ),
                ),
              ],
            ),
          ),
        ],
      ),
    );
  }
}

class _TripBadge extends StatelessWidget {
  const _TripBadge({required this.label, required this.style});

  final String label;
  final _TripBadgeStyle style;

  @override
  Widget build(BuildContext context) {
    late final Color bg;
    late final Color fg;
    late final Border? border;

    switch (style) {
      case _TripBadgeStyle.urgent:
        bg = _PTDesign.urgentBg;
        fg = _PTDesign.urgentText;
        border = null;
      case _TripBadgeStyle.flexible:
        bg = _PTDesign.flexibleBg;
        fg = _PTDesign.flexibleText;
        border = null;
      case _TripBadgeStyle.newTrip:
        bg = Colors.white;
        fg = _PTDesign.textDark;
        border = Border.all(color: _PTDesign.border);
    }

    return Container(
      padding: const EdgeInsets.symmetric(horizontal: 10, vertical: 5),
      decoration: BoxDecoration(
        color: bg,
        borderRadius: BorderRadius.circular(8),
        border: border,
      ),
      child: Text(label, style: _PTDesign.badgeLabel(fg)),
    );
  }
}

class _DetailRow extends StatelessWidget {
  const _DetailRow({required this.icon, required this.text});

  final IconData icon;
  final String text;

  @override
  Widget build(BuildContext context) {
    return Row(
      children: [
        Icon(icon, size: 16, color: _PTDesign.textGrey),
        const SizedBox(width: 8),
        Expanded(child: Text(text, style: _PTDesign.detailText)),
      ],
    );
  }
}

class _TagChip extends StatelessWidget {
  const _TagChip({required this.icon, required this.label});

  final IconData icon;
  final String label;

  @override
  Widget build(BuildContext context) {
    return Container(
      padding: const EdgeInsets.symmetric(horizontal: 10, vertical: 6),
      decoration: BoxDecoration(
        color: _PTDesign.tagBg,
        borderRadius: BorderRadius.circular(8),
      ),
      child: Row(
        mainAxisSize: MainAxisSize.min,
        children: [
          Icon(icon, size: 14, color: _PTDesign.tagText),
          const SizedBox(width: 5),
          Text(label, style: _PTDesign.tagLabel),
        ],
      ),
    );
  }
}

class _PTBottomNav extends StatelessWidget {
  const _PTBottomNav({
    required this.selectedIndex,
    required this.onSelected,
  });

  final int selectedIndex;
  final ValueChanged<int> onSelected;

  static const _items = <_NavBarItem>[
    _NavBarItem(icon: Icons.grid_view_rounded, label: 'Dashboard'),
    _NavBarItem(icon: Icons.explore_outlined, label: 'Trips'),
    _NavBarItem(icon: Icons.inbox_outlined, label: 'Requests'),
    _NavBarItem(icon: Icons.person_outline, label: 'Profile'),
  ];

  @override
  Widget build(BuildContext context) {
    return Container(
      decoration: BoxDecoration(
        color: _PTDesign.card,
        borderRadius: const BorderRadius.vertical(top: Radius.circular(24)),
        boxShadow: [
          BoxShadow(
            color: const Color(0xFF101828).withValues(alpha: 0.08),
            blurRadius: 16,
            offset: const Offset(0, -4),
          ),
        ],
      ),
      child: SafeArea(
        top: false,
        child: Padding(
          padding: const EdgeInsets.fromLTRB(12, 12, 12, 8),
          child: Row(
            mainAxisAlignment: MainAxisAlignment.spaceAround,
            children: List.generate(_items.length, (index) {
              final item = _items[index];
              final active = selectedIndex == index;
              return Expanded(
                child: GestureDetector(
                  onTap: () => onSelected(index),
                  behavior: HitTestBehavior.opaque,
                  child: Column(
                    mainAxisSize: MainAxisSize.min,
                    children: [
                      _PTNavIcon(icon: item.icon, active: active),
                      const SizedBox(height: 4),
                      Text(
                        item.label,
                        style: _PTDesign.navLabel(
                          active ? _PTDesign.primary : _PTDesign.navInactive,
                          active: active,
                        ),
                      ),
                    ],
                  ),
                ),
              );
            }),
          ),
        ),
      ),
    );
  }
}

class _NavBarItem {
  const _NavBarItem({required this.icon, required this.label});

  final IconData icon;
  final String label;
}

class _PTNavIcon extends StatelessWidget {
  const _PTNavIcon({required this.icon, required this.active});

  final IconData icon;
  final bool active;

  @override
  Widget build(BuildContext context) {
    if (active) {
      return Container(
        padding: const EdgeInsets.symmetric(horizontal: 20, vertical: 8),
        decoration: BoxDecoration(
          color: _PTDesign.primary,
          borderRadius: BorderRadius.circular(20),
        ),
        child: Icon(icon, size: 22, color: Colors.white),
      );
    }

    return SizedBox(
      height: 38,
      child: Center(
        child: Icon(icon, size: 22, color: _PTDesign.navInactive),
      ),
    );
  }
}
