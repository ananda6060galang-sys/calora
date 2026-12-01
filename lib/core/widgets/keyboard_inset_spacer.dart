import 'package:flutter/widgets.dart';

/// Isolates keyboard [MediaQuery.viewInsetsOf] rebuilds to a zero-content leaf
/// spacer so parent scaffolds, banners, and forms do not re-layout per frame
/// while the software keyboard slides open or closed.
class KeyboardInsetSpacer extends StatelessWidget {
  const KeyboardInsetSpacer({super.key, this.extraBottom = 0});

  final double extraBottom;

  @override
  Widget build(BuildContext context) {
    final bottomInset = MediaQuery.viewInsetsOf(context).bottom;
    return SizedBox(height: extraBottom + bottomInset);
  }
}
