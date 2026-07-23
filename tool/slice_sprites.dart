import 'dart:io';
import 'dart:math';
import 'dart:typed_data';
import 'package:image/image.dart' as img;

/// Slices sprite sheets into individual trimmed PNGs.
/// - Densely packed / regular sheets use fixed grid slicing + alpha trim.
/// - Well-separated sheets use auto alpha bounding-box detection.
/// Output: assets/sprites/<sheet>/<index>.png (reading order).
void main() {
  const base = 'assets/Plumepark_Sprint_gameplay_assets';

  // Regular grid sheets: rows x cols.
  gridSlice('chickens', '$base/chickens_asset.webp', 2, 4);
  gridSlice('chicken_skins', '$base/chickens_skins_asset.webp', 3, 12);
  gridSlice('eggs', '$base/eggs_asset.webp', 1, 6);
  gridSlice('amplifiers', '$base/amplifys_asset.webp', 2, 4);
  gridSlice('bosses', '$base/bosses_asset.webp', 1, 5);
  gridSlice('accessories', '$base/accessories_asset.webp', 2, 4);

  // Well-separated sheets: auto detect.
  autoSlice('enemies', '$base/enemy_asset.webp');
  autoSlice('coins', '$base/coins_asset.webp');
  autoSlice(
    'effects',
    '$base/event_markers_decorative_effects_and_movement_traces_effects_asset.webp',
  );
}

img.Image _load(String path) {
  final d = img.decodeWebP(File(path).readAsBytesSync());
  if (d == null) throw 'decode failed $path';
  return d;
}

Directory _outDir(String name) {
  final d = Directory('assets/sprites/$name');
  if (d.existsSync()) d.deleteSync(recursive: true);
  d.createSync(recursive: true);
  return d;
}

/// Find alpha bounding box inside a region [x0,y0,w,h] of src.
List<int>? _trim(img.Image src, int x0, int y0, int w, int h,
    {int alpha = 40}) {
  int minX = 1 << 30, minY = 1 << 30, maxX = -1, maxY = -1;
  for (int y = y0; y < y0 + h; y++) {
    for (int x = x0; x < x0 + w; x++) {
      if (src.getPixel(x, y).a > alpha) {
        if (x < minX) minX = x;
        if (y < minY) minY = y;
        if (x > maxX) maxX = x;
        if (y > maxY) maxY = y;
      }
    }
  }
  if (maxX < 0) return null;
  return [minX, minY, maxX - minX + 1, maxY - minY + 1];
}

void gridSlice(String name, String path, int rows, int cols) {
  final src = _load(path);
  final w = src.width, h = src.height;
  final cw = w / cols, ch = h / rows;
  final out = _outDir(name);
  int idx = 0;
  final report = StringBuffer('$name (grid ${rows}x$cols):\n');
  for (int r = 0; r < rows; r++) {
    for (int c = 0; c < cols; c++) {
      final x0 = (c * cw).floor();
      final y0 = (r * ch).floor();
      final cellW = ((c + 1) * cw).floor() - x0;
      final cellH = ((r + 1) * ch).floor() - y0;
      final box = _trim(src, x0, y0, cellW, cellH);
      if (box == null) {
        report.write('  [$idx] r$r c$c EMPTY\n');
        idx++;
        continue;
      }
      const pad = 2;
      final bx = max(0, box[0] - pad);
      final by = max(0, box[1] - pad);
      final bw = min(w - bx, box[2] + pad * 2);
      final bh = min(h - by, box[3] + pad * 2);
      final crop = img.copyCrop(src, x: bx, y: by, width: bw, height: bh);
      File('${out.path}/$idx.png').writeAsBytesSync(img.encodePng(crop));
      report.write('  [$idx] r$r c$c  ${bw}x$bh\n');
      idx++;
    }
  }
  stdout.write(report.toString());
}

// ---------------- Auto slicing ----------------

class Box {
  int minX, minY, maxX, maxY, area;
  Box(this.minX, this.minY, this.maxX, this.maxY, this.area);
  int get w => maxX - minX + 1;
  int get h => maxY - minY + 1;
  int get cx => (minX + maxX) ~/ 2;
  int get cy => (minY + maxY) ~/ 2;
}

