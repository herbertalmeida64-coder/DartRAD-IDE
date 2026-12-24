// m5-ide-1-3-70: o IDE avisa ao arrancar quando faltam (ou estão incompletas) as ferramentas de C++, e uma só vez
// quando passam a estar prontas. A leitura é a da deteção do «Preparar o ambiente…» (só leitura), feita sem bloquear
// a interface; o aviso é texto simples, sem botões que lancem nada, com ligação a Ferramentas ▸ Preparar o ambiente….
import 'package:dartrad_studio/core/ambiente.dart';
import 'package:dartrad_studio/core/codegen.dart';
import 'package:dartrad_studio/core/model.dart';
import 'package:dartrad_studio/core/project_io.dart';
import 'package:dartrad_studio/ide/controller.dart';
import 'package:dartrad_studio/l10n/ide_l10n.dart';
import 'package:dartrad_studio/ui/cpp_tools_notice.dart';
import 'package:dartrad_studio/ui/studio_page.dart';
import 'package:dartrad_studio/ui/theme.dart';
import 'package:flutter/material.dart';
import 'package:flutter_test/flutter_test.dart';

const _ok = ItemAmbiente(DevTool.cpp, location: r'C:\VS\2022\BuildTools', version: '17.9');
const _falta = ItemAmbiente(DevTool.cpp);
const _incompleto = ItemAmbiente(DevTool.cpp, location: r'C:\VS\2022\BuildTools', missing: ['Windows SDK']);

/// Um watcher cuja leitura devolve, por ordem, os itens dados (o último repete-se).
CppToolsWatcher _watcher(List<ItemAmbiente?> leituras, {List<ItemAmbiente>? extra, void Function()? onRead}) {
  var i = 0;
  return CppToolsWatcher(() async {
    onRead?.call();
    final item = leituras[i < leituras.length - 1 ? i++ : i];
    return [...?extra, ?item];
  });
}

Future<void> _mostrar(WidgetTester t, CppToolsWatcher w, {VoidCallback? onOpen}) => t.pumpWidget(MaterialApp(
      home: Scaffold(body: Column(children: [CppToolsNotice(watcher: w, onOpen: onOpen ?? () {})])),
    ));

