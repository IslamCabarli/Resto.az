import 'dart:async';

import 'package:flutter/services.dart';
import 'package:flutter_riverpod/flutter_riverpod.dart';
import 'package:go_router/go_router.dart';
import 'package:material_ui/material_ui.dart';
import 'package:resto_core/resto_core.dart';

import '../../../core/l10n/generated/app_localizations.dart';
import '../../../core/l10n/error_message.dart';

class OtpScreen extends ConsumerStatefulWidget {
  const OtpScreen({super.key});
  @override
  ConsumerState<OtpScreen> createState() => _OtpScreenState();
}

class _OtpScreenState extends ConsumerState<OtpScreen>
    with WidgetsBindingObserver {
  final _form = GlobalKey<FormState>();
  final _code = TextEditingController();
  Timer? _timer;
  bool _busy = false;
  String? _error;
  @override
  void initState() {
    super.initState();
    WidgetsBinding.instance.addObserver(this);
    _timer = Timer.periodic(const Duration(seconds: 1), (_) {
      if (mounted) setState(() {});
    });
  }

  @override
  void didChangeAppLifecycleState(AppLifecycleState state) {
    if (state == AppLifecycleState.resumed && mounted) setState(() {});
  }

  @override
  void dispose() {
    _timer?.cancel();
    _code.dispose();
    WidgetsBinding.instance.removeObserver(this);
    super.dispose();
  }

  Future<void> _verify() async {
    if (_busy || !_form.currentState!.validate()) return;
    FocusScope.of(context).unfocus();
    setState(() {
      _busy = true;
      _error = null;
    });
    try {
      final route = ModalRoute.of(context);
      await ref
          .read(otpProvider.notifier)
          .verify(
            _code.text,
            isCurrent: () => mounted && route?.isCurrent == true,
          );
      if (mounted && route?.isCurrent == true) {
        context.goNamed(
          GoRouterState.of(context).extra == 'checkout'
              ? 'checkout'
              : 'profile',
        );
      }
    } catch (error) {
      if (mounted) {
        setState(
          () => _error = errorMessage(AppLocalizations.of(context), error),
        );
      }
    } finally {
      if (mounted) setState(() => _busy = false);
    }
  }

  Future<void> _resend(String phone) async {
    if (_busy) return;
    setState(() {
      _busy = true;
      _error = null;
    });
    try {
      await ref.read(otpProvider.notifier).request(phone);
      if (mounted) _code.clear();
    } catch (error) {
      if (mounted) {
        setState(
          () => _error = errorMessage(AppLocalizations.of(context), error),
        );
      }
    } finally {
      if (mounted) setState(() => _busy = false);
    }
  }

  @override
  Widget build(BuildContext context) {
    final l = AppLocalizations.of(context);
    final challenge = ref.watch(otpProvider);
    void phone() => context.goNamed(
      'phone',
      extra: GoRouterState.of(context).extra == 'checkout' ? 'checkout' : null,
    );
    if (challenge == null) {
      return Scaffold(
        appBar: AppBar(title: Text(l.verifyCode)),
        body: Center(
          child: TextButton(onPressed: phone, child: Text(l.signIn)),
        ),
      );
    }
    final seconds = challenge.remaining(ref.read(clockProvider)());
    return Scaffold(
      appBar: AppBar(title: Text(l.verifyCode)),
      body: SafeArea(
        child: Form(
          key: _form,
          child: ListView(
            padding: const EdgeInsets.all(24),
            children: [
              const SizedBox(height: 24),
              Text(
                l.otpTitle,
                style: Theme.of(context).textTheme.headlineMedium,
              ),
              const SizedBox(height: 12),
              Text(l.codeSentTo(challenge.phone)),
              const SizedBox(height: 32),
              TextFormField(
                key: const Key('otpInput'),
                controller: _code,
                enabled: !_busy,
                keyboardType: TextInputType.number,
                textInputAction: TextInputAction.done,
                autofillHints: const [AutofillHints.oneTimeCode],
                inputFormatters: [
                  FilteringTextInputFormatter.digitsOnly,
                  LengthLimitingTextInputFormatter(6),
                ],
                decoration: InputDecoration(labelText: l.codeLabel),
                validator: (value) =>
                    validOtp(value ?? '') ? null : l.codeInvalid,
                onFieldSubmitted: (_) => _verify(),
              ),
              const SizedBox(height: 20),
              if (_error != null)
                Padding(
                  padding: const EdgeInsets.only(bottom: 16),
                  child: Text(
                    _error!,
                    style: TextStyle(
                      color: Theme.of(context).colorScheme.error,
                    ),
                  ),
                ),
              FilledButton(
                key: const Key('verifyOtp'),
                onPressed: _busy ? null : _verify,
                child: Text(_busy ? l.pleaseWait : l.verifyCode),
              ),
              const SizedBox(height: 12),
              TextButton(
                key: const Key('resendOtp'),
                onPressed: _busy || seconds > 0
                    ? null
                    : () => _resend(challenge.phone),
                child: Text(seconds > 0 ? l.resendIn(seconds) : l.resendCode),
              ),
              TextButton(
                onPressed: _busy ? null : phone,
                child: Text(l.changePhone),
              ),
            ],
          ),
        ),
      ),
    );
  }
}
