import 'package:flutter/widgets.dart';
import 'package:flutter_test/flutter_test.dart';
import 'package:vinscent/core/presentation/layout/app_portrait_layout.dart';

void main() {
  test('enables only tablet portrait windows', () {
    expect(const AppPortraitLayout(Size(390, 844)).isTablet, isFalse);
    expect(const AppPortraitLayout(Size(599, 1200)).isTablet, isFalse);
    expect(const AppPortraitLayout(Size(600, 840)).isTablet, isTrue);
    expect(const AppPortraitLayout(Size(790, 1240)).isTablet, isTrue);
    expect(const AppPortraitLayout(Size(1240, 790)).isTablet, isFalse);
  });

  test('keeps phone metrics and bounds tablet content', () {
    const phone = AppPortraitLayout(Size(390, 844));
    expect(phone.contentWidth(360), 360);
    expect(phone.characterExtent(96), 96);
    expect(phone.homeCardWidth, 152);
    expect(phone.homeControlSize, 250);
    const tablet = AppPortraitLayout(Size(790, 1240));
    expect(tablet.contentWidth(360), 726);
    expect(tablet.characterExtent(96), greaterThan(96));
    expect(tablet.homeContentWidth, 720);
    const large = AppPortraitLayout(Size(1200, 1600));
    expect(large.contentWidth(360), 840);
    expect(large.homeControlSize, 380);
  });
}
