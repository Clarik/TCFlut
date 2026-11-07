import 'package:material_ui/material_ui.dart';

import '../../l10n/app_localizations.dart';
import '../../models/tracked_account.dart';
import '../../view_models/auth_view_model.dart';
import '../../view_models/ledger_view_model.dart';
import 'amount_format.dart';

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
    LedgerProblem.unexpected => problemUnexpected,
  };

  String authProblem(AuthProblem problem) => switch (problem) {
    AuthProblem.missingFields => signInMissingFields,
    AuthProblem.wrongLogin => signInWrongLogin,
    AuthProblem.failed => signInFailed,
  };

  /// The personal account's name follows the app language. Other accounts
  /// keep the name the owner gave them.
  String accountName(TrackedAccount account) =>
      account.isPersonal ? personalAccountName : account.displayName;
}
