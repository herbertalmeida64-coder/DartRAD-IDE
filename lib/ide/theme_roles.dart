// Os papéis do bloco "tema" aplicados a um ColorScheme, para o designer e as amostras do diálogo do
// tema (na app gerada quem o faz é o copyWith do main.dart).
import 'package:flutter/material.dart';

import '../runtime/dartrad.dart' show TThemeColor;
import 'registry_ui.dart' show colorFromJson;

/// [c] com as cores de [roles] (nome do papel → '#RRGGBB' ou clXxx). Um valor que não é uma cor fixa
/// não muda o papel.
ColorScheme withThemeRoles(ColorScheme c, Map<String, String> roles) {
  Color? of(String role) {
    final v = roles[role];
    if (v == null) return null;
    final color = colorFromJson(v);
    return color is TThemeColor ? null : color;
  }

  return c.copyWith(
    primary: of('primary'),
    onPrimary: of('onPrimary'),
    primaryContainer: of('primaryContainer'),
    onPrimaryContainer: of('onPrimaryContainer'),
    secondary: of('secondary'),
    onSecondary: of('onSecondary'),
    secondaryContainer: of('secondaryContainer'),
    onSecondaryContainer: of('onSecondaryContainer'),
    tertiary: of('tertiary'),
    onTertiary: of('onTertiary'),
    tertiaryContainer: of('tertiaryContainer'),
    onTertiaryContainer: of('onTertiaryContainer'),
    error: of('error'),
    onError: of('onError'),
    errorContainer: of('errorContainer'),
    onErrorContainer: of('onErrorContainer'),
    surface: of('surface'),
    onSurface: of('onSurface'),
    onSurfaceVariant: of('onSurfaceVariant'),
    surfaceContainerLowest: of('surfaceContainerLowest'),
    surfaceContainerLow: of('surfaceContainerLow'),
    surfaceContainer: of('surfaceContainer'),
    surfaceContainerHigh: of('surfaceContainerHigh'),
    surfaceContainerHighest: of('surfaceContainerHighest'),
    outline: of('outline'),
    outlineVariant: of('outlineVariant'),
    inverseSurface: of('inverseSurface'),
    onInverseSurface: of('onInverseSurface'),
    inversePrimary: of('inversePrimary'),
    primaryFixed: of('primaryFixed'),
    primaryFixedDim: of('primaryFixedDim'),
    onPrimaryFixed: of('onPrimaryFixed'),
    onPrimaryFixedVariant: of('onPrimaryFixedVariant'),
    secondaryFixed: of('secondaryFixed'),
    secondaryFixedDim: of('secondaryFixedDim'),
    onSecondaryFixed: of('onSecondaryFixed'),
    onSecondaryFixedVariant: of('onSecondaryFixedVariant'),
    tertiaryFixed: of('tertiaryFixed'),
    tertiaryFixedDim: of('tertiaryFixedDim'),
    onTertiaryFixed: of('onTertiaryFixed'),
    onTertiaryFixedVariant: of('onTertiaryFixedVariant'),
    surfaceDim: of('surfaceDim'),
    surfaceBright: of('surfaceBright'),
    shadow: of('shadow'),
    scrim: of('scrim'),
    surfaceTint: of('surfaceTint'),
  );
}
