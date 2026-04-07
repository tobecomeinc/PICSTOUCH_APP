import 'package:hooks_riverpod/hooks_riverpod.dart';
import 'package:picstouch_mobile/services/oauth.service.dart';
import 'package:picstouch_mobile/providers/api.provider.dart';

final oAuthServiceProvider = Provider((ref) => OAuthService(ref.watch(apiServiceProvider)));
