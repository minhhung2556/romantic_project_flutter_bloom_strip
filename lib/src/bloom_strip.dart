import 'dart:math' as math;

import 'package:flutter/gestures.dart';
import 'package:flutter/scheduler.dart';
import 'package:flutter/services.dart';
import 'package:flutter/widgets.dart';
import 'package:flutter_motion_gate/flutter_motion_gate.dart';

import 'bloom_math.dart';
import 'bloom_strip_controller.dart';

/// An endless strip of tiny photos that runs by itself.
///
/// The photos near the pointer, or near the middle when no mouse is over the
/// strip, bloom into a loose cluster of large photos. The photo in focus is
/// the largest and is painted above the others.
///
/// Photos are built only when they come near the visible part of the strip,
/// so [itemBuilder] is the place to start loading an image.
///
/// The strip stands still while a mouse is over it, after a touch, while it
/// has keyboard focus, when [paused] is true and when animations are not
/// allowed (see `flutter_motion_gate` and the system reduce-motion setting).
class BloomStrip extends StatefulWidget {
  /// Creates a strip of [itemCount] photos made by [itemBuilder].
  const BloomStrip({
    super.key,
    required this.itemCount,
    required this.itemBuilder,
    this.onOpen,
    this.onFocusChanged,
    this.controller,
    this.cursor,
    this.paused = false,
    this.autofocus = false,
    this.itemSize = const Size(24, 16),
    this.pitch = 28,
    this.speed = 32,
    this.loadMargin = 400,
    this.maxBloomRadius = 150,
    this.maxBloomHeight = 100,
    this.bloomSpread = 0.5,
    this.restDuration = const Duration(milliseconds: 2500),
    this.semanticLabel,
  }) : assert(itemCount >= 0),
       assert(pitch > 0),
       assert(speed >= 0),
       assert(bloomSpread >= 0);

  /// Creates a strip from a list of [images].
  BloomStrip.images({
    Key? key,
    required List<ImageProvider> images,
    ValueChanged<int>? onOpen,
    ValueChanged<int>? onFocusChanged,
    BloomStripController? controller,
    Widget? cursor,
    bool paused = false,
    bool autofocus = false,
    Size itemSize = const Size(24, 16),
    double pitch = 28,
    double speed = 32,
    double loadMargin = 400,
    double maxBloomRadius = 150,
    double maxBloomHeight = 100,
    double bloomSpread = 0.5,
    Duration restDuration = const Duration(milliseconds: 2500),
    String? semanticLabel,
  }) : this(
         key: key,
         itemCount: images.length,
         itemBuilder: (context, index) => Image(
           image: images[index],
           fit: BoxFit.cover,
           gaplessPlayback: true,
           excludeFromSemantics: true,
         ),
         onOpen: onOpen,
         onFocusChanged: onFocusChanged,
         controller: controller,
         cursor: cursor,
         paused: paused,
         autofocus: autofocus,
         itemSize: itemSize,
         pitch: pitch,
         speed: speed,
         loadMargin: loadMargin,
         maxBloomRadius: maxBloomRadius,
         maxBloomHeight: maxBloomHeight,
         bloomSpread: bloomSpread,
         restDuration: restDuration,
         semanticLabel: semanticLabel,
       );

  /// Number of photos on the strip. The strip loops over them forever.
  final int itemCount;

  /// Builds the photo at an index. It is called only for photos near the
  /// visible part of the strip. It is laid out at [itemSize] and grows from
  /// there, so it should fill the space it is given.
  final IndexedWidgetBuilder itemBuilder;

  /// Called with the index of a photo when it is opened: a click with a mouse,
  /// a second tap on the focused photo with a finger, or Enter.
  final ValueChanged<int>? onOpen;

  /// Called with the index of the photo in focus whenever it changes.
  final ValueChanged<int>? onFocusChanged;

  /// Moves the strip from code and reports the focused photo.
  final BloomStripController? controller;

  /// A widget that follows a mouse pointer over the strip, for example a round
  /// label. It is not shown for touch.
  final Widget? cursor;

  /// Holds the strip still while true.
  final bool paused;

  /// Whether the strip takes keyboard focus when it is first built.
  final bool autofocus;

  /// Size of a photo on the strip, before it blooms.
  final Size itemSize;

