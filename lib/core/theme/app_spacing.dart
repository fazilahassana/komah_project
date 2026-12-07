import 'package:flutter/material.dart';

/// Konstanta jarak, ketebalan, dan padding aplikasi KOMAH.
class AppSpacing {
  AppSpacing._();

  static const double xxs = 2.0;
  static const double xs = 4.0;
  static const double xs6 = 6.0;
  static const double sm = 8.0;
  static const double smd = 10.0;
  static const double md = 12.0;
  static const double mlg = 14.0;
  static const double lg = 16.0;
  static const double xl = 20.0;
  static const double xxl = 24.0;
  static const double xxxl = 32.0;

  static const double screenH = 20.0;
  static const double screenV = 20.0;
  static const double cardPadding = 14.0;
  static const double dialogPadding = 24.0;
  static const double dialogInsetH = 28.0;

  static const double borderThin = 1.0;
  static const double borderFocus = 1.4;
  static const double outlinedBorderWidth = 1.5;
  static const double borderBadge = 2.0;
  static const double routeLineWidth = 2.0;
  static const double mapRouteWidth = 4.5;
  static const double spinnerStroke = 4.5;
  static const double progressHeight = 3.5;
  static const double shadowBlur = 14.0;
  static const double shadowOffsetY = 6.0;
  static const double floatingShadowBlur = 12.0;
  static const double floatingShadowOffsetY = 4.0;
  static const double disabledOpacity = 0.5;

  static const double sheetInitial = 0.55;
  static const double sheetMin = 0.35;
  static const double sheetMax = 0.90;

  // Preset EdgeInsets agar layar dan widget tidak memakai angka mentah.
  static const EdgeInsets screenPadding = EdgeInsets.symmetric(
    horizontal: screenH,
    vertical: screenV,
  );
  static const EdgeInsets listPadding = EdgeInsets.fromLTRB(screenH, screenV, screenH, md);
  static const EdgeInsets footerPadding = EdgeInsets.fromLTRB(screenH, sm, screenH, mlg);
  static const EdgeInsets headerPadding = EdgeInsets.fromLTRB(sm, xs, xl, xl);
  static const EdgeInsets headerCompactPadding = EdgeInsets.fromLTRB(sm, xs, xl, mlg);
  static const EdgeInsets headerTitlePadding = EdgeInsets.symmetric(horizontal: md);
  static const EdgeInsets cardInnerPadding = EdgeInsets.fromLTRB(cardPadding, cardPadding, xs, cardPadding);
  static const EdgeInsets summaryCardPadding = EdgeInsets.all(lg);
  static const EdgeInsets driverCardPadding = EdgeInsets.all(mlg);
  static const EdgeInsets infoBoxPadding = EdgeInsets.symmetric(horizontal: mlg, vertical: md);
  static const EdgeInsets bannerPadding = EdgeInsets.symmetric(horizontal: mlg, vertical: md);
  static const EdgeInsets bannerActionPadding = EdgeInsets.symmetric(horizontal: sm, vertical: xs);
  static const EdgeInsets inputPadding = EdgeInsets.symmetric(horizontal: mlg, vertical: mlg);
  static const EdgeInsets multilinePadding = EdgeInsets.all(mlg);
  static const EdgeInsets dialogInnerPadding = EdgeInsets.all(dialogPadding);
  static const EdgeInsets dialogInsetPadding = EdgeInsets.symmetric(horizontal: dialogInsetH);
  static const EdgeInsets sheetPadding = EdgeInsets.fromLTRB(xl, md, xl, xl);
  static const EdgeInsets trackingSheetPadding = EdgeInsets.fromLTRB(xl, md, xl, xxl);
  static const EdgeInsets sheetItemPadding = EdgeInsets.symmetric(vertical: md, horizontal: xs);
  static const EdgeInsets emptyCopyPadding = EdgeInsets.symmetric(horizontal: lg);
  static const EdgeInsets loadingCopyPadding = EdgeInsets.symmetric(horizontal: lg);
  static const EdgeInsets errorPadding = EdgeInsets.only(top: xs, left: xxs);
  static const EdgeInsets counterPadding = EdgeInsets.only(top: xs);
  static const EdgeInsets homeIndicatorPadding = EdgeInsets.only(top: sm, bottom: smd);
  static const EdgeInsets trailingIconPad = EdgeInsets.only(right: xs);
  static const EdgeInsets chipPadding = EdgeInsets.symmetric(horizontal: md, vertical: xs6);
  static const EdgeInsets filterTabPadding = EdgeInsets.symmetric(horizontal: lg, vertical: sm);
  static const EdgeInsets statsPadding = EdgeInsets.symmetric(horizontal: lg, vertical: mlg);
  static const EdgeInsets floatingBarPadding = EdgeInsets.symmetric(horizontal: xs, vertical: xs);
  static const EdgeInsets floatingBarMargin = EdgeInsets.fromLTRB(lg, md, lg, sm);
  static const EdgeInsets notificationItemPadding = EdgeInsets.symmetric(vertical: md);
  static const EdgeInsets routeLineMargin = EdgeInsets.only(left: xs);
  static const EdgeInsets spotItemPadding = EdgeInsets.symmetric(horizontal: md, vertical: md);
  static const EdgeInsets categoryChipPadding = EdgeInsets.symmetric(horizontal: mlg, vertical: sm);
  static const EdgeInsets roleOptionPadding = EdgeInsets.symmetric(horizontal: lg, vertical: mlg);
  static const EdgeInsets spotHeaderPadding = EdgeInsets.fromLTRB(xs, mlg, xs, sm);
}

