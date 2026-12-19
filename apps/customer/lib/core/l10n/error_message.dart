import 'package:resto_core/resto_core.dart';
import 'generated/app_localizations.dart';

String errorMessage(AppLocalizations l10n, Object error) {
  if (error is! AppError) return l10n.errorGeneric;
  if (error.status == 429) return l10n.errorRateLimit;
  if (error.status == 401) return l10n.errorSession;
  if (error.code == 'network') return l10n.errorNetwork;
  if (error.code == 'storage') return l10n.errorStorage;
  if (error.status == 422) return l10n.errorValidation;
  return l10n.errorGeneric;
}