  /// Distance between the centres of two photos.
  final double pitch;

  /// Speed of the strip in logical pixels per second.
  final double speed;

  /// How far outside the visible part, in logical pixels, photos are built.
  final double loadMargin;

  /// Largest reach of the bloom, in logical pixels. A narrow strip uses less.
  final double maxBloomRadius;

  /// Largest height of the photo in focus, in logical pixels. A short strip
  /// uses less.
  final double maxBloomHeight;

  /// How far the neighbours of the focused photo fly apart, from 0 (they stay
  /// in place) to 1 (the widest spread).
  final double bloomSpread;

  /// How long the strip waits after a touch before it runs again.
  final Duration restDuration;

  /// Accessible name of the strip.
  final String? semanticLabel;

  @override
  State<BloomStrip> createState() => _BloomStripState();
}

class _Item {
  double scale = 1;
  double dx = 0;
  double dy = 0;
  int layer = 0;
}

class _BloomStripState extends State<BloomStrip>
    with SingleTickerProviderStateMixin {
  late final Ticker _ticker;
  final Map<int, _Item> _items = <int, _Item>{};
  final FocusNode _focusNode = FocusNode(debugLabel: 'BloomStrip');

  Size _size = Size.zero;
  double _pos = 0; // line position of the left edge of the strip
  double? _goal;
  int _goalIndex = 0; // index the strip is moving to while _goal is set
  double _now = 0; // seconds since the strip was mounted
  double _restUntil = 0;
  double _last = 0;
  Offset? _pointer; // local position of a mouse, null when none is over
  bool _touching = false;
  bool _reduce = false;
  PointerDeviceKind _lastKind = PointerDeviceKind.mouse;
  int? _focusK;
  bool _centred = false;

  @override
  void initState() {
    super.initState();
    _ticker = createTicker(_onTick)..start();
    widget.controller?.attach(_goToIndex);
  }

  @override
  void didChangeDependencies() {
    super.didChangeDependencies();
    _reduce =
        MediaQuery.maybeDisableAnimationsOf(context) == true ||
        !MotionGate.of(context);
  }

  @override
  void didUpdateWidget(BloomStrip oldWidget) {
    super.didUpdateWidget(oldWidget);
    if (oldWidget.controller != widget.controller) {
      oldWidget.controller?.detach();
      widget.controller?.attach(_goToIndex);
    }
    if (oldWidget.itemCount != widget.itemCount) _items.clear();
  }

  @override
  void dispose() {
    _ticker.dispose();
    _focusNode.dispose();
    widget.controller?.detach();
    super.dispose();
  }

  bool get _keyboardFocus =>
      _focusNode.hasFocus &&
      FocusManager.instance.highlightMode == FocusHighlightMode.traditional;

  void _goToIndex(int index) {
    final n = widget.itemCount;
    if (n == 0 || _size.width <= 0) return;
    final loop = n * widget.pitch;
    var target = positiveMod(index, n) * widget.pitch - _size.width / 2;
    target += ((_pos - target) / loop).roundToDouble() * loop;
    _goal = target;
    _goalIndex = positiveMod(index, n);
    _pointer = null;
    _restUntil = _now + widget.restDuration.inMilliseconds / 1000;
  }

  void _onTick(Duration elapsed) {
    _now = elapsed.inMicroseconds / 1e6;
    final dt = math.min(0.05, _now - _last);
    _last = _now;
    if (_update(dt) && mounted) setState(() {});
  }

  /// Advances the strip by [dt] seconds. Returns whether anything changed.
  bool _update(double dt) {
    final n = widget.itemCount;
    final w = _size.width;
    final h = _size.height;
    if (n == 0 || w <= 0 || h <= 0) return false;
    var changed = false;
    if (!_centred) {
      _centred = true;
      _pos = -w / 2;
      changed = true;
    }
    final goal = _goal;
    if (goal != null) {
      final next = _reduce ? goal : _pos + (goal - _pos) * _ease(0.2, dt);
      if ((goal - next).abs() < 0.3) {
        _pos = goal;
        _goal = null;
      } else {
        _pos = next;
      }
      changed = true;
    } else {
      final running =
          !widget.paused &&
          !_reduce &&
          !_touching &&
          _pointer == null &&
          _now > _restUntil &&
          !_keyboardFocus;
      if (running && widget.speed > 0) {
        _pos += widget.speed * dt;
        changed = true;
      }
    }

    final pitch = widget.pitch;
    final radius = math.min(widget.maxBloomRadius, w * 0.42);
    final bigH = math.min(widget.maxBloomHeight, h * 0.36);
    final peak = bigH / widget.itemSize.height;
    final reachY = math.max(0.0, h / 2 - bigH * 0.45 - 8);
    final fx = _pointer != null ? _pointer!.dx + _pos : _pos + w / 2;
    final focusK = (fx / pitch).round();
    final targets = <int, BloomTarget>{};
    final from = ((fx - radius) / pitch).floor();
    final to = ((fx + radius) / pitch).ceil();
    for (var k = from; k <= to; k++) {
      targets[k] = bloomTarget(
        index: k,
        count: n,
        distance: k * pitch - fx,
        isFocus: k == focusK,
        radius: radius,
        peak: peak,
        reachY: reachY,
        spreadFactor: widget.bloomSpread,
      );
    }
    if (focusK != _focusK) {
      _focusK = focusK;
      final index = positiveMod(focusK, n);
      widget.controller?.updateFocus(index);
      widget.onFocusChanged?.call(index);
      changed = true;
    }
    final ease = _reduce ? 1.0 : _ease(0.16, dt);
    for (final k in <int>{..._items.keys, ...targets.keys}) {
      final target = targets[k] ?? BloomTarget.rest;
      final item = _items.putIfAbsent(k, _Item.new);
      final ds = target.scale - item.scale;
      final dx = target.dx - item.dx;
      final dy = target.dy - item.dy;
      if (ds.abs() < 0.01 && dx.abs() < 0.3 && dy.abs() < 0.3) {
        if (item.scale != target.scale ||
            item.dx != target.dx ||
            item.dy != target.dy) {
          changed = true;
        }
        item.scale = target.scale;
        item.dx = target.dx;
        item.dy = target.dy;
      } else {
        item.scale += ds * ease;
        item.dx += dx * ease;
        item.dy += dy * ease;
        changed = true;
      }
      item.layer = target.layer;
      if (targets[k] == null &&
          item.scale == 1 &&
          item.dx == 0 &&
          item.dy == 0) {
        _items.remove(k);
      }
    }
    return changed;
  }

  /// The share of the way covered in [dt] seconds, when [perFrame] is covered
  /// in one frame at 60 frames per second.
  double _ease(double perFrame, double dt) =>
      1 - math.pow(1 - perFrame, dt * 60).toDouble();

  void _open(int index) => widget.onOpen?.call(index);

  void _onItemTap(int k) {
    final n = widget.itemCount;
    if (n == 0) return;
    if (_lastKind == PointerDeviceKind.mouse) {
      _open(positiveMod(k, n));
    } else if (k != _focusK) {
      _goToIndex(positiveMod(k, n));
    } else {
      _open(positiveMod(k, n));
    }
  }

  KeyEventResult _onKey(FocusNode node, KeyEvent event) {
    if (event is KeyUpEvent || widget.itemCount == 0) {
      return KeyEventResult.ignored;
    }
    final n = widget.itemCount;
    final current = _goal != null ? _goalIndex : positiveMod(_focusK ?? 0, n);
    final key = event.logicalKey;
    if (key == LogicalKeyboardKey.arrowRight) {
      _goToIndex(current + 1);
    } else if (key == LogicalKeyboardKey.arrowLeft) {
      _goToIndex(current - 1);
    } else if (key == LogicalKeyboardKey.home) {
      _goToIndex(0);
    } else if (key == LogicalKeyboardKey.end) {
      _goToIndex(n - 1);
    } else if (key == LogicalKeyboardKey.enter ||
        key == LogicalKeyboardKey.numpadEnter) {
      _open(current);
    } else {
      return KeyEventResult.ignored;
    }
    return KeyEventResult.handled;
  }

  void _setPointer(Offset? value) {
    _pointer = value;
    if (mounted) setState(() {});
  }

  @override
  Widget build(BuildContext context) {
    final n = widget.itemCount;
    return Semantics(
      container: true,
      label: widget.semanticLabel,
      child: Focus(
        focusNode: _focusNode,
        autofocus: widget.autofocus,
        onKeyEvent: _onKey,
        onFocusChange: (_) => setState(() {}),
        child: MouseRegion(
          onHover: (e) {
            if (e.kind == PointerDeviceKind.mouse) {
              _lastKind = PointerDeviceKind.mouse;
              _setPointer(e.localPosition);
            }
          },
          onExit: (_) => _setPointer(null),
          child: Listener(
            onPointerDown: (e) {
              _lastKind = e.kind;
              if (e.kind != PointerDeviceKind.mouse) {
                _touching = true;
                _goal = null;
              }
            },
            onPointerUp: _onPointerEnd,
            onPointerCancel: _onPointerEnd,
            onPointerSignal: (event) {
              if (event is! PointerScrollEvent) return;
              if (event.scrollDelta.dx.abs() > event.scrollDelta.dy.abs()) {
                return;
              }
              GestureBinding.instance.pointerSignalResolver.register(event, (
                _,
              ) {
                _goal = null;
                _pos += event.scrollDelta.dy;
                setState(() {});
              });
            },
            child: GestureDetector(
              behavior: HitTestBehavior.opaque,
              supportedDevices: const <PointerDeviceKind>{
                PointerDeviceKind.touch,
                PointerDeviceKind.stylus,
                PointerDeviceKind.invertedStylus,
              },
              onHorizontalDragUpdate: (d) {
                _pos -= d.delta.dx;
                setState(() {});
              },
              child: LayoutBuilder(
                builder: (context, constraints) {
                  _size = constraints.biggest.isFinite
                      ? constraints.biggest
                      : Size(
                          constraints.maxWidth.isFinite
                              ? constraints.maxWidth
                              : 0,
                          constraints.maxHeight.isFinite
                              ? constraints.maxHeight
                              : widget.itemSize.height * 12,
                        );
                  if (n == 0) return SizedBox.fromSize(size: _size);
                  return ClipRect(
                    child: SizedBox.fromSize(
                      size: _size,
                      child: Stack(
                        clipBehavior: Clip.none,
                        children: [
                          ..._buildItems(context),
                          if (widget.cursor != null && _pointer != null)
                            Positioned(
                              left: _pointer!.dx,
                              top: _pointer!.dy,
                              child: FractionalTranslation(
                                translation: const Offset(-0.5, -0.5),
                                child: IgnorePointer(child: widget.cursor),
                              ),
                            ),
                        ],
                      ),
                    ),
                  );
                },
              ),
            ),
          ),
        ),
      ),
    );
  }

  void _onPointerEnd(PointerEvent e) {
    if (e.kind != PointerDeviceKind.mouse) {
      _touching = false;
      _restUntil = _now + widget.restDuration.inMilliseconds / 1000;
    }
  }

  List<Widget> _buildItems(BuildContext context) {
    final n = widget.itemCount;
    final w = _size.width;
    final h = _size.height;
    final pitch = widget.pitch;
    final from = ((_pos - widget.loadMargin) / pitch).floor();
    final to = ((_pos + w + widget.loadMargin) / pitch).ceil();
    final plain = <Widget>[];
    final active = <MapEntry<int, Widget>>[];
    for (var k = from; k <= to; k++) {
      final item = _items[k];
      Widget child = SizedBox.fromSize(
        size: widget.itemSize,
        child: widget.itemBuilder(context, positiveMod(k, n)),
      );
      child = GestureDetector(
        behavior: HitTestBehavior.opaque,
        onTap: () => _onItemTap(k),
        child: child,
      );
      if (item != null) {
        child = Transform(
          alignment: Alignment.center,
          transform: Matrix4.translationValues(item.dx, item.dy, 0)
            ..scaleByDouble(item.scale, item.scale, 1, 1),
          child: child,
        );
      }
      final positioned = Positioned(
        key: ValueKey<int>(k),
        left: k * pitch - _pos - widget.itemSize.width / 2,
        top: h / 2 - widget.itemSize.height / 2,
        child: child,
      );
      if (item == null) {
        plain.add(positioned);
      } else {
        active.add(MapEntry<int, Widget>(item.layer, positioned));
      }
    }
    active.sort((a, b) => a.key.compareTo(b.key));
    return <Widget>[...plain, ...active.map((e) => e.value)];
  }
}
