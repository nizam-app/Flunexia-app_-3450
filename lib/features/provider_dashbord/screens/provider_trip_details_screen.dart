import 'package:flutter/material.dart';
import 'package:google_fonts/google_fonts.dart';
import 'package:flunexia_app/core/services/storage_service.dart';
import 'package:flunexia_app/core/utils/provider_service_scope.dart';
import 'package:flunexia_app/features/profile/data/profile_repository.dart';
import 'package:flunexia_app/features/create_trip/data/offer_repository.dart';
import 'package:flunexia_app/features/create_trip/data/models/offer_model.dart';
import 'package:flunexia_app/features/offers/screens/submit_proposal_screen.dart';
import 'package:flunexia_app/features/offers/widgets/proposal_action_bar.dart';
import 'package:flunexia_app/features/provider_dashbord/data/models/provider_trips_model.dart';
import 'package:flunexia_app/features/provider_dashbord/data/provider_trips_repository.dart';
import 'package:flunexia_app/features/requests/data/models/request_detail_model.dart';
import 'package:flunexia_app/features/requests/data/request_repository.dart';
import 'package:flunexia_app/features/requests/screens/request_detail_screen.dart';
import 'package:flunexia_app/features/create_trip/data/trip_repository.dart';

class ProviderTripDetailsScreen extends StatefulWidget {
  const ProviderTripDetailsScreen({
    super.key,
    required this.tripId,
    this.requestId,
  });

  final String tripId;
  final String? requestId;

  @override
  State<ProviderTripDetailsScreen> createState() =>
      _ProviderTripDetailsScreenState();
}

class _ProviderTripDetailsScreenState extends State<ProviderTripDetailsScreen> {
  final _tripsRepository = ProviderTripsRepository();
  final _requestRepository = RequestRepository();
  final _offerRepository = OfferRepository();
  final _profileRepository = ProfileRepository();
  final _storageService = StorageService();

  bool _isLoading = true;
  bool _isProposalBusy = false;
  bool _isFullPackage = false;
  ProviderTripModel? _trip;
  String? _providerType;
  String? _scopedNeedType;
  String? _scopedRequestMessage;
  String? _primaryRequestId;
  OfferModel? _myOffer;
  String? _linkedRequestId;
  String? _linkedNeedType;

  static const _defaultTripImage =
      'https://images.unsplash.com/photo-1506905925346-21bda4d32df4?w=800&q=80';
  static const _defaultAvatarImage =
      'https://images.unsplash.com/photo-1494790108377-be9c29b29330?w=200&q=80';

  @override
  void initState() {
    super.initState();
    _loadTrip();
  }

  Future<void> _loadTrip() async {
    setState(() => _isLoading = true);

    try {
      final providerType = await ProviderServiceScope.loadProviderType(
        storageService: _storageService,
        profileRepository: _profileRepository,
      );
      final trip = await _tripsRepository.fetchTripById(widget.tripId);
      final isFullPackage = ProviderServiceScope.isFullPackageBooking(
        trip.bookingMode,
        trip.needTypes,
      );
      final scopedNeedType =
          ProviderServiceScope.needTypeForProviderType(providerType);

      String? primaryRequestId;
      var linkedRequestId = widget.requestId;
      String? linkedNeedType;
      String? scopedRequestMessage;
      OfferModel? myOffer;

      var requests = const <BookingRequestModel>[];
      try {
        requests = await _requestRepository.fetchRequestsForTrip(widget.tripId);
        if (!isFullPackage && scopedNeedType != null) {
          requests = requests
              .where(
                (request) => ProviderServiceScope.providerHandlesNeedType(
                  providerType,
                  request.needType,
                ),
              )
              .toList();
        }
        if (requests.isNotEmpty) {
          primaryRequestId = requests.first.id;
          linkedRequestId ??= requests.first.id;
          linkedNeedType ??= requests.first.needType;
          scopedRequestMessage = requests.first.message;
        }
      } catch (_) {}

      if (linkedRequestId != null && linkedRequestId.isNotEmpty) {
        try {
          myOffer =
              await _offerRepository.findMyOfferForRequest(linkedRequestId);
          for (final request in requests) {
            if (request.id == linkedRequestId) {
              linkedNeedType = request.needType;
              break;
            }
          }
        } catch (_) {}
      }

      if (myOffer == null) {
        for (final request in requests) {
          try {
            final offer =
                await _offerRepository.findMyOfferForRequest(request.id);
            if (offer != null) {
              myOffer = offer;
              linkedRequestId = request.id;
              linkedNeedType = request.needType;
              break;
            }
          } catch (_) {}
        }
      }

      if (!mounted) return;
      setState(() {
        _trip = trip;
        _providerType = providerType;
        _isFullPackage = isFullPackage;
        _scopedNeedType = isFullPackage ? null : scopedNeedType;
        _scopedRequestMessage = scopedRequestMessage;
        _primaryRequestId = primaryRequestId;
        _myOffer = myOffer;
        _linkedRequestId = linkedRequestId;
        _linkedNeedType = linkedNeedType;
      });
    } on ProviderTripsException catch (error) {
      if (!mounted) return;
      _showMessage(error.message);
    } catch (_) {
      if (!mounted) return;
      _showMessage('Failed to load trip details. Please try again.');
    } finally {
      if (mounted) setState(() => _isLoading = false);
    }
  }

