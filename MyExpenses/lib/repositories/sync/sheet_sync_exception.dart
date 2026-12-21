/// What went wrong with the Google Sheet.
enum SheetSyncCode {
  /// No answer: offline, too slow, or the link is not open to "Anyone" (a
  /// browser cannot tell these apart). A push may be saved or not.
  noReply,

  /// The secret key does not match the script's key.
  badKey,

  /// The Sheet was changed by another device.
  conflict,

  /// Another sync is running in the script.
  busy,

  /// The script, its key, or a tab is missing.
  setup,

  /// The last push stopped halfway, so the Sheet has only part of the data.
  incomplete,

  /// The Sheet has never been written to: there is nothing to load.
  emptySheet,

  /// The script does not know a field this app sends.
  oldScript,

  /// The Sheet was written by a newer version of the app.
  newerData,

  /// A value in the Sheet is not valid: see [SheetSyncException.tab].
  badValue,

  /// This device has no room to store the data.
  storageFull,

  /// An error nobody planned for, here or in the script.
  unexpected,
}

class SheetSyncException implements Exception {
  const SheetSyncException(this.code, {this.tab, this.row, this.column});

  final SheetSyncCode code;

  /// The place in the Sheet, for [SheetSyncCode.badValue]. The header is
  /// row 1.
  final String? tab;
  final int? row;
  final String? column;

  @override
  String toString() =>
      'SheetSyncException(${code.name}'
      '${tab == null ? '' : ', $tab row $row $column'})';
}
