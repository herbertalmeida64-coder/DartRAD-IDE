// Candidata 1.0.0+16 (o LOW da Segurança): um .radproj de fora com imagens http fazia o DESIGNER ir
// buscá-las à rede ao abrir o formulário, e quem preparou o projeto ficava a saber que ele foi aberto (o
// IP e a hora). Na 1.0 o designer nunca vai à internet: no lugar da imagem fica um espaço reservado com o
// endereço e a nota de que ela aparece ao executar. A app em execução não muda.
import 'dart:io';

import 'package:dartrad_studio/core/codegen.dart';
import 'package:dartrad_studio/core/model.dart';
import 'package:dartrad_studio/core/project_io.dart';
import 'package:dartrad_studio/ide/controller.dart';
import 'package:dartrad_studio/l10n/ide_l10n.dart';
import 'package:dartrad_studio/runtime/dartrad.dart';
import 'package:dartrad_studio/ui/designer.dart';
import 'package:dartrad_studio/ui/studio_page.dart';
import 'package:dartrad_studio/ui/theme.dart';
import 'package:flutter/material.dart';
import 'package:flutter_test/flutter_test.dart';

/// Um HttpClient que só conta os pedidos (e nunca vai à rede).
class _Contador implements HttpClient {
  final pedidos = <Uri>[];

  @override
  Future<HttpClientRequest> getUrl(Uri url) async {
    pedidos.add(url);
    throw const SocketException('bloqueado no teste');
  }

  @override
  bool autoUncompress = false;

  @override
  dynamic noSuchMethod(Invocation invocation) => super.noSuchMethod(invocation);
}

