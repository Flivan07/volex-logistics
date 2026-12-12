import 'package:flutter/material.dart';
import 'package:flutter/services.dart';
import 'package:provider/provider.dart';

import '../core/format.dart';
import '../core/theme.dart';
import '../models/payment.dart';
import '../models/shipment.dart';
import '../services/shipment_repository.dart';
import '../widgets/app_button.dart';
import '../widgets/app_text_field.dart';
import '../widgets/message_banner.dart';
import '../widgets/section_card.dart';
import 'receipt_screen.dart';

/// Checkout with a mock payment gateway (test mode – no real charge).
class PaymentScreen extends StatefulWidget {
  const PaymentScreen({super.key, required this.shipment});

  final Shipment shipment;

  @override
  State<PaymentScreen> createState() => _PaymentScreenState();
}

class _PaymentScreenState extends State<PaymentScreen> {
  final _formKey = GlobalKey<FormState>();
  final _cardNumber = TextEditingController();
  final _expiry = TextEditingController();
  final _cvv = TextEditingController();
  final _name = TextEditingController();

  PaymentMethod _method = PaymentMethod.card;
  bool _paying = false;
  String? _error;

  /// Demo wallet balance.
  static const _walletBalance = 25.0;

  @override
  void dispose() {
    _cardNumber.dispose();
    _expiry.dispose();
    _cvv.dispose();
    _name.dispose();
    super.dispose();
  }

  void _useTestCard() {
    setState(() {
      _cardNumber.text = '4242 4242 4242 4242';
      final next = DateTime.now().add(const Duration(days: 400));
      _expiry.text =
          '${next.month.toString().padLeft(2, '0')}/${(next.year % 100).toString().padLeft(2, '0')}';
      _cvv.text = '123';
      _name.text = widget.shipment.customerName;
    });
  }

  String? _validateCard(String? v) {
    final digits = (v ?? '').replaceAll(' ', '');
    if (digits.length != 16 || int.tryParse(digits) == null) {
      return 'Enter the 16-digit card number';
    }
    return null;
  }

  String? _validateExpiry(String? v) {
    final m = RegExp(r'^(\d{2})/(\d{2})$').firstMatch((v ?? '').trim());
    if (m == null) return 'Use MM/YY';
    final month = int.parse(m.group(1)!);
    final year = 2000 + int.parse(m.group(2)!);
    if (month < 1 || month > 12) return 'Invalid month';
    final now = DateTime.now();
    if (year < now.year || (year == now.year && month < now.month)) {
      return 'Card has expired';
    }
    return null;
  }

  Future<void> _pay() async {
    final total = widget.shipment.fare.total;
    if (_method == PaymentMethod.card && !_formKey.currentState!.validate()) {
      return;
    }
    if (_method == PaymentMethod.wallet && total > _walletBalance) {
      setState(() => _error = 'Not enough wallet balance. Choose another method.');
      return;
    }
    FocusScope.of(context).unfocus();
    setState(() {
      _paying = true;
      _error = null;
    });
    try {
      final updated = await context
          .read<ShipmentRepository>()
          .pay(widget.shipment.id, _method);
      if (!mounted) return;
      Navigator.of(context).pushReplacement(
        MaterialPageRoute<void>(
          builder: (_) => ReceiptScreen(shipment: updated, justPaid: true),
        ),
      );
    } on ShipmentException catch (e) {
      if (mounted) setState(() => _error = e.message);
    } catch (_) {
      if (mounted) setState(() => _error = 'Payment failed. Please try again.');
    } finally {
      if (mounted) setState(() => _paying = false);
    }
  }

