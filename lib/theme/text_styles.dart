import 'package:flutter/material.dart';

import 'app_colors.dart';

TextStyle getTextStyle(
  double fontSize,
  FontWeight fontWeight, {
  double? height,
  double letterSpacing = 0,
  Color? color,
  double opacity = 1.0,
  TextDecoration? decoration,
  Color? decorationColor,
}) {
  return TextStyle(
    fontFamily: 'Pretendard',
    fontSize: fontSize,
    fontWeight: fontWeight, // 여기 수정
    color: color?.withOpacity(opacity),
    height: height,
    letterSpacing: letterSpacing,
    decoration: decoration,
    decorationColor: decorationColor,
  );
}

const centerTextStyle = TextStyle(
  fontFamily: 'Pretendard',
  fontSize: 28,
  fontWeight: FontWeight.bold,
  color: AppColors.centerTextColor,
);

const errorTextStyle = TextStyle(
  fontFamily: 'Pretendard',
  fontSize: 12,
  fontWeight: FontWeight.w400,
  color: AppColors.errorColor,
);

const greyDarkTextStyle = TextStyle(
  fontFamily: 'Pretendard',
  fontSize: 14,
  fontWeight: FontWeight.w400,
  color: AppColors.textColorGreyDark,
  height: 1.45,
);

const primaryColorSubtitleStyle = TextStyle(
  fontFamily: 'Pretendard',
  fontSize: 14,
  fontWeight: FontWeight.w400,
  color: AppColors.colorPrimary,
  height: 1.45,
);

const whiteText16 = TextStyle(fontFamily: 'Pretendard', fontSize: 16, fontWeight: FontWeight.w400, color: Colors.white);

const whiteText18 = TextStyle(fontFamily: 'Pretendard', fontSize: 18, fontWeight: FontWeight.w400, color: Colors.white);

const whiteText32 = TextStyle(fontFamily: 'Pretendard', fontSize: 32, fontWeight: FontWeight.w400, color: Colors.white);

const cyanText16 = TextStyle(
  fontFamily: 'Pretendard',
  fontSize: 16,
  fontWeight: FontWeight.w400,
  color: AppColors.textColorCyan,
);

const cyanText32 = TextStyle(
  fontFamily: 'Pretendard',
  fontSize: 32,
  fontWeight: FontWeight.w400,
  color: AppColors.textColorCyan,
);

const dialogSubtitle = TextStyle(
  fontFamily: 'Pretendard',
  fontSize: 16,
  fontWeight: FontWeight.w400,
  color: AppColors.textColorPrimary,
);

const labelStyle = TextStyle(fontFamily: 'Pretendard', fontSize: 18, fontWeight: FontWeight.w400, height: 1.8);

final labelStylePrimaryTextColor = labelStyle.copyWith(
  fontFamily: 'Pretendard',
  color: AppColors.textColorPrimary,
  height: 1,
);

final labelStyleAppPrimaryColor = labelStyle.copyWith(
  fontFamily: 'Pretendard',
  color: AppColors.colorPrimary,
  height: 1,
);

final labelStyleGrey = labelStyle.copyWith(color: const Color(0xFF323232).withOpacity(0.5));

final labelCyanStyle = labelStyle.copyWith(color: AppColors.textColorCyan);

const labelStyleWhite = TextStyle(
  fontFamily: 'Pretendard',
  fontSize: 18,
  fontWeight: FontWeight.w400,
  height: 1.8,
  color: Colors.white,
);

const appBarSubtitleStyle = TextStyle(
  fontFamily: 'Pretendard',
  fontSize: 16,
  fontWeight: FontWeight.w500,
  height: 1.25,
  color: AppColors.colorWhite,
);

const cardTitleStyle = TextStyle(
  fontFamily: 'Pretendard',
  fontSize: 20,
  fontWeight: FontWeight.w500,
  height: 1.2,
  color: AppColors.textColorPrimary,
);

const cardTitleCyanStyle = TextStyle(
  fontFamily: 'Pretendard',
  fontSize: 20,
  fontWeight: FontWeight.w500,
  color: AppColors.colorPrimary,
);

const cardSubtitleStyle = TextStyle(
  fontFamily: 'Pretendard',
  fontSize: 14,
  fontWeight: FontWeight.w500,
  height: 1.2,
  color: AppColors.textColorGreyLight,
);

const titleStyle = TextStyle(fontFamily: 'Pretendard', fontSize: 18, fontWeight: FontWeight.w500, height: 1.34);

const settingsItemStyle = TextStyle(fontFamily: 'Pretendard', fontSize: 16, fontWeight: FontWeight.w400);

final cardTagStyle = titleStyle.copyWith(color: AppColors.textColorGreyDark);

const titleStyleWhite = TextStyle(fontSize: 18, fontWeight: FontWeight.w500, color: AppColors.colorWhite);

const inputFieldLabelStyle = TextStyle(
  fontFamily: 'Pretendard',
  fontSize: 18,
  fontWeight: FontWeight.w500,
  height: 1.34,
  color: AppColors.textColorPrimary,
);

const cardSmallTagStyle = TextStyle(
  fontFamily: 'Pretendard',
  fontSize: 14,
  fontWeight: FontWeight.w500,
  height: 1.2,
  color: AppColors.textColorGreyDark,
);

const pageTitleStyle = TextStyle(
  fontFamily: 'Pretendard',
  fontSize: 18,
  fontWeight: FontWeight.w600,
  height: 1.15,
  color: AppColors.appBarTextColor,
);

final pageTitleBlackStyle = pageTitleStyle.copyWith(color: AppColors.textColorPrimary);

const appBarActionTextStyle = TextStyle(
  fontFamily: 'Pretendard',
  fontSize: 16,
  fontWeight: FontWeight.w600,
  color: AppColors.colorPrimary,
);

const pageTitleWhiteStyle = TextStyle(
  fontFamily: 'Pretendard',
  fontSize: 28,
  fontWeight: FontWeight.w600,
  height: 1.15,
  color: AppColors.colorWhite,
);

const extraBigTitleStyle = TextStyle(fontFamily: 'Pretendard', fontSize: 40, fontWeight: FontWeight.w600, height: 1.12);

final extraBigTitleCyanStyle = extraBigTitleStyle.copyWith(color: AppColors.textColorCyan);

const bigTitleStyle = TextStyle(fontFamily: 'Pretendard', fontSize: 28, fontWeight: FontWeight.w700, height: 1.15);

const mediumTitleStyle = TextStyle(fontFamily: 'Pretendard', fontSize: 24, fontWeight: FontWeight.w500, height: 1.15);

const descriptionTextStyle = TextStyle(fontSize: 16);

final bigTitleCyanStyle = bigTitleStyle.copyWith(color: AppColors.textColorCyan);

const bigTitleWhiteStyle = TextStyle(
  fontFamily: 'Pretendard',
  fontSize: 28,
  fontWeight: FontWeight.w700,
  height: 1.15,
  color: Colors.white,
);

const boldTitleStyle = TextStyle(fontFamily: 'Pretendard', fontSize: 18, fontWeight: FontWeight.w700, height: 1.34);
final boldTitleWhiteStyle = boldTitleStyle.copyWith(color: AppColors.textColorWhite);

final boldTitleCyanStyle = boldTitleStyle.copyWith(color: AppColors.textColorCyan);

final boldTitleSecondaryColorStyle = boldTitleStyle.copyWith(color: AppColors.textColorSecondary);

final boldTitlePrimaryColorStyle = boldTitleStyle.copyWith(color: AppColors.colorPrimary);
