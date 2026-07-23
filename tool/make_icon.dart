import 'dart:io';
import 'package:image/image.dart' as img;

/// Produces a full-bleed adaptive foreground so the icon fills the entire
/// launcher surface with no empty edges. The source scene already fills its
/// frame, so we upscale it to 1080x1080 for crisp mipmaps.
void main() {
  final src = img.decodePng(
    File('assets/Plumepark_Sprint_additional_assets/Icon.png').readAsBytesSync(),
  )!;
  final resized = img.copyResize(
    src,
    width: 1080,
    height: 1080,
    interpolation: img.Interpolation.cubic,
  );
  final dir = Directory('assets/icon');
  if (!dir.existsSync()) dir.createSync(recursive: true);
  File('assets/icon/adaptive_foreground.png')
      .writeAsBytesSync(img.encodePng(resized));
  stdout.writeln('adaptive_foreground.png written (${resized.width}x${resized.height})');
}
