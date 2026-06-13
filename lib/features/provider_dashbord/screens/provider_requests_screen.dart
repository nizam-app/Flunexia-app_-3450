import 'package:flutter/material.dart';
import 'package:google_fonts/google_fonts.dart';
import 'package:flunexia_app/core/navigation/app_actions.dart';
import 'package:flunexia_app/core/services/storage_service.dart';
import 'package:flunexia_app/core/utils/provider_service_scope.dart';
import 'package:flunexia_app/features/profile/data/profile_repository.dart';
import 'package:flunexia_app/features/create_trip/data/models/offer_model.dart';
import 'package:flunexia_app/features/create_trip/data/offer_repository.dart';
import 'package:flunexia_app/features/create_trip/data/trip_repository.dart';
import 'package:flunexia_app/features/offers/screens/submit_proposal_screen.dart';
import 'package:flunexia_app/features/offers/widgets/proposal_action_bar.dart';
import 'package:flunexia_app/features/requests/screens/request_detail_screen.dart';
import 'package:flunexia_app/features/provider_dashbord/data/models/provider_request_model.dart';
import 'package:flunexia_app/features/provider_dashbord/data/provider_requests_repository.dart';
import 'package:flunexia_app/features/provider_dashbord/screens/provider_dashbord_screen.dart';
import 'package:flunexia_app/features/provider_dashbord/screens/provider_trips_screen.dart';
import 'package:flunexia_app/features/provider_dashbord/screens/provider_profile_screen.dart';

class ProviderRequestsScreen extends StatefulWidget {
  const ProviderRequestsScreen({super.key});

  static const String routeName = '/provider-requests';

  @override
  State<ProviderRequestsScreen> createState() => _ProviderRequestsScreenState();
}

class _ProviderRequestsScreenState extends State<ProviderRequestsScreen> {
  final _requestsRepository = ProviderRequestsRepository();
  final _offerRepository = OfferRepository();
  final _profileRepository = ProfileRepository();
  final _storageService = StorageService();

  int _navIndex = 2;
  int _selectedIndex = 0;
  bool _isLoading = true;
  bool _isProposalBusy = false;
  List<ProviderRequestModel> _requests = const [];
  Map<String, OfferModel> _myOffers = const {};

  static const _defaultTripImage =
      'https://images.unsplash.com/photo-1506905925346-21bda4d32df4?w=800&q=80';
  static const _defaultAvatarImage =
      'https://images.unsplash.com/photo-1494790108377-be9c29b29330?w=200&q=80';

  @override
  void initState() {
    super.initState();
    _loadRequests();
  }

  Future<void> _loadRequests() async {
    setState(() => _isLoading = true);

    try {
      final providerType = await ProviderServiceScope.loadProviderType(
        storageService: _storageService,
        profileRepository: _profileRepository,
      );
      final response = await _requestsRepository.fetchRequests();
      final visibleRequests = response.requests
          .where((request) => _isRequestVisibleToProvider(request, providerType))
          .toList();
      final myOffers = <String, OfferModel>{};
      for (final request in visibleRequests) {
        try {
          final offer = await _offerRepository.findMyOfferForRequest(request.id);
          if (offer != null) myOffers[request.id] = offer;
        } catch (_) {}
      }
      if (!mounted) return;

      setState(() {
        _requests = visibleRequests;
        _myOffers = myOffers;
        if (_selectedIndex >= _requests.length) {
          _selectedIndex = 0;
        }
      });
    } on ProviderRequestsException catch (error) {
      if (!mounted) return;
      _showMessage(error.message);
    } catch (_) {
      if (!mounted) return;
      _showMessage('Failed to load requests. Please try again.');
    } finally {
      if (mounted) setState(() => _isLoading = false);
    }
  }

  void _showMessage(String message) {
    ScaffoldMessenger.of(context).showSnackBar(
      SnackBar(content: Text(message)),
    );
  }

  bool _isRequestVisibleToProvider(
    ProviderRequestModel request,
    String? providerType,
  ) {
    final trip = request.trip;
    if (trip != null &&
        ProviderServiceScope.isFullPackageBooking(
          trip.bookingMode,
          trip.needTypes,
        )) {
      return true;
    }

    return ProviderServiceScope.providerHandlesNeedType(
      providerType,
      request.needType,
    );
  }

