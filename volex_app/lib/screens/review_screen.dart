import 'package:flutter/material.dart';
import 'package:provider/provider.dart';

import '../core/theme.dart';
import '../models/payment.dart';
import '../models/shipment.dart';
import '../services/shipment_repository.dart';
import '../widgets/app_button.dart';
import '../widgets/app_text_field.dart';
import '../widgets/message_banner.dart';
import '../widgets/section_card.dart';

/// Customer rates the driver after delivery: stars, quick tags, comment.
class ReviewScreen extends StatefulWidget {
  const ReviewScreen({super.key, required this.shipment});

  final Shipment shipment;

  @override
  State<ReviewScreen> createState() => _ReviewScreenState();
}

class _ReviewScreenState extends State<ReviewScreen> {
  final _comment = TextEditingController();
  final Set<String> _tags = {};
  int _rating = 0;
  bool _saving = false;
  String? _error;

  static const _labels = ['', 'Poor', 'Fair', 'Good', 'Very good', 'Excellent'];

  @override
  void dispose() {
    _comment.dispose();
    super.dispose();
  }

  Future<void> _submit() async {
    if (_rating == 0) {
      setState(() => _error = 'Tap a star to rate your delivery.');
      return;
    }
    setState(() {
      _saving = true;
      _error = null;
    });
    try {
      await context.read<ShipmentRepository>().submitReview(
            widget.shipment.id,
            rating: _rating,
            comment: _comment.text.trim(),
            tags: _tags.toList(),
          );
      if (!mounted) return;
      ScaffoldMessenger.of(context).showSnackBar(
        const SnackBar(content: Text('Thanks for your feedback!')),
      );
      Navigator.of(context).pop();
    } on ShipmentException catch (e) {
      if (mounted) setState(() => _error = e.message);
    } catch (_) {
      if (mounted) setState(() => _error = 'Could not save. Try again.');
    } finally {
      if (mounted) setState(() => _saving = false);
    }
  }

  @override
  Widget build(BuildContext context) {
    final s = widget.shipment;
    return Scaffold(
      backgroundColor: VolexColors.soft,
      appBar: AppBar(
        title: const Text('Rate your delivery'),
        backgroundColor: Colors.white,
      ),
      bottomNavigationBar: Container(
        color: Colors.white,
        padding: const EdgeInsets.fromLTRB(20, 12, 20, 12),
        child: SafeArea(
          top: false,
          child: AppButton(
            label: 'Submit review',
            style: AppButtonStyle.accent,
            loading: _saving,
            onPressed: _submit,
          ),
        ),
      ),
      body: ListView(
        padding: const EdgeInsets.all(16),
        children: [
          if (_error != null) ...[
            MessageBanner(message: _error!, kind: BannerKind.error),
            const SizedBox(height: 12),
          ],
          SectionCard(
            child: Column(
              children: [
                CircleAvatar(
                  radius: 32,
                  backgroundColor: VolexColors.brand,
                  child: Text(
                    initialsOf(s.driverName ?? 'Driver'),
                    style: const TextStyle(
                      color: Colors.white,
                      fontSize: 20,
                      fontWeight: FontWeight.w800,
                    ),
                  ),
                ),
                const SizedBox(height: 10),
                Text(
                  'How was ${s.driverName ?? 'your driver'}?',
                  style: const TextStyle(
                    fontSize: 18,
                    fontWeight: FontWeight.w800,
                  ),
                ),
                Text(
                  '${s.code} · ${s.pickup.name} → ${s.dropoff.name}',
                  textAlign: TextAlign.center,
                  style: const TextStyle(fontSize: 12, color: VolexColors.mute),
                ),
                const SizedBox(height: 16),
                StarRating(
                  value: _rating,
                  size: 42,
                  onChanged: (v) => setState(() {
                    _rating = v;
                    _error = null;
                  }),
                ),
                const SizedBox(height: 6),
                Text(
                  _labels[_rating],
                  style: const TextStyle(
                    fontWeight: FontWeight.w700,
                    color: VolexColors.accent,
                  ),
                ),
              ],
            ),
          ),
          const SizedBox(height: 12),
          SectionCard(
            title: 'What went well?',
            child: Wrap(
              spacing: 8,
              runSpacing: 8,
              children: [
                for (final t in kReviewTags)
                  FilterChip(
                    label: Text(t),
                    selected: _tags.contains(t),
                    showCheckmark: false,
                    selectedColor: VolexColors.brand,
                    backgroundColor: Colors.white,
                    side: BorderSide(
                      color: _tags.contains(t)
                          ? VolexColors.brand
                          : VolexColors.line,
                    ),
                    labelStyle: TextStyle(
                      fontSize: 12,
                      fontWeight: FontWeight.w600,
                      color: _tags.contains(t) ? Colors.white : VolexColors.ink,
                    ),
                    onSelected: (on) => setState(() {
                      if (on) {
                        _tags.add(t);
                      } else {
                        _tags.remove(t);
                      }
                    }),
                  ),
              ],
            ),
          ),
          const SizedBox(height: 12),
          SectionCard(
            title: 'Feedback (optional)',
            child: AppTextField(
              label: 'Comment',
              hint: 'Tell us about your experience',
              controller: _comment,
              maxLines: 4,
              keyboardType: TextInputType.multiline,
              textInputAction: TextInputAction.newline,
            ),
          ),
        ],
      ),
    );
  }
}
