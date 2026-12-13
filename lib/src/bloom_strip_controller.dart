import 'package:flutter/foundation.dart';

/// Moves a `BloomStrip` from code and tells which photo is in focus.
///
/// Create it once, pass it to `BloomStrip.controller` and dispose it with the
/// widget that owns it.
class BloomStripController extends ChangeNotifier {
  void Function(int index)? _goTo;
  int _focusedIndex = -1;

  /// The index of the photo in focus, or -1 before the strip is laid out.
  int get focusedIndex => _focusedIndex;

  /// Whether a strip is attached.
  bool get isAttached => _goTo != null;

  /// Brings the photo at [index] to the middle by the shortest way round.
  void goTo(int index) => _goTo?.call(index);

  /// Moves the focus by [delta] photos; a negative [delta] moves back.
  void step(int delta) {
    if (_focusedIndex >= 0) _goTo?.call(_focusedIndex + delta);
  }

  /// Used by the strip to attach itself.
  void attach(void Function(int index) goTo) => _goTo = goTo;

  /// Used by the strip to detach itself.
  void detach() => _goTo = null;

  /// Used by the strip to report the focused photo.
  void updateFocus(int index) {
    if (index == _focusedIndex) return;
    _focusedIndex = index;
    notifyListeners();
  }
}
