import 'package:flutter/widgets.dart';
import 'package:flutter_riverpod/flutter_riverpod.dart';

import '../storage/app_storage.dart';

final initialLocaleProvider = Provider<String>((ref) => 'az');
final localeProvider = NotifierProvider<LocaleController, Locale>(
  LocaleController.new,
);

class LocaleController extends Notifier<Locale> {
  static const supported = ['az', 'en', 'ru'];
  @override
  Locale build() {
    final code = ref.watch(initialLocaleProvider);
    return Locale(supported.contains(code) ? code : 'az');
  }

  Future<void> select(String code) async {
    if (!supported.contains(code)) throw ArgumentError.value(code);
    await ref.read(storageProvider).write(StorageKeys.locale, code);
    if (ref.mounted) state = Locale(code);
  }
}
