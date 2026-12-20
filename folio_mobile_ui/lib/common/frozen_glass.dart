import 'dart:async';
import 'dart:ui' as ui;

import 'package:flutter/material.dart';
import 'package:flutter/rendering.dart';
import 'package:flutter/scheduler.dart';

/// The "frozen" glass of every Üveg sheet and dialog.
///
/// Live glass re-blurs what is behind it on every frame; on a phone-sized
/// sheet that cost 15.9 ms per frame on the Redmi (120 Hz budget: 8.3 ms)
/// and the opening stuttered. But what is behind a sheet or dialog does not
/// change while it is open, so the page is photographed ONCE when the
/// popup opens, blurred once, and the sheet then only shows that picture:
/// a plain image draw per frame (user, 2026-11-20).
///
/// Only for popup routes (sheets, dialogs): there the page behind is
/// covered by the modal barrier and cannot scroll. Anywhere else the
/// caller keeps live glass.
class FrozenBackdrop {
  FrozenBackdrop._();

  /// Wraps the whole app; the photo is taken of this boundary.
  static final GlobalKey rootKey = GlobalKey(debugLabel: 'FrozenBackdrop');

  static Widget wrapApp(Widget app) =>
      RepaintBoundary(key: rootKey, child: app);

  /// Resolution of the photo relative to logical pixels. It gets blurred
  /// anyway, so a low resolution looks the same and is much cheaper.
  static const double photoScale = 0.5;

  /// Whether [context] sits in a popup (sheet, dialog), where a frozen
  /// background is correct.
  static bool canFreeze(BuildContext context) =>
      ModalRoute.of(context) is PopupRoute;
}

class FrozenGlass extends StatefulWidget {
  const FrozenGlass({
    super.key,
    required this.borderRadius,
    required this.tint,
    required this.blurSigma,
    required this.rim,
    required this.child,
    this.saturation = 1.25,
    this.highlight = 0.10,
  });

  final BorderRadius borderRadius;

  /// Laid over the blurred picture (the glass colour).
  final Color tint;

  /// Blur strength in logical pixels.
  final double blurSigma;

  /// The lit 0.8 px edge.
  final Color rim;

  /// Colour boost of the blurred picture, like real glass (1 = none).
  final double saturation;

  /// Strength of the light catching the top edge (0 = none).
  final double highlight;

  final Widget child;

  @override
  State<FrozenGlass> createState() => _FrozenGlassState();
}

class _FrozenGlassState extends State<FrozenGlass> {
  ui.Image? _photo;
  Offset _photoOrigin = Offset.zero;

  @override
  void initState() {
    super.initState();
    // After the popup's first frame: the sheet is still below the screen
    // and the dialog fully transparent, the barrier not drawn yet, so the
    // photo shows just the page behind.
    SchedulerBinding.instance.addPostFrameCallback((_) => _capture());
  }

  bool _froze = false;

  void _capture() {
    if (!mounted) return;
    final ro = FrozenBackdrop.rootKey.currentContext?.findRenderObject();
    if (ro is! RenderRepaintBoundary || !ro.attached) return;
    _froze = true;
    GlassFreeze.popupOpened(ro, MediaQuery.devicePixelRatioOf(context));
    ui.Image? raw;
    try {
      raw = ro.toImageSync(pixelRatio: FrozenBackdrop.photoScale);
      final w = raw.width, h = raw.height;
      final rec = ui.PictureRecorder();
      final canvas = Canvas(rec);
      final sigma = widget.blurSigma * FrozenBackdrop.photoScale;
      canvas.drawImage(
        raw,
        Offset.zero,
        Paint()
          ..imageFilter = ui.ImageFilter.compose(
            outer: ColorFilter.matrix(_saturationMatrix(widget.saturation)),
            inner: ui.ImageFilter.blur(
                sigmaX: sigma, sigmaY: sigma, tileMode: TileMode.clamp),
          ),
      );
      // what the glass really sees: the page under the modal barrier
      final barrier = ModalRoute.of(context)?.barrierColor;
      if (barrier != null && barrier.a > 0) {
        canvas.drawRect(Rect.fromLTWH(0, 0, w.toDouble(), h.toDouble()),
            Paint()..color = barrier);
      }
      final picture = rec.endRecording();
      final blurred = picture.toImageSync(w, h);
      picture.dispose();
      _photoOrigin = ro.localToGlobal(Offset.zero);
      setState(() {
        _photo?.dispose();
        _photo = blurred;
      });
    } catch (_) {
      // No photo: the tinted panel alone still reads as a sheet.
    } finally {
      raw?.dispose();
    }
  }

