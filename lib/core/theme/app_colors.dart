import 'package:flutter/material.dart';

/// 应用程序静态配色常量表。
abstract final class AppColors {
  /// 核心品牌主色（经 AA 级对比度校准）。
  static const Color reliveAccentLight = Color(0xFFC2410C);
  static const Color reliveAccentDark = Color(0xFFFB923C);
  static const Color reliveAccentContainerLight = Color(0xFFFFEBE6);
  static const Color reliveAccentOnContainerLight = Color(0xFF9A3412);
  static const Color reliveAccentContainerDark = Color(0xFF5C210B);
  static const Color reliveAccentOnContainerDark = Color(0xFFFFEDD5);

  /// 画廊中性色阶（禁止深色模式使用纯黑背景）。
  static const Color reliveCanvasLight = Color(0xFFF7F7F5);
  static const Color reliveSurfaceMutedLight = Color(0xFFEFEFEA);
  static const Color reliveBorderLight = Color(0xFFE2E2DC);
  static const Color reliveInkLight = Color(0xFF18181B);
  static const Color reliveInkSecondaryLight = Color(0xFF52525B);
  static const Color reliveInkMutedLight = Color(0xFF6B7280);

  static const Color reliveCanvasDark = Color(0xFF111113);
  static const Color reliveSurfaceDark = Color(0xFF1A1A1E);
  static const Color reliveSurfaceElevatedDark = Color(0xFF25252B);
  static const Color reliveBorderDark = Color(0xFF2E2E36);
  static const Color reliveInkDark = Color(0xFFF4F4F5);
  static const Color reliveInkSecondaryDark = Color(0xFFA1A1AA);
  static const Color reliveNavDark = Color(0xFF1C1C21);

  /// 语义状态校准色（浅/深双模式）。
  static const Color reliveSuccessLight = Color(0xFF15803D);
  static const Color reliveSuccessSoftLight = Color(0xFFDCFCE7);
  static const Color reliveSuccessDark = Color(0xFF86EFAC);
  static const Color reliveSuccessSoftDark = Color(0xFF143322);

  static const Color reliveWarningLight = Color(0xFF92400E);
  static const Color reliveWarningSoftLight = Color(0xFFFEF3C7);
  static const Color reliveWarningDark = Color(0xFFFCD34D);
  static const Color reliveWarningSoftDark = Color(0xFF3A280A);

  static const Color reliveInfoLight = Color(0xFF1D4ED8);
  static const Color reliveInfoSoftLight = Color(0xFFEFF6FF);
  static const Color reliveInfoDark = Color(0xFF93C5FD);
  static const Color reliveInfoSoftDark = Color(0xFF172554);

  static const Color reliveDangerLight = Color(0xFFB91C1C);
  static const Color reliveDangerSoftLight = Color(0xFFFEE2E2);
  static const Color reliveDangerOnSoftLight = Color(0xFF991B1B);
  static const Color reliveDangerDark = Color(0xFFF87171);
  static const Color reliveDangerSoftDark = Color(0xFF3B1316);
  static const Color reliveDangerOnSoftDark = Color(0xFFFCA5A5);

  /// 核心品牌主色。
  static const Color relivePrimary = Color(0xFFFF7043);
  static const Color relivePrimaryLight = Color(0xFFFF8A65);
  static const Color relivePrimaryContainer = Color(0xFFFFEBE6);

  static const Color reliveWhite = Color(0xFFFFFFFF);
  static const Color reliveBlack = Color(0xFF000000);
  static const Color reliveDarkNavBackground = Color(0xFF141417);

  static const Color reliveGray50 = Color(0xFFF9FAFB);
  static const Color reliveGray100 = Color(0xFFF3F4F6);
  static const Color reliveGray200 = Color(0xFFE5E7EB);
  static const Color reliveGray300 = Color(0xFFD1D5DB);
  static const Color reliveGray400 = Color(0xFF9CA3AF);
  static const Color reliveGray500 = Color(0xFF6B7280);
  static const Color reliveGray600 = Color(0xFF4B5563);
  static const Color reliveGray700 = Color(0xFF374151);
  static const Color reliveGray800 = Color(0xFF1F2937);
  static const Color reliveGray900 = Color(0xFF111827);

