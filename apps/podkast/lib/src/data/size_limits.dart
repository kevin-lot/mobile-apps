/// The largest files that the app reads from a server.
library;

import '../models/byte_size.dart';

/// The largest audio file.
final maxAudioBytes = ByteSize(2 * 1024 * 1024 * 1024);

/// The largest cover: the largest ones are a few MB.
final maxCoverBytes = ByteSize(20 * 1024 * 1024);

/// The largest feed: the longest feeds are about 20 MB.
final maxFeedBytes = ByteSize(50 * 1024 * 1024);