  @override
  void dispose() {
    _photo?.dispose();
    if (_froze) GlassFreeze.popupClosed();
    super.dispose();
  }

  @override
  Widget build(BuildContext context) {
    return ClipRRect(
      borderRadius: widget.borderRadius,
      child: _FrozenPhoto(
        photo: _photo,
        photoOrigin: _photoOrigin,
        borderRadius: widget.borderRadius,
        // no photo yet (first frame, or a test): a denser glass colour
        tint: _photo == null
            ? widget.tint
                .withValues(alpha: (widget.tint.a + 0.25).clamp(0.0, 1.0))
            : widget.tint,
        highlight: widget.highlight,
        rim: widget.rim,
        // the content's own Material, so list rows' ripples show
        child: Material(type: MaterialType.transparency, child: widget.child),
      ),
    );
  }

  static List<double> _saturationMatrix(double s) {
    const r = 0.2126, g = 0.7152, b = 0.0722;
    final i = 1 - s;
    return [
      r * i + s, g * i, b * i, 0, 0, //
      r * i, g * i + s, b * i, 0, 0, //
      r * i, g * i, b * i + s, 0, 0, //
      0, 0, 0, 1, 0, //
    ];
  }
}

/// Paints the blurred photo behind its child, lined up with the screen
/// wherever the sheet currently is (it slides while opening).
class _FrozenPhoto extends SingleChildRenderObjectWidget {
  const _FrozenPhoto({
    required this.photo,
    required this.photoOrigin,
    required this.borderRadius,
    required this.tint,
    required this.highlight,
    required this.rim,
    super.child,
  });

  final ui.Image? photo;
  final Offset photoOrigin;
  final BorderRadius borderRadius;
  final Color tint;
  final double highlight;
  final Color rim;

  @override
  RenderObject createRenderObject(BuildContext context) => _RenderFrozenPhoto()
    ..photo = photo
    ..photoOrigin = photoOrigin
    ..borderRadius = borderRadius
    ..tint = tint
    ..highlight = highlight
    ..rim = rim;

  @override
  void updateRenderObject(BuildContext context, _RenderFrozenPhoto ro) {
    ro
      ..photo = photo
      ..photoOrigin = photoOrigin
      ..borderRadius = borderRadius
      ..tint = tint
      ..highlight = highlight
      ..rim = rim;
  }
}

/// Paints, back to front: the blurred photo (lined up with the screen
/// wherever the sheet currently is, it slides while opening), the glass
/// colour, the light on the top edge, the content, then the lit rim.
class _RenderFrozenPhoto extends RenderProxyBox {
  ui.Image? _photo;
  set photo(ui.Image? v) {
    if (v == _photo) return;
    _photo = v;
    markNeedsPaint();
  }

  Offset _photoOrigin = Offset.zero;
  set photoOrigin(Offset v) {
    if (v == _photoOrigin) return;
    _photoOrigin = v;
    markNeedsPaint();
  }

  BorderRadius _borderRadius = BorderRadius.zero;
  set borderRadius(BorderRadius v) {
    if (v == _borderRadius) return;
    _borderRadius = v;
    markNeedsPaint();
  }

