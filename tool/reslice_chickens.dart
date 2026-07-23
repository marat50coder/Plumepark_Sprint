import 'dart:io';
import 'dart:math';
import 'package:image/image.dart' as img;

/// Re-slices the chicken portrait sheet cleanly. The sheet is a 2x4 grid, but
/// some chickens bleed slightly into the neighbouring cell, so naive alpha
/// trimming picked up a chunk of the adjacent hen. Here we isolate, per cell,
/// the *largest connected opaque blob* (the real chicken) and mask out anything
/// that doesn't belong to it before cropping.
void main() {
  const path =
      'assets/Plumepark_Sprint_gameplay_assets/chickens_asset.webp';
  const rows = 2, cols = 4;

  final src = img.decodeWebP(File(path).readAsBytesSync());
  if (src == null) {
    stderr.writeln('decode failed');
    exit(1);
  }
  final w = src.width, h = src.height;
  final cw = w / cols, ch = h / rows;
  final out = Directory('assets/sprites/chickens');

  int idx = 0;
  final report = StringBuffer('chickens (clean 2x4):\n');
  for (int r = 0; r < rows; r++) {
    for (int c = 0; c < cols; c++) {
      final x0 = (c * cw).floor();
      final y0 = (r * ch).floor();
      final cellW = ((c + 1) * cw).floor() - x0;
      final cellH = ((r + 1) * ch).floor() - y0;

      final blob = _largestBlob(src, x0, y0, cellW, cellH);
      if (blob == null) {
        report.write('  [$idx] r$r c$c EMPTY\n');
        idx++;
        continue;
      }
      const pad = 4;
      final bx = max(0, blob.minX - pad);
      final by = max(0, blob.minY - pad);
      final bw = min(w - bx, (blob.maxX - blob.minX + 1) + pad * 2);
      final bh = min(h - by, (blob.maxY - blob.minY + 1) + pad * 2);

      final crop = img.copyCrop(src, x: bx, y: by, width: bw, height: bh);
      // Erase any pixel that isn't part of the chosen chicken (neighbour bleed).
      for (int yy = 0; yy < bh; yy++) {
        for (int xx = 0; xx < bw; xx++) {
          if (!blob.pixels.contains((by + yy) * w + (bx + xx))) {
            crop.setPixelRgba(xx, yy, 0, 0, 0, 0);
          }
        }
      }
      File('${out.path}/$idx.png').writeAsBytesSync(img.encodePng(crop));
      report.write('  [$idx] r$r c$c  ${bw}x$bh\n');
      idx++;
    }
  }
  stdout.write(report.toString());
}

class _Blob {
  final Set<int> pixels;
  final int minX, minY, maxX, maxY;
  _Blob(this.pixels, this.minX, this.minY, this.maxX, this.maxY);
}

/// 8-connected flood fill over opaque pixels inside the cell; returns the
/// component with the largest area (the actual chicken).
_Blob? _largestBlob(img.Image src, int x0, int y0, int cw, int ch) {
  final w = src.width;
  final opaque = <int>{};
  for (int y = y0; y < y0 + ch; y++) {
    for (int x = x0; x < x0 + cw; x++) {
      if (src.getPixel(x, y).a > 40) opaque.add(y * w + x);
    }
  }
  if (opaque.isEmpty) return null;

  final visited = <int>{};
  _Blob? best;
  for (final start in opaque) {
    if (visited.contains(start)) continue;
    final stack = <int>[start];
    visited.add(start);
    final comp = <int>{};
    int minX = 1 << 30, minY = 1 << 30, maxX = -1, maxY = -1;
    while (stack.isNotEmpty) {
      final p = stack.removeLast();
      comp.add(p);
      final px = p % w, py = p ~/ w;
      if (px < minX) minX = px;
      if (py < minY) minY = py;
      if (px > maxX) maxX = px;
      if (py > maxY) maxY = py;
      for (int dy = -1; dy <= 1; dy++) {
        for (int dx = -1; dx <= 1; dx++) {
          if (dx == 0 && dy == 0) continue;
          final ni = (py + dy) * w + (px + dx);
          if (opaque.contains(ni) && !visited.contains(ni)) {
            visited.add(ni);
            stack.add(ni);
          }
        }
      }
    }
    if (best == null || comp.length > best.pixels.length) {
      best = _Blob(comp, minX, minY, maxX, maxY);
    }
  }
  return best;
}
