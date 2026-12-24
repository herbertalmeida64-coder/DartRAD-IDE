// Gera as capturas do estilo Moderno, para pôr ao lado das maquetas do Marketing.
//
// Não corre na suite normal: só com a variável DARTRAD_CAPTURAS_MODERNO, que é a pasta onde ficam.
//
//   $env:DARTRAD_CAPTURAS_MODERNO = 'build/moderno'; flutter test test/capturas_moderno_test.dart
//
// Usa as letras verdadeiras do Windows (Segoe UI Variable, Cascadia Mono e as do Clássico) e a dos
// ícones Material.
import 'dart:io';
import 'dart:ui' as ui;

import 'package:dartrad_studio/core/codegen.dart';
import 'package:dartrad_studio/core/model.dart';
import 'package:dartrad_studio/core/project_io.dart';
import 'package:dartrad_studio/core/sample.dart';
import 'package:dartrad_studio/ide/controller.dart';
import 'package:dartrad_studio/l10n/ide_l10n.dart';
import 'package:dartrad_studio/ui/dialogs.dart';
import 'package:dartrad_studio/ui/modern/style_choice.dart';
import 'package:dartrad_studio/ui/studio_page.dart';
import 'package:dartrad_studio/ui/theme.dart';
import 'package:flutter/foundation.dart';
import 'package:flutter/material.dart';
import 'package:flutter/rendering.dart';
import 'package:flutter/services.dart';
import 'package:flutter_test/flutter_test.dart';

final _out = Platform.environment['DARTRAD_CAPTURAS_MODERNO'];
final _boundary = GlobalKey();

Future<void> _loadFonts() async {
  const win = r'C:\Windows\Fonts';
  final flutterRoot = Platform.environment['FLUTTER_ROOT'] ?? r'C:\Users\exemplo\flutter';
  final families = {
    'Segoe UI': ['$win\\segoeui.ttf', '$win\\seguisb.ttf', '$win\\segoeuib.ttf'],
    'Segoe UI Variable Text': ['$win\\SegUIVar.ttf'],
    'Consolas': ['$win\\consola.ttf', '$win\\consolab.ttf'],
    'Cascadia Mono': ['$win\\CascadiaMono.ttf'],
    'MaterialIcons': ['$flutterRoot\\bin\\cache\\artifacts\\material_fonts\\materialicons-regular.otf'],
  };
  for (final e in families.entries) {
    final loader = FontLoader(e.key);
    for (final f in e.value) {
      final file = File(f);
      if (file.existsSync()) loader.addFont(file.readAsBytes().then((b) => ByteData.view(b.buffer)));
    }
    await loader.load();
  }
}

Widget _app({required bool dark, required Widget home}) {
  ideDarkMode.setMode(dark ? 'dark' : 'light');
  return MaterialApp(
    debugShowCheckedModeBanner: false,
    theme: ideTheme(dark: dark),
    builder: (context, child) => RepaintBoundary(key: _boundary, child: child!),
    home: home,
  );
}

void _size(WidgetTester tester, Size s) {
  tester.view.physicalSize = s;
  tester.view.devicePixelRatio = 1;
  addTearDown(tester.view.reset);
}

Future<void> _shot(WidgetTester tester, String name) async {
  final ro = tester.renderObject<RenderRepaintBoundary>(find.byKey(_boundary));
  await tester.runAsync(() async {
    // ignore: invalid_use_of_protected_member
    final layer = ro.layer! as OffsetLayer;
    final img = await layer.toImage(Offset.zero & ro.size);
    final data = await img.toByteData(format: ui.ImageByteFormat.png);
    File('$_out/$name.png')
      ..createSync(recursive: true)
      ..writeAsBytesSync(data!.buffer.asUint8List());
  });
}

