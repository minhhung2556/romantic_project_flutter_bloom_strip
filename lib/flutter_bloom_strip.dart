/// An endless, self-scrolling strip of tiny photos whose neighbours of the
/// pointer bloom into a loose cluster of large photos.
library;

export 'src/bloom_math.dart'
    show BloomTarget, bloomRandom, bloomTarget, positiveMod;
export 'src/bloom_strip.dart';
export 'src/bloom_strip_controller.dart';