/// Konstanta radius sudut komponen KOMAH.
class AppRadius {
  AppRadius._();

  static const double card = 14.0;
  static const double input = 12.0;
  static const double banner = 12.0;
  static const double spotIcon = 12.0;
  static const double roleTile = 10.0;
  static const double floatingBar = 16.0;
  static const double dialog = 24.0;
  static const double sheetTop = 24.0;
  static const double contentTop = 28.0;
  static const double pill = 999.0;
}

/// Konstanta ukuran elemen tetap & batas input.
class AppSizes {
  AppSizes._();

  static const double buttonHeight = 48.0;
  static const double smallButtonHeight = 44.0;
  static const double bottomNavHeight = 62.0;
  static const double homeIndicatorWidth = 120.0;
  static const double homeIndicatorHeight = 4.0;

  static const double pinCircleSm = 40.0;
  static const double pinCircleLg = 96.0;
  static const double pinCircleEmpty = 110.0;
  static const double dialogIconCircle = 48.0;
  static const double driverAvatarSize = 44.0;
  static const double spotIconBoxSize = 40.0;
  static const double spotNotFoundIconSize = 28.0;
  static const double mapMarkerSize = 40.0;
  static const double checkBadge = 26.0;
  static const double completedBadgeSize = 40.0;
  static const double spinnerSize = 52.0;
  static const double navDotSize = 4.0;
  static const double dragHandleWidth = 36.0;
  static const double dragHandleHeight = 4.0;
  static const double routeDotSize = 10.0;
  static const double routeLineHeight = 22.0;
  static const double illustrationWidth = 220.0;
  static const double illustrationHeight = 148.0;

  static const double iconXs = 14.0;
  static const double iconSm = 18.0;
  static const double iconMd = 20.0;
  static const double iconLg = 22.0;
  static const double iconXl = 24.0;
  static const double pinIconLg = 36.0;
  static const double pinIconEmpty = 40.0;
  static const double checkBadgeIcon = 16.0;
  static const double completedBadgeIcon = 24.0;
  static const double mapOriginIconSize = 20.0;

  static const double headerCircleTop = 150.0;
  static const double headerCircleBottom = 190.0;
  static const double headerCircleTopOffset = -28.0;
  static const double headerCircleRightOffset = -24.0;
  static const double headerCircleBottomTop = 64.0;
  static const double headerCircleBottomRight = 36.0;

  static const int detailMaxLength = 100;
  static const int detailLines = 4;
  static const int singleLine = 1;
  static const int addressMaxLines = 2;
}
