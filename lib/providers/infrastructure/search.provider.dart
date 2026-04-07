import 'package:hooks_riverpod/hooks_riverpod.dart';
import 'package:picstouch_mobile/domain/services/search.service.dart';
import 'package:picstouch_mobile/infrastructure/repositories/search_api.repository.dart';
import 'package:picstouch_mobile/providers/api.provider.dart';

final searchApiRepositoryProvider = Provider((ref) => SearchApiRepository(ref.watch(apiServiceProvider).searchApi));

final searchServiceProvider = Provider((ref) => SearchService(ref.watch(searchApiRepositoryProvider)));