void autoSlice(String name, String path) {
  final src = _load(path);
  final w = src.width, h = src.height;

  final mask = Uint8List(w * h);
  for (int y = 0; y < h; y++) {
    for (int x = 0; x < w; x++) {
      mask[y * w + x] = src.getPixel(x, y).a > 40 ? 1 : 0;
    }
  }
  final r = max(2, (w * 0.003).round());
  final dil = _dilate(mask, w, h, r);

  final labels = Int32List(w * h)..fillRange(0, w * h, -1);
  final parent = <int>[];
  int find(int a) {
    while (parent[a] != a) {
      parent[a] = parent[parent[a]];
      a = parent[a];
    }
    return a;
  }

  void union(int a, int b) {
    final ra = find(a), rb = find(b);
    if (ra != rb) parent[rb] = ra;
  }

  for (int y = 0; y < h; y++) {
    for (int x = 0; x < w; x++) {
      final i = y * w + x;
      if (dil[i] == 0) continue;
      final left = x > 0 ? i - 1 : -1;
      final up = y > 0 ? i - w : -1;
      if (left >= 0 && dil[left] == 1 && labels[left] >= 0) {
        labels[i] = labels[left];
      }
      if (up >= 0 && dil[up] == 1 && labels[up] >= 0) {
        if (labels[i] >= 0) {
          union(labels[i], labels[up]);
        } else {
          labels[i] = labels[up];
        }
      }
      if (labels[i] < 0) {
        labels[i] = parent.length;
        parent.add(parent.length);
      }
    }
  }

  final boxes = <int, Box>{};
  for (int y = 0; y < h; y++) {
    for (int x = 0; x < w; x++) {
      final i = y * w + x;
      if (mask[i] == 0 || labels[i] < 0) continue;
      final root = find(labels[i]);
      final b = boxes[root];
      if (b == null) {
        boxes[root] = Box(x, y, x, y, 1);
      } else {
        if (x < b.minX) b.minX = x;
        if (y < b.minY) b.minY = y;
        if (x > b.maxX) b.maxX = x;
        if (y > b.maxY) b.maxY = y;
        b.area++;
      }
    }
  }

  var list = boxes.values
      .where((b) =>
          b.area >= w * h * 0.0012 && b.w > w * 0.02 && b.h > h * 0.03)
      .toList();

  list.sort((a, b) => a.cy.compareTo(b.cy));
  final rows = <List<Box>>[];
  final rowThresh = h * 0.12;
  for (final b in list) {
    if (rows.isEmpty || (b.cy - rows.last.first.cy).abs() > rowThresh) {
      rows.add([b]);
    } else {
      rows.last.add(b);
    }
  }
  for (final row in rows) {
    row.sort((a, b) => a.cx.compareTo(b.cx));
  }

  final out = _outDir(name);
  int idx = 0;
  final report = StringBuffer('$name (auto): ${rows.length} rows\n');
  for (int rr = 0; rr < rows.length; rr++) {
    for (int c = 0; c < rows[rr].length; c++) {
      final b = rows[rr][c];
      const pad = 2;
      final cx = max(0, b.minX - pad);
      final cy = max(0, b.minY - pad);
      final cw = min(w - cx, b.w + pad * 2);
      final ch = min(h - cy, b.h + pad * 2);
      final crop = img.copyCrop(src, x: cx, y: cy, width: cw, height: ch);
      File('${out.path}/$idx.png').writeAsBytesSync(img.encodePng(crop));
      report.write('  [$idx] r$rr c$c  ${cw}x$ch\n');
      idx++;
    }
  }
  stdout.write(report.toString());
}

Uint8List _dilate(Uint8List mask, int w, int h, int r) {
  final tmp = Uint8List(w * h);
  for (int y = 0; y < h; y++) {
    for (int x = 0; x < w; x++) {
      int on = 0;
      for (int dx = -r; dx <= r; dx++) {
        final nx = x + dx;
        if (nx < 0 || nx >= w) continue;
        if (mask[y * w + nx] == 1) {
          on = 1;
          break;
        }
      }
      tmp[y * w + x] = on;
    }
  }
  final outm = Uint8List(w * h);
  for (int y = 0; y < h; y++) {
    for (int x = 0; x < w; x++) {
      int on = 0;
      for (int dy = -r; dy <= r; dy++) {
        final ny = y + dy;
        if (ny < 0 || ny >= h) continue;
        if (tmp[ny * w + x] == 1) {
          on = 1;
          break;
        }
      }
      outm[y * w + x] = on;
    }
  }
  return outm;
}
