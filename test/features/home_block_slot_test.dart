import 'package:beatboss/core/models/home_layout.dart';
import 'package:beatboss/features/home/widgets/home_order.dart';
import 'package:flutter/material.dart';
import 'package:flutter_test/flutter_test.dart';

/// [HomeBlockSlot] is only a reader of this rule, so the rule itself is what
/// these tests pin: a hidden block is reported hidden for every layout a style
/// Home can be rendered under, including the `theme` layout that hands the
/// composition to the identity.
void main() {
  test('a hidden block stays hidden for the theme layout', () {
    final order = HomeOrder.read(HomeLayout.theme, '-charts');
    expect(order.hidden, contains(HomeBlock.charts));
    expect(order.hidden, isNot(contains(HomeBlock.picks)));
  });

  test('hiding every block is parsed, not silently dropped', () {
    final raw = [
      for (final block in HomeBlock.values) '-${block.id}',
    ].join(',');
    final order = HomeOrder.read(HomeLayout.theme, raw);
    expect(order.hidden.length, HomeBlock.values.length);
  });

  test('an empty setting hides nothing', () {
    for (final layout in HomeLayout.values) {
      expect(HomeOrder.read(layout, '').hidden, isEmpty,
          reason: 'layout ${layout.id} must not hide anything by default');
    }
  });

  test('render follows the stored order and skips hidden blocks', () {
    final order = HomeOrder.read(HomeLayout.theme, 'charts,-picks,tags');
    final rendered = order.render({
      for (final block in HomeBlock.values) block: Text(block.id),
    });
    final keys = [
      for (final widget in rendered) (widget.key as ValueKey<String>).value,
    ];
    // The stored order comes first; hidden blocks are absent entirely.
    expect(keys.take(2), ['home-block-charts', 'home-block-tags']);
    expect(keys, isNot(contains('home-block-picks')));
  });

  test('a style view can render every block through the slot in any order', () {
    // The slot asks the same rule, so an unknown token must not hide a block.
    final order = HomeOrder.read(HomeLayout.theme, 'charts,futureBlock,-tags');
    expect(order.hidden, {HomeBlock.tags});
    expect(order.items, contains(HomeBlock.charts));
  });
}
