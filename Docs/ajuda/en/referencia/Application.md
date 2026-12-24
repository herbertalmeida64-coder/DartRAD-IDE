# Application (the application)

The global `Application` object represents the whole application. Changing a property redraws the application. The usual place to configure it is the startup function (Project ▸ Project options ▸ Startup) or the settings screen.

Keywords: Application, application, app, theme, dark mode, language, translation, routes, terminate, quit.

## Members

- `builder`: property, `TransitionBuilder?`.
- `cardRadius`: property, `double?`.
- `controlRadius`: property, `double?`.
- `darkColors`: property, `ColorScheme Function(ColorScheme)?`.
- `darkTheme`: property, `ThemeData?`.
- `density`: property, `VisualDensity?`.
- `dialogRadius`: property, `double?`.
- `errorColor`: property, `Color?`.
- `fontFamily`: property, `String?`.
- `imageHeaders`: property, `Map<String, String>? Function(String url)?`.
- `imageLoader`: property, `Future<Uint8List?> Function(String url)?`.
- `lightColors`: property, `ColorScheme Function(ColorScheme)?`.
- `lightTheme`: property, `ThemeData?`.
- `locale`: property, `Locale?`.
- `localizationsDelegates`: property, `List<LocalizationsDelegate>`.
- `mainForm`: property, `TForm?`.
- `onRoute`: property, `void Function(String path)?`.
- `openRoute(path)`: method, `bool`. Opens an internal link: with an onRoute, it decides; without one, it opens the form of the route map (routes) entry that matches. Returns whether anything handled the path.
- `refresh()`: method, `void`. Redraws the whole application.
- `resolveImageUrl`: property, `Future<String> Function(String url)?`.
- `routes`: property, `TRouteMap?`. The project's route map (rotas.json, wired in the generated main): which form opens each path, such as "/books/:id". It applies when the app has no onRoute of its own.
- `secondaryColor`: property, `Color?`.
- `seedColor`: property, `Color?`.
- `supportedLocales`: property, `List<Locale>`.
- `terminate()`: method, `void`. Closes the application.
- `tertiaryColor`: property, `Color?`.
- `textScale`: property, `double`.
- `themeMode`: property, `TThemeMode`.
- `title`: property, `String`.
- `translate`: property, `String? Function(String key)?`.

## Example

```dart
// lib/app/arranque.dart (Project ▸ Project options ▸ Startup: app/arranque.dart#arrancar)
Future<void> arrancar() async {
  Application.title = 'My app';
  Application.seedColor = const Color(0xFF6C217E);
  Application.themeMode = TThemeMode.tmSystem;
}
```