  Future<void> _submitProposal(ProviderRequestModel request) async {
    if (_isProposalBusy) return;

    final existing = _myOffers[request.id];
    if (existing != null && existing.isPending) {
      _showMessage('You already submitted a proposal for this request.');
      return;
    }

    final submitted = await Navigator.of(context).push<bool>(
      MaterialPageRoute(
        builder: (_) => SubmitProposalScreen(
          requestId: request.id,
          tripTitle: request.trip?.title,
          needType: request.needType,
        ),
      ),
    );
    if (submitted == true) _loadRequests();
  }

  Future<void> _editProposal(ProviderRequestModel request) async {
    final offer = _myOffers[request.id];
    if (offer == null) return;

    final updated = await Navigator.of(context).push<bool>(
      MaterialPageRoute(
        builder: (_) => SubmitProposalScreen(
          requestId: request.id,
          tripTitle: request.trip?.title,
          needType: request.needType,
          existingOffer: offer,
        ),
      ),
    );
    if (updated == true) _loadRequests();
  }

  Future<void> _withdrawProposal(ProviderRequestModel request) async {
    final offer = _myOffers[request.id];
    if (offer == null) return;

    final confirmed = await showDialog<bool>(
      context: context,
      builder: (context) => AlertDialog(
        title: const Text('Withdraw proposal?'),
        content: const Text(
          'Your proposal will be removed from this request.',
        ),
        actions: [
          TextButton(
            onPressed: () => Navigator.pop(context, false),
            child: const Text('Cancel'),
          ),
          TextButton(
            onPressed: () => Navigator.pop(context, true),
            child: const Text('Withdraw'),
          ),
        ],
      ),
    );
    if (confirmed != true || !mounted) return;

    setState(() => _isProposalBusy = true);
    try {
      await _offerRepository.updateOfferStatus(
        offerId: offer.id,
        status: 'withdrawn',
      );
      if (!mounted) return;
      _showMessage('Proposal withdrawn.');
      await _loadRequests();
    } on TripException catch (error) {
      _showMessage(error.message);
    } catch (_) {
      _showMessage('Failed to withdraw proposal.');
    } finally {
      if (mounted) setState(() => _isProposalBusy = false);
    }
  }

  void _openMessages(String requestId) {
    Navigator.of(context).push(
      MaterialPageRoute(
        builder: (_) => RequestDetailScreen(
          requestId: requestId,
          canManage: false,
        ),
      ),
    );
  }

  String _formatDateRange(String? startDate, String? endDate) {
    if (startDate == null || startDate.isEmpty) return '—';
    try {
      final start = DateTime.parse(startDate);
      const months = [
        'Jan', 'Feb', 'Mar', 'Apr', 'May', 'Jun',
        'Jul', 'Aug', 'Sep', 'Oct', 'Nov', 'Dec',
      ];
      final startStr =
          '${months[start.month - 1]} ${start.day}, ${start.year}';
      if (endDate != null && endDate.isNotEmpty) {
        final end = DateTime.parse(endDate);
        final endStr =
            '${months[end.month - 1]} ${end.day}, ${end.year}';
        return '$startStr - $endStr';
      }
      return startStr;
    } catch (_) {
      return startDate;
    }
  }

  String _statusBadgeLabel(ProviderRequestModel request) {
    if (request.displayStatusLabel != null &&
        request.displayStatusLabel!.isNotEmpty) {
      return request.displayStatusLabel!.toUpperCase();
    }
    return request.status.isNotEmpty
        ? request.status.toUpperCase()
        : 'REQUEST';
  }

  String _descriptionText(ProviderRequestModel request) {
    final message = request.message?.trim();
    if (message != null && message.isNotEmpty) return message;

    final description = request.trip?.description?.trim();
    if (description != null && description.isNotEmpty) return description;

    return 'No description provided for this request.';
  }

