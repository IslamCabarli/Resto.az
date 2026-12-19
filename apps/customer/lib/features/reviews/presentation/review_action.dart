import 'package:flutter_riverpod/flutter_riverpod.dart';
import 'package:go_router/go_router.dart';
import 'package:material_ui/material_ui.dart';

import '../../../core/api/app_error.dart';
import '../../../core/l10n/error_message.dart';
import '../../../core/l10n/generated/app_localizations.dart';
import '../../auth/presentation/session_controller.dart';
import '../../orders/domain/order.dart';
import '../../orders/data/order_repository.dart';
import '../../restaurants/presentation/restaurant_detail_providers.dart';
import '../../restaurants/presentation/restaurant_list_controller.dart';

// Convenience for this session only. The server enforces uniqueness across devices.
final publishedReviewsProvider = NotifierProvider<PublishedReviews, Set<int>>(
  PublishedReviews.new,
);

class PublishedReviews extends Notifier<Set<int>> {
  @override
  Set<int> build() {
    ref.watch(sessionProvider.select((s) => s.asData?.value?.id));
    return const {};
  }

  void remember(int orderId) => state = {...state, orderId};
}

class ReviewAction extends ConsumerWidget {
  const ReviewAction(this.order, {super.key});
  final CustomerOrder order;
  @override
  Widget build(BuildContext context, WidgetRef ref) {
    final owner = ref.watch(sessionProvider).asData?.value?.id;
    if (owner == null || order.status != OrderStatus.served) {
      return const SizedBox.shrink();
    }
    final l = AppLocalizations.of(context);
    if (ref.watch(publishedReviewsProvider).contains(order.id)) {
      return Column(
        children: [
          Text(l.reviewPosted),
          TextButton(
            key: const Key('view-reviewed-restaurant'),
            onPressed: () => context.pushNamed(
              'restaurant',
              pathParameters: {'id': '${order.table.restaurantId}'},
            ),
            child: Text(l.reviewView),
          ),
        ],
      );
    }
    return FilledButton(
      key: const Key('write-review'),
      onPressed: () => showDialog<void>(
        context: context,
        barrierDismissible: false,
        builder: (_) => _ReviewDialog(owner, order),
      ),
      child: Text(l.reviewWrite),
    );
  }
}

class _ReviewDialog extends ConsumerStatefulWidget {
  const _ReviewDialog(this.owner, this.order);
  final int owner;
  final CustomerOrder order;
  @override
  ConsumerState<_ReviewDialog> createState() => _ReviewDialogState();
}

class _ReviewDialogState extends ConsumerState<_ReviewDialog> {
  int rating = 0;
  final comment = TextEditingController();
  bool busy = false;
  Object? failure;
  @override
  void dispose() {
    comment.dispose();
    super.dispose();
  }

  Future<void> submit() async {
    if (busy ||
        rating == 0 ||
        ref.read(sessionProvider).asData?.value?.id != widget.owner) {
      return;
    }
    setState(() {
      busy = true;
      failure = null;
    });
    try {
      await ref
          .read(orderRepositoryProvider)
          .review(widget.order, rating, comment.text);
      if (!mounted ||
          ref.read(sessionProvider).asData?.value?.id != widget.owner) {
        return;
      }
      final venue = widget.order.table.restaurantId;
      ref.read(publishedReviewsProvider.notifier).remember(widget.order.id);
      ref.invalidate(restaurantReviewsProvider(venue));
      ref.invalidate(restaurantDetailProvider(venue));
      ref.invalidate(restaurantListProvider);
      Navigator.pop(context);
    } catch (error) {
      if (mounted) {
        setState(() {
          failure = error;
          busy = false;
        });
      }
    }
  }

  @override
  Widget build(BuildContext context) {
    final l = AppLocalizations.of(context);
    if (ref.watch(sessionProvider).asData?.value?.id != widget.owner) {
      return AlertDialog(
        content: Text(l.errorSession),
        actions: [
          TextButton(
            onPressed: () => Navigator.pop(context),
            child: Text(l.close),
          ),
        ],
      );
    }
    final error = failure;
    return PopScope(
      canPop: !busy,
      child: AlertDialog(
        scrollable: true,
        insetPadding: const EdgeInsets.symmetric(horizontal: 12, vertical: 24),
        title: Text(l.reviewPrompt),
        content: Column(
          mainAxisSize: MainAxisSize.min,
          children: [
            Wrap(
              children: [
                for (var star = 1; star <= 5; star++)
                  IconButton(
                    key: ValueKey('rating-$star'),
                    tooltip: l.reviewStars(star),
                    isSelected: rating == star,
                    onPressed: busy
                        ? null
                        : () => setState(() => rating = star),
                    icon: Icon(
                      star <= rating ? Icons.star : Icons.star_outline,
                    ),
                  ),
              ],
            ),
            TextField(
              key: const Key('review-text'),
              controller: comment,
              enabled: !busy,
              minLines: 2,
              maxLines: 5,
              decoration: InputDecoration(labelText: l.reviewOptional),
            ),
            const SizedBox(height: 10),
            Text(l.reviewPublic),
            if (error != null)
              Text(
                error is AppError &&
                        (error.status == 409 || error.status == 422)
                    ? l.reviewDenied
                    : errorMessage(l, error),
                style: TextStyle(color: Theme.of(context).colorScheme.error),
              ),
          ],
        ),
        actions: [
          TextButton(
            onPressed: busy ? null : () => Navigator.pop(context),
            child: Text(l.close),
          ),
          FilledButton(
            key: const Key('publish-review'),
            onPressed: busy || rating == 0 ? null : submit,
            child: Text(busy ? l.pleaseWait : l.reviewSend),
          ),
        ],
      ),
    );
  }
}
