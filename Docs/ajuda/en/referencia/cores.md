# Colors

Keywords: color, colors, Color, clRed, clPrimary, theme, dark mode, #RRGGBB.

In the Object Inspector, the color properties (Color, Font.Color, BorderColor…) accept a name from the list, `#RRGGBB` or `clDefault` (the theme color). In code you use the same constants (`label1.fontColor = clRed;`) or any Flutter `Color` (`Color(0xFF6C217E)`).

## Theme colors

The project theme provides the color of each role in light and dark modes.

The following 25 roles were available in earlier versions.

`clPrimary`, `clOnPrimary`, `clPrimaryContainer`, `clOnPrimaryContainer`, `clSecondary`, `clOnSecondary`, `clSecondaryContainer`, `clOnSecondaryContainer`, `clSurface`, `clOnSurface`, `clOnSurfaceVariant`, `clSurfaceContainer`, `clSurfaceContainerHigh`, `clSurfaceContainerHighest`, `clSurfaceContainerLow`, `clSurfaceContainerLowest`, `clOutline`, `clOutlineVariant`, `clError`, `clTertiary`, `clOnTertiary`, `clTertiaryContainer`, `clOnTertiaryContainer`, `clErrorContainer`, `clOnErrorContainer`

These 21 additional roles complete the Material 3 `ColorScheme`.

`clPrimaryFixed`, `clPrimaryFixedDim`, `clOnPrimaryFixed`, `clOnPrimaryFixedVariant`, `clSecondaryFixed`, `clSecondaryFixedDim`, `clOnSecondaryFixed`, `clOnSecondaryFixedVariant`, `clTertiaryFixed`, `clTertiaryFixedDim`, `clOnTertiaryFixed`, `clOnTertiaryFixedVariant`, `clOnError`, `clSurfaceDim`, `clSurfaceBright`, `clShadow`, `clScrim`, `clInverseSurface`, `clOnInverseSurface`, `clInversePrimary`, `clSurfaceTint`

To adjust transparency, open the color dialog in the Object Inspector and enter `clSurfaceContainerHighest@77`. The number after `@` sets the alpha from 0 (transparent) to 255 (opaque). In Dart, use `clSurfaceContainerHighest.withAlpha(77)`. The role still follows the theme.

In a Material theme, a `TIconButton` with style `bsText` in the form body uses `clOnSurfaceVariant`. Set `IconColor` to choose another color.

## Fixed colors

They do not change with the theme:

- `clBtnFace` = #F0F0F0
- `clWindow` = #FFFFFF
- `clWindowText` = #000000
- `clHighlight` = #0078D7
- `clBlack` = #000000
- `clMaroon` = #800000
- `clGreen` = #008000
- `clOlive` = #808000
- `clNavy` = #000080
- `clPurple` = #800080
- `clTeal` = #008080
- `clGray` = #808080
- `clSilver` = #C0C0C0
- `clRed` = #FF0000
- `clLime` = #00FF00
- `clYellow` = #FFFF00
- `clBlue` = #0000FF
- `clFuchsia` = #FF00FF
- `clAqua` = #00FFFF
- `clWhite` = #FFFFFF
- `clSkyBlue` = #A6CAF0
- `clMoneyGreen` = #C0DCC0
- `clCream` = #FFFBF0
