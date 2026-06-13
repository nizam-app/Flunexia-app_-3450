import 'package:flutter/material.dart';
import 'package:google_fonts/google_fonts.dart';
import 'package:flunexia_app/features/create_trip/data/trip_repository.dart';
import 'package:flunexia_app/features/favorites/data/favorites_repository.dart';
import 'package:flunexia_app/features/requests/data/models/request_detail_model.dart';
import 'package:flunexia_app/features/requests/data/request_repository.dart';

class RequestDetailScreen extends StatefulWidget {
  const RequestDetailScreen({
    super.key,
    required this.requestId,
    this.canManage = true,
  });

  final String requestId;
  final bool canManage;

  @override
  State<RequestDetailScreen> createState() => _RequestDetailScreenState();
}

class _RequestDetailScreenState extends State<RequestDetailScreen>
    with SingleTickerProviderStateMixin {
  final _repository = RequestRepository();
  final _favoritesRepository = FavoritesRepository();
  final _messageController = TextEditingController();
  late TabController _tabController;

  bool _isLoading = true;
  RequestDetailModel? _request;
  List<RequestHistoryEntryModel> _history = const [];
  bool _isSending = false;

  @override
  void initState() {
    super.initState();
    _tabController = TabController(length: 2, vsync: this);
    _load();
  }

  @override
  void dispose() {
    _tabController.dispose();
    _messageController.dispose();
    super.dispose();
  }

  Future<void> _load() async {
    setState(() => _isLoading = true);
    try {
      final request = await _repository.fetchRequest(widget.requestId);
      List<RequestHistoryEntryModel> history = const [];
      if (widget.canManage) {
        try {
          history = await _repository.fetchHistory(widget.requestId);
        } catch (_) {}
      }
      if (!mounted) return;
      setState(() {
        _request = request;
        _history = history;
        _isLoading = false;
      });
    } on TripException catch (error) {
      if (!mounted) return;
      setState(() => _isLoading = false);
      _showMessage(error.message);
    } catch (_) {
      if (!mounted) return;
      setState(() => _isLoading = false);
      _showMessage('Failed to load request.');
    }
  }

  Future<void> _sendMessage() async {
    final body = _messageController.text.trim();
    if (body.isEmpty || _isSending) return;

    setState(() => _isSending = true);
    try {
      final updated = await _repository.postMessage(
        requestId: widget.requestId,
        body: body,
      );
      if (!mounted) return;
      _messageController.clear();
      setState(() {
        _request = updated;
        _isSending = false;
      });
    } on TripException catch (error) {
      if (!mounted) return;
      setState(() => _isSending = false);
      _showMessage(error.message);
    }
  }

  Future<void> _addFavorite() async {
    final providerId = _request?.provider?.id;
    if (providerId == null || providerId.isEmpty) {
      _showMessage('No provider linked to this request.');
      return;
    }
    try {
      await _favoritesRepository.addFavorite(providerId);
      _showMessage('Added to favorites.');
    } on TripException catch (error) {
      _showMessage(error.message);
    }
  }

  Future<void> _deleteRequest() async {
    final confirmed = await showDialog<bool>(
      context: context,
      builder: (context) => AlertDialog(
        title: const Text('Delete request?'),
        content: const Text('This action cannot be undone.'),
        actions: [
          TextButton(
            onPressed: () => Navigator.pop(context, false),
            child: const Text('Cancel'),
          ),
          TextButton(
            onPressed: () => Navigator.pop(context, true),
            child: const Text('Delete'),
          ),
        ],
      ),
    );
    if (confirmed != true || !mounted) return;

    try {
      await _repository.deleteRequest(widget.requestId);
      if (!mounted) return;
      Navigator.pop(context, true);
    } on TripException catch (error) {
      _showMessage(error.message);
    }
  }

  void _showMessage(String message) {
    ScaffoldMessenger.of(context).showSnackBar(
      SnackBar(content: Text(message)),
    );
  }

  @override
  Widget build(BuildContext context) {
    final request = _request;

    return Scaffold(
      backgroundColor: const Color(0xFFF8F9FE),
      appBar: AppBar(
        title: Text(
          'Request details',
          style: GoogleFonts.inter(fontWeight: FontWeight.w700),
        ),
        actions: [
          if (widget.canManage && request?.provider != null)
            IconButton(
              onPressed: _addFavorite,
              icon: const Icon(Icons.favorite_border),
              tooltip: 'Add provider to favorites',
            ),
          if (widget.canManage)
            IconButton(
              onPressed: _deleteRequest,
              icon: const Icon(Icons.delete_outline),
              tooltip: 'Delete request',
            ),
        ],
        bottom: TabBar(
          controller: _tabController,
          tabs: const [
            Tab(text: 'Messages'),
            Tab(text: 'History'),
          ],
        ),
      ),
      body: _isLoading
          ? const Center(child: CircularProgressIndicator())
          : request == null
              ? const Center(child: Text('Request not found.'))
              : Column(
                  children: [
                    Padding(
                      padding: const EdgeInsets.all(16),
                      child: Column(
                        crossAxisAlignment: CrossAxisAlignment.start,
                        children: [
                          Text(
                            request.trip?.title ?? 'Trip request',
                            style: GoogleFonts.inter(
                              fontWeight: FontWeight.w700,
                              fontSize: 16,
                            ),
                          ),
                          const SizedBox(height: 4),
                          Text(
                            '${request.needType} · ${request.displayStatusLabel ?? request.status}',
                            style: GoogleFonts.inter(
                              color: const Color(0xFF858EA9),
                            ),
                          ),
                          const SizedBox(height: 8),
                          Text(request.message),
                        ],
                      ),
                    ),
                    Expanded(
                      child: TabBarView(
                        controller: _tabController,
                        children: [
                          _MessagesTab(
                            messages: request.messages,
                            controller: _messageController,
                            isSending: _isSending,
                            onSend: _sendMessage,
                          ),
                          _HistoryTab(history: _history),
                        ],
                      ),
                    ),
                  ],
                ),
    );
  }
}

