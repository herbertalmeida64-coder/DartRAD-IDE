# Theme, languages and application startup

Keywords: theme, primary color, seedColor, dark mode, font, typeface, fontFamily, font size, text size, textScale, languages, translation, internationalization, i18n, localization, CaptionKey, translate, locale, Texts in, design language, TTextos, TTextos.tr, TTextos.trf, Caption@en, startup, initialization, main, database, providers, design tokens, tokens, Figma, Figma Variables, Tokens Studio, W3C, import theme.

## Project options

In Project ▸ **Project options**, select **Flutter-faithful sizing (Material 3 and iOS)** to make automatic dimensions and text style follow Flutter, in the designer and the app. In Material it changes: 48 px tabs, 56 px select fields, 56/40/96 px floating action buttons, a 4 px progress bar, a 40 px circle and 16 px dividers. In iOS it changes the text style of pages (17, no line height). New projects and projects converted by the importer use this setting by default. Projects created before 1.3 keep their original sizes until you turn the setting on and save the project.

With no explicit height, tabs grow from 28 to 48 px and drop-down lists from 25 to 56 px. Small, regular and large floating action buttons reserve 40, 56 and 96 px respectively. Explicit dimensions take priority. Classic style keeps its original sizes. Check the layout before saving.

DartRAD stores `m3Metrics` in the `.radproj` and applies it in the generated forms. Other options include

- **Application title**.
- **Primary / secondary / tertiary / error color**: Flutter computes the whole palette (Material 3) from
  them. Only the primary one is needed; the others, when empty, are also derived from it.
- **Font**: the families you put in `assets/fonts/` (e.g. `assets/fonts/Fraunces-Regular.ttf`) are
  registered automatically in the `pubspec.yaml`, in a marked section. If the pubspec already has a hand-written
  `fonts:`, DartRAD leaves it alone.
- **Mode**: system, light or dark.
- **Style**: Material or Classic Windows.
- **Startup**: see below.

The designer draws with the project's primary color and font.

## Importing the theme from design tokens (Figma)

Tools ▸ **Import theme (design tokens)…** reads a JSON token file made by the designer and transfers it
to the Project options. Formats it reads:

- **W3C Design Tokens** (`$value`, `$type`, groups, aliases such as `{color.primary}`). This is also what Figma
  exports with *Export variables*. Modes in `$extensions.mode` (`{"dark": "#121212"}`) or in `light`/`dark`
  groups.
- **Tokens Studio for Figma** (`value`, `type`, sets and `$themes`). The sets or themes with "light"/"dark" in
  their name are the modes.
- **Figma Variables** in JSON: the Figma API format (collections, modes, `valuesByMode`, RGBA colors from 0 to 1,
  aliases by id) and the format of the export plugins (`collections` → `modes` → `variables`).

Aliases are resolved (also chained ones and from one collection to another) and colors become `#RRGGBB`
(`#AARRGGBB` with transparency). The dialog shows every token and suggests a slot for each one, by name:

| Token name contains… | Goes to |
|---|---|
| `primary`, `brand` | Primary color |
| `secondary` | Secondary color |
| `tertiary`, `accent` | Tertiary color |
| `error`, `danger`, `destructive`, `negative`, `critical` | Error color |
| a font (`fontFamily`, `fontFamilies`, typography, "font family" text variable) | Text font (preferably the body one) |

Among several candidates, the winner is the semantic token (the one that points to the palette), the 500 shade
and the one that is not a variation (`hover`, `container`, `on-primary`…). Backgrounds, surfaces, texts, borders,
success, warning, `on-…`, sizes, radii, spacings and shadows are listed as **not used**, with the reason: DartRAD
derives those colors from the primary one and the theme has no radii or spacings yet. Each row has a list
to change the slot or choose **ignore**.

