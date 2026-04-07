import 'package:easy_localization/easy_localization.dart';
import 'package:flutter/material.dart';
import 'package:picstouch_mobile/widgets/forms/login/phone_number_formatter.dart';

class EmailInput extends StatelessWidget {
  final TextEditingController controller;
  final FocusNode? focusNode;
  final Function()? onSubmit;
  final bool usePhoneAsId;
  final String? labelText;
  final String? hintText;

  const EmailInput({
    super.key,
    required this.controller,
    this.focusNode,
    this.onSubmit,
    this.usePhoneAsId = false,
    this.labelText,
    this.hintText,
  });

  String? _validateInput(String? input) {
    if (input == null || input == '') return null;
    if (input.endsWith(' ')) return 'login_form_err_trailing_whitespace'.tr();
    if (input.startsWith(' ')) return 'login_form_err_leading_whitespace'.tr();
    if (usePhoneAsId) {
      final digits = input.replaceAll(RegExp(r'[^0-9]'), '');
      if (digits.length < 9) return '휴대폰 번호를 확인해주세요';
      return null;
    }
    if (input.contains(' ') || !input.contains('@')) {
      return 'login_form_err_invalid_email'.tr();
    }
    return null;
  }

  @override
  Widget build(BuildContext context) {
    return TextFormField(
      autofocus: true,
      controller: controller,
      decoration: InputDecoration(
        labelText: labelText ?? (usePhoneAsId ? '휴대폰 번호' : 'email'.tr()),
        border: const OutlineInputBorder(),
        hintText: hintText ?? (usePhoneAsId ? '010-0000-0000' : 'login_form_email_hint'.tr()),
        hintStyle: const TextStyle(fontWeight: FontWeight.normal, fontSize: 14),
      ),
      validator: _validateInput,
      autovalidateMode: AutovalidateMode.always,
      autofillHints: usePhoneAsId ? const [AutofillHints.telephoneNumber] : const [AutofillHints.email],
      keyboardType: usePhoneAsId ? TextInputType.phone : TextInputType.emailAddress,
      inputFormatters: usePhoneAsId ? const [PhoneNumberFormatter()] : null,
      onFieldSubmitted: (_) => onSubmit?.call(),
      focusNode: focusNode,
      textInputAction: TextInputAction.next,
    );
  }
}