  void _showMessage(String message) {
    ScaffoldMessenger.of(context).showSnackBar(
      SnackBar(content: Text(message)),
    );
  }

  Future<_ProposalTarget?> _resolveProposalTarget(
    ProviderTripModel trip,
  ) async {
    final requests =
        await _requestRepository.fetchRequestsForTrip(widget.tripId);
    if (!mounted) return null;

    if (requests.isEmpty) {
      _showMessage('No open requests for this trip yet.');
      return null;
    }

    final visibleRequests = (!_isFullPackage && _scopedNeedType != null)
        ? requests
            .where(
              (request) => ProviderServiceScope.providerHandlesNeedType(
                _providerType,
                request.needType,
              ),
            )
            .toList()
        : requests;

    if (visibleRequests.isEmpty) {
      _showMessage('No request available for your service category.');
      return null;
    }

    if (visibleRequests.length == 1) {
      return _ProposalTarget(
        requestId: visibleRequests.first.id,
        needType: visibleRequests.first.needType,
      );
    }

    final picked = await showModalBottomSheet<BookingRequestModel>(
      context: context,
      builder: (context) => SafeArea(
        child: Column(
          mainAxisSize: MainAxisSize.min,
          children: [
            const Padding(
              padding: EdgeInsets.all(16),
              child: Text('Choose a request'),
            ),
            ...visibleRequests.map(
              (r) => ListTile(
                title: Text(r.needType),
                subtitle: Text(r.message),
                onTap: () => Navigator.pop(context, r),
              ),
            ),
          ],
        ),
      ),
    );
    if (picked == null || !mounted) return null;

    return _ProposalTarget(
      requestId: picked.id,
      needType: picked.needType,
    );
  }

  Future<void> _submitProposal(ProviderTripModel trip) async {
    if (_isProposalBusy) return;

    setState(() => _isProposalBusy = true);
    try {
      final target = await _resolveProposalTarget(trip);
      if (target == null) return;

      final existing =
          await _offerRepository.findMyOfferForRequest(target.requestId);
      if (existing != null && existing.isPending) {
        _showMessage('You already submitted a proposal for this request.');
        await _loadTrip();
        return;
      }

      if (!mounted) return;

      final submitted = await Navigator.of(context).push<bool>(
        MaterialPageRoute(
          builder: (_) => SubmitProposalScreen(
            requestId: target.requestId,
            tripTitle: trip.title,
            needType: target.needType,
          ),
        ),
      );
      if (submitted == true) await _loadTrip();
    } on TripException catch (error) {
      _showMessage(error.message);
    } catch (_) {
      _showMessage('Could not open proposal form.');
    } finally {
      if (mounted) setState(() => _isProposalBusy = false);
    }
  }

  Future<void> _editProposal(ProviderTripModel trip) async {
    final offer = _myOffer;
    final requestId = _linkedRequestId;
    if (offer == null || requestId == null) {
      _showMessage('Proposal not found.');
      return;
    }

    final updated = await Navigator.of(context).push<bool>(
      MaterialPageRoute(
        builder: (_) => SubmitProposalScreen(
          requestId: requestId,
          tripTitle: trip.title,
          needType: _linkedNeedType,
          existingOffer: offer,
        ),
      ),
    );
    if (updated == true) await _loadTrip();
  }

