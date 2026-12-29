import 'package:flutter/widgets.dart' show Characters, StringCharacters;

import '../../../../l10n/app_localizations.dart';
import '../../domain/qr_content.dart';

/// Quanto do trecho antes do espaço cabe na mensagem.
const _maxQuoted = 24;

/// O que houve e como corrigir. Só [LinkHasSpace] cita o que foi digitado, e
/// apenas na tela.
String failureMessage(AppLocalizations l10n, QrContentFailure failure) =>
    switch (failure) {
      LinkEmpty() => l10n.qrErrorLinkEmpty,
      LinkHasSpace(textBeforeSpace: '') => l10n.qrErrorLinkSpace,
      LinkHasSpace(:final textBeforeSpace) => l10n.qrErrorLinkSpaceAfter(
        _end(textBeforeSpace.characters),
      ),
      LinkHasHiddenCharacter() => l10n.qrErrorLinkHidden,
      LinkHasUserInfo() => l10n.qrErrorLinkUserInfo,
      LinkUnsupportedScheme() => l10n.qrErrorLinkScheme,
      LinkInvalidDomain() => l10n.qrErrorLinkDomain,
      TextEmpty() => l10n.qrErrorTextEmpty,
      WifiNameEmpty() => l10n.qrErrorWifiNameEmpty,
      WifiNameTooLong(:final maxBytes) => l10n.qrErrorWifiNameTooLong(maxBytes),
      WifiPasswordEmpty() => l10n.qrErrorWifiPasswordEmpty,
      WpaPasswordTooShort(:final minBytes) => l10n.qrErrorWpaTooShort(minBytes),
      WpaPasswordTooLong(:final maxBytes) => l10n.qrErrorWpaTooLong(maxBytes),
      WpaKeyNotHexadecimal() => l10n.qrErrorWpaKey,
      ContactNameEmpty() => l10n.qrErrorContactName,
      ContactWithoutPhoneOrEmail() => l10n.qrErrorContactWithoutPhoneOrEmail,
      ContactInvalidPhone() => l10n.qrErrorContactPhone(
        ContactContent.minPhoneDigits,
        ContactContent.maxPhoneDigits,
      ),
      ContactInvalidEmail() => l10n.qrErrorContactEmail,
    };

/// O fim do trecho, que é onde está o espaço.
String _end(Characters text) => text.length <= _maxQuoted
    ? text.string
    : '…${text.takeLast(_maxQuoted).string}';
