import 'dart:async';

import 'package:flutter/foundation.dart' show kIsWeb;
import 'package:razorpay_flutter/razorpay_flutter.dart';

import 'package:web/web.dart' as web;
import 'dart:js_interop' as js;
import 'dart:js_interop_unsafe' as js_u;

import '../core/config/env_config.dart';

/// Outcome of a Razorpay checkout session.
class RazorpayResult {
  const RazorpayResult({
    required this.success,
    this.paymentId,
    this.orderId,
    this.signature,
    this.errorCode,
    this.errorMessage,
  });

  final bool success;
  final String? paymentId;
  final String? orderId;
  final String? signature;
  final String? errorCode;
  final String? errorMessage;
}

/// Thin wrapper over the official razorpay_flutter SDK.
///
/// Checkout only works when `RAZORPAY_KEY_ID` is configured at build time.
class RazorpayService {
  RazorpayService();

  Razorpay? _razorpay;

  bool get isConfigured => EnvConfig.razorpayKeyId.isNotEmpty;

  /// Opens the Razorpay checkout for a server-created order.
  Future<RazorpayResult> openCheckout({
    required String orderId,
    required int amountInPaise,
    required String orderNumber,
    String? customerName,
    String? customerEmail,
    String? customerPhone,
  }) async {
    if (kIsWeb) {
      return _openWebCheckout(
        orderId: orderId,
        amountInPaise: amountInPaise,
        orderNumber: orderNumber,
        customerName: customerName,
        customerEmail: customerEmail,
        customerPhone: customerPhone,
      );
    }

    final razorpay = _razorpay ??= Razorpay();
    final completer = Completer<RazorpayResult>();

    void onSuccess(PaymentSuccessResponse response) {
      completer.complete(RazorpayResult(
        success: true,
        paymentId: response.paymentId,
        orderId: response.orderId,
        signature: response.signature,
      ));
    }

    void onError(PaymentFailureResponse response) {
      completer.complete(RazorpayResult(
        success: false,
        errorCode: response.code?.toString(),
        errorMessage: response.message,
      ));
    }

    void onExternal(ExternalWalletResponse response) {
      completer.complete(RazorpayResult(
        success: false,
        errorCode: 'EXTERNAL_WALLET',
        errorMessage: response.walletName,
      ));
    }

    razorpay.on(Razorpay.EVENT_PAYMENT_SUCCESS, onSuccess);
    razorpay.on(Razorpay.EVENT_PAYMENT_ERROR, onError);
    razorpay.on(Razorpay.EVENT_EXTERNAL_WALLET, onExternal);

    try {
      razorpay.open({
        'key': EnvConfig.razorpayKeyId,
        'order_id': orderId,
        'amount': amountInPaise,
        'currency': 'INR',
        'name': 'HomeFood',
        'description': 'Order $orderNumber',
        'prefill': {
          'name': customerName ?? '',
          'email': customerEmail ?? '',
          'contact': customerPhone ?? '',
        },
        'theme': {'color': '#FF5A1F'},
      });
    } on Exception catch (error) {
      completer.complete(RazorpayResult(
        success: false,
        errorMessage: error.toString(),
      ));
    }

    return completer.future;
  }

  void dispose() {
    _razorpay?.clear();
    _razorpay = null;
  }

  // ---------------------------------------------------------------------------
  // Web checkout: `razorpay_flutter` only ships native (Android/iOS) plugins,
  // so on web we drive Razorpay's own JS checkout (checkout.js) directly.
  // ---------------------------------------------------------------------------