class _MessagesTab extends StatelessWidget {
  const _MessagesTab({
    required this.messages,
    required this.controller,
    required this.isSending,
    required this.onSend,
  });

  final List<RequestMessageModel> messages;
  final TextEditingController controller;
  final bool isSending;
  final VoidCallback onSend;

  @override
  Widget build(BuildContext context) {
    return Column(
      children: [
        Expanded(
          child: messages.isEmpty
              ? const Center(child: Text('No messages yet.'))
              : ListView.builder(
                  padding: const EdgeInsets.symmetric(horizontal: 16),
                  itemCount: messages.length,
                  itemBuilder: (context, index) {
                    final msg = messages[index];
                    return Align(
                      alignment: msg.authorRole == 'organizer'
                          ? Alignment.centerRight
                          : Alignment.centerLeft,
                      child: Container(
                        margin: const EdgeInsets.only(bottom: 8),
                        padding: const EdgeInsets.all(12),
                        constraints: BoxConstraints(
                          maxWidth: MediaQuery.of(context).size.width * 0.75,
                        ),
                        decoration: BoxDecoration(
                          color: msg.authorRole == 'organizer'
                              ? const Color(0xFF0052CC)
                              : Colors.white,
                          borderRadius: BorderRadius.circular(12),
                          border: Border.all(color: const Color(0xFFE4E7EC)),
                        ),
                        child: Column(
                          crossAxisAlignment: CrossAxisAlignment.start,
                          children: [
                            Text(
                              msg.authorName,
                              style: GoogleFonts.inter(
                                fontSize: 11,
                                fontWeight: FontWeight.w600,
                                color: msg.authorRole == 'organizer'
                                    ? Colors.white70
                                    : const Color(0xFF858EA9),
                              ),
                            ),
                            const SizedBox(height: 4),
                            Text(
                              msg.body,
                              style: GoogleFonts.inter(
                                color: msg.authorRole == 'organizer'
                                    ? Colors.white
                                    : const Color(0xFF09101D),
                              ),
                            ),
                          ],
                        ),
                      ),
                    );
                  },
                ),
        ),
        SafeArea(
          child: Padding(
            padding: const EdgeInsets.all(12),
            child: Row(
              children: [
                Expanded(
                  child: TextField(
                    controller: controller,
                    decoration: const InputDecoration(
                      hintText: 'Write a message…',
                      border: OutlineInputBorder(),
                      isDense: true,
                    ),
                    onSubmitted: (_) => onSend(),
                  ),
                ),
                const SizedBox(width: 8),
                IconButton(
                  onPressed: isSending ? null : onSend,
                  icon: isSending
                      ? const SizedBox(
                          width: 20,
                          height: 20,
                          child: CircularProgressIndicator(strokeWidth: 2),
                        )
                      : const Icon(Icons.send),
                  color: const Color(0xFF0052CC),
                ),
              ],
            ),
          ),
        ),
      ],
    );
  }
}

class _HistoryTab extends StatelessWidget {
  const _HistoryTab({required this.history});

  final List<RequestHistoryEntryModel> history;

  @override
  Widget build(BuildContext context) {
    if (history.isEmpty) {
      return const Center(child: Text('No history yet.'));
    }

    return ListView.separated(
      padding: const EdgeInsets.all(16),
      itemCount: history.length,
      separatorBuilder: (_, __) => const Divider(),
      itemBuilder: (context, index) {
        final entry = history[index];
        return ListTile(
          contentPadding: EdgeInsets.zero,
          title: Text(
            entry.summary,
            style: GoogleFonts.inter(fontWeight: FontWeight.w600),
          ),
          subtitle: Text(
            [
              if (entry.actorName != null) entry.actorName,
              if (entry.createdAt != null) entry.createdAt,
            ].whereType<String>().join(' · '),
          ),
        );
      },
    );
  }
}