StudioController _ctl() {
  final ctl = StudioController(settings: StudioSettings(), runtimeSource: '');
  ctl.loadInMemory(
    RadProject(dir: '.', name: 'Galeria', forms: ['FormGaleria', 'FormDetalhe'], mainForm: 'FormGaleria'),
    [
      (root: galleryForm()..name = 'FormGaleria', code: initialUserUnit('FormGaleria')),
      (root: newFormModel('FormDetalhe'), code: initialUserUnit('FormDetalhe')),
    ],
  );
  // (linhas de exemplo do gerador, na língua da captura; não são textos do IDE)
  final en = ideLanguage.value == 'en';
  ctl.log('flutter run -d windows', MsgKind.cmd);
  ctl.log(en ? 'Generating the form code… 2 forms' : 'A gerar o código dos formulários… 2 formulários');
  ctl.log(en ? 'The app is running. F9 applies changes with hot reload.' : 'A app está a correr. F9 aplica as alterações a quente.',
      MsgKind.success);
  return ctl;
}

void _capture(String name, Future<void> Function(WidgetTester tester) body) => testWidgets(name, (tester) async {
  debugDefaultTargetPlatformOverride = TargetPlatform.windows;
  debugDisableShadows = false;
  try {
    await body(tester);
  } finally {
    debugDisableShadows = true;
    debugDefaultTargetPlatformOverride = null;
  }
});

void main() {
  if (_out == null || _out!.isEmpty) {
    test('capturas do Moderno (só com DARTRAD_CAPTURAS_MODERNO)', () {}, skip: 'define DARTRAD_CAPTURAS_MODERNO');
    return;
  }

  setUpAll(_loadFonts);
  tearDownAll(() {
    ideStyle.value = 'classic';
    ideLanguage.value = 'pt';
    ideDarkMode.setMode('light');
  });

  for (final lang in ['pt', 'en']) {
    for (final dark in [false, true]) {
      for (final size in const [Size(1920, 1080), Size(1366, 768)]) {
        final tag = '${dark ? 'escuro' : 'claro'}-${size.width.toInt()}${lang == 'pt' ? '' : '-en'}';
        if (lang == 'en' && size.width != 1920) continue;

        _capture('moderno, desenho ($tag)', (tester) async {
          ideLanguage.value = lang;
          ideStyle.value = 'modern';
          _size(tester, size);
          final ctl = _ctl();
          await tester.pumpWidget(
            _app(
              dark: dark,
              home: StudioPage(ctl: ctl),
            ),
          );
          final root = ctl.active!.root;
          final btn = root.children.firstWhere((c) => c.type == 'TButton', orElse: () => root);
          ctl.select(btn);
          await tester.pumpAndSettle();
          await _shot(tester, 'moderno-design-$tag');
          ctl.setView(EditorView.code);
          await tester.pumpAndSettle();
          await _shot(tester, 'moderno-codigo-$tag');
        });

        _capture('arranque ($tag)', (tester) async {
          ideLanguage.value = lang;
          ideStyle.value = 'classic';
          _size(tester, size);
          await tester.pumpWidget(
            _app(
              dark: dark,
              home: StyleChoicePage(onContinue: (_) {}),
            ),
          );
          await tester.pumpAndSettle();
          await _shot(tester, 'arranque-$tag');
        });

        _capture('opções ($tag)', (tester) async {
          ideLanguage.value = lang;
          ideStyle.value = 'modern';
          _size(tester, size);
          late BuildContext ctx;
          await tester.pumpWidget(
            _app(
              dark: dark,
              home: Builder(
                builder: (c) {
                  ctx = c;
                  return ColoredBox(color: IdeColors.of(c).workspace, child: const SizedBox.expand());
                },
              ),
            ),
          );
          showToolOptions(ctx, flutterPath: '', language: lang);
          await tester.pumpAndSettle();
          await _shot(tester, 'opcoes-$tag');
        });
      }
    }
  }

  _capture('clássico, para comparar (claro-1920)', (tester) async {
    ideLanguage.value = 'pt';
    ideStyle.value = 'classic';
    _size(tester, const Size(1920, 1080));
    final ctl = _ctl();
    await tester.pumpWidget(_app(dark: false, home: StudioPage(ctl: ctl)));
    await tester.pumpAndSettle();
    await _shot(tester, 'classico-design-claro-1920');
  });
}
