import 'package:flutter/material.dart';
import 'package:google_fonts/google_fonts.dart';
import 'package:flunexia_app/features/create_trip/data/models/offer_model.dart';
import 'package:flunexia_app/features/create_trip/data/offer_repository.dart';
import 'package:flunexia_app/features/create_trip/data/trip_repository.dart';

class SubmitProposalScreen extends StatefulWidget {
  const SubmitProposalScreen({
    super.key,
    required this.requestId,
    this.tripTitle,
    this.needType,
    this.existingOffer,
  });

  final String requestId;
  final String? tripTitle;
  final String? needType;
  final OfferModel? existingOffer;

  bool get isEditing => existingOffer != null;

  @override
  State<SubmitProposalScreen> createState() => _SubmitProposalScreenState();
}

class _SubmitProposalScreenState extends State<SubmitProposalScreen> {
  final _offerRepository = OfferRepository();
  final _descriptionController = TextEditingController();
  final _priceController = TextEditingController();
  bool _isSubmitting = false;

  @override
  void initState() {
    super.initState();
    final offer = widget.existingOffer;
    if (offer != null) {
      _descriptionController.text = offer.description;
      _priceController.text = offer.price.toString();
    }
  }

  @override
  void dispose() {
    _descriptionController.dispose();
    _priceController.dispose();
    super.dispose();
  }

  Future<void> _submit() async {
    if (_isSubmitting) return;

    final description = _descriptionController.text.trim();
    final priceText = _priceController.text.trim();
    if (description.isEmpty) {
      _showMessage('Description is required.');
      return;
    }
    final price = num.tryParse(priceText.replaceAll(',', '.'));
    if (price == null || price < 0) {
      _showMessage('Enter a valid price.');
      return;
    }

    setState(() => _isSubmitting = true);
    try {
      if (widget.isEditing) {
        await _offerRepository.updateOffer(
          offerId: widget.existingOffer!.id,
          description: description,
          price: price,
          currency: widget.existingOffer!.currency,
        );
        if (!mounted) return;
        _showMessage('Proposal updated successfully.');
      } else {
        await _offerRepository.createOffer(
          requestId: widget.requestId,
          description: description,
          price: price,
        );
        if (!mounted) return;
        _showMessage('Proposal submitted successfully.');
      }
      if (!mounted) return;
      Navigator.of(context).pop(true);
    } on TripException catch (error) {
      if (!mounted) return;
      _showMessage(error.message);
    } catch (_) {
      if (!mounted) return;
      _showMessage(
        widget.isEditing
            ? 'Failed to update proposal.'
            : 'Failed to submit proposal.',
      );
    } finally {
      if (mounted) setState(() => _isSubmitting = false);
    }
  }

  void _showMessage(String message) {
    ScaffoldMessenger.of(context).showSnackBar(
      SnackBar(content: Text(message)),
    );
  }

  @override
  Widget build(BuildContext context) {
    return Scaffold(
      backgroundColor: const Color(0xFFF8F9FE),
      appBar: AppBar(
        title: Text(
          widget.isEditing ? 'Edit Proposal' : 'Submit Proposal',
          style: GoogleFonts.inter(fontWeight: FontWeight.w700),
        ),
      ),
      body: SingleChildScrollView(
        padding: const EdgeInsets.all(20),
        child: Column(
          crossAxisAlignment: CrossAxisAlignment.start,
          children: [
            if (widget.tripTitle != null) ...[
              Text(
                widget.tripTitle!,
                style: GoogleFonts.inter(
                  fontSize: 18,
                  fontWeight: FontWeight.w700,
                ),
              ),
              const SizedBox(height: 4),
            ],
            if (widget.needType != null)
              Text(
                widget.needType!,
                style: GoogleFonts.inter(color: const Color(0xFF858EA9)),
              ),
            const SizedBox(height: 24),
            Text('Description', style: GoogleFonts.inter(fontWeight: FontWeight.w600)),
            const SizedBox(height: 8),
            TextField(
              controller: _descriptionController,
              maxLines: 5,
              decoration: const InputDecoration(
                hintText: 'Describe your offer…',
                border: OutlineInputBorder(),
              ),
            ),
            const SizedBox(height: 16),
            Text('Price (EUR)', style: GoogleFonts.inter(fontWeight: FontWeight.w600)),
            const SizedBox(height: 8),
            TextField(
              controller: _priceController,
              keyboardType: const TextInputType.numberWithOptions(decimal: true),
              decoration: const InputDecoration(
                hintText: '0.00',
                border: OutlineInputBorder(),
              ),
            ),
            const SizedBox(height: 24),
            SizedBox(
              width: double.infinity,
              height: 48,
              child: ElevatedButton(
                onPressed: _isSubmitting ? null : _submit,
                child: _isSubmitting
                    ? const SizedBox(
                        width: 20,
                        height: 20,
                        child: CircularProgressIndicator(strokeWidth: 2),
                      )
                    : Text(widget.isEditing ? 'Save Changes' : 'Submit'),
              ),
            ),
          ],
        ),
      ),
    );
  }
}
