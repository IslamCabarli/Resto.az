import 'dart:async';
import 'dart:io';

import 'package:app_links/app_links.dart';
import 'package:flutter/widgets.dart';
import 'package:flutter_riverpod/flutter_riverpod.dart';

import '../../../core/router/app_router.dart';
import '../domain/table_qr.dart';
import 'scan_screen.dart';

// This stream includes the initial link. Reading getInitialLink too would
// resolve the same table twice. Do not normalize untrusted URIs before parsing.
final tableLinkSourceProvider = Provider<Stream<String>>((ref) {
  if (!Platform.isAndroid && !Platform.isIOS) return const Stream.empty();
  return AppLinks().stringLinkStream;
});

final tableLinkListenerProvider = Provider<void>((ref) {
  final host = ref.watch(qrHostProvider);
  if (host.isEmpty) return;
  final router = ref.watch(routerProvider);
  var opening = false;
  final subscription = ref.watch(tableLinkSourceProvider).listen((raw) async {
    if (opening) return;
    final token = TableQr.parse(raw, expectedHost: host);
    if (token == null) return;
    opening = true;
    try {
      await WidgetsBinding.instance.endOfFrame;
      if (!ref.mounted) return;
      // Never stack two scan screens, including over a cart-change dialog.
      if (router.state.name == 'scan') return;
      // The scan replaces itself with the menu on success. Its pop Future
      // is not a lifecycle signal and may never complete after a replacement.
      unawaited(router.pushNamed<void>('scan', extra: TableLink(token)));
      await WidgetsBinding.instance.endOfFrame;
    } catch (_) {
      // Never report an incoming URL or platform error with private QR data.
    } finally {
      opening = false;
    }
  }, onError: (Object _) {});
  ref.onDispose(subscription.cancel);
});
