import 'package:flutter_riverpod/flutter_riverpod.dart';
import 'package:go_router/go_router.dart';
import 'package:material_ui/material_ui.dart';
import 'package:resto_core/resto_core.dart';

import '../../../core/l10n/generated/app_localizations.dart';
import '../../../core/l10n/error_message.dart';
import '../../restaurants/presentation/restaurant_image.dart';
import '../../settings/presentation/legal_links.dart';

class PhoneScreen extends ConsumerStatefulWidget {
  const PhoneScreen({super.key});
  @override
  ConsumerState<PhoneScreen> createState() => _PhoneScreenState();
}

class _PhoneScreenState extends ConsumerState<PhoneScreen> {
  final _form = GlobalKey<FormState>();
  final _phone = TextEditingController();
  bool _busy = false;
  String? _error;
  @override
  void dispose() {
    _phone.dispose();
    super.dispose();
  }

  Future<void> _submit() async {
    if (_busy || !_form.currentState!.validate()) return;
    FocusScope.of(context).unfocus();
    setState(() {
      _busy = true;
      _error = null;
    });
    try {
      await ref
          .read(otpProvider.notifier)
          .request(normalizeAzPhone(_phone.text)!);
      if (mounted) {
        context.pushNamed(
          'otp',
          extra: GoRouterState.of(context).extra == 'checkout'
              ? 'checkout'
              : null,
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

  @override
  Widget build(BuildContext context) {
    final l = AppLocalizations.of(context);
    return Scaffold(
      appBar: AppBar(title: Text(l.signIn)),
      body: SafeArea(
        child: Form(
          key: _form,
          child: ListView(
            padding: const EdgeInsets.all(24),
            children: [
              if (MediaQuery.sizeOf(context).height >= 640 &&
                  MediaQuery.textScalerOf(context).scale(16) < 25)
                const ExcludeSemantics(
                  child: ClipRRect(
                    borderRadius: AppTheme.cardRadius,
                    child: RestaurantImage(url: null, height: 136),
                  ),
                ),
              const SizedBox(height: 24),
              Text(
                l.phoneTitle,
                style: Theme.of(context).textTheme.headlineMedium,
              ),
              const SizedBox(height: 12),
              Text(l.phoneBody),
              const SizedBox(height: 32),
              TextFormField(
                key: const Key('phoneInput'),
                controller: _phone,
                enabled: !_busy,
                keyboardType: TextInputType.phone,
                textInputAction: TextInputAction.done,
                autofillHints: const [AutofillHints.telephoneNumberNational],
                inputFormatters: const [AzPhoneFormatter()],
                decoration: InputDecoration(
                  labelText: l.phoneLabel,
                  prefixText: '+994 ',
                  hintText: l.phoneHint,
                ),
                validator: (value) => normalizeAzPhone(value ?? '') == null
                    ? l.phoneInvalid
                    : null,
                onFieldSubmitted: (_) => _submit(),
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
                    semanticsLabel: _error,
                  ),
                ),
              FilledButton(
                key: const Key('requestOtp'),
                onPressed: _busy ? null : _submit,
                child: Text(_busy ? l.pleaseWait : l.sendCode),
              ),
              const SizedBox(height: 12),
              TextButton(
                onPressed: _busy ? null : () => context.goNamed('restaurants'),
                child: Text(l.continueGuest),
              ),
              LegalLinks(enabled: !_busy),
            ],
          ),
        ),
      ),
    );
  }
}
