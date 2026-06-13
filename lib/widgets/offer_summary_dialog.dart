import 'package:flutter/material.dart';
import 'package:google_fonts/google_fonts.dart';
import 'package:flunexia_app/features/create_trip/data/models/offer_model.dart';

Future<bool?> showOfferSummaryDialog(
  BuildContext context, {
  required OfferModel offer,
  required String tripTitle,
  required String needType,
}) {
  return showDialog<bool>(
    context: context,
    builder: (context) => AlertDialog(
      title: Text(
        'Confirm acceptance',
        style: GoogleFonts.inter(fontWeight: FontWeight.w700),
      ),
      content: Column(
        mainAxisSize: MainAxisSize.min,
        crossAxisAlignment: CrossAxisAlignment.start,
        children: [
          Text('Trip: $tripTitle', style: GoogleFonts.inter(fontSize: 14)),
          const SizedBox(height: 8),
          Text('Service: $needType', style: GoogleFonts.inter(fontSize: 14)),
          const SizedBox(height: 8),
          Text(
            'Provider: ${offer.provider.name}',
            style: GoogleFonts.inter(fontSize: 14),
          ),
          const SizedBox(height: 8),
          Text(
            'Price: ${offer.currency} ${offer.price}',
            style: GoogleFonts.inter(
              fontSize: 14,
              fontWeight: FontWeight.w700,
            ),
          ),
          const SizedBox(height: 12),
          Text(
            offer.description,
            style: GoogleFonts.inter(
              fontSize: 13,
              color: const Color(0xFF858EA9),
            ),
          ),
        ],
      ),
      actions: [
        TextButton(
          onPressed: () => Navigator.of(context).pop(false),
          child: const Text('Cancel'),
        ),
        ElevatedButton(
          onPressed: () => Navigator.of(context).pop(true),
          child: const Text('Accept offer'),
        ),
      ],
    ),
  );
}
