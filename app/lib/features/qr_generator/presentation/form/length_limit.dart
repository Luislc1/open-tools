import 'package:flutter/services.dart';

/// Máximo por campo, em unidades UTF-16. Fica acima do que cabe em um QR Code,
/// para o aviso de texto longo continuar aparecendo.
const maxFieldLength = 4096;

/// Corta em [maxFieldLength] pelo `String.length`. O formatador do Flutter
/// conta grafemas, e um só pode ter milhares de unidades.
class LengthLimit extends TextInputFormatter {
  const LengthLimit();

  @override
  TextEditingValue formatEditUpdate(
    TextEditingValue oldValue,
    TextEditingValue newValue,
  ) {
    final text = newValue.text;
    if (text.length <= maxFieldLength) return newValue;
    // Campo cheio: o que se tenta escrever no meio não empurra o fim para fora.
    if (oldValue.text.length >= maxFieldLength &&
        oldValue.selection.isCollapsed) {
      return oldValue;
    }
    var end = maxFieldLength;
    // Não deixa metade de um par substituto.
    if (text.codeUnitAt(end - 1) & 0xFC00 == 0xD800) end--;
    int clamp(int offset) => offset > end ? end : offset;
    return TextEditingValue(
      text: text.substring(0, end),
      selection: newValue.selection.copyWith(
        baseOffset: clamp(newValue.selection.baseOffset),
        extentOffset: clamp(newValue.selection.extentOffset),
      ),
    );
  }
}
