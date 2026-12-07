import 'dart:async';
import 'dart:convert';

import 'package:flutter/material.dart';
import 'package:flutter_riverpod/flutter_riverpod.dart';
import 'package:razorpay_flutter/razorpay_flutter.dart';

import '../../shared/widgets/feedback.dart';
import '../config/app_config.dart';
import '../network/api.dart';
import '../network/api_client.dart';
import '../session/session.dart';
import '../theme/tokens.dart';

/// Port of the payment sequence used by RN Checkout / AMC / Wallet / ServicePrice:
/// generate-razorpay-order-id → Razorpay checkout → verify-payment-status → verify-order-status.
/// Returns the verify-order-status body (what RN passed to the *Status screens as `postParams`),
/// or null when the payment did not go through (the matching dialog has already been shown).
Future<Map<String, dynamic>?> payWithRazorpay(BuildContext context, WidgetRef ref, Map<String, Object?> orderParams, {String name = 'FixPapa Customer Order'}) async {
  final api = ref.read(apiProvider);
  final user = ref.read(sessionProvider);
  ApiResponse gen;
  try {
    gen = await api.generateRazorpayOrderID(orderParams);
  } on ApiException catch (e) {
    if (context.mounted) showAlert(context, title: 'Payment error', message: e.message);
    return null;
  }
  if (!gen.ok) {
    if (context.mounted) showAlert(context, title: 'Payment error', message: gen.message);
    return null;
  }
  final d = gen.map;
  final orderId = '${d['razorpayOrderID'] ?? ''}';

  final completer = Completer<Object>();
  final rz = Razorpay();
  rz.on(Razorpay.EVENT_PAYMENT_SUCCESS, (PaymentSuccessResponse r) => completer.complete(r));
  rz.on(Razorpay.EVENT_PAYMENT_ERROR, (PaymentFailureResponse r) => completer.complete(r));
  rz.on(Razorpay.EVENT_EXTERNAL_WALLET, (ExternalWalletResponse r) {});
  final firm = (user?.firmName ?? '').isNotEmpty ? ' (${user!.firmName})' : '';
  rz.open({
    'key': AppConfig.razorpayKey,
    'name': name,
    'order_id': orderId,
    'amount': d['totalPayableAmount'],
    'currency': d['currency'],
    'description': '${user?.fullName ?? ''}$firm',
    'prefill': {'email': user?.email ?? '', 'contact': user?.mobile ?? '', 'name': user?.fullName ?? ''},
    'theme': {'color': '#${(AppColors.orange.toARGB32() & 0xFFFFFF).toRadixString(16).padLeft(6, '0')}'},
  });
  final result = await completer.future;
  rz.clear();

  if (result is PaymentFailureResponse) {
    var msg = result.message ?? 'Payment not processed';
    try {
      final parsed = jsonDecode(msg);
      if (parsed is Map && parsed['error'] is Map) msg = '${parsed['error']['description'] ?? msg}';
    } catch (_) {}
    if (context.mounted) showAlert(context, title: 'Payment not processed', message: msg);
    return null;
  }
  final ok = result as PaymentSuccessResponse;
  final payId = ok.paymentId ?? '';
  final sig = ok.signature ?? '';
  try {
    final st = await api.verifyPaymentStatus(razorpayOrderID: orderId, razorpayPaymentID: payId);
    final ps = '${st.map['paymentStatus'] ?? ''}';
    if (ps != 'success' && ps != 'pending') {
      if (context.mounted) showAlert(context, title: 'Payment failed', message: 'Payment not processed');
      return null;
    }
  } on ApiException catch (e) {
    if (context.mounted) showAlert(context, title: 'Payment error', message: e.message);
    return null;
  }
  try {
    final order = await api.verifyOrderStatus(razorpayOrderID: orderId, razorpayPaymentID: payId, razorpaySignature: sig);
    return order.raw;
  } on ApiException catch (e) {
    if (context.mounted) showAlert(context, title: 'Payment failed', message: e.message);
    return null;
  }
}
