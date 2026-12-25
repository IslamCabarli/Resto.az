import 'package:dio/dio.dart';
import 'package:flutter/foundation.dart';
import 'package:flutter_riverpod/flutter_riverpod.dart';
import 'package:go_router/go_router.dart';
import 'package:material_ui/material_ui.dart';
import 'package:mobile_scanner/mobile_scanner.dart';
import 'package:resto_core/resto_core.dart';

import '../../../core/l10n/error_message.dart';
import '../../../core/l10n/generated/app_localizations.dart';
import '../../menu/presentation/cart_controller.dart';
import '../../menu/presentation/cart_widgets.dart';
import '../data/table_repository.dart';
import '../domain/table_qr.dart';

final qrHostProvider = Provider<String>((ref) => TableQr.host);

typedef CameraBuilder = Widget Function(
  ValueChanged<String?> detect,
  Widget Function(bool denied) failure,
);

// Leave the controller to MobileScanner so its lifecycle observer pauses the
// camera in the background and disposes it when the preview is removed.
final scanCameraProvider = Provider<CameraBuilder>(
  (ref) =>
      (detect, failure) => MobileScanner(
        onDetect: (capture) {
          final codes = capture.barcodes.where(
            (b) => b.format == BarcodeFormat.qrCode,
          );
          detect(codes.length == 1 ? codes.single.rawValue : null);
        },
        errorBuilder: (_, error) =>
            failure(error.errorCode == MobileScannerErrorCode.permissionDenied),
      ),
);

// A one-use in-memory handoff. Never put the token in router paths or storage.
final class TableLink {
  TableLink(this._token);
  String? _token;

  String? take() {
    final token = _token;
    _token = null;
    return token;
  }
}

enum _Step { camera, manual, opening, checking, error }

class ScanScreen extends ConsumerStatefulWidget {
  const ScanScreen({super.key, this.link});
  final TableLink? link;
  @override
  ConsumerState<ScanScreen> createState() => _ScanScreenState();
}

class _ScanScreenState extends ConsumerState<ScanScreen> {
  _Step step = _Step.camera;
  int attempt = 0;
  AppError? issue;
  CancelToken? pending;

  @override
  void initState() {
    super.initState();
    final link = widget.link;
    if (link == null) return;
    step = _Step.opening;
    WidgetsBinding.instance.addPostFrameCallback((_) {
      if (mounted) resolve(link.take());
    });
  }

  @override
  void dispose() {
    pending?.cancel();
    super.dispose();
  }

  bool get active => mounted && ModalRoute.of(context)?.isCurrent == true;

  void restart() {
    setState(() {
      attempt++;
      step = _Step.camera;
      issue = null;
    });
  }

  void fail([AppError? error]) {
    setState(() {
      step = _Step.error;
      issue = error;
    });
  }

  Future<void> resolve(String? token) async {
    if (!active || step == _Step.checking) return;
    if (token == null || !TableQr.validToken(token)) {
      fail();
      return;
    }
    setState(() => step = _Step.checking);
    final cancel = CancelToken();
    pending = cancel;
    try {
      final table = await ref
          .read(tableRepositoryProvider)
          .resolve(token, cancel);
      if (!mounted || !active) return;
      final cart = ref.read(cartProvider);
      if (!cart.accepts(table.restaurantId, table)) {
        final clear = await confirmCartChange(context);
        if (!mounted || !active) return;
        if (!clear || !identical(cart, ref.read(cartProvider))) {
          if (context.canPop()) {
            context.pop();
          } else {
            context.goNamed('cart');
          }
          return;
        }
        ref.read(cartProvider.notifier).clear();
      }
      if (!ref.read(tableProvider.notifier).select(table)) {
        fail();
        return;
      }
      context.pushReplacementNamed(
        'menu',
        pathParameters: {'id': table.restaurantId.toString()},
      );
    } on AppError catch (e) {
      if (active && !cancel.isCancelled) {
        fail(
          e.status == 404 || e.status == 422
              ? null
              : AppError(e.code, status: e.status),
        );
      }
    } catch (_) {
      if (active && !cancel.isCancelled) fail(const AppError('unexpected'));
    } finally {
      pending = null;
    }
  }

  Widget recovery(String message) => Center(
    child: SingleChildScrollView(
      padding: const EdgeInsets.all(20),
      child: Column(
        children: [
          Text(
            message,
            key: const ValueKey('scan-error'),
            textAlign: TextAlign.center,
          ),
          const SizedBox(height: 16),
          FilledButton(
            onPressed: restart,
            child: Text(AppLocalizations.of(context).retry),
          ),
        ],
      ),
    ),
  );

  @override
  Widget build(BuildContext context) {
    final l = AppLocalizations.of(context);
    final generation = attempt;
    final body = switch (step) {
      _Step.opening || _Step.checking => Center(
        child: Column(
          mainAxisSize: MainAxisSize.min,
          children: [
            const CircularProgressIndicator(),
            const SizedBox(height: 18),
            Text(l.scanChecking),
          ],
        ),
      ),
      _Step.error => recovery(
        issue == null ? l.scanInvalid : errorMessage(l, issue!),
      ),
      _Step.manual =>
        kDebugMode
            ? _TestEntry(onSubmit: resolve, back: restart)
            : const SizedBox.shrink(),
      _Step.camera => Column(
        children: [
          Expanded(
            child: KeyedSubtree(
              key: ValueKey(generation),
              child: ref.watch(scanCameraProvider)(
                (raw) {
                  if (mounted &&
                      step == _Step.camera &&
                      generation == attempt) {
                    resolve(
                      TableQr.parse(
                        raw,
                        expectedHost: ref.read(qrHostProvider),
                      ),
                    );
                  }
                },
                (denied) => recovery(denied ? l.scanDenied : l.scanCameraError),
              ),
            ),
          ),
          Padding(
            padding: const EdgeInsets.all(12),
            child: Text(l.scanGuide, textAlign: TextAlign.center),
          ),
        ],
      ),
    };
    return Scaffold(
      appBar: AppBar(title: Text(l.scanTable)),
      body: SafeArea(child: body),
      bottomNavigationBar:
          kDebugMode && (step == _Step.camera || step == _Step.error)
          ? SafeArea(
              top: false,
              child: TextButton(
                key: const ValueKey('manual-token'),
                onPressed: () => setState(() => step = _Step.manual),
                child: Text(l.scanManual),
              ),
            )
          : null,
    );
  }
}

class _TestEntry extends StatefulWidget {
  const _TestEntry({required this.onSubmit, required this.back});
  final ValueChanged<String> onSubmit;
  final VoidCallback back;
  @override
  State<_TestEntry> createState() => _TestEntryState();
}

class _TestEntryState extends State<_TestEntry> {
  final input = TextEditingController();
  @override
  void dispose() {
    input.dispose();
    super.dispose();
  }

  void submit() {
    final token = input.text;
    input.clear();
    widget.onSubmit(token);
  }

  @override
  Widget build(BuildContext context) {
    final l = AppLocalizations.of(context);
    return ListView(
      padding: const EdgeInsets.all(20),
      children: [
        TextField(
          controller: input,
          decoration: InputDecoration(labelText: l.scanManual),
          autocorrect: false,
          enableSuggestions: false,
          obscureText: true,
          onSubmitted: (_) => submit(),
        ),
        const SizedBox(height: 16),
        FilledButton(onPressed: submit, child: Text(l.scanSubmit)),
        TextButton(onPressed: widget.back, child: Text(l.scanAgain)),
      ],
    );
  }
}
