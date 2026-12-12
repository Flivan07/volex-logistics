import 'package:flutter/material.dart';

enum PaymentStatus {
  unpaid('unpaid', 'Unpaid'),
  paid('paid', 'Paid');

  const PaymentStatus(this.value, this.label);
  final String value;
  final String label;

  static PaymentStatus fromValue(String? v) =>
      v == 'paid' ? PaymentStatus.paid : PaymentStatus.unpaid;
}

/// Payment options on the checkout screen. Card runs through a mock
/// gateway in test mode – no real money moves.
enum PaymentMethod {
  card('card', 'Debit / credit card', Icons.credit_card_rounded),
  wallet('wallet', 'Volex Wallet', Icons.account_balance_wallet_outlined),
  cash('cash', 'Cash on delivery', Icons.payments_outlined);

  const PaymentMethod(this.value, this.label, this.icon);
  final String value;
  final String label;
  final IconData icon;

  static PaymentMethod? fromValue(String? v) {
    for (final m in PaymentMethod.values) {
      if (m.value == v) return m;
    }
    return null;
  }
}

/// Quick tags on the review screen.
const kReviewTags = <String>[
  'On time',
  'Careful handling',
  'Friendly driver',
  'Good communication',
  'Clean vehicle',
];
