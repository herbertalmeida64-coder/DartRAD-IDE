# Cores

Palavras-chave: cor, cores, Color, clRed, clPrimary, tema, modo escuro, #RRGGBB.

No inspetor, as propriedades de cor (Color, Font.Color, BorderColor…) aceitam um nome da lista, `#RRGGBB` ou `clDefault` (a cor do tema). Em código usam-se as mesmas constantes (`label1.fontColor = clRed;`) ou qualquer `Color` do Flutter (`Color(0xFF6C217E)`).

## Cores do tema

O tema do projeto fornece a cor de cada papel nos modos claro e escuro.

Os 25 papéis já disponíveis nas versões anteriores são os seguintes.

`clPrimary`, `clOnPrimary`, `clPrimaryContainer`, `clOnPrimaryContainer`, `clSecondary`, `clOnSecondary`, `clSecondaryContainer`, `clOnSecondaryContainer`, `clSurface`, `clOnSurface`, `clOnSurfaceVariant`, `clSurfaceContainer`, `clSurfaceContainerHigh`, `clSurfaceContainerHighest`, `clSurfaceContainerLow`, `clSurfaceContainerLowest`, `clOutline`, `clOutlineVariant`, `clError`, `clTertiary`, `clOnTertiary`, `clTertiaryContainer`, `clOnTertiaryContainer`, `clErrorContainer`, `clOnErrorContainer`

Os 21 papéis seguintes completam o `ColorScheme` do Material 3.

`clPrimaryFixed`, `clPrimaryFixedDim`, `clOnPrimaryFixed`, `clOnPrimaryFixedVariant`, `clSecondaryFixed`, `clSecondaryFixedDim`, `clOnSecondaryFixed`, `clOnSecondaryFixedVariant`, `clTertiaryFixed`, `clTertiaryFixedDim`, `clOnTertiaryFixed`, `clOnTertiaryFixedVariant`, `clOnError`, `clSurfaceDim`, `clSurfaceBright`, `clShadow`, `clScrim`, `clInverseSurface`, `clOnInverseSurface`, `clInversePrimary`, `clSurfaceTint`

Para ajustar a transparência, abra a caixa de cor no inspetor e escreva `clSurfaceContainerHighest@77`. O número depois de `@` define o alfa de 0 (transparente) a 255 (opaco). Em Dart, use `clSurfaceContainerHighest.withAlpha(77)`. O papel continua a acompanhar o tema.

O `TIconButton` de estilo `bsText` no corpo do formulário usa `clOnSurfaceVariant` no tema Material. Para escolher outra cor, defina `IconColor`.

## Cores fixas

Não mudam com o tema:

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
