import 'package:flutter/material.dart';
import 'package:flutter/services.dart';
import 'package:picstouch_mobile/pages/onboarding/onboarding_palette.dart';

class UnderlineInput extends StatelessWidget {
  const UnderlineInput({
    super.key,
    required this.label,
    required this.controller,
    this.hintText,
    this.keyboardType,
    this.obscureText = false,
    this.readOnly = false,
    this.prefix,
    this.suffix,
    this.inputFormatters,
    this.onChanged,
  });

  final String label;
  final TextEditingController controller;
  final String? hintText;
  final TextInputType? keyboardType;
  final bool obscureText;
  final bool readOnly;
  final Widget? prefix;
  final Widget? suffix;
  final List<TextInputFormatter>? inputFormatters;
  final ValueChanged<String>? onChanged;

  @override
  Widget build(BuildContext context) {
    final hasPrefix = prefix != null;
    return Column(
      crossAxisAlignment: CrossAxisAlignment.start,
      children: [
        Text(
          label,
          style: TextStyle(
            fontSize: 12,
            fontWeight: FontWeight.w700,
            color: Colors.grey[700],
          ),
        ),
        const SizedBox(height: 6),
        TextField(
          controller: controller,
          keyboardType: keyboardType,
          obscureText: obscureText,
          readOnly: readOnly,
          inputFormatters: inputFormatters,
          onChanged: onChanged,
          decoration: InputDecoration(
            isDense: true,
            hintText: hintText,
            prefixIcon: prefix,
            prefixIconConstraints: BoxConstraints(
              minWidth: hasPrefix ? 0 : 0,
              minHeight: hasPrefix ? 0 : 0,
            ),
            suffixIcon: suffix,
            border: const UnderlineInputBorder(
              borderSide: BorderSide(color: ColorPalette.primary),
            ),
            enabledBorder: const UnderlineInputBorder(
              borderSide: BorderSide(color: ColorPalette.primary),
            ),
            focusedBorder: const UnderlineInputBorder(
              borderSide: BorderSide(color: ColorPalette.primary, width: 1.4),
            ),
            filled: true,
            fillColor: Colors.white,
            contentPadding: const EdgeInsets.symmetric(vertical: 8, horizontal: 4),
          ),
          style: const TextStyle(fontSize: 16),
        ),
      ],
    );
  }
}
