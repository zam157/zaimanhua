import 'package:flutter_riverpod/flutter_riverpod.dart';
import 'package:zai_x/requests/comic_request.dart';
export 'package:zai_x/services/user_service.dart' show userServiceProvider;

final comicRequestProvider = Provider((ref) => ComicRequest());