  Color _tint = const Color(0x00000000);
  set tint(Color v) {
    if (v == _tint) return;
    _tint = v;
    markNeedsPaint();
  }

  double _highlight = 0;
  set highlight(double v) {
    if (v == _highlight) return;
    _highlight = v;
    markNeedsPaint();
  }

  Color _rim = const Color(0x00000000);
  set rim(Color v) {
    if (v == _rim) return;
    _rim = v;
    markNeedsPaint();
  }

  final Paint _photoPaint = Paint()..filterQuality = FilterQuality.medium;

  @override
  void paint(PaintingContext context, Offset offset) {
    final canvas = context.canvas;
    final rect = offset & size;
    final photo = _photo;
    if (photo != null) {
      // where the screen's top-left is, in this box's coordinates
      final screenTopLeft = globalToLocal(_photoOrigin);
      final dst = Rect.fromLTWH(
        offset.dx + screenTopLeft.dx,
        offset.dy + screenTopLeft.dy,
        photo.width / FrozenBackdrop.photoScale,
        photo.height / FrozenBackdrop.photoScale,
      );
      canvas.save();
      canvas.clipRect(rect);
      canvas.drawImageRect(
        photo,
        Rect.fromLTWH(0, 0, photo.width.toDouble(), photo.height.toDouble()),
        dst,
        _photoPaint,
      );
      canvas.restore();
    }
    canvas.drawRect(rect, Paint()..color = _tint);
    if (_highlight > 0) {
      canvas.drawRect(
        rect,
        Paint()
          ..shader = LinearGradient(
            begin: Alignment.topCenter,
            end: Alignment.bottomCenter,
            colors: [
              const Color(0xFFFFFFFF).withValues(alpha: _highlight),
              const Color(0x00FFFFFF),
            ],
            stops: const [0.0, 0.12],
          ).createShader(rect),
      );
    }
    super.paint(context, offset);
    if (_rim.a > 0) {
      // the child may have pushed layers: ask for the canvas again
      context.canvas.drawRRect(
        _borderRadius.toRRect(rect).deflate(0.4),
        Paint()
          ..style = PaintingStyle.stroke
          ..strokeWidth = 0.8
          ..color = _rim,
      );
    }
  }
}

/// Live glass on the page behind a popup, frozen while the popup is open.
///
/// Impeller draws the whole screen again every frame, so while a sheet
/// slid in, the tab bar's and filter bar's live glass behind it was blurred
/// again on every frame too: ~4 ms of a 8.3 ms frame, and 93% of the frames
/// of opening a homework sheet came late (Redmi, 2026-12-20). Behind a popup
/// the page cannot move, so the screen is photographed once (full
/// resolution) when the popup opens, and [FreezableGlass] shows its own
/// piece of that photo instead of the live glass until the last popup
/// closes. Same pixels; with the live glass gone 2 of 366 frames came late.
class GlassFreeze {
  GlassFreeze._();

  static int _open = 0;

  /// The photo and where its top-left was on screen, or null when live.
  static final ValueNotifier<FrozenPhoto?> photo = ValueNotifier(null);

  static void popupOpened(RenderRepaintBoundary root, double pixelRatio) {
    if (_open++ > 0) return;
    try {
      // each frozen bar remembers where it was in the photo: if it moves
      // later (an animation still running), it still shows its own pixels
      for (final crop in _RenderFrozenCrop._all) {
        crop._remember();
      }
      final image = root.toImageSync(pixelRatio: pixelRatio);
      photo.value =
          FrozenPhoto(image, pixelRatio, root.localToGlobal(Offset.zero));
    } catch (_) {
      // no photo: the glass simply stays live
    }
  }

