import 'package:flutter/services.dart';

/// Formats numeric phone input as 000-0000-0000 while typing.
class PhoneNumberFormatter extends TextInputFormatter {
  const PhoneNumberFormatter();

  String _normalizeDigits(String input) {
    var digits = input.replaceAll(RegExp(r'[^0-9]'), '');
    if (digits.isEmpty) return '';

    // Handle "+82 010..." pasted as digits-only.
    if (digits.startsWith('82010') && digits.length >= 5) {
      digits = '82${digits.substring(3)}';
    }

    // Convert KR mobile to local 010... for display.
    if (digits.startsWith('82') && digits.length >= 4 && digits.substring(2, 4) == '10') {
      digits = '010${digits.substring(4)}';
    } else if (digits.startsWith('10') && digits.length == 10) {
      digits = '0$digits';
    }

    if (digits.length > 11) {
      digits = digits.substring(0, 11);
    }
    return digits;
  }

  @override
  TextEditingValue formatEditUpdate(TextEditingValue oldValue, TextEditingValue newValue) {
    final digits = _normalizeDigits(newValue.text);
    final buffer = StringBuffer();
    for (var i = 0; i < digits.length; i++) {
      buffer.write(digits[i]);
      if ((i == 2 || i == 6) && i != digits.length - 1) {
        buffer.write('-');
      }
    }
    final formatted = buffer.toString();
    return TextEditingValue(
      text: formatted,
      selection: TextSelection.collapsed(offset: formatted.length),
    );
  }
}
