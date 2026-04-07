import 'package:flutter/widgets.dart';

import 'custom_image_cache.dart';

final class PicstouchWidgetsBinding extends WidgetsFlutterBinding {
  @override
  ImageCache createImageCache() => CustomImageCache();
}
