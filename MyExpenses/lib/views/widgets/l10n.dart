import 'package:material_ui/material_ui.dart';

import '../../l10n/app_localizations.dart';
import '../../models/category.dart';
import '../../repositories/ledger_repository.dart';
import '../../view_models/auth_view_model.dart';
import '../../view_models/ledger_view_model.dart';
import '../../view_models/sync_view_model.dart';
import 'amount_format.dart';
import 'formatting.dart';

export '../../l10n/app_localizations.dart';
export 'amount_format.dart';
export 'formatting.dart';

extension L10nContext on BuildContext {
  /// The texts in the app language.
  AppLocalizations get l10n => AppLocalizations.of(this);

  /// Amounts in the app language, with or without cents as set.
  AmountFormat get amounts => AmountFormat(
    l10n.localeName,
    showCents: AmountSettings.showCentsOf(this),
  );
}

extension AppTexts on AppLocalizations {
  String ledgerProblem(LedgerProblem problem) => switch (problem) {
    LedgerProblem.forbidden => problemForbidden,
    LedgerProblem.invalidInput => problemInvalidInput,
    LedgerProblem.noReply => problemNoReply,
    LedgerProblem.storageFull => problemStorageFull,
    LedgerProblem.unexpected => problemUnexpected,
  };

  String authProblem(AuthProblem problem) => switch (problem) {
    AuthProblem.missingFields => signInMissingFields,
    AuthProblem.wrongLogin => signInWrongLogin,
    AuthProblem.failed => signInFailed,
    AuthProblem.sessionEnded => signInSessionEnded,
  };

  String syncProblem(SheetSyncException problem) => switch (problem.code) {
    SheetSyncCode.noReply => syncProblemNoReply,
    SheetSyncCode.badKey => syncProblemBadKey,
    SheetSyncCode.conflict => syncStatusConflict,
    SheetSyncCode.busy => syncProblemBusy,
    SheetSyncCode.setup => syncProblemSetup,
    SheetSyncCode.incomplete => syncProblemIncomplete,
    SheetSyncCode.emptySheet => syncProblemEmptySheet,
    SheetSyncCode.oldScript => syncProblemOldScript,
    SheetSyncCode.newerData => syncProblemNewerData,
    SheetSyncCode.badValue => syncProblemBadValue(
      problem.tab ?? '',
      problem.row ?? 0,
      problem.column ?? '',
    ),
    SheetSyncCode.storageFull => problemStorageFull,
    SheetSyncCode.unexpected => syncProblemUnexpected,
  };

  /// How the copy in the Google Sheet is doing, in one or two sentences.
  String syncStatus(SyncViewModel sync) {
    final waiting = sync.waiting > 0 ? syncStatusWaiting(sync.waiting) : null;
    return switch (sync.status) {
      SyncStatus.off => googleSheetStatusNone,
      SyncStatus.needsConnect => googleSheetStatusSaved,
      SyncStatus.running => syncStatusRunning,
      SyncStatus.conflict => syncStatusConflict,
      SyncStatus.failed => [syncProblem(sync.problem!), ?waiting].join(' '),
      SyncStatus.waiting => waiting!,
      SyncStatus.done => switch (sync.lastOkAt) {
        null => syncDone,
        final at => syncStatusDone(formatDateTime(at)),
      },
    };
  }

  /// The name of a category group: [name] for a named one.
  String categoryGroupName(CategoryGroup group, String? name) =>
      switch (group) {
        CategoryGroup.named => name!,
        CategoryGroup.none => noCategory,
        CategoryGroup.deleted => deletedCategory,
      };

  /// The entry's category as it shows now: the list's spelling, "Deleted
  /// category", or null when it has none.
  String? categoryOf(HistoryItem item) {
    if (item.categoryDeleted) return deletedCategory;
    return item.categoryName;
  }
}