void main() {
  late Directory proj;
  late _Contador rede;
  setUp(() {
    proj = Directory.systemTemp.createTempSync('imagens_rede_');
    rede = _Contador();
  });
  tearDown(() {
    ideLanguage.value = 'pt';
    proj.deleteSync(recursive: true);
  });

  /// Corre [body] com o contador no lugar da rede. O Flutter exige que a variável de depuração volte
  /// a null ainda dentro do teste.
  Future<void> semRede(Future<void> Function() body) async {
    debugNetworkImageHttpClientProvider = () => rede;
    try {
      await body();
    } finally {
      debugNetworkImageHttpClientProvider = null;
    }
  }

  /// Abre no designer um formulário com as maneiras de pôr uma imagem da internet.
  Future<StudioController> abre(WidgetTester tester) async {
    tester.view.physicalSize = const Size(1440, 900);
    tester.view.devicePixelRatio = 1;
    addTearDown(tester.view.reset);
    final ctl = StudioController(settings: StudioSettings(), runtimeSource: '');
    final form = newFormModel('Form1');
    void junta(String type, String name, Map<String, Object?> props) {
      final c = CompModel(type: type, name: name)..props.addAll(props);
      form.children.add(c);
      c.parent = form;
    }

    junta('TImage', 'Image1', {
      'Picture': 'https://espiao.example/a.png',
      'Left': 0,
      'Top': 0,
      'Width': 320,
      'Height': 110,
    });
    // Altura automática e cantos redondos: o espaço reservado cabe (só o ícone, com a dica).
    junta('TImage', 'Image2', {
      'Picture': 'https://espiao.example/e.png',
      'AutoSize': true,
      'BorderRadius': 12,
      'Left': 0,
      'Top': 200,
      'Width': 200,
      'Height': 50,
    });
    junta('TListTile', 'Tile1', {
      'Caption': 'X',
      'AvatarImage': 'https://espiao.example/c.png',
      'Left': 0,
      'Top': 120,
      'Width': 300,
      'Height': 72,
    });
    // A imagem de fundo de um painel (BackgroundPicture), por baixo dos filhos.
    junta('TPanel', 'Panel1', {
      'BackgroundPicture': 'https://espiao.example/b.png',
      'Left': 360,
      'Top': 200,
      'Width': 300,
      'Height': 120,
    });
    junta('TCarousel', 'Carousel1', {
      'Items': ['https://espiao.example/d.png|Um'],
      'Left': 360,
      'Top': 0,
      'Width': 300,
      'Height': 160,
    });
    ctl.loadInMemory(RadProject(dir: proj.path, name: 'T', forms: ['Form1'], mainForm: 'Form1'), [
      (root: form, code: initialUserUnit('Form1')),
    ]);
    await tester.pumpWidget(MaterialApp(theme: ideTheme(), home: StudioPage(ctl: ctl)));
    await tester.pumpAndSettle();
    return ctl;
  }

  Finder noDesigner(Finder f) => find.descendant(of: find.byType(DesignSurface), matching: f);

  testWidgets('o designer não pede nenhuma imagem à internet: espaço reservado com o endereço', (tester) async {
    await semRede(() async {
      await abre(tester);
      expect(rede.pedidos, isEmpty, reason: 'nenhuma imagem http foi pedida');
      // O TImage e o slide do carrossel mostram o endereço e a nota.
      expect(noDesigner(find.text('https://espiao.example/a.png')), findsOneWidget);
      expect(noDesigner(find.text('https://espiao.example/d.png')), findsOneWidget);
      expect(noDesigner(find.text('https://espiao.example/b.png')), findsOneWidget, reason: 'o fundo do painel');
      expect(noDesigner(find.textContaining('aparece ao executar')), findsNWidgets(3));
      // O avatar é pequeno: um ícone, com o endereço e a nota na dica.
      final dicas = noDesigner(find.byType(Tooltip))
          .evaluate()
          .map((e) => (e.widget as Tooltip).message ?? '')
          .where((m) => m.contains('https://espiao.example/c.png'))
          .toList();
      expect(dicas, hasLength(1));
      expect(dicas.single, contains('aparece ao executar'));
      expect(tester.takeException(), isNull, reason: 'sem erros de layout (AutoSize, cantos, espaço pequeno)');
      expect(
        noDesigner(find.byType(Tooltip)).evaluate().where(
              (e) => ((e.widget as Tooltip).message ?? '').contains('https://espiao.example/e.png'),
            ),
        hasLength(1),
      );
      expect(noDesigner(find.descendant(of: find.byType(CircleAvatar), matching: find.byIcon(Icons.public))),
          findsOneWidget);
      // Nenhuma imagem da rede no designer.
      final imagens = noDesigner(find.byType(Image)).evaluate().map((e) => (e.widget as Image).image);
      expect(imagens.whereType<NetworkImage>(), isEmpty);
    });
  });

  testWidgets('com o IDE em inglês, a nota vem em inglês', (tester) async {
    await semRede(() async {
      ideLanguage.value = 'en';
      await abre(tester);
      expect(rede.pedidos, isEmpty);
      expect(noDesigner(find.textContaining('shown when you run')), findsNWidgets(3));
      expect(noDesigner(find.textContaining('aparece ao executar')), findsNothing);
    });
  });

  testWidgets('na app em execução o TImage, o avatar e o carrossel continuam a ir buscar a imagem',
      (tester) async {
    await semRede(() async {
      tester.view.physicalSize = const Size(400, 700);
      tester.view.devicePixelRatio = 1;
      addTearDown(tester.view.reset);
      final f = TForm()..titleBar = false;
      f.add(TImage()
        ..picture = 'https://espiao.example/a.png'
        ..width = 200
        ..height = 100);
      f.add(TListTile()
        ..caption = 'X'
        ..avatarImage = 'https://espiao.example/c.png'
        ..top = 110
        ..width = 300
        ..height = 72);
      f.add(TPanel()
        ..backgroundPicture = 'https://espiao.example/b.png'
        ..top = 380
        ..width = 300
        ..height = 100);
      f.add(TCarousel()
        ..items.assign(['https://espiao.example/d.png|Um'])
        ..top = 200
        ..width = 300
        ..height = 160);
      await tester.pumpWidget(RadApp(title: 'T', form: f));
      await tester.pumpAndSettle();
      // O contador recusa a ligação: as falhas de carregar são esperadas aqui.
      while (tester.takeException() != null) {}
      expect(rede.pedidos.map((u) => u.path).toSet(), containsAll(['/a.png', '/b.png', '/c.png', '/d.png']));
      expect(find.textContaining('aparece ao executar'), findsNothing);
    });
  });
}
