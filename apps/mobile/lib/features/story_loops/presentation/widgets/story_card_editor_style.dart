import 'dart:ui';

const storyCardFrameRowHeight = 64.0;
const storyCardPaletteRowHeight = 48.0;
const storyCardRowGap = 8.0;
const storyCardAppearanceHeight =
    storyCardFrameRowHeight + storyCardRowGap + storyCardPaletteRowHeight;

const storyCardEditorControlShadows = <Shadow>[
  Shadow(color: Color(0x80000000), blurRadius: 6, offset: Offset(0, 1)),
];
