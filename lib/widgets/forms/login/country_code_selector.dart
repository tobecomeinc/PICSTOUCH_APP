import 'package:flutter/material.dart';

class CountryCode {
  const CountryCode({required this.code, required this.dialCode, required this.flag});
  final String code;
  final String dialCode;
  final String flag;
}

// 주요 국가 코드 목록 (자주 쓰는 코어 + 주변국 위주)
const List<CountryCode> kCountryCodes = [
  CountryCode(code: 'KR', dialCode: '+82', flag: '🇰🇷'),
  CountryCode(code: 'US', dialCode: '+1', flag: '🇺🇸'),
  CountryCode(code: 'CA', dialCode: '+1', flag: '🇨🇦'),
  CountryCode(code: 'JP', dialCode: '+81', flag: '🇯🇵'),
  CountryCode(code: 'CN', dialCode: '+86', flag: '🇨🇳'),
  CountryCode(code: 'TW', dialCode: '+886', flag: '🇹🇼'),
  CountryCode(code: 'HK', dialCode: '+852', flag: '🇭🇰'),
  CountryCode(code: 'SG', dialCode: '+65', flag: '🇸🇬'),
  CountryCode(code: 'TH', dialCode: '+66', flag: '🇹🇭'),
  CountryCode(code: 'VN', dialCode: '+84', flag: '🇻🇳'),
  CountryCode(code: 'PH', dialCode: '+63', flag: '🇵🇭'),
  CountryCode(code: 'ID', dialCode: '+62', flag: '🇮🇩'),
  CountryCode(code: 'MY', dialCode: '+60', flag: '🇲🇾'),
  CountryCode(code: 'IN', dialCode: '+91', flag: '🇮🇳'),
  CountryCode(code: 'AU', dialCode: '+61', flag: '🇦🇺'),
  CountryCode(code: 'NZ', dialCode: '+64', flag: '🇳🇿'),
  CountryCode(code: 'GB', dialCode: '+44', flag: '🇬🇧'),
  CountryCode(code: 'FR', dialCode: '+33', flag: '🇫🇷'),
  CountryCode(code: 'DE', dialCode: '+49', flag: '🇩🇪'),
  CountryCode(code: 'ES', dialCode: '+34', flag: '🇪🇸'),
  CountryCode(code: 'IT', dialCode: '+39', flag: '🇮🇹'),
  CountryCode(code: 'BR', dialCode: '+55', flag: '🇧🇷'),
  CountryCode(code: 'MX', dialCode: '+52', flag: '🇲🇽'),
  CountryCode(code: 'AE', dialCode: '+971', flag: '🇦🇪'),
  CountryCode(code: 'SA', dialCode: '+966', flag: '🇸🇦'),
  CountryCode(code: 'TR', dialCode: '+90', flag: '🇹🇷'),
  CountryCode(code: 'RU', dialCode: '+7', flag: '🇷🇺'),
];

CountryCode defaultCountryCode(Locale? locale) {
  final country = locale?.countryCode?.toUpperCase();
  final match = kCountryCodes.firstWhere(
    (c) => c.code == country,
    orElse: () => kCountryCodes.first,
  );
  return match;
}

class CountryCodeSelector extends StatelessWidget {
  const CountryCodeSelector({
    super.key,
    required this.selected,
    required this.onChanged,
    this.dropdownIconSize = 18,
    this.fontSize = 14,
  });

  final CountryCode selected;
  final ValueChanged<CountryCode> onChanged;
  final double dropdownIconSize;
  final double fontSize;

  @override
  Widget build(BuildContext context) {
    return DropdownButtonHideUnderline(
      child: DropdownButton<CountryCode>(
        value: selected,
        isDense: true,
        isExpanded: true,
        iconSize: dropdownIconSize,
        onChanged: (value) {
          if (value != null) onChanged(value);
        },
        items: kCountryCodes
            .map(
              (c) => DropdownMenuItem(
                value: c,
                child: Row(
                  mainAxisSize: MainAxisSize.min,
                  children: [
                    Text(c.flag, style: TextStyle(fontSize: fontSize + 2)),
                    const SizedBox(width: 4),
                    Flexible(
                      child: Text(
                        c.dialCode,
                        overflow: TextOverflow.ellipsis,
                        style: TextStyle(fontSize: fontSize, fontWeight: FontWeight.w600),
                      ),
                    ),
                  ],
                ),
              ),
            )
            .toList(),
      ),
    );
  }
}
