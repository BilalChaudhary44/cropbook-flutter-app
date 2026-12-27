// Regenerates every derived logo asset from assets/cropbook_logo.png.
//
//   dart run tool/generate_logo_assets.dart
//
// Produces:
//   assets/cropbook_logo_icon.png       square, white, opaque — source for
//                                       launcher/iOS/web icons
//   assets/cropbook_logo_monochrome.png same artwork with alpha so white
//                                       disappears — Android themed icons
//   assets/images/logo.png              the in-app logo (splash screen)
import 'dart:io';
import 'dart:typed_data';

import 'package:image/image.dart' as img;

const logoPath = 'assets/cropbook_logo.png';
const iconPath = 'assets/cropbook_logo_icon.png';
const monochromePath = 'assets/cropbook_logo_monochrome.png';
const appLogoPath = 'assets/images/logo.png';

/// Share of the icon frame the artwork occupies.
///
/// Adaptive icons add their own 16% inset at runtime, so the artwork ends up
/// at 88% * 68% = 59.8% of the canvas — just inside Google's 66dp/108dp
/// safe-zone circle, and safely inside every legacy circle mask too.
const contentFraction = 0.88;

void main() {
  final original = img.decodeImage(File(logoPath).readAsBytesSync());
  if (original == null) {
    stderr.writeln('Could not read $logoPath');
    exit(1);
  }

  // 1. Square white canvas with the artwork scaled into the safe area.
  final side =
      original.width > original.height ? original.width : original.height;
  final canvas = img.Image(width: side, height: side);
  img.fill(canvas, color: img.ColorRgb8(255, 255, 255));

  final target = (side * contentFraction).round();
  final longSide =
      original.width > original.height ? original.width : original.height;
  final scale = target / longSide;
  final scaled = img.copyResize(
    original,
    width: (original.width * scale).round(),
    height: (original.height * scale).round(),
    interpolation: img.Interpolation.average,
  );
  img.compositeImage(canvas, scaled, center: true);
  File(iconPath).writeAsBytesSync(img.encodePng(canvas));

  // 2. Monochrome layer: alpha = 255 - min(r,g,b), so the white background
  //    turns fully transparent and the artwork becomes a solid silhouette
  //    that Android can tint for themed icons.
  final mono = img.Image(
    width: canvas.width,
    height: canvas.height,
    numChannels: 4,
  );
  for (var y = 0; y < canvas.height; y++) {
    for (var x = 0; x < canvas.width; x++) {
      final p = canvas.getPixel(x, y);
      final r = p.r.toInt();
      final g = p.g.toInt();
      final b = p.b.toInt();
      final minChannel = r < g ? (r < b ? r : b) : (g < b ? g : b);
      mono.setPixelRgba(x, y, 255, 255, 255, 255 - minChannel);
    }
  }
  File(monochromePath).writeAsBytesSync(img.encodePng(mono));

  // 3. Splash logo: remove the white background so the artwork blends into
  //    the green splash gradient. Only white connected to the border is
  //    removed — white that belongs to the artwork (enclosed text/highlights)
  //    is kept opaque. Edge pixels get a feathered alpha so the artwork
  //    fades cleanly instead of showing a hard cut.
  final splash = _removeBorderWhite(original);
  File(appLogoPath).writeAsBytesSync(img.encodePng(splash));

  stdout.writeln(
    'OK: ${original.width}x${original.height} logo ->\n'
    '  $iconPath (${canvas.width}x${canvas.height}, artwork ${contentFraction * 100}%)\n'
    '  $monochromePath (alpha silhouette)\n'
    '  $appLogoPath (in-app, background removed: $splashStats)',
  );
}

/// Alpha value below which a feathered edge pixel is snapped fully transparent.
const _featherSnap = 24;

/// Pass 1: pixels at least this bright on every channel count as background.
const _white = 238;

/// Pass 2: the soft shadow that sits against the removed background fades
/// from ~250 down into the artwork, passing through values the pass-1
/// threshold keeps. Any pixel at least this bright that neighbours the
/// removed area is treated as fringe too.
const _fringeLight = 175;

/// How far (pixels) the fringe shave may travel inward from the removed
/// background. The shadow band is ~10px; the limit keeps large white panels
/// inside the design untouched even if they open toward the edge somewhere.
const _fringeDepth = 18;

String splashStats = '';

