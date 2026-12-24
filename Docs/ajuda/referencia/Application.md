# Application (a aplicação)

O objeto global `Application` representa a aplicação inteira. Mudar uma propriedade volta a desenhar a aplicação. O sítio habitual para o configurar é a função de arranque (Projeto ▸ Opções do projeto ▸ Arranque) ou o ecrã de definições.

Palavras-chave: Application, aplicação, tema, modo escuro, língua, tradução, rotas, terminar.

## Membros

- `builder`: propriedade, `TransitionBuilder?`.
- `cardRadius`: propriedade, `double?`.
- `controlRadius`: propriedade, `double?`.
- `darkColors`: propriedade, `ColorScheme Function(ColorScheme)?`.
- `darkTheme`: propriedade, `ThemeData?`.
- `density`: propriedade, `VisualDensity?`.
- `dialogRadius`: propriedade, `double?`.
- `errorColor`: propriedade, `Color?`.
- `fontFamily`: propriedade, `String?`.
- `imageHeaders`: propriedade, `Map<String, String>? Function(String url)?`.
- `imageLoader`: propriedade, `Future<Uint8List?> Function(String url)?`.
- `lightColors`: propriedade, `ColorScheme Function(ColorScheme)?`.
- `lightTheme`: propriedade, `ThemeData?`.
- `locale`: propriedade, `Locale?`.
- `localizationsDelegates`: propriedade, `List<LocalizationsDelegate>`.
- `mainForm`: propriedade, `TForm?`.
- `onRoute`: propriedade, `void Function(String path)?`.
- `openRoute(path)`: método, `bool`. Abre uma ligação interna: com um onRoute, é ele que decide; sem ele, abre o formulário da rota do mapa de rotas (routes) que casar. Devolve se alguém tratou o caminho.
- `refresh()`: método, `void`. Volta a desenhar a aplicação inteira.
- `resolveImageUrl`: propriedade, `Future<String> Function(String url)?`.
- `routes`: propriedade, `TRouteMap?`. O mapa de rotas do projeto (o rotas.json, ligado no main gerado): que formulário abre cada caminho, como "/livros/:id". Conta quando a app não tem um onRoute seu.
- `secondaryColor`: propriedade, `Color?`.
- `seedColor`: propriedade, `Color?`.
- `supportedLocales`: propriedade, `List<Locale>`.
- `terminate()`: método, `void`. Fecha a aplicação.
- `tertiaryColor`: propriedade, `Color?`.
- `textScale`: propriedade, `double`.
- `themeMode`: propriedade, `TThemeMode`.
- `title`: propriedade, `String`.
- `translate`: propriedade, `String? Function(String key)?`.

## Exemplo

```dart
// lib/app/arranque.dart (Projeto ▸ Opções do projeto ▸ Arranque: app/arranque.dart#arrancar)
Future<void> arrancar() async {
  Application.title = 'A minha app';
  Application.seedColor = const Color(0xFF6C217E);
  Application.themeMode = TThemeMode.tmSystem;
}
```