  Future<void> _withdrawProposal() async {
    final offer = _myOffer;
    if (offer == null) return;

    final confirmed = await showDialog<bool>(
      context: context,
      builder: (context) => AlertDialog(
        title: const Text('Withdraw proposal?'),
        content: const Text(
          'Your proposal will be removed from this trip. You can submit a new one later if the request is still open.',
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
      final response = await _offerRepository.updateOfferStatus(
        offerId: offer.id,
        status: 'withdrawn',
      );
      if (!mounted) return;
      setState(() => _myOffer = response.offer);
      _showMessage('Proposal withdrawn.');
      await _loadTrip();
    } on TripException catch (error) {
      _showMessage(error.message);
    } catch (_) {
      _showMessage('Failed to withdraw proposal.');
    } finally {
      if (mounted) setState(() => _isProposalBusy = false);
    }
  }

  void _openMessages() {
    final requestId = _primaryRequestId;
    if (requestId == null || requestId.isEmpty) {
      _showMessage('No request thread available for this trip.');
      return;
    }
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

  String _formatPrice(ProviderTripModel trip) {
    final amount = trip.budgetEstimate ?? trip.costPerParticipant;
    if (amount == null) return '—';

    final currency = trip.budgetCurrency ?? 'EUR';
    final symbol = switch (currency.toUpperCase()) {
      'EUR' => '€',
      'USD' => r'$',
      'GBP' => '£',
      _ => currency,
    };
    final formatted = amount == amount.roundToDouble()
        ? amount.toInt().toString()
        : amount.toStringAsFixed(2);

    return symbol == currency ? '$currency $formatted' : '$symbol$formatted';
  }

  String _formatNeedTypes(ProviderTripModel trip) {
    if (_isFullPackage) {
      if (trip.needTypes.isEmpty) return 'Full Service';
      return trip.needTypes.join(', ');
    }

    if (_scopedNeedType != null) return _scopedNeedType!;

    return ProviderServiceScope.displayServiceType(
      needTypes: trip.needTypes,
      bookingMode: trip.bookingMode,
      providerType: _providerType,
    );
  }

  String _descriptionForProvider(ProviderTripModel trip) {
    final scopedMessage = _scopedRequestMessage?.trim();
    if (!_isFullPackage && scopedMessage != null && scopedMessage.isNotEmpty) {
      return scopedMessage;
    }

    final description = trip.description?.trim();
    if (description != null && description.isNotEmpty) return description;
    return 'No description provided for this trip.';
  }

  List<ProviderTripItineraryItem> _visibleItinerary(ProviderTripModel trip) {
    if (_isFullPackage) return trip.itinerary;

    return trip.itinerary
        .where(
          (item) => ProviderServiceScope.itineraryVisibleToProvider(
            itineraryType: item.type,
            providerType: _providerType,
            isFullPackage: _isFullPackage,
          ),
        )
        .toList();
  }

  String _statusLabel(ProviderTripModel trip) {
    if (trip.status.isEmpty) return 'AVAILABLE TRIP';
    return trip.status.replaceAll('_', ' ').toUpperCase();
  }

  List<_InfoItem> _infoItems(ProviderTripModel trip) {
    return [
      _InfoItem(
        icon: Icons.calendar_today_outlined,
        label: 'Date',
        value: _formatDateRange(trip.startDate, trip.endDate),
      ),
      _InfoItem(
        icon: Icons.location_on_outlined,
        label: 'Location',
        value: trip.location.isNotEmpty ? trip.location : '—',
      ),
      _InfoItem(
        icon: Icons.groups_outlined,
        label: 'Participants',
        value: trip.participants > 0 ? '${trip.participants} People' : '—',
      ),
      _InfoItem(
        icon: Icons.category_outlined,
        label: _isFullPackage ? 'Need Types' : 'Your Service',
        value: _formatNeedTypes(trip),
      ),
    ];
  }

  @override
  Widget build(BuildContext context) {
    final trip = _trip;

    return Scaffold(
      backgroundColor: _TDDesign.background,
      body: SafeArea(
        child: Column(
          children: [
            _TripDetailsTopBar(onBack: () => Navigator.of(context).pop()),
            Expanded(
              child: _isLoading
                  ? const Center(child: CircularProgressIndicator())
                  : trip == null
                      ? Center(
                          child: Padding(
                            padding: const EdgeInsets.all(24),
                            child: Text(
                              'Trip details unavailable.',
                              style: _TDDesign.bodyText,
                              textAlign: TextAlign.center,
                            ),
                          ),
                        )
                      : RefreshIndicator(
                          onRefresh: _loadTrip,
                          child: SingleChildScrollView(
                            physics: const AlwaysScrollableScrollPhysics(),
                            padding:
                                const EdgeInsets.fromLTRB(20, 16, 20, 24),
                            child: Column(
                              crossAxisAlignment: CrossAxisAlignment.start,
                              children: [
                                _HeroTripCard(
                                  imageUrl: trip.image ?? _defaultTripImage,
                                  statusLabel: _statusLabel(trip),
                                  title: trip.title.isNotEmpty
                                      ? trip.title
                                      : 'Untitled Trip',
                                ),
                                const SizedBox(height: 16),
                                _OrganizerBar(
                                  name: trip.organizer?.name.isNotEmpty == true
                                      ? trip.organizer!.name
                                      : 'Unknown Organizer',
                                  avatarUrl: trip.organizer?.avatar ??
                                      _defaultAvatarImage,
                                  onChat: _openMessages,
                                ),
                                const SizedBox(height: 16),
                                _TripDetailsGrid(items: _infoItems(trip)),
                                const SizedBox(height: 20),
                                Row(
                                  children: [
                                    Expanded(
                                      child: _SummaryChip(
                                        icon: Icons.payments_outlined,
                                        label: 'Budget Est.',
                                        value: _formatPrice(trip),
                                      ),
                                    ),
                                    const SizedBox(width: 12),
                                    Expanded(
                                      child: _SummaryChip(
                                        icon: Icons.handshake_outlined,
                                        label: 'Booking',
                                        value: trip.bookingMode
                                                ?.replaceAll('_', ' ') ??
                                            '—',
                                      ),
                                    ),
                                  ],
                                ),
                                const SizedBox(height: 24),
                                Text('Trip Description',
                                    style: _TDDesign.sectionHeading),
                                const SizedBox(height: 10),
                                Text(
                                  _descriptionForProvider(trip),
                                  style: _TDDesign.bodyText,
                                ),
                                if (trip.accessibility != null &&
                                    trip.accessibility!.trim().isNotEmpty) ...[
                                  const SizedBox(height: 12),
                                  Text(
                                    'Accessibility: ${trip.accessibility}',
                                    style: _TDDesign.bodyText,
                                  ),
                                ],
                                if (_visibleItinerary(trip).isNotEmpty) ...[
                                  const SizedBox(height: 24),
                                  Text(
                                    _isFullPackage ? 'Itinerary' : 'Service Details',
                                    style: _TDDesign.sectionHeading,
                                  ),
                                  const SizedBox(height: 12),
                                  ..._visibleItinerary(trip).map(
                                    (item) => Padding(
                                      padding:
                                          const EdgeInsets.only(bottom: 10),
                                      child: Row(
                                        crossAxisAlignment:
                                            CrossAxisAlignment.start,
                                        children: [
                                          Icon(
                                            _itineraryIcon(item.type),
                                            size: 18,
                                            color: _TDDesign.primary,
                                          ),
                                          const SizedBox(width: 10),
                                          Expanded(
                                            child: Text(
                                              item.displayText,
                                              style: _TDDesign.bodyText,
                                            ),
                                          ),
                                        ],
                                      ),
                                    ),
                                  ),
                                ],
                                const SizedBox(height: 24),
                                ProposalActionBar(
                                  myOffer: _myOffer,
                                  isBusy: _isProposalBusy,
                                  onSubmit: () => _submitProposal(trip),
                                  onEdit: () => _editProposal(trip),
                                  onWithdraw: _withdrawProposal,
                                ),
                              ],
                            ),
                          ),
                        ),
            ),
          ],
        ),
      ),
    );
  }

  IconData _itineraryIcon(String type) {
    switch (type.toLowerCase()) {
      case 'transfer':
        return Icons.directions_bus_outlined;
      case 'stay':
        return Icons.hotel_outlined;
      case 'pickup':
        return Icons.trip_origin;
      case 'destination':
        return Icons.place_outlined;
      default:
        return Icons.route_outlined;
    }
  }
}

class _ProposalTarget {
  const _ProposalTarget({
    required this.requestId,
    this.needType,
  });

  final String requestId;
  final String? needType;
}

class _TDDesign {
  _TDDesign._();

  static const Color background = Color(0xFFF8F9FE);
  static const Color primary = Color(0xFF0052CC);
  static const Color textDark = Color(0xFF09101D);
  static const Color textGrey = Color(0xFF858EA9);
  static const Color border = Color(0xFFE4E7EC);
  static const Color card = Color(0xFFFFFFFF);
  static const Color infoCardBg = Color(0xFFF0F7FF);
  static const Color chatBtnBg = Color(0xFFE8F1FF);

  static const double cardRadius = 24;
  static const double buttonRadius = 30;
  static const double infoCardRadius = 16;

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

  static TextStyle get chipValue => GoogleFonts.inter(
        fontSize: 14,
        fontWeight: FontWeight.w700,
        color: textDark,
        height: 1.2,
      );

  static TextStyle get chipLabel => GoogleFonts.inter(
        fontSize: 12,
        fontWeight: FontWeight.w400,
        color: textGrey,
        height: 1.2,
      );
}

class _TripDetailsTopBar extends StatelessWidget {
  const _TripDetailsTopBar({required this.onBack});

  final VoidCallback onBack;

  @override
  Widget build(BuildContext context) {
    return Column(
      children: [
        Padding(
          padding: const EdgeInsets.fromLTRB(8, 8, 20, 12),
          child: Row(
            children: [
              IconButton(
                onPressed: onBack,
                icon: const Icon(Icons.arrow_back),
                color: _TDDesign.textDark,
              ),
              Text(
                'Trip Details',
                style: GoogleFonts.inter(
                  fontSize: 16,
                  fontWeight: FontWeight.w700,
                  color: _TDDesign.textDark,
                ),
              ),
            ],
          ),
        ),
        const Divider(height: 1, thickness: 1, color: _TDDesign.border),
      ],
    );
  }
}

class _HeroTripCard extends StatelessWidget {
  const _HeroTripCard({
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
      borderRadius: BorderRadius.circular(_TDDesign.cardRadius),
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
                      Flexible(
                        child: Text(
                          statusLabel,
                          style: _TDDesign.activeBadge,
                          maxLines: 1,
                          overflow: TextOverflow.ellipsis,
                        ),
                      ),
                    ],
                  ),
                  const SizedBox(height: 6),
                  Text(title, style: _TDDesign.heroTitle),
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
        color: _TDDesign.card,
        borderRadius: BorderRadius.circular(40),
        border: Border.all(color: _TDDesign.border),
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
                Text('Organizer', style: _TDDesign.organizerLabel),
                const SizedBox(height: 2),
                Text(name, style: _TDDesign.organizerName),
              ],
            ),
          ),
          Container(
            width: 40,
            height: 40,
            decoration: BoxDecoration(
              color: _TDDesign.chatBtnBg,
              borderRadius: BorderRadius.circular(12),
            ),
            child: IconButton(
              onPressed: onChat,
              icon: const Icon(Icons.chat_bubble_outline),
              color: _TDDesign.primary,
              iconSize: 20,
              padding: EdgeInsets.zero,
            ),
          ),
        ],
      ),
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

