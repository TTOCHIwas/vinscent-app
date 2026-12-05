import 'dart:typed_data';
import 'dart:ui' as ui;

import 'package:flutter/material.dart';
import 'package:flutter/rendering.dart';
import 'package:flutter_test/flutter_test.dart';
import 'package:vinscent/core/presentation/widgets/app_glass_surface.dart';

const _asset = AppGlassSurface.shaderAsset;
const _width = 160;
const _height = 56;

void main() {
  testWidgets('dark glass remains a neutral surface over black', (
    tester,
  ) async {
    await tester.runAsync(() async {
      final program = await ui.FragmentProgram.fromAsset(_asset);
      final recorder = ui.PictureRecorder();
      ui.Canvas(
        recorder,
      ).drawPaint(ui.Paint()..color = const ui.Color(0xFF000000));
      final picture = recorder.endRecording();
      final source = await picture.toImage(_width, _height);
      try {
        final pixels = await _render(program, source, 1, dark: true);
        final center = ((_height ~/ 2) * _width + _width ~/ 2) * 4;
        expect(pixels[center], inInclusiveRange(19, 21));
        expect(pixels[center], pixels[center + 1]);
        expect(pixels[center + 1], pixels[center + 2]);
      } finally {
        source.dispose();
        picture.dispose();
      }
    });
  });
  testWidgets('high contrast keeps the surface opaque over colored content', (
    tester,
  ) async {
    final boundaryKey = GlobalKey();
    await tester.pumpWidget(
      MaterialApp(
        home: MediaQuery(
          data: const MediaQueryData(highContrast: true),
          child: Center(
            child: RepaintBoundary(
              key: boundaryKey,
              child: const ColoredBox(
                color: Colors.blue,
                child: Padding(
                  padding: EdgeInsets.all(12),
                  child: SizedBox(
                    width: 160,
                    height: 56,
                    child: AppGlassSurface(child: SizedBox.expand()),
                  ),
                ),
              ),
            ),
          ),
        ),
      ),
    );
    await tester.pumpAndSettle();
    await tester.runAsync(() async {
      final boundary =
          boundaryKey.currentContext!.findRenderObject()!
              as RenderRepaintBoundary;
      final image = await boundary.toImage();
      try {
        final pixels = await image.toByteData(
          format: ui.ImageByteFormat.rawRgba,
        );
        final offset =
            ((image.height ~/ 2) * image.width + image.width ~/ 2) * 4;
        expect(
          pixels!.buffer
              .asUint8List(pixels.offsetInBytes, pixels.lengthInBytes)
              .sublist(offset, offset + 4),
          [255, 255, 255, 255],
        );
      } finally {
        image.dispose();
      }
    });
  });

  testWidgets('glass shader compiles with filter input and optical uniforms', (
    tester,
  ) async {
    final program = await ui.FragmentProgram.fromAsset(_asset);
    final shader = program.fragmentShader();
    try {
      shader.setFloat(2, 1);
      shader.setFloat(3, 1);
      shader.setFloat(4, 24);
      shader.setFloat(5, 1);
    } finally {
      shader.dispose();
    }
  });

  testWidgets('dark glass retains backdrop hue without whitening it', (
    tester,
  ) async {
    await tester.runAsync(() async {
      final program = await ui.FragmentProgram.fromAsset(_asset);
      final recorder = ui.PictureRecorder();
      ui.Canvas(
        recorder,
      ).drawPaint(ui.Paint()..color = const ui.Color(0xFF306F42));
      final picture = recorder.endRecording();
      final source = await picture.toImage(_width, _height);
      try {
        final pixels = await _render(
          program,
          source,
          1,
          dark: true,
          radius: 20,
        );
        final center = ((_height ~/ 2) * _width + _width ~/ 2) * 4;
        expect(pixels[center + 1], greaterThan(pixels[center] + 15));
        expect(pixels[center + 1], lessThan(130));
        expect(pixels[center + 3], 255);
      } finally {
        source.dispose();
        picture.dispose();
      }
    });
  });

  testWidgets(
    'dark glass keeps a neutral backdrop free of a fixed color tint',
    (tester) async {
      await tester.runAsync(() async {
        final program = await ui.FragmentProgram.fromAsset(_asset);
        final recorder = ui.PictureRecorder();
        ui.Canvas(
          recorder,
        ).drawPaint(ui.Paint()..color = const ui.Color(0xFF646464));
        final picture = recorder.endRecording();
        final source = await picture.toImage(_width, _height);
        try {
          final pixels = await _render(program, source, 1, dark: true);
          final center = ((_height ~/ 2) * _width + _width ~/ 2) * 4;
          expect(pixels[center], pixels[center + 1]);
          expect(pixels[center + 1], pixels[center + 2]);
          expect(pixels[center], inInclusiveRange(62, 64));
        } finally {
          source.dispose();
          picture.dispose();
        }
      });
    },
  );

  testWidgets(
    'glass lifts a dark background enough for readable foreground text',
    (tester) async {
      await tester.runAsync(() async {
        final program = await ui.FragmentProgram.fromAsset(_asset);
        final recorder = ui.PictureRecorder();
        ui.Canvas(
          recorder,
        ).drawPaint(ui.Paint()..color = const ui.Color(0xFF000000));
        final picture = recorder.endRecording();
        final source = await picture.toImage(_width, _height);
        try {
          final pixels = await _render(program, source, 1);
          final center = ((_height ~/ 2) * _width + _width ~/ 2) * 4;
          expect(pixels[center], greaterThanOrEqualTo(205));
          expect(pixels[center + 1], greaterThanOrEqualTo(205));
          expect(pixels[center + 2], greaterThanOrEqualTo(205));
          expect(pixels[center + 3], 255);
        } finally {
          source.dispose();
          picture.dispose();
        }
      });
    },
  );

  testWidgets('glass refracts the rim while preserving the center geometry', (
    tester,
  ) async {
    await tester.runAsync(() async {
      final program = await ui.FragmentProgram.fromAsset(_asset);
      final recorder = ui.PictureRecorder();
      final canvas = ui.Canvas(recorder);
      for (var x = 0; x < _width; x += 4) {
        canvas.drawRect(
          ui.Rect.fromLTWH(x.toDouble(), 0, 4, _height.toDouble()),
          ui.Paint()
            ..color = x % 8 == 0
                ? const ui.Color(0xFFD4E8FF)
                : const ui.Color(0xFFFFE7CD),
        );
      }
      final picture = recorder.endRecording();
      final source = await picture.toImage(_width, _height);
      try {
        final flat = await _render(program, source, 0);
        final lens = await _render(program, source, 1);
        var rimDifference = 0;
        for (var y = 20; y < 36; y++) {
          for (var x = 2; x < 12; x++) {
            final offset = (y * _width + x) * 4;
            for (var channel = 0; channel < 3; channel++) {
              rimDifference += (flat[offset + channel] - lens[offset + channel])
                  .abs();
            }
          }
        }
        expect(rimDifference, greaterThan(25));
        final center = ((_height ~/ 2) * _width + _width ~/ 2) * 4;
        expect(
          lens.sublist(center, center + 4),
          flat.sublist(center, center + 4),
        );
      } finally {
        source.dispose();
        picture.dispose();
      }
    });
  });
}

Future<Uint8List> _render(
  ui.FragmentProgram program,
  ui.Image source,
  double strength, {
  bool dark = false,
  double radius = -1,
}) async {
  final shader = program.fragmentShader()
    ..setFloat(0, _width.toDouble())
    ..setFloat(1, _height.toDouble())
    ..setFloat(2, 1)
    ..setFloat(3, strength)
    ..setFloat(4, radius)
    ..setFloat(5, dark ? 1 : 0)
    ..setImageSampler(0, source);
  final recorder = ui.PictureRecorder();
  ui.Canvas(recorder).drawRect(
    ui.Rect.fromLTWH(0, 0, _width.toDouble(), _height.toDouble()),
    ui.Paint()..shader = shader,
  );
  final picture = recorder.endRecording();
  final image = await picture.toImage(_width, _height);
  try {
    final data = await image.toByteData(format: ui.ImageByteFormat.rawRgba);
    return Uint8List.fromList(
      data!.buffer.asUint8List(data.offsetInBytes, data.lengthInBytes),
    );
  } finally {
    image.dispose();
    picture.dispose();
    shader.dispose();
  }
}
