import 'package:flutter_riverpod/flutter_riverpod.dart';
import 'package:zai_x/models/comic/comic_topic_model.dart';
import 'package:zai_x/services/comic_providers.dart';

final specialDetailProvider = FutureProvider.autoDispose
    .family<ComicTopicDetail, int>((ref, id) async {
      final user = ref.watch(userServiceProvider);
      final account = user.userId;
      final detail = await ref.watch(comicRequestProvider).topicDetail(id: id);
      // A response arriving after a refresh, logout or pop must not update the shelf.
      if (ref.mounted && account == user.userId) {
        final subscribed = detail.comics.where((book) => book.subscribed);
        if (subscribed.isNotEmpty) {
          user.subscribedComicIds.addAll(
            subscribed.map((book) => book.comicId),
          );
        }
      }
      return detail;
    }, retry: (_, _) => null);
