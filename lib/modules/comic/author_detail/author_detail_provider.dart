import 'package:flutter_riverpod/flutter_riverpod.dart';
import 'package:zai_x/models/comic/author_model.dart';
import 'package:zai_x/services/comic_providers.dart';

final comicAuthorProvider = FutureProvider.autoDispose
    .family<ComicAuthorModel, int>(
      (ref, id) => ref.watch(comicRequestProvider).authorDetail(id: id),
      // Keep retries explicit, as in the previous author page.
      retry: (_, _) => null,
    );
