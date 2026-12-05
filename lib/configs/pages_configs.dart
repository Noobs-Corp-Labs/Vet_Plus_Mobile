import 'package:flutter/widgets.dart';

class PagesConfigs {
  final double viewHeight;
  final double viewWidth;
  final double pixelRatio;

  PagesConfigs(BuildContext context)
      : viewHeight = MediaQuery.of(context).size.height *
                MediaQuery.of(context).devicePixelRatio +
            39,
        viewWidth = MediaQuery.of(context).size.width *
            MediaQuery.of(context).devicePixelRatio,
        pixelRatio = MediaQuery.of(context).devicePixelRatio;
}