  String _requirementsText(ProviderRequestModel request) {
    final parts = <String>[];
    if (request.needType.isNotEmpty) {
      parts.add('Service needed: ${request.needType}.');
    }
    final trip = request.trip;
    if (trip != null && trip.participants > 0) {
      parts.add('Group size: ${trip.participants} participants.');
    }
    if (trip?.location.isNotEmpty == true) {
      parts.add('Location: ${trip!.location}.');
    }
    if (request.offerCounts != null && request.offerCounts!.total > 0) {
      parts.add(
        'Offers received: ${request.offerCounts!.total} '
        '(${request.offerCounts!.submitted} submitted).',
      );
    }
    return parts.isNotEmpty
        ? parts.join(' ')
        : 'Review the trip details and submit your proposal.';
  }

  List<_InfoItem> _infoItems(ProviderRequestModel request) {
    final trip = request.trip;
    return [
      _InfoItem(
        icon: Icons.calendar_today_outlined,
        label: 'Date',
        value: _formatDateRange(trip?.startDate, trip?.endDate),
      ),
      _InfoItem(
        icon: Icons.location_on_outlined,
        label: 'Location',
        value: trip?.location.isNotEmpty == true ? trip!.location : '—',
      ),
      _InfoItem(
        icon: Icons.groups_outlined,
        label: 'Participants',
        value: trip != null && trip.participants > 0
            ? '${trip.participants} People'
            : '—',
      ),
      _InfoItem(
        icon: Icons.category_outlined,
        label: 'Need Type',
        value: request.needType.isNotEmpty ? request.needType : '—',
      ),
    ];
  }

