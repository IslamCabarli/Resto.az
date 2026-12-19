import 'dart:async';

import 'package:flutter/services.dart';
import 'package:flutter_riverpod/flutter_riverpod.dart';
import 'package:material_ui/material_ui.dart';
import 'package:resto_core/resto_core.dart';

import '../../../core/l10n/generated/app_localizations.dart';

String safeError(AppLocalizations l, Object error) => switch (error) {
  AppError(status: 401) => l.sessionError,
  AppError(status: 403) => l.denied,
  AppError(status: 429) => l.limited,
  AppError(status: 422) || AppError(code: 'validation_failed') => l.validation,
  _ => l.failure,
};

class StaffLogin extends ConsumerStatefulWidget {
  const StaffLogin({super.key});
  @override
  ConsumerState<StaffLogin> createState() => _StaffLoginState();
}

class _StaffLoginState extends ConsumerState<StaffLogin> {
  final phone = TextEditingController(), code = TextEditingController();
  Timer? timer;
  Object? error;
  bool busy = false;

  @override
  void dispose() {
    phone.dispose();
    code.dispose();
    timer?.cancel();
    super.dispose();
  }

  Future<void> submit({bool resend = false}) async {
    if (busy) return;
    final challenge = ref.read(otpProvider);
    final controller = ref.read(otpProvider.notifier);
    setState(() {
      busy = true;
      error = null;
    });
    try {
      if (challenge == null || resend) {
        final value = challenge?.phone ?? normalizeAzPhone(phone.text);
        if (value == null) throw const AppError('validation_failed');
        code.clear();
        await controller.request(value);
      } else {
        await controller.verify(code.text);
      }
    } catch (e) {
      if (mounted) error = e;
    } finally {
      if (mounted) {
        timer?.cancel();
        if (ref.read(otpProvider) != null) {
          timer = Timer.periodic(const Duration(seconds: 1), (t) {
            if ((ref.read(otpProvider)?.remaining(ref.read(clockProvider)()) ??
                    0) ==
                0) {
              t.cancel();
            }
            setState(() {});
          });
        }
        setState(() {
          busy = false;
        });
      }
    }
  }

  @override
  Widget build(BuildContext context) {
    final l = AppLocalizations.of(context);
    final challenge = ref.watch(otpProvider);
    final left = challenge?.remaining(ref.read(clockProvider)()) ?? 0;
    return Center(
      child: SingleChildScrollView(
        padding: const EdgeInsets.all(18),
        child: ConstrainedBox(
          constraints: const BoxConstraints(maxWidth: 420),
          child: Card(
            child: Padding(
              padding: const EdgeInsets.all(24),
              child: Column(
                crossAxisAlignment: CrossAxisAlignment.stretch,
                children: [
                  Text(
                    l.signIn,
                    style: Theme.of(context).textTheme.headlineSmall,
                  ),
                  const SizedBox(height: 18),
                  if (challenge == null)
                    TextField(
                      key: const ValueKey('phone'),
                      controller: phone,
                      keyboardType: TextInputType.phone,
                      enabled: !busy,
                      inputFormatters: const [AzPhoneFormatter()],
                      decoration: InputDecoration(
                        labelText: l.phone,
                        prefixText: '+994 ',
                      ),
                    )
                  else
                    TextField(
                      key: const ValueKey('code'),
                      controller: code,
                      enabled: !busy,
                      keyboardType: TextInputType.number,
                      obscureText: true,
                      enableSuggestions: false,
                      autocorrect: false,
                      inputFormatters: [
                        FilteringTextInputFormatter.digitsOnly,
                        LengthLimitingTextInputFormatter(6),
                      ],
                      decoration: InputDecoration(labelText: l.code),
                    ),
                  if (error != null)
                    Text(
                      safeError(l, error!),
                      style: TextStyle(
                        color: Theme.of(context).colorScheme.error,
                      ),
                    ),
                  const SizedBox(height: 12),
                  FilledButton(
                    key: const ValueKey('submit'),
                    onPressed: busy ? null : () => submit(),
                    child: Text(challenge == null ? l.send : l.verify),
                  ),
                  if (busy) const LinearProgressIndicator(),
                  if (challenge != null) ...[
                    TextButton(
                      onPressed: busy || left > 0
                          ? null
                          : () => submit(resend: true),
                      child: Text(left > 0 ? l.wait(left) : l.resend),
                    ),
                    TextButton(
                      onPressed: busy
                          ? null
                          : () {
                              timer?.cancel();
                              code.clear();
                              error = null;
                              ref.invalidate(otpProvider);
                            },
                      child: Text(l.change),
                    ),
                  ],
                ],
              ),
            ),
          ),
        ),
      ),
    );
  }
}
