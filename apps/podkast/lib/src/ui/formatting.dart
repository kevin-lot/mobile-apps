import 'dart:io';

import '../models/byte_size.dart';
import 'texts.dart';

const _entities = {
  '&amp;': '&', '&lt;': '<', '&gt;': '>', '&quot;': '"', //
  '&#39;': "'", '&apos;': "'", '&nbsp;': ' ',
};

final _tag = RegExp(r'<[^>]*>');
final _whitespace = RegExp(r'\s+');

/// The numbers, the dates and the durations in the language of the user.
extension Formatting on PodkastTexts {
  /// `512 KB`, `42 MB`, `1.3 GB` (1 KB = 1024 bytes).
  String formatBytes(ByteSize bytes) {
    final units = [
      sizeBytes,
      sizeKilobytes,
      sizeMegabytes,
      sizeGigabytes,
      sizeTerabytes,
    ];
    var value = bytes.value.toDouble();
    var unit = 0;
    while (value >= 1024 && unit < units.length - 1) {
      value /= 1024;
      unit++;
    }
    final size = unit >= 3 && value < 10 ? decimal(value: value) : value.toStringAsFixed(0);
    return units[unit](size: size);
  }

  /// `24 Nov 2026`, in local time.
  String formatDate(DateTime date) {
    return this.date(date: date.toLocal());
  }

  /// `1 h 05 min`, `42 min` or `30 s`.
  String formatDuration(Duration duration) {
    final hours = duration.inHours;
    final minutes = duration.inMinutes.remainder(60);
    if (hours > 0) {
      return hoursMinutes(
        hours: hours,
        minutes: minutes.toString().padLeft(2, '0'),
      );
    }
    if (minutes > 0) return minutesShort(minutes: minutes);
    return secondsShort(seconds: duration.inSeconds);
  }

  /// The date of a file on the device: [formatDate], or `2026` for 1 January,
  /// which is most often a tag with only a year.
  String formatFileDate(DateTime date) {
    final local = date.toLocal();
    return local.month == 1 && local.day == 1 ? '${local.year}' : formatDate(local);
  }
}

/// The last part of the path of [folder]: `Download` for
/// `/storage/emulated/0/Download/`.
String folderName(Directory folder) {
  return folder.path
      .split('/')
      .lastWhere(
        (part) => part.isNotEmpty,
        orElse: () => '/',
      );
}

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
String savedAt(
  Directory folder,
  File file,
) {
  return '${folderName(folder)}/${file.uri.pathSegments.last}';
}