class _InfoCard extends StatelessWidget {
  const _InfoCard({required this.item});

  final _InfoItem item;

  @override
  Widget build(BuildContext context) {
    return Container(
      padding: const EdgeInsets.all(14),
      decoration: BoxDecoration(
        color: _TDDesign.infoCardBg,
        borderRadius: BorderRadius.circular(_TDDesign.infoCardRadius),
      ),
      child: Column(
        crossAxisAlignment: CrossAxisAlignment.start,
        children: [
          Icon(item.icon, size: 20, color: _TDDesign.primary),
          const SizedBox(height: 8),
          Text(item.label, style: _TDDesign.infoLabel),
          const SizedBox(height: 4),
          Expanded(
            child: Align(
              alignment: Alignment.topLeft,
              child: Text(
                item.value,
                style: _TDDesign.infoValue,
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

class _SummaryChip extends StatelessWidget {
  const _SummaryChip({
    required this.icon,
    required this.label,
    required this.value,
  });

  final IconData icon;
  final String label;
  final String value;

  @override
  Widget build(BuildContext context) {
    return Container(
      padding: const EdgeInsets.all(14),
      decoration: BoxDecoration(
        color: _TDDesign.card,
        borderRadius: BorderRadius.circular(16),
        border: Border.all(color: _TDDesign.border),
      ),
      child: Column(
        crossAxisAlignment: CrossAxisAlignment.start,
        children: [
          Icon(icon, size: 18, color: _TDDesign.primary),
          const SizedBox(height: 10),
          Text(label, style: _TDDesign.chipLabel),
          const SizedBox(height: 4),
          Text(
            value,
            style: _TDDesign.chipValue,
            maxLines: 2,
            overflow: TextOverflow.ellipsis,
          ),
        ],
      ),
    );
  }
}