With light and dark in the file, choose in **Values from mode** which mode the colors come from (light by
default: the app's dark mode is derived from them) and in **Theme mode** whether the app follows the system,
stays light or stays dark. The samples show how the theme looks in both modes. **Apply** changes the Project
options (the slots without a token stay as they were) and the project becomes unsaved, just as when you change
the theme by hand. The font has to be in `assets/fonts/` for the app to use it.

## Project theme: title font and bar colors

In Project ▸ **Theme** (1.1) the theme gets two new fields, besides the colors, the corner radii and the density:

- **Title font**: a font family just for titles (for example Fraunces for titles and Geist for body text). It has to be
  a family the project already has registered in `assets/fonts/`; if it does not, titles use the body font and the IDE
  warns you.
- **Top bar and navigation bar color**: you pick from the color scheme roles (primary, surface, and so on) instead of
  typing a color.

The title font and the bars are worked out when the app starts. If your code later changes the primary color, call
`aplicarTema()` again so they follow. A project without these fields stays as it was. The IDE still warns when the
contrast of a color pair falls below the minimum for reading (4.5:1), and colors you set by hand on a component do not
follow the theme.

## Theme colors

In the Object Inspector, the colors `clPrimary`, `clOnPrimary`, `clPrimaryContainer`, `clSecondary`, `clTertiary`,
`clTertiaryContainer`, `clSurface`, `clSurfaceContainer`, `clOnSurface`, `clOutline`, `clError`,
`clErrorContainer`… follow the primary color and the light/dark mode. Fixed colors (`clRed`, `#RRGGBB`) do not change.
For the app to look right in dark mode, use theme colors for backgrounds and texts. Full list:
[Colors](referencia/cores.md).

## Changing the theme in code

`Application` holds the theme of the whole application; changing a property redraws everything:

```dart
void switchEscuroClick(TComponent sender) {
  Application.themeMode = switchEscuro.checked ? TThemeMode.tmDark : TThemeMode.tmLight;
}

void trackLetraChange(TComponent sender) {
  Application.textScale = trackLetra.position / 100;   // multiplies the system scale
}
```

Also: `Application.seedColor`, `secondaryColor`, `tertiaryColor`, `errorColor`, `Application.fontFamily`, or `Application.lightTheme` / `darkTheme` with a
hand-made `ThemeData`.

To change only part of the theme that comes from the main color, the `.radproj` has a `tema` block (roles per
mode, corner radii and density), applied by the generated `main.dart`: `Application.lightColors` / `darkColors`,
`Application.controlRadius`, `cardRadius`, `dialogRadius` and `Application.density`.

You edit all of it in **Project ▸ Project theme…**: the main, secondary, tertiary and error colors, the corner
radii, the density and the roles per mode, with a light and a dark sample side by side. Each field shows the
inherited value, and **Reset** brings it back. Below the colors, the dialog warns about every pair of text and
background colors below the minimum contrast for reading (4.5:1), naming the mode and the pair. A theme block
written by a newer version of DartRAD IDE is shown but cannot be changed here. Colors set by hand on a component
do not follow the theme.

The same dialog has the **Title font** and the **Bars**:

- **Title font**: a second family, only for large titles (the `display` and `headline` styles; the `title`
  styles of cards, lists and dialogs keep the text font). The list only has the families in `assets/fonts`, the
  ones the IDE registers in `pubspec.yaml` on save. If the chosen family is no longer there, the dialog warns and,
  in the app, titles use the text font, with no error. **The text font** removes the title font.
- **Bars**: the background and text of the top bar, and the background and indicator of the navigation bar. Each
  picks a scheme role (for example `primary` and `onPrimary`), which follows light and dark mode, or stays
  **Inherited** (Material's). There are no free colors here. The bar pairs are included in the contrast warnings:
  a background and a text with the same role, for example, show up there.

The samples show a top bar and a title with all of this applied. A project without these two fields saves the
`tema` block as before (version 1); with them, the block becomes version 2, which an older IDE shows without
changing it.

In the generated `main.dart`, the title font and the bars are applied on top of each mode's theme, which is
computed at startup (`Application.lightTheme` and `darkTheme`). If your code later changes `Application.seedColor`
or another theme property, call `aplicarTema()` from the exported `lib/app/tema.dart` again, which recomputes
everything.

## Languages

### Translating texts in the designer

The simplest way, with no code: give each text a version per language in the Object Inspector.

1. Select a component with text (Caption, Hint, TextHint, LabelText, HelperText, EmptyText, Subtitle,
   Label, Title). Above the properties there is **Texts in:**, with **design language** chosen.
2. Choose **New language…** and type the code (`en`, `es`, `fr`, `pt_BR`). The text rows now show
   `Caption · en`: what you type there is the English version. Leave it empty to remove the version (the
   design text stays).
3. Back in **design language**, the texts are edited as before; the footer of the inspector shows the versions
   a text already has (`en: Customers`).

In the app, the texts follow `Application.locale` by themselves: `Application.locale = const Locale('en');`
shows the English versions, and a text with no version in that language shows the design text. Assigning a
text in code wins over its versions.

Texts that live in code (`showSnackBar`, `confirmDlg`, counts) go in a **TTextos** (System page): set **Lang**
(`en`) and edit **Items** in the inspector: the editor has the text as it is in the code on the left and the
translation on the right. In code, write `TTextos.tr("Cliente gravado.")` and `TTextos.trf("{0} clientes", [n])`. There can be one
TTextos per language.

In the `.rform`, each version is stored next to the property, with the language in its name
(`"Caption": "Clientes"`, `"Caption@en": "Customers"`).

### Translating with keys (CaptionKey)

1. Give each component that has text a **CaptionKey** (in the inspector, e.g. `homeTitle`). The `Caption` you
   typed stays as the fallback and is what the designer shows.
2. At startup, say how to translate a key:

```dart
Future<void> arrancar() async {
  final pt = {'homeTitle': 'Início', 'save': 'Guardar'};
  final en = {'homeTitle': 'Home', 'save': 'Save'};
  Application.supportedLocales = const [Locale('pt'), Locale('en')];
  Application.translate = (chave) => (Application.locale?.languageCode == 'en' ? en : pt)[chave];
}
```

3. To change language: `Application.locale = const Locale('en');`. Components with a CaptionKey change
   by themselves; texts built in code are rebuilt in the form's **OnLocaleChange** event.

Assigning `caption` in code wins over the translation (that component's CaptionKey is cleared). To use Flutter
ARB files (`flutter gen-l10n`), put your delegates in `Application.localizationsDelegates` and use them in
`translate`.

## Startup

In Project options ▸ **Startup**, `app/arranque.dart#arrancar` means: the function
`Future<void> arrancar()` in the file `lib/app/arranque.dart`, run with `await` before the first form.
That is where you open the database, prepare services, read the saved configuration and set the theme and
languages:

```dart
// lib/app/arranque.dart
import 'package:flutter/material.dart';
import '../rad/dartrad.dart';

Future<void> arrancar() async {
  Application.title = 'My app';
  Application.themeMode = TThemeMode.tmSystem;
  await Servicos.iniciar();   // your services
}
```

## Wrapping the application (providers)

`Application.builder = (context, child) => MultiProvider(providers: [...], child: child!);` wraps the whole
app, for example with the state providers you already had.
