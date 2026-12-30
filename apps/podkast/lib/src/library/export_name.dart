/// The name of a file that Podkast writes in Download: see [exportName].
library;

/// `podkast-<kind>-<yyyy-mm-dd>.<extension>`, with the day of [at].
String exportName({
  required DateTime at,
  required String extension,
  required String kind,
}) {
  final day =
      '${at.year.toString().padLeft(4, '0')}-'
      '${at.month.toString().padLeft(2, '0')}-'
      '${at.day.toString().padLeft(2, '0')}';
  return 'podkast-$kind-$day.$extension';
}
