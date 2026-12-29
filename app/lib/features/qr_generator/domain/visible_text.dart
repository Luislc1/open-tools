/// O que a pessoa não enxerga: espaços, controles e caracteres invisíveis ou de
/// direção.
library;

const _unseen = r'[\s\p{Cc}\p{Cf}\p{Default_Ignorable_Code_Point}\u2800]';

final _onlyUnseen = RegExp('^$_unseen*\$', unicode: true);
final _leadingUnseen = RegExp('^$_unseen+', unicode: true);

/// Se [text] não tem nada que apareça na tela.
bool isBlank(String text) => _onlyUnseen.hasMatch(text);

/// [text] sem o que não aparece antes do primeiro caractere visível.
String trimUnseenStart(String text) => text.replaceFirst(_leadingUnseen, '');