void main() {
  tearDown(() => ideLanguage.value = 'pt');

  group('decisão', () {
    test('falta → aviso «missing»', () async {
      final w = _watcher([_falta]);
      await w.refresh();
      expect(w.notice, CppNotice.missing);
    });

    test('sem o item de C++ na deteção também conta como em falta', () async {
      final w = _watcher([null]);
      await w.refresh();
      expect(w.notice, CppNotice.missing);
    });

    test('incompleto → aviso «incomplete»', () async {
      final w = _watcher([_incompleto]);
      await w.refresh();
      expect(w.notice, CppNotice.incomplete);
    });

    test('pronto desde o início → nada, nunca', () async {
      final w = _watcher([_ok]);
      await w.refresh();
      await w.refresh();
      expect(w.notice, CppNotice.none);
    });

    test('pronto depois de faltar → «ready» uma vez; ao fechar não volta', () async {
      final w = _watcher([_falta, _ok]);
      await w.refresh();
      await w.refresh();
      expect(w.notice, CppNotice.ready);
      w.dismiss();
      expect(w.notice, CppNotice.none);
      await w.refresh();
      expect(w.notice, CppNotice.none);
    });

    test('incompleto e depois pronto também anuncia «ready»', () async {
      final w = _watcher([_incompleto, _ok]);
      await w.refresh();
      await w.refresh();
      expect(w.notice, CppNotice.ready);
    });

    test('os outros itens (Flutter, Git…) não contam, só o de C++', () async {
      final w = _watcher([_ok], extra: const [ItemAmbiente(DevTool.git), ItemAmbiente(DevTool.android)]);
      await w.refresh();
      expect(w.notice, CppNotice.none);
    });

    test('uma leitura que falha não avisa e não rebenta; a seguinte conta', () async {
      var n = 0;
      final w = CppToolsWatcher(() async {
        if (n++ == 0) throw StateError('registo ilegível');
        return [_falta];
      });
      await w.refresh();
      expect(w.notice, CppNotice.none);
      await w.refresh();
      expect(w.notice, CppNotice.missing);
    });

    test('duas leituras ao mesmo tempo contam uma só', () async {
      var leituras = 0;
      final w = _watcher([_falta], onRead: () => leituras++);
      await Future.wait([w.refresh(), w.refresh()]);
      expect(leituras, 1);
    });

    test('a leitura não bloqueia: refresh devolve um Future antes de a leitura acabar', () async {
      final w = CppToolsWatcher(() => Future.delayed(const Duration(milliseconds: 20), () => [_falta]));
      final f = w.refresh();
      expect(w.notice, CppNotice.none);
      await f;
      expect(w.notice, CppNotice.missing);
    });

    test('notifica quem escuta só quando o aviso muda', () async {
      final w = _watcher([_falta, _falta, _ok]);
      var avisos = 0;
      w.addListener(() => avisos++);
      await w.refresh();
      await w.refresh();
      expect(avisos, 1);
      await w.refresh();
      expect(avisos, 2);
    });
  });

  group('na StudioPage', () {
    Future<void> montar(WidgetTester t, {Future<List<ItemAmbiente>> Function()? leitor}) async {
      final ctl = StudioController(settings: StudioSettings(), runtimeSource: '');
      final proj = RadProject(dir: '.', name: 'Teste', forms: ['Form1'], mainForm: 'Form1', style: 'material');
      ctl.loadInMemory(proj, [(root: newFormModel('Form1'), code: initialUserUnit('Form1'))]);
      t.view.physicalSize = const Size(1440, 900);
      t.view.devicePixelRatio = 1;
      addTearDown(t.view.reset);
      await t.pumpWidget(MaterialApp(theme: ideTheme(), home: StudioPage(ctl: ctl, readCppTools: leitor)));
      await t.pumpAndSettle();
    }

    testWidgets('sem leitor (o que os outros testes usam) a página não lê o computador nem mostra a linha', (t) async {
      await montar(t);
      expect(find.byKey(const ValueKey('aviso-cpp')), findsNothing);
    });

    testWidgets('com um leitor que diz que falta, a linha aparece por baixo do menu', (t) async {
      var leituras = 0;
      await montar(t, leitor: () async {
        leituras++;
        return const [_falta];
      });
      expect(leituras, 1);
      expect(find.byKey(const ValueKey('aviso-cpp')), findsOneWidget);
    });

    testWidgets('com um leitor que diz que está pronto, não aparece nada', (t) async {
      await montar(t, leitor: () async => const [_ok]);
      expect(find.byKey(const ValueKey('aviso-cpp')), findsNothing);
    });
  });

  group('linha do aviso', () {
    testWidgets('nada a mostrar sem aviso', (t) async {
      final w = _watcher([_ok]);
      await w.refresh();
      await _mostrar(t, w);
      expect(find.byKey(const ValueKey('aviso-cpp')), findsNothing);
    });

    testWidgets('falta: uma linha em português com a ligação ao Preparar o ambiente', (t) async {
      final w = _watcher([_falta]);
      await w.refresh();
      var abriu = 0;
      await _mostrar(t, w, onOpen: () => abriu++);
      expect(find.byKey(const ValueKey('aviso-cpp')), findsOneWidget);
      expect(find.text('Faltam as ferramentas de C++ para compilar para Windows.'), findsOneWidget);
      await t.tap(find.text('Preparar o ambiente…'));
      expect(abriu, 1);
    });

    for (final largura in [800.0, 600.0, 360.0]) {
      testWidgets('cabe a ${largura.toInt()} px: sem overflow e com a ligação e o X à vista', (t) async {
        t.view.physicalSize = Size(largura, 600);
        t.view.devicePixelRatio = 1;
        addTearDown(t.view.reset);
        final w = _watcher([_falta]);
        await w.refresh();
        var abriu = 0;
        await _mostrar(t, w, onOpen: () => abriu++);
        expect(t.takeException(), isNull, reason: 'nenhum RenderFlex overflow');
        for (final alvo in [find.text('Preparar o ambiente…'), find.byKey(const ValueKey('aviso-cpp-fechar'))]) {
          expect(t.getRect(alvo).right, lessThanOrEqualTo(largura), reason: 'dentro do ecrã');
        }
        await t.tap(find.text('Preparar o ambiente…'));
        expect(abriu, 1);
      });
    }

    testWidgets('incompleto: texto próprio', (t) async {
      final w = _watcher([_incompleto]);
      await w.refresh();
      await _mostrar(t, w);
      expect(find.text('As ferramentas de C++ estão incompletas.'), findsOneWidget);
    });

    testWidgets('em inglês', (t) async {
      ideLanguage.value = 'en';
      final w = _watcher([_falta]);
      await w.refresh();
      await _mostrar(t, w);
      expect(find.text('The C++ tools for building for Windows are missing.'), findsOneWidget);
      expect(find.text('Set up the environment…'), findsOneWidget);
    });

    testWidgets('prontas: aparece depois de faltar e o X fecha-o para sempre', (t) async {
      final w = _watcher([_falta, _ok]);
      await w.refresh();
      await _mostrar(t, w);
      await w.refresh();
      await t.pump();
      expect(find.text('As ferramentas de C++ estão prontas'), findsOneWidget);
      expect(find.text('Preparar o ambiente…'), findsNothing);
      await t.tap(find.byKey(const ValueKey('aviso-cpp-fechar')));
      await t.pump();
      expect(find.byKey(const ValueKey('aviso-cpp')), findsNothing);
    });

    testWidgets('o que vem do sistema nunca entra no texto, e só há a ligação e o X (nada que instale)', (t) async {
      final w = _watcher([const ItemAmbiente(DevTool.cpp, location: r'C:\x', missing: ['a\nb; calc.exe'])]);
      await w.refresh();
      await _mostrar(t, w);
      expect(find.textContaining('calc'), findsNothing);
      expect(find.textContaining(r'C:\x'), findsNothing);
      expect(find.byType(FilledButton), findsNothing);
      expect(find.byType(TextButton), findsOneWidget);
      expect(find.byType(IconButton), findsOneWidget);
    });
  });
}
