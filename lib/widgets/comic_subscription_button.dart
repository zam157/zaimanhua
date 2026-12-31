import 'package:signals_flutter/signals_flutter.dart';
import 'package:flutter_riverpod/flutter_riverpod.dart';
import 'package:material_ui/material_ui.dart';
import 'package:zai_x/app/app_constant.dart';
import 'package:zai_x/app/i18n.dart';
import 'package:zai_x/services/comic_providers.dart';

class ComicSubscriptionButton extends ConsumerWidget {
  const ComicSubscriptionButton(this.id, {super.key});

  final int id;

  @override
  Widget build(BuildContext context, WidgetRef ref) {
    final user = ref.watch(userServiceProvider);
    return SignalBuilder(
      builder: (_) {
        final active = user.subscribedComicIds.contains(id);
        return IconButton(
          tooltip: active ? '取消订阅'.i18n : '订阅'.i18n,
          icon: Icon(active ? Icons.favorite : Icons.favorite_border),
          onPressed: () {
            if (active) {
              user.cancelSubscribe([id], AppConstant.kTypeComic);
            } else {
              user.addSubscribe([id], AppConstant.kTypeComic);
            }
          },
        );
      },
    );
  }
}
