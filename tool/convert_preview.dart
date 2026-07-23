import 'dart:io';
import 'package:image/image.dart' as img;

// Converts all .webp assets to .png previews so they can be inspected,
// and prints their dimensions.
void main() {
  final root = Directory('assets');
  final out = Directory('_preview');
  if (!out.existsSync()) out.createSync(recursive: true);

  for (final entity in root.listSync(recursive: true)) {
    if (entity is File && entity.path.toLowerCase().endsWith('.webp')) {
      final bytes = entity.readAsBytesSync();
      final decoded = img.decodeWebP(bytes);
      if (decoded == null) {
        stdout.writeln('FAILED: ${entity.path}');
        continue;
      }
      final name = entity.uri.pathSegments.last.replaceAll('.webp', '.png');
      final outFile = File('${out.path}/$name');
      outFile.writeAsBytesSync(img.encodePng(decoded));
      stdout.writeln('${decoded.width}x${decoded.height}  ->  $name');
    }
  }
}
