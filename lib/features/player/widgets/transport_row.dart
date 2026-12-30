import 'package:flutter/material.dart';
import '../../../core/models/player_controls.dart';

/// Keep the theme's live controls, hit targets and spacing. Only move the two
/// mode buttons, never the previous/play/next sequence or podcast skip actions.
class TransportRow extends StatelessWidget {
  const TransportRow({
    super.key,
    required this.order,
    required this.children,
    this.mainAxisSize = MainAxisSize.max,
    this.mainAxisAlignment = MainAxisAlignment.spaceEvenly,
  });

  final TransportOrder order;
  final List<Widget> children;
  final MainAxisSize mainAxisSize;
  final MainAxisAlignment mainAxisAlignment;

  @override
  Widget build(BuildContext context) {
    final controls = [...children];
    final spaced = controls.length == 9;
    if (spaced || controls.length == 5) {
      switch (order) {
        case TransportOrder.standard:
          break;
        case TransportOrder.repeatFirst:
          final left = controls.first;
          controls[0] = controls.last;
          controls[controls.length - 1] = left;
          break;
        case TransportOrder.essential:
          final trim = spaced ? 2 : 1;
          controls.removeRange(controls.length - trim, controls.length);
          controls.removeRange(0, trim);
          break;
      }
    }
    return Row(mainAxisSize: mainAxisSize, mainAxisAlignment: mainAxisAlignment,
        children: controls);
  }
}