  Future<RazorpayResult> _openWebCheckout({
    required String orderId,
    required int amountInPaise,
    required String orderNumber,
    String? customerName,
    String? customerEmail,
    String? customerPhone,
  }) async {
    final completer = Completer<RazorpayResult>();
    try {
      await _ensureRazorpayCheckoutLoaded();

      final options = js.JSObject();
      options.setProperty('key'.toJS, EnvConfig.razorpayKeyId.toJS);
      options.setProperty('order_id'.toJS, orderId.toJS);
      options.setProperty('amount'.toJS, amountInPaise.toJS);
      options.setProperty('currency'.toJS, 'INR'.toJS);
      options.setProperty('name'.toJS, 'HomeFood'.toJS);
      options.setProperty('description'.toJS, 'Order $orderNumber'.toJS);

      final prefill = js.JSObject();
      prefill.setProperty('name'.toJS, (customerName ?? '').toJS);
      prefill.setProperty('email'.toJS, (customerEmail ?? '').toJS);
      prefill.setProperty('contact'.toJS, (customerPhone ?? '').toJS);
      options.setProperty('prefill'.toJS, prefill);

      final theme = js.JSObject();
      theme.setProperty('color'.toJS, '#FF5A1F'.toJS);
      options.setProperty('theme'.toJS, theme);

      final modal = js.JSObject();
      modal.setProperty(
        'ondismiss'.toJS,
        (() {
          if (!completer.isCompleted) {
            completer.complete(RazorpayResult(
              success: false,
              errorMessage: 'Payment window was closed',
            ));
          }
        }).toJS,
      );
      options.setProperty('modal'.toJS, modal);

      // Modern checkout.js uses `new Razorpay(options)` where `handler` fires
      // with the payment response; the old `RazorpayCheckout.open` global no
      // longer exists.
      options.setProperty('handler'.toJS, ((js.JSObject response) {
            completer.complete(RazorpayResult(
              success: true,
              paymentId: _stringProp(response, 'razorpay_payment_id'),
              orderId: _stringProp(response, 'razorpay_order_id'),
              signature: _stringProp(response, 'razorpay_signature'),
            ));
          }).toJS);

      final rzp = _razorpayConstructor.callAsConstructor<js.JSObject>(options);
      rzp.callMethod(
        'on'.toJS,
        'payment.failed'.toJS,
        ((js.JSObject response) {
          final error = response.getProperty('error'.toJS) as js.JSObject?;
          if (!completer.isCompleted) {
            completer.complete(RazorpayResult(
              success: false,
              errorCode:
                  _stringProp(error, 'code') ?? _stringProp(response, 'code'),
              errorMessage: _stringProp(error, 'description') ??
                  _stringProp(response, 'description'),
            ));
          }
        }).toJS,
      );
      rzp.callMethod('open'.toJS);
    } on Exception catch (error) {
      if (!completer.isCompleted) {
        completer.complete(RazorpayResult(
          success: false,
          errorMessage: error.toString(),
        ));
      }
    }

    return completer.future;
  }

  /// Loads `https://checkout.razorpay.com/v1/checkout.js` once, waiting until
  /// the global `Razorpay` constructor is available.
  Future<void> _ensureRazorpayCheckoutLoaded() async {
    if (_globalThis.has('Razorpay')) return;

    final script = web.document.createElement('script') as web.HTMLScriptElement;
    script.src = 'https://checkout.razorpay.com/v1/checkout.js';
    script.async = true;
    final parent = web.document.head ?? web.document.body;
    parent?.appendChild(script);

    final deadline = DateTime.now().add(const Duration(seconds: 12));
    while (!_globalThis.has('Razorpay')) {
      if (DateTime.now().isAfter(deadline)) {
        throw Exception('Razorpay checkout failed to load');
      }
      await Future<void>.delayed(const Duration(milliseconds: 100));
    }
  }

  static String? _stringProp(js.JSObject? object, String name) {
    if (object == null) return null;
    return (object.getProperty(name.toJS) as js.JSString?)?.toDart;
  }

  static js.JSObject get _globalThis => web.window as js.JSObject;

  static js.JSFunction get _razorpayConstructor =>
      _globalThis['Razorpay'] as js.JSFunction;
}

