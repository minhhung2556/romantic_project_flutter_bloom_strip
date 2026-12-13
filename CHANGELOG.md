## [1.0.0] - 13/12/2026

* **New**:
  * `BloomStrip`: an endless, self-scrolling strip of photos. The photos near the pointer, or near the middle, bloom into a cluster of large photos.
  * `BloomStrip.images` builds a strip from a list of `ImageProvider`s.
  * `BloomStripController` with `goTo`, `step` and `focusedIndex`.
  * Touch drag, tap to bring a photo to the middle and tap again to open it, keyboard browsing, mouse wheel and an optional pointer `cursor` widget.
  * The strip stands still while a mouse is over it, after a touch, while it has keyboard focus, when `paused` is true and when animations are disabled.
  * Photos are built only near the visible part of the strip.
  * `bloomSpread` sets how far the neighbours of the focused photo fly apart.
* **Example**:
  * An example app with a pointer label, a controller and a pause button.