  @override
  Widget build(BuildContext context) {
    final s = widget.shipment;
    final fare = s.fare;

    return Scaffold(
      backgroundColor: VolexColors.soft,
      appBar: AppBar(title: const Text('Payment'), backgroundColor: Colors.white),
      bottomNavigationBar: Container(
        color: Colors.white,
        padding: const EdgeInsets.fromLTRB(20, 12, 20, 12),
        child: SafeArea(
          top: false,
          child: AppButton(
            label: _method == PaymentMethod.cash
                ? 'Confirm cash on delivery'
                : 'Pay ${formatOmr(fare.total)}',
            style: AppButtonStyle.accent,
            loading: _paying,
            onPressed: _pay,
          ),
        ),
      ),
      body: ListView(
        padding: const EdgeInsets.all(16),
        children: [
          const MessageBanner(
            kind: BannerKind.info,
            message: 'Test mode – no real money is charged.',
          ),
          const SizedBox(height: 12),
          if (_error != null) ...[
            MessageBanner(message: _error!, kind: BannerKind.error),
            const SizedBox(height: 12),
          ],
          SectionCard(
            title: 'Order summary',
            trailing: Text(
              s.code,
              style: const TextStyle(fontSize: 12, color: VolexColors.mute),
            ),
            child: Column(
              children: [
                InfoRow('Route', '${s.pickup.name} → ${s.dropoff.name}'),
                InfoRow('Vehicle', '${s.vehicle.label} · ${formatKm(s.distanceKm)}'),
                const Divider(height: 20),
                InfoRow('Base fare', formatOmr(fare.baseFare)),
                InfoRow('Distance charge', formatOmr(fare.distanceCharge)),
                InfoRow('VAT (5%)', formatOmr(fare.vat)),
                const Divider(height: 20),
                InfoRow('Total', formatOmr(fare.total), bold: true),
              ],
            ),
          ),
          const SizedBox(height: 12),
          SectionCard(
            title: 'Payment method',
            child: Column(
              children: [
                for (final m in PaymentMethod.values)
                  _MethodTile(
                    method: m,
                    selected: _method == m,
                    subtitle: switch (m) {
                      PaymentMethod.card => 'Visa, Mastercard',
                      PaymentMethod.wallet =>
                        'Balance ${formatOmr(_walletBalance)}',
                      PaymentMethod.cash => 'Pay the driver at drop-off',
                    },
                    onTap: () => setState(() {
                      _method = m;
                      _error = null;
                    }),
                  ),
              ],
            ),
          ),
          if (_method == PaymentMethod.card) ...[
            const SizedBox(height: 12),
            SectionCard(
              title: 'Card details',
              trailing: TextButton(
                onPressed: _useTestCard,
                child: const Text('Use test card'),
              ),
              child: Form(
                key: _formKey,
                child: Column(
                  children: [
                    AppTextField(
                      label: 'Card number',
                      hint: '4242 4242 4242 4242',
                      controller: _cardNumber,
                      keyboardType: TextInputType.number,
                      validator: _validateCard,
                      inputFormatters: [
                        FilteringTextInputFormatter.allow(RegExp(r'[0-9 ]')),
                        LengthLimitingTextInputFormatter(19),
                      ],
                    ),
                    const SizedBox(height: 12),
                    Row(
                      crossAxisAlignment: CrossAxisAlignment.start,
                      children: [
                        Expanded(
                          child: AppTextField(
                            label: 'Expiry',
                            hint: 'MM/YY',
                            controller: _expiry,
                            keyboardType: TextInputType.datetime,
                            validator: _validateExpiry,
                            inputFormatters: [
                              LengthLimitingTextInputFormatter(5),
                            ],
                          ),
                        ),
                        const SizedBox(width: 12),
                        Expanded(
                          child: AppTextField(
                            label: 'CVV',
                            hint: '123',
                            controller: _cvv,
                            keyboardType: TextInputType.number,
                            isPassword: true,
                            validator: (v) => RegExp(r'^\d{3,4}$')
                                    .hasMatch((v ?? '').trim())
                                ? null
                                : '3–4 digits',
                            inputFormatters: [
                              FilteringTextInputFormatter.digitsOnly,
                              LengthLimitingTextInputFormatter(4),
                            ],
                          ),
                        ),
                      ],
                    ),
                    const SizedBox(height: 12),
                    AppTextField(
                      label: 'Name on card',
                      hint: 'Full name',
                      controller: _name,
                      textInputAction: TextInputAction.done,
                      validator: (v) => (v ?? '').trim().isEmpty
                          ? 'Name on card is required'
                          : null,
                    ),
                  ],
                ),
              ),
            ),
          ],
          const SizedBox(height: 12),
          const Row(
            mainAxisAlignment: MainAxisAlignment.center,
            children: [
              Icon(Icons.lock_outline_rounded, size: 14, color: VolexColors.mute),
              SizedBox(width: 6),
              Text(
                'Secured checkout · card details are never stored',
                style: TextStyle(fontSize: 11, color: VolexColors.mute),
              ),
            ],
          ),
        ],
      ),
    );
  }
}

class _MethodTile extends StatelessWidget {
  const _MethodTile({
    required this.method,
    required this.selected,
    required this.subtitle,
    required this.onTap,
  });

  final PaymentMethod method;
  final bool selected;
  final String subtitle;
  final VoidCallback onTap;

  @override
  Widget build(BuildContext context) {
    return Padding(
      padding: const EdgeInsets.only(bottom: 8),
      child: InkWell(
        onTap: onTap,
        borderRadius: BorderRadius.circular(12),
        child: Container(
          padding: const EdgeInsets.all(12),
          decoration: BoxDecoration(
            borderRadius: BorderRadius.circular(12),
            color: selected ? VolexColors.accentSoft : Colors.white,
            border: Border.all(
              color: selected ? VolexColors.accent : VolexColors.line,
              width: selected ? 1.6 : 1,
            ),
          ),
          child: Row(
            children: [
              Icon(method.icon,
                  color: selected ? VolexColors.accent : VolexColors.ink),
              const SizedBox(width: 12),
              Expanded(
                child: Column(
                  crossAxisAlignment: CrossAxisAlignment.start,
                  children: [
                    Text(
                      method.label,
                      style: const TextStyle(
                        fontWeight: FontWeight.w700,
                        fontSize: 14,
                      ),
                    ),
                    Text(
                      subtitle,
                      style: const TextStyle(
                        fontSize: 12,
                        color: VolexColors.mute,
                      ),
                    ),
                  ],
                ),
              ),
              Icon(
                selected
                    ? Icons.radio_button_checked_rounded
                    : Icons.radio_button_off_rounded,
                color: selected ? VolexColors.accent : VolexColors.hint,
              ),
            ],
          ),
        ),
      ),
    );
  }
}