  static void popupClosed() {
    if (_open == 0 || --_open > 0) return;
    // called from a popup's dispose, while the tree is locked: change the
    // notifier just after, and free the image once a frame without it ran
    scheduleMicrotask(() {
      if (_open > 0) return;
      final old = photo.value;
      photo.value = null;
      SchedulerBinding.instance
        ..addPostFrameCallback((_) => old?.image.dispose())
        ..scheduleFrame();
    });
  }
}

class FrozenPhoto {
  const FrozenPhoto(this.image, this.pixelRatio, this.origin);
  final ui.Image image;
  final double pixelRatio;
  final Offset origin;
}

/// Live glass that shows a still photo of itself while a popup is open
/// (see [GlassFreeze]). The child keeps its layout and state, it is just
/// not painted then.
class FreezableGlass extends StatelessWidget {
  const FreezableGlass({super.key, required this.child});

  final Widget child;

  @override
  Widget build(BuildContext context) => ValueListenableBuilder<FrozenPhoto?>(
        valueListenable: GlassFreeze.photo,
        builder: (context, photo, child) =>
            _FrozenCrop(photo: photo, child: child),
        child: child,
      );
}

class _FrozenCrop extends SingleChildRenderObjectWidget {
  const _FrozenCrop({required this.photo, super.child});

  final FrozenPhoto? photo;

  @override
  RenderObject createRenderObject(BuildContext context) =>
      _RenderFrozenCrop()..photo = photo;

  @override
  void updateRenderObject(BuildContext context, _RenderFrozenCrop ro) =>
      ro.photo = photo;
}

class _RenderFrozenCrop extends RenderProxyBox {
  static final Set<_RenderFrozenCrop> _all = {};

  FrozenPhoto? _photo;
  set photo(FrozenPhoto? v) {
    if (identical(v, _photo)) return;
    _photo = v;
    if (v == null) _shot = null;
    markNeedsPaint();
  }

  /// Where this bar was on screen when the photo was taken, or null if it
  /// was not there yet (then it stays live).
  Rect? _shot;

  void _remember() {
    if (!attached || !hasSize) return;
    _shot = MatrixUtils.transformRect(
        getTransformTo(null), (Offset.zero & size).inflate(_margin));
  }

  @override
  void attach(PipelineOwner owner) {
    super.attach(owner);
    _all.add(this);
  }

  @override
  void detach() {
    _all.remove(this);
    super.detach();
  }

  /// Glass casts a shadow and a rim past its box; the photo piece is a bit
  /// bigger so they stay. Around it the photo shows the unchanged page.
  static const double _margin = 24;

  final Paint _paint = Paint()..filterQuality = FilterQuality.none;

  @override
  void paint(PaintingContext context, Offset offset) {
    final p = _photo, shot = _shot;
    if (p == null || shot == null) return super.paint(context, offset);
    // the piece of the photo where the bar was, in photo pixels
    final imageRect = Rect.fromLTWH(
        0, 0, p.image.width.toDouble(), p.image.height.toDouble());
    final src = Rect.fromLTRB(
      (shot.left - p.origin.dx) * p.pixelRatio,
      (shot.top - p.origin.dy) * p.pixelRatio,
      (shot.right - p.origin.dx) * p.pixelRatio,
      (shot.bottom - p.origin.dy) * p.pixelRatio,
    ).intersect(imageRect);
    if (src.isEmpty) return super.paint(context, offset);
    // drawn back at that same spot on screen, whatever transform (scale,
    // slide) this box has now
    final screen = Rect.fromLTRB(
      src.left / p.pixelRatio + p.origin.dx,
      src.top / p.pixelRatio + p.origin.dy,
      src.right / p.pixelRatio + p.origin.dx,
      src.bottom / p.pixelRatio + p.origin.dy,
    );
    final toLocal = Matrix4.tryInvert(getTransformTo(null));
    if (toLocal == null) return;
    final dst = MatrixUtils.transformRect(toLocal, screen).shift(offset);
    context.canvas.drawImageRect(p.image, src, dst, _paint);
  }
}
