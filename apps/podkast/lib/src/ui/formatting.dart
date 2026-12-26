import 'dart:io';

import '../models/byte_size.dart';

const _entities = {
  '&amp;': '&', '&lt;': '<', '&gt;': '>', '&quot;': '"', //
  '&#39;': "'", '&apos;': "'", '&nbsp;': ' ',
};

const _monthNames = [
  'Jan', 'Feb', 'Mar', 'Apr', 'May', 'Jun', //
  'Jul', 'Aug', 'Sep', 'Oct', 'Nov', 'Dec',
];

final _tag = RegExp(r'<[^>]*>');
final _whitespace = RegExp(r'\s+');

/// The last part of the path of [folder]: `Download` for
/// `/storage/emulated/0/Download/`.
String folderName(Directory folder) => folder.path
    .split('/')
    .lastWhere((part) => part.isNotEmpty, orElse: () => '/');

/// `512 KB`, `42 MB`, `1.3 GB` (1 KB = 1024 bytes).
String formatBytes(ByteSize bytes) {
  const units = ['B', 'KB', 'MB', 'GB', 'TB'];
  var value = bytes.value.toDouble();
  var unit = 0;
  while (value >= 1024 && unit < units.length - 1) {
    value /= 1024;
    unit++;
  }
  final digits = unit >= 3 && value < 10 ? 1 : 0;
  return '${value.toStringAsFixed(digits)} ${units[unit]}';
}

/// `24 Nov 2026`, in local time.
String formatDate(DateTime date) {
  final local = date.toLocal();
  return '${local.day} ${_monthNames[local.month - 1]} ${local.year}';
}

/// `1 h 05 min`, `42 min` or `30 s`.
String formatDuration(Duration duration) {
  final hours = duration.inHours;
  final minutes = duration.inMinutes.remainder(60);
  if (hours > 0) return '$hours h ${minutes.toString().padLeft(2, '0')} min';
  if (minutes > 0) return '$minutes min';
  return '${duration.inSeconds} s';
}

/// `1 episode` or `12 episodes`.
String formatEpisodeCount(int count) =>
    count == 1 ? '1 episode' : '$count episodes';

/// The date of a file on the device: [formatDate], or `2026` for 1 January,
/// which is most often a tag with only a year.
String formatFileDate(DateTime date) {
  final local = date.toLocal();
  return local.month == 1 && local.day == 1
      ? '${local.year}'
      : formatDate(local);
}

/// `1 podcast`, `12 podcasts`.
String formatPodcastCount(int count) =>
    count == 1 ? '1 podcast' : '$count podcasts';

/// Clock-style position: `1:02:03` or `2:03`.
String formatPosition(Duration position) {
  final hours = position.inHours;
  final minutes = position.inMinutes.remainder(60);
  final seconds = position.inSeconds.remainder(60).toString().padLeft(2, '0');
  if (hours > 0) return '$hours:${minutes.toString().padLeft(2, '0')}:$seconds';
  return '$minutes:$seconds';
}

/// Turns a feed's HTML description into a single line of plain text.
String plainText(String html) {
  var text = html.replaceAll(_tag, ' ');
  _entities.forEach((entity, char) => text = text.replaceAll(entity, char));
  return text.replaceAll(_whitespace, ' ').trim();
}

/// Where the user finds [file]: `Download/podkast-backup-2026-12-10.sqlite`.
String savedAt(Directory folder, File file) =>
    '${folderName(folder)}/${file.uri.pathSegments.last}';
