# Romantic Project - Flutter Bloom Strip

An endless strip of tiny photos that runs by itself. The photos near the pointer bloom into a loose cluster of large photos, and the one in the middle is the largest.

![Demo](./demo.gif)

## Features

- **Endless:** the strip loops over its photos forever and runs at a steady speed.
- **Bloom:** the photos near a mouse pointer, or near the middle when there is none, grow into a cluster that is scattered above and below the strip. Every photo always blooms the same way.
- **Lazy:** a photo is built only when it comes near the visible part of the strip, so images load on demand.
- **Stops when you want to look:** the strip stands still while a mouse is over it, after a touch, while it has keyboard focus, when `paused` is true and when animations are not allowed.
- **Touch and keyboard:** drag with a finger, tap a photo to bring it to the middle and tap again to open it; arrow keys, `Home` and `End` browse and `Enter` opens.
- **Pointer label:** an optional widget, such as a round label, follows the mouse.
- **Motion aware:** follows [`flutter_motion_gate`](https://pub.dev/packages/flutter_motion_gate) and the system reduce-motion setting.
- **Any content:** build every photo yourself, or pass a list of `ImageProvider`s to `BloomStrip.images`.

## Usage samples

The [example](https://pub.dev/packages/flutter_bloom_strip/example) shows a strip with a pointer label, a controller and a pause button. The samples below cover options that the example does not show.

**A strip of images**

```dart
BloomStrip.images(
  images: [
    for (final url in urls) NetworkImage(url),
  ],
  onOpen: (index) => openPhoto(index),
)
```

The strip fills the space it is given, so give it a height, for example with `SizedBox` or `Expanded`.

**Size the images for the bloom**

A photo is laid out at `itemSize` (24 x 16) and grows to about six times that size, so decode it larger than it first appears.

```dart
BloomStrip(
  itemCount: urls.length,
  itemBuilder: (context, index) => Image.network(
    '${urls[index]}?w=240',
    fit: BoxFit.cover,
    gaplessPlayback: true,
  ),
)
```

**Browse from code**

```dart
final controller = BloomStripController();

BloomStrip(itemCount: 40, itemBuilder: build, controller: controller);

controller.goTo(12);  // bring photo 12 to the middle
controller.step(1);   // move one photo further
controller.focusedIndex;
```

## Customization

| Parameter | Type | Default | Description |
| --- | --- | --- | --- |
| `itemCount` | `int` | required | Number of photos on the strip. |
| `itemBuilder` | `IndexedWidgetBuilder` | required | Builds a photo. Called only for photos near the visible part. |
| `onOpen` | `ValueChanged<int>?` | `null` | A photo is opened: mouse click, second tap with a finger, or `Enter`. |
| `onFocusChanged` | `ValueChanged<int>?` | `null` | The photo in focus changes. |
| `controller` | `BloomStripController?` | `null` | `goTo`, `step` and `focusedIndex`. |
| `cursor` | `Widget?` | `null` | A widget that follows a mouse pointer. |
| `paused` | `bool` | `false` | Holds the strip still. |
| `autofocus` | `bool` | `false` | Takes keyboard focus when first built. |
| `itemSize` | `Size` | `Size(24, 16)` | Size of a photo on the strip. |
| `pitch` | `double` | `28` | Distance between the centres of two photos. |
| `speed` | `double` | `32` | Speed in logical pixels per second. |
| `loadMargin` | `double` | `400` | How far outside the visible part photos are built. |
| `maxBloomRadius` | `double` | `150` | Largest reach of the bloom. |
| `maxBloomHeight` | `double` | `100` | Largest height of the photo in focus. |
| `bloomSpread` | `double` | `0.5` | How far the neighbours fly apart, from `0` (stay in place) to `1` (widest). |
| `restDuration` | `Duration` | `2500 ms` | How long the strip waits after a touch. |
| `semanticLabel` | `String?` | `null` | Accessible name of the strip. |

## Development environment

- Flutter 3.50.1 (Dart 3.14.0) on the stable channel.
- Requires Dart `^3.13.0` and Flutter `>=3.47.0`.
- Run `flutter analyze` and `flutter test` in the package folder, and run the example from `example/`.
