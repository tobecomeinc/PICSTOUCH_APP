import 'package:hooks_riverpod/hooks_riverpod.dart';
import 'package:picstouch_mobile/repositories/activity_api.repository.dart';
import 'package:picstouch_mobile/services/activity.service.dart';
import 'package:riverpod_annotation/riverpod_annotation.dart';

part 'activity_service.provider.g.dart';

@riverpod
ActivityService activityService(Ref ref) => ActivityService(ref.watch(activityApiRepositoryProvider));
