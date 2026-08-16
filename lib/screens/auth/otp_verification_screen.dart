import 'dart:async';

import 'package:flutter/material.dart';
import 'package:flutter_riverpod/flutter_riverpod.dart';
import 'package:go_router/go_router.dart';

import '../../core/errors/app_exception.dart';
import '../../core/router/app_router.dart';
import '../../core/theme/app_colors.dart';
import '../../state/auth/auth_state.dart';
import '../../state/providers.dart';
import '../../utils/validators.dart';
import '../../widgets/common/app_text_field.dart';
import '../../widgets/common/primary_button.dart';

class OtpVerificationArgs {
  const OtpVerificationArgs({required this.email, this.isSignup = false});

  final String email;
  final bool isSignup;
}

/// Verifies the 6-digit OTP sent to an email. Used both for signup email
/// confirmation and passwordless login.
class OtpVerificationScreen extends ConsumerStatefulWidget {
  const OtpVerificationScreen({super.key, this.args});

  final OtpVerificationArgs? args;

  @override
  ConsumerState<OtpVerificationScreen> createState() =>
      _OtpVerificationScreenState();
}

class _OtpVerificationScreenState extends ConsumerState<OtpVerificationScreen> {
  final _formKey = GlobalKey<FormState>();
  final _otpController = TextEditingController();
  Timer? _resendTimer;
  int _secondsRemaining = 0;

  OtpVerificationArgs? get _args => widget.args;

  @override
  void initState() {
    super.initState();
    if (_args != null) _startResendCountdown();
  }

  @override
  void dispose() {
    _otpController.dispose();
    _resendTimer?.cancel();
    super.dispose();
  }

  void _startResendCountdown() {
    _resendTimer?.cancel();
    setState(() => _secondsRemaining = 30);
    _resendTimer = Timer.periodic(const Duration(seconds: 1), (timer) {
      if (!mounted) {
        timer.cancel();
        return;
      }
      setState(() {
        if (_secondsRemaining <= 1) {
          timer.cancel();
          _secondsRemaining = 0;
        } else {
          _secondsRemaining--;
        }
      });
    });
  }

  void _showError(Object error) {
    ScaffoldMessenger.of(context)
      ..hideCurrentSnackBar()
      ..showSnackBar(SnackBar(content: Text(AppException.friendly(error))));
  }

  Future<void> _goNext() async {
    final granted =
        await ref.read(locationServiceProvider).isPermissionGranted();
    if (!mounted) return;
    final auth = ref.read(authControllerProvider).valueOrNull;
    if (granted && auth is AuthAuthenticated) {
      context.go(auth.user.role.homeRoute);
    } else {
      context.go(AppRoutes.locationPermission);
    }
  }

  Future<void> _verify() async {
    if (!_formKey.currentState!.validate()) return;
    final email = _args?.email;
    if (email == null) {
      _showError('Missing verification details. Please start again.');
      return;
    }

    final ok = await ref
        .read(authControllerProvider.notifier)
        .verifyEmailOtp(email: email, token: _otpController.text.trim());
    if (!mounted) return;

    final asyncState = ref.read(authControllerProvider);
    if (asyncState.hasError) {
      _showError(asyncState.error!);
      return;
    }
    if (ok) await _goNext();
  }

  Future<void> _resend() async {
    final email = _args?.email;
    if (email == null || _secondsRemaining > 0) return;
    try {
      await ref.read(authControllerProvider.notifier).sendEmailOtp(email);
      if (!mounted) return;
      _startResendCountdown();
      ScaffoldMessenger.of(context)
        ..hideCurrentSnackBar()
        ..showSnackBar(const SnackBar(content: Text('A new OTP has been sent.')));
    } on Exception catch (e) {
      if (!mounted) return;
      _showError(e);
    }
  }

  @override
  Widget build(BuildContext context) {
    final isLoading = ref.watch(authControllerProvider).isLoading;
    final canResend = _secondsRemaining == 0;

    return Scaffold(
      backgroundColor: Colors.white,
      appBar: AppBar(
        backgroundColor: Colors.white,
        title: const Text('Verify email'),
      ),
      body: SafeArea(
        child: SingleChildScrollView(
          padding: const EdgeInsets.symmetric(horizontal: 24, vertical: 24),
          child: Form(
            key: _formKey,
            child: Column(
              crossAxisAlignment: CrossAxisAlignment.stretch,
              children: [
                const Icon(Icons.mark_email_read_outlined,
                    size: 64, color: AppColors.primary),
                const SizedBox(height: 16),
                const Text(
                  'Enter the 6-digit code',
                  textAlign: TextAlign.center,
                  style: TextStyle(fontSize: 22, fontWeight: FontWeight.w800),
                ),
                const SizedBox(height: 8),
                Text(
                  _args == null
                      ? 'We sent a verification code to your email.'
                      : 'We sent a verification code to ${_args!.email}.',
                  textAlign: TextAlign.center,
                  style: const TextStyle(color: Color(0xFF6B7280)),
                ),
                const SizedBox(height: 24),
                AppTextField(
                  controller: _otpController,
                  label: 'OTP',
                  hint: '123456',
                  icon: Icons.pin_outlined,
                  keyboardType: TextInputType.number,
                  textInputAction: TextInputAction.done,
                  validator: Validators.otp,
                  onFieldSubmitted: (_) => _verify(),
                ),
                const SizedBox(height: 24),
                PrimaryButton(
                  label: 'Verify',
                  loading: isLoading,
                  onPressed: _verify,
                ),
                const SizedBox(height: 16),
                Row(
                  mainAxisAlignment: MainAxisAlignment.center,
                  children: [
                    const Text("Didn't receive it?",
                        style: TextStyle(color: Color(0xFF6B7280))),
                    TextButton(
                      onPressed: canResend ? _resend : null,
                      child: Text(
                        canResend
                            ? 'Resend OTP'
                            : 'Resend in ${_secondsRemaining}s',
                      ),
                    ),
                  ],
                ),
              ],
            ),
          ),
        ),
      ),
    );
  }
}
