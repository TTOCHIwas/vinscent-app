import 'dart:async';
import 'dart:io';
import 'dart:typed_data';
import 'dart:ui' as ui;

import 'package:flutter/painting.dart';
import 'package:flutter_test/flutter_test.dart';

class ControlledImageClient extends Fake implements HttpClient {
  ControlledImageClient(this.response, {this.responses});
  final Future<HttpClientResponse> response;
  final Map<String, Future<HttpClientResponse>>? responses;
  final requests = <Uri>[];

  @override
  Future<HttpClientRequest> getUrl(Uri uri) async {
    requests.add(uri);
    return _Request(responses?[uri.path] ?? response);
  }
}

class _Request extends Fake implements HttpClientRequest {
  _Request(this.response);
  final Future<HttpClientResponse> response;
  @override
  Future<HttpClientResponse> close() => response;
}

class ImageBytesResponse extends Fake implements HttpClientResponse {
  ImageBytesResponse(this.bytes);
  final Uint8List bytes;
  @override
  int get statusCode => HttpStatus.ok;
  @override
  int get contentLength => bytes.length;
  @override
  HttpClientResponseCompressionState get compressionState =>
      HttpClientResponseCompressionState.notCompressed;
  @override
  StreamSubscription<List<int>> listen(
    void Function(List<int>)? onData, {
    Function? onError,
    void Function()? onDone,
    bool? cancelOnError,
  }) => Stream<List<int>>.value(bytes).listen(
    onData,
    onError: onError,
    onDone: onDone,
    cancelOnError: cancelOnError,
  );
}

Future<Uint8List> testImageBytes() async {
  final recorder = ui.PictureRecorder();
  ui.Canvas(recorder).drawColor(const ui.Color(0xFF4466AA), ui.BlendMode.src);
  final picture = recorder.endRecording();
  final image = await picture.toImage(160, 200);
  final bytes = await image.toByteData(format: ui.ImageByteFormat.png);
  image.dispose();
  picture.dispose();
  return bytes!.buffer.asUint8List();
}

Future<void> waitForImageFrame(ImageProvider provider) async {
  final ready = Completer<void>();
  final stream = provider.resolve(const ImageConfiguration());
  final listener = ImageStreamListener(
    (_, _) {
      if (!ready.isCompleted) ready.complete();
    },
    onError: (Object error, StackTrace? stack) {
      if (!ready.isCompleted) ready.completeError(error, stack);
    },
  );
  stream.addListener(listener);
  try {
    await ready.future.timeout(const Duration(seconds: 5));
  } finally {
    stream.removeListener(listener);
  }
}