img.Image _removeBorderWhite(img.Image src) {
  final w = src.width;
  final h = src.height;
  final n = w * h;

  final rs = Int32List(n);
  final gs = Int32List(n);
  final bs = Int32List(n);
  for (var y = 0; y < h; y++) {
    for (var x = 0; x < w; x++) {
      final i = y * w + x;
      final p = src.getPixel(x, y);
      rs[i] = p.r.toInt();
      gs[i] = p.g.toInt();
      bs[i] = p.b.toInt();
    }
  }

  int minChannel(int i) {
    final r = rs[i], g = gs[i], b = bs[i];
    return r < g ? (r < b ? r : b) : (g < b ? g : b);
  }

  bool isWhite(int i) => rs[i] >= _white && gs[i] >= _white && bs[i] >= _white;

  // Pass 1: flood fill from the border through near-white pixels only, so
  // white enclosed by the artwork (text, highlights) survives.
  final removed = List<bool>.filled(n, false);
  final queue = <int>[];
  void seed(int i) {
    if (!removed[i] && isWhite(i)) {
      removed[i] = true;
      queue.add(i);
    }
  }

  for (var x = 0; x < w; x++) {
    seed(x);
    seed((h - 1) * w + x);
  }
  for (var y = 0; y < h; y++) {
    seed(y * w);
    seed(y * w + w - 1);
  }
  var head = 0;
  while (head < queue.length) {
    final i = queue[head++];
    final x = i % w;
    final y = i ~/ w;
    if (x > 0) seed(i - 1);
    if (x < w - 1) seed(i + 1);
    if (y > 0) seed(i - w);
    if (y < h - 1) seed(i + w);
  }
  final pass1Count = removed.where((r) => r).length;

  // Feather pass 1's hard edge into an alpha mask.
  final alpha = Int32List(n)..fillRange(0, n, 255);
  for (var i = 0; i < n; i++) {
    if (removed[i]) alpha[i] = 0;
  }
  for (var y = 0; y < h; y++) {
    for (var x = 0; x < w; x++) {
      final i = y * w + x;
      if (removed[i]) continue;
      final touch = (x > 0 && removed[i - 1]) ||
          (x < w - 1 && removed[i + 1]) ||
          (y > 0 && removed[i - w]) ||
          (y < h - 1 && removed[i + w]);
      if (touch) {
        final a = 255 - minChannel(i);
        alpha[i] = a < _featherSnap ? 0 : a;
      }
    }
  }

  // Pass 2: shave the soft shadow / faint fringe that hugs the removed
  // background. Breadth-first from every transparent pixel, walking only
  // through light pixels and at most _fringeDepth steps inward.
  final fringe = List<bool>.filled(n, false);
  final fq = <int>[];
  final fd = <int>[];
  for (var i = 0; i < n; i++) {
    if (alpha[i] == 0) {
      fringe[i] = true;
      fq.add(i);
      fd.add(0);
    }
  }
  var fhead = 0;
  var shavedCount = 0;
  while (fhead < fq.length) {
    final i = fq[fhead];
    final d = fd[fhead];
    fhead++;
    if (d >= _fringeDepth) continue;
    final x = i % w;
    final y = i ~/ w;
    void spread(int j) {
      if (!fringe[j] && minChannel(j) >= _fringeLight) {
        fringe[j] = true;
        fq.add(j);
        fd.add(d + 1);
        if (alpha[j] > 0) shavedCount++;
      }
    }

    if (x > 0) spread(i - 1);
    if (x < w - 1) spread(i + 1);
    if (y > 0) spread(i - w);
    if (y < h - 1) spread(i + w);
  }

  // Final mask: pass-1 removal + fringe shave, then feather once more so
  // the artwork's own edge fades softly into the gradient.
  final out = img.Image(width: w, height: h, numChannels: 4);
  for (var i = 0; i < n; i++) {
    if (fringe[i]) removed[i] = true;
  }
  for (var y = 0; y < h; y++) {
    for (var x = 0; x < w; x++) {
      final i = y * w + x;
      var a = 0;
      if (!removed[i]) {
        a = 255;
        final touch = (x > 0 && removed[i - 1]) ||
            (x < w - 1 && removed[i + 1]) ||
            (y > 0 && removed[i - w]) ||
            (y < h - 1 && removed[i + w]);
        if (touch) {
          final f = 255 - minChannel(i);
          a = f < _featherSnap ? 0 : f;
        }
      }
      out.setPixelRgba(x, y, rs[i], gs[i], bs[i], a);
    }
  }

  final p1 = (pass1Count * 100 / n).toStringAsFixed(1);
  final p2 = (shavedCount * 100 / n).toStringAsFixed(1);
  splashStats = '$p1% white + $p2% shadow fringe removed';
  return out;
}
