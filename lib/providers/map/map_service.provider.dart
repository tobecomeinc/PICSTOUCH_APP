import 'package:hooks_riverpod/hooks_riverpod.dart';
import 'package:picstouch_mobile/services/map.service.dart';
import 'package:picstouch_mobile/providers/api.provider.dart';
import 'package:riverpod_annotation/riverpod_annotation.dart';

part 'map_service.provider.g.dart';

@riverpod
MapService mapService(Ref ref) => MapService(ref.watch(apiServiceProvider));
