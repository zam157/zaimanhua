import 'package:flutter_riverpod/flutter_riverpod.dart';
import 'package:zai_x/requests/comic_request.dart';
import 'package:zai_x/services/user_service.dart';

final comicRequestProvider = Provider((ref) => ComicRequest());

// GetX still owns the signed-in session. Never create a second account service.
final userServiceProvider = Provider((ref) => UserService.instance);

final _subscriptionChanges = StreamProvider.autoDispose<Set<int>>((ref) {
  final ids = ref.watch(userServiceProvider).subscribedComicIds;
  // RxSet mutates in place. Riverpod needs distinct snapshots to notify listeners.
  return ids.stream.map(Set<int>.unmodifiable);
});

final comicSubscribedProvider = Provider.autoDispose.family<bool, int>((
  ref,
  id,
) {
  final ids =
      ref.watch(_subscriptionChanges).value ??
      ref.watch(userServiceProvider).subscribedComicIds;
  return ids.contains(id);
});