  void _onNavSelected(int index) {
    if (index == _navIndex) return;
    if (index == 0) {
      _replaceWith(const ProviderDashboardScreen());
      return;
    }
    if (index == 1) {
      _replaceWith(const ProviderTripsScreen());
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
      backgroundColor: _PRDesign.background,
      body: SafeArea(
        bottom: false,
        child: Column(
          children: [
            const _ProviderRequestsTopBar(),
            Expanded(
              child: _isLoading
                  ? const Center(child: CircularProgressIndicator())
                  : _requests.isEmpty
                      ? Center(
                          child: Padding(
                            padding: const EdgeInsets.all(24),
                            child: Text(
                              'No open requests found.',
                              style: _PRDesign.bodyText,
                              textAlign: TextAlign.center,
                            ),
                          ),
                        )
                      : RefreshIndicator(
                          onRefresh: _loadRequests,
                          child: SingleChildScrollView(
                            physics: const AlwaysScrollableScrollPhysics(),
                            padding:
                                const EdgeInsets.fromLTRB(20, 16, 20, 16),
                            child: Builder(
                              builder: (context) {
                                final request = _requests[_selectedIndex];
                                final trip = request.trip;

                                return Column(
                                  crossAxisAlignment: CrossAxisAlignment.start,
                                  children: [
                                    if (_requests.length > 1) ...[
                                      _RequestSelector(
                                        requests: _requests,
                                        selectedIndex: _selectedIndex,
                                        onSelected: (index) =>
                                            setState(() => _selectedIndex = index),
                                      ),
                                      const SizedBox(height: 16),
                                    ],
                                    _HeroRequestCard(
                                      imageUrl:
                                          trip?.image ?? _defaultTripImage,
                                      statusLabel:
                                          _statusBadgeLabel(request),
                                      title: trip?.title.isNotEmpty == true
                                          ? trip!.title
                                          : 'Untitled Trip',
                                    ),
                                    const SizedBox(height: 16),
                                    _OrganizerBar(
                                      name: request.organizer?.name.isNotEmpty ==
                                              true
                                          ? request.organizer!.name
                                          : 'Unknown Organizer',
                                      avatarUrl: request
                                                  .organizer?.avatar !=
                                              null
                                          ? request.organizer!.avatar!
                                          : _defaultAvatarImage,
                                      onChat: () => _openMessages(request.id),
                                    ),
                                    const SizedBox(height: 16),
                                    _TripDetailsGrid(
                                      items: _infoItems(request),
                                    ),
                                    const SizedBox(height: 24),
                                    Text('Trip Description',
                                        style: _PRDesign.sectionHeading),
                                    const SizedBox(height: 10),
                                    Text(
                                      _descriptionText(request),
                                      style: _PRDesign.bodyText,
                                    ),
                                    const SizedBox(height: 12),
                                    Text(
                                      _requirementsText(request),
                                      style: _PRDesign.bodyText,
                                    ),
                                    const SizedBox(height: 24),
                                    ProposalActionBar(
                                      myOffer: _myOffers[request.id],
                                      isBusy: _isProposalBusy,
                                      onSubmit: () => _submitProposal(request),
                                      onEdit: () => _editProposal(request),
                                      onWithdraw: () =>
                                          _withdrawProposal(request),
                                    ),
                                    const SizedBox(height: 8),
                                  ],
                                );
                              },
                            ),
                          ),
                        ),
            ),
            _PRBottomNav(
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
class _PRDesign {
  _PRDesign._();

  static const Color background = Color(0xFFF8F9FE);
  static const Color primary = Color(0xFF0052CC);
  static const Color textDark = Color(0xFF09101D);
  static const Color textGrey = Color(0xFF858EA9);
  static const Color border = Color(0xFFE4E7EC);
  static const Color card = Color(0xFFFFFFFF);
  static const Color navInactive = Color(0xFF98A2B3);
  static const Color infoCardBg = Color(0xFFF0F7FF);
  static const Color chatBtnBg = Color(0xFFE8F1FF);

  static const double cardRadius = 24;
  static const double buttonRadius = 30;
  static const double infoCardRadius = 16;

  static TextStyle get brandName => GoogleFonts.inter(
        fontSize: 16,
        fontWeight: FontWeight.w700,
        color: primary,
        height: 1.2,
      );

  static TextStyle get activeBadge => GoogleFonts.inter(
        fontSize: 11,
        fontWeight: FontWeight.w700,
        color: Colors.white,
        letterSpacing: 0.8,
        height: 1.2,
      );

  static TextStyle get heroTitle => GoogleFonts.inter(
        fontSize: 22,
        fontWeight: FontWeight.w700,
        color: Colors.white,
        height: 1.25,
        letterSpacing: -0.2,
      );

  static TextStyle get organizerLabel => GoogleFonts.inter(
        fontSize: 12,
        fontWeight: FontWeight.w400,
        color: textGrey,
        height: 1.2,
      );

  static TextStyle get organizerName => GoogleFonts.inter(
        fontSize: 15,
        fontWeight: FontWeight.w700,
        color: textDark,
        height: 1.2,
      );

  static TextStyle get infoLabel => GoogleFonts.inter(
        fontSize: 12,
        fontWeight: FontWeight.w400,
        color: textGrey,
        height: 1.2,
      );

  static TextStyle get infoValue => GoogleFonts.inter(
        fontSize: 14,
        fontWeight: FontWeight.w700,
        color: textDark,
        height: 1.25,
      );

  static TextStyle get sectionHeading => GoogleFonts.inter(
        fontSize: 18,
        fontWeight: FontWeight.w700,
        color: textDark,
        height: 1.3,
      );

  static TextStyle get bodyText => GoogleFonts.inter(
        fontSize: 14,
        fontWeight: FontWeight.w400,
        color: textGrey,
        height: 1.55,
      );

  static TextStyle get primaryBtn => GoogleFonts.inter(
        fontSize: 16,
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

class _ProviderRequestsTopBar extends StatelessWidget {
  const _ProviderRequestsTopBar();

  @override
  Widget build(BuildContext context) {
    return Column(
      children: [
        Padding(
          padding: const EdgeInsets.fromLTRB(20, 8, 20, 12),
          child: Row(
            children: [
              const CircleAvatar(
                radius: 16,
                backgroundColor: Color(0xFFE4E7EC),
                backgroundImage: NetworkImage(
                  'https://images.unsplash.com/photo-1507003211169-0a1dd7228f2d?w=200&q=80',
                ),
              ),
              const SizedBox(width: 10),
              Text('Flunexia', style: _PRDesign.brandName),
              const Spacer(),
              IconButton(
                onPressed: () => openNotifications(context),
                icon: const Icon(Icons.notifications_outlined),
                color: _PRDesign.primary,
                iconSize: 24,
                padding: EdgeInsets.zero,
                constraints: const BoxConstraints(minWidth: 40, minHeight: 40),
              ),
            ],
          ),
        ),
        const Divider(height: 1, thickness: 1, color: _PRDesign.border),
      ],
    );
  }
}

class _RequestSelector extends StatelessWidget {
  const _RequestSelector({
    required this.requests,
    required this.selectedIndex,
    required this.onSelected,
  });

  final List<ProviderRequestModel> requests;
  final int selectedIndex;
  final ValueChanged<int> onSelected;

  @override
  Widget build(BuildContext context) {
    return SizedBox(
      height: 40,
      child: ListView.separated(
        scrollDirection: Axis.horizontal,
        itemCount: requests.length,
        separatorBuilder: (context, index) => const SizedBox(width: 8),
        itemBuilder: (context, index) {
          final request = requests[index];
          final active = index == selectedIndex;
          final label = request.trip?.title.isNotEmpty == true
              ? request.trip!.title
              : 'Request ${index + 1}';

          return GestureDetector(
            onTap: () => onSelected(index),
            child: Container(
              padding: const EdgeInsets.symmetric(horizontal: 14, vertical: 8),
              decoration: BoxDecoration(
                color: active ? _PRDesign.primary : _PRDesign.card,
                borderRadius: BorderRadius.circular(20),
                border: Border.all(
                  color: active ? _PRDesign.primary : _PRDesign.border,
                ),
              ),
              child: Text(
                label,
                style: GoogleFonts.inter(
                  fontSize: 13,
                  fontWeight: active ? FontWeight.w600 : FontWeight.w500,
                  color: active ? Colors.white : _PRDesign.textDark,
                ),
                maxLines: 1,
                overflow: TextOverflow.ellipsis,
              ),
            ),
          );
        },
      ),
    );
  }
}

class _HeroRequestCard extends StatelessWidget {
  const _HeroRequestCard({
    required this.imageUrl,
    required this.statusLabel,
    required this.title,
  });

  final String imageUrl;
  final String statusLabel;
  final String title;

  @override
  Widget build(BuildContext context) {
    return ClipRRect(
      borderRadius: BorderRadius.circular(_PRDesign.cardRadius),
      child: AspectRatio(
        aspectRatio: 16 / 10,
        child: Stack(
          fit: StackFit.expand,
          children: [
            Image.network(
              imageUrl,
              fit: BoxFit.cover,
              errorBuilder: (context, error, stackTrace) => Container(
                color: const Color(0xFFE4E7EC),
              ),
            ),
            DecoratedBox(
              decoration: BoxDecoration(
                gradient: LinearGradient(
                  begin: Alignment.topCenter,
                  end: Alignment.bottomCenter,
                  colors: [
                    Colors.transparent,
                    Colors.black.withValues(alpha: 0.15),
                    Colors.black.withValues(alpha: 0.65),
                  ],
                  stops: const [0.35, 0.65, 1.0],
                ),
              ),
            ),
            Positioned(
              left: 16,
              right: 16,
              bottom: 16,
              child: Column(
                crossAxisAlignment: CrossAxisAlignment.start,
                children: [
                  Row(
                    children: [
                      Container(
                        width: 8,
                        height: 8,
                        decoration: const BoxDecoration(
                          color: Colors.white,
                          shape: BoxShape.circle,
                        ),
                      ),
                      const SizedBox(width: 8),
                      Text(statusLabel, style: _PRDesign.activeBadge),
                    ],
                  ),
                  const SizedBox(height: 6),
                  Text(title, style: _PRDesign.heroTitle),
                ],
              ),
            ),
          ],
        ),
      ),
    );
  }
}

class _OrganizerBar extends StatelessWidget {
  const _OrganizerBar({
    required this.name,
    required this.avatarUrl,
    required this.onChat,
  });

  final String name;
  final String avatarUrl;
  final VoidCallback onChat;

  @override
  Widget build(BuildContext context) {
    return Container(
      padding: const EdgeInsets.symmetric(horizontal: 12, vertical: 10),
      decoration: BoxDecoration(
        color: _PRDesign.card,
        borderRadius: BorderRadius.circular(40),
        border: Border.all(color: _PRDesign.border),
      ),
      child: Row(
        children: [
          CircleAvatar(
            radius: 20,
            backgroundColor: const Color(0xFFE4E7EC),
            backgroundImage: NetworkImage(avatarUrl),
            onBackgroundImageError: (exception, stackTrace) {},
          ),
          const SizedBox(width: 12),
          Expanded(
            child: Column(
              crossAxisAlignment: CrossAxisAlignment.start,
              children: [
                Text('Organizer', style: _PRDesign.organizerLabel),
                const SizedBox(height: 2),
                Text(name, style: _PRDesign.organizerName),
              ],
            ),
          ),
          Container(
            width: 40,
            height: 40,
            decoration: BoxDecoration(
              color: _PRDesign.chatBtnBg,
              borderRadius: BorderRadius.circular(12),
            ),
            child: IconButton(
              onPressed: onChat,
              icon: const Icon(Icons.chat_bubble_outline),
              color: _PRDesign.primary,
              iconSize: 20,
              padding: EdgeInsets.zero,
            ),
          ),
        ],
      ),
    );
  }
}

class _TripDetailsGrid extends StatelessWidget {
  const _TripDetailsGrid({required this.items});

  final List<_InfoItem> items;

  @override
  Widget build(BuildContext context) {
    return GridView.builder(
      shrinkWrap: true,
      physics: const NeverScrollableScrollPhysics(),
      gridDelegate: const SliverGridDelegateWithFixedCrossAxisCount(
        crossAxisCount: 2,
        crossAxisSpacing: 12,
        mainAxisSpacing: 12,
        childAspectRatio: 1.4,
      ),
      itemCount: items.length,
      itemBuilder: (context, index) => _InfoCard(item: items[index]),
    );
  }
}

class _InfoItem {
  const _InfoItem({
    required this.icon,
    required this.label,
    required this.value,
  });

  final IconData icon;
  final String label;
  final String value;
}

class _InfoCard extends StatelessWidget {
  const _InfoCard({required this.item});

  final _InfoItem item;

  @override
  Widget build(BuildContext context) {
    return Container(
      padding: const EdgeInsets.all(14),
      decoration: BoxDecoration(
        color: _PRDesign.infoCardBg,
        borderRadius: BorderRadius.circular(_PRDesign.infoCardRadius),
      ),
      child: Column(
        crossAxisAlignment: CrossAxisAlignment.start,
        children: [
          Icon(item.icon, size: 20, color: _PRDesign.primary),
          const SizedBox(height: 8),
          Text(item.label, style: _PRDesign.infoLabel),
          const SizedBox(height: 4),
          Expanded(
            child: Align(
              alignment: Alignment.topLeft,
              child: Text(
                item.value,
                style: _PRDesign.infoValue,
                maxLines: 2,
                overflow: TextOverflow.ellipsis,
              ),
            ),
          ),
        ],
      ),
    );
  }
}

class _PRBottomNav extends StatelessWidget {
  const _PRBottomNav({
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
        color: _PRDesign.card,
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
                      _PRNavIcon(icon: item.icon, active: active),
                      const SizedBox(height: 4),
                      Text(
                        item.label,
                        style: _PRDesign.navLabel(
                          active ? _PRDesign.primary : _PRDesign.navInactive,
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

class _PRNavIcon extends StatelessWidget {
  const _PRNavIcon({required this.icon, required this.active});

  final IconData icon;
  final bool active;

  @override
  Widget build(BuildContext context) {
    if (active) {
      return Container(
        padding: const EdgeInsets.symmetric(horizontal: 20, vertical: 8),
        decoration: BoxDecoration(
          color: _PRDesign.primary,
          borderRadius: BorderRadius.circular(20),
        ),
        child: Icon(icon, size: 22, color: Colors.white),
      );
    }

    return SizedBox(
      height: 38,
      child: Center(
        child: Icon(icon, size: 22, color: _PRDesign.navInactive),
      ),
    );
  }
}