  static const Color reliveRed50 = Color(0xFFFEF2F2);
  static const Color reliveRed200 = Color(0xFFFECACA);
  static const Color reliveRed500 = Color(0xFFEF4444);
  static const Color reliveRed600 = Color(0xFFDC2626);

  static const Color reliveGreen50 = Color(0xFFF0FDF4);
  static const Color reliveGreen500 = Color(0xFF10B981);
  static const Color reliveGreenLight = Color(0xFF22C55E);

  static const Color reliveAmber50 = Color(0xFFFFFBEB);
  static const Color reliveAmber100 = Color(0xFFFEF3C7);
  static const Color reliveAmber800 = Color(0xFF92400E);
  static const Color reliveAmber900 = Color(0xFF78350F);
  static const Color reliveOrange = Color(0xFFFF9800);
  static const Color reliveAmber500 = Color(0xFFF59E0B);

  static const Color reliveBlue50 = Color(0xFFEFF6FF);
  static const Color reliveBlue400 = Color(0xFF60A5FA);
  static const Color reliveBlue500 = Color(0xFF3B82F6);
  static const Color reliveBlue600 = Color(0xFF2563EB);
  static const Color reliveBlue900 = Color(0xFF1E3A8A);

  static const Color reliveParticleRed = Color(0xFFFF6B6B);
  static const Color reliveParticleTeal = Color(0xFF4ECDC4);
  static const Color reliveParticleGold = Color(0xFFFFD700);
  static const Color reliveParticleBlue = Color(0xFF45B7D1);
  static const Color reliveParticleGreen = Color(0xFF96CEB4);
  static const Color reliveParticleOrange = Color(0xFFFFBE76);
  static const Color reliveParticleLightBlue = Color(0xFFDFF9FB);

  static const Color reliveGreen100 = Color(0xFFDCFCE7);
  static const Color reliveGreen600 = Color(0xFF16A34A);
  static const Color reliveBlue100 = Color(0xFFE0F2FE);
  static const Color reliveBlueSky600 = Color(0xFF0284C7);
  static const Color reliveIndigo100 = Color(0xFFE0E7FF);
  static const Color reliveIndigo700 = Color(0xFF4338CA);

  static const Color reliveWarningRedBg = Color(0xFFFEE2E2);
  static const Color reliveWarningRedText = Color(0xFFB91C1C);
  static const Color reliveWarningRedBody = Color(0xFF7F1D1D);
  static const Color reliveSlate100 = Color(0xFFF1F5F9);

  static const Color reliveWarmOrangeBg = Color(0xFFFFF7ED);
  static const Color reliveWarmOrangeDark = Color(0xFF9A3412);
  static const Color reliveWarmOrangeMedium = Color(0xFFC2410C);

  static const Color reliveBlue800 = Color(0xFF1E40AF);
  static const Color reliveGreen800 = Color(0xFF166534);
  static const Color reliveGreen900 = Color(0xFF14532D);
  static const Color relivePurple50 = Color(0xFFFAF5FF);
  static const Color relivePurple500 = Color(0xFF8B5CF6);
  static const Color relivePurple800 = Color(0xFF6B21A8);
  static const Color relivePurple900 = Color(0xFF581C87);

  static const Color reliveHeatmapGreen1 = Color(0xFFD1FAE5);
  static const Color reliveHeatmapGreen2 = Color(0xFF6EE7B7);
  static const Color reliveHeatmapGreen3 = Color(0xFF34D399);
  static const Color reliveHeatmapGreen4 = Color(0xFF059669);
  static const Color reliveHeatmapGreen5 = Color(0xFF047857);

  static const Color reliveMonthPurple = Color(0xFFE056FD);
  static const Color reliveMonthIndigo = Color(0xFF686DE0);
  static const Color reliveMonthDeepBlue = Color(0xFF30336B);
  static const Color reliveMonthCream = Color(0xFFF7F1E3);
  static const Color reliveMonthOlive = Color(0xFFA3CB38);

  static const Color reliveReviewBackground = Color(0xFFE5E5E5);
  static const Color reliveLiquidSurfaceLight = Color(0xFFFAFAFA);
  static const Color reliveLiquidSurfaceDark = Color(0xFF121212);
  static const Color reliveLiquidTrack = Color(0xFF787880);
}
