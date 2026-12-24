// Verifica os modelos de projeto (Ficheiro ▸ Novo projeto a partir de modelo):
// cria cada um numa pasta temporária pelo mesmo caminho do IDE (ProjectIO.createProject,
// com `flutter create`), corre `flutter pub get` e `flutter analyze` e mostra os erros
// e os avisos. Com --testar, escreve no projeto um teste de widgets que abre a app em
// tamanho de telemóvel e de computador e percorre os ecrãs principais, e corre-o.
//
//   dart run tool/verificar_modelos.dart [--testar] [--manter] [--infos] [id ...]
//
//   --testar  corre também o teste de widgets de cada modelo
//   --manter  não apaga a pasta temporária (para abrir os projetos no DartRAD)
//   --infos   lista também as sugestões (info) do analisador
//   id        só estes modelos (lista-detalhe, login, loja, painel)
//
// Termina com código 1 se algum modelo tiver erros (ou testes a falhar).
import 'dart:io';

import 'package:dartrad_studio/core/flutter_tool.dart';
import 'package:dartrad_studio/core/model.dart';
import 'package:dartrad_studio/core/modelos.dart';
import 'package:dartrad_studio/core/project_io.dart';
import 'package:path/path.dart' as p;

Future<void> main(List<String> args) async {
  final test = args.contains('--testar');
  final keep = args.contains('--manter');
  final infos = args.contains('--infos');
  final ids = args.where((a) => !a.startsWith('--')).toSet();
  final templates = [
    for (final t in projectTemplates)
      if (ids.isEmpty || ids.contains(t.id)) t,
  ];
  if (templates.isEmpty) {
    stderr.writeln('Nenhum modelo com esses identificadores: ${ids.join(', ')}');
    stderr.writeln('Modelos: ${projectTemplates.map((t) => t.id).join(', ')}');
    exit(64);
  }

  final dartrad = _dartradDir();
  final runtime = File(p.join(dartrad, 'lib', 'runtime', 'dartrad.dart')).readAsStringSync();
  final tool = FlutterTool(FlutterTool.detect(null));
  final io = ProjectIO(tool, runtime, unitSources: ProjectIO.unitSourcesFrom(dartrad));
  final temp = Directory.systemTemp.createTempSync('dartrad_modelos_');
  stdout.writeln('Flutter: ${tool.flutterCmd}');
  stdout.writeln('Pasta temporária: ${temp.path}\n');

  final results = <_Result>[];
  for (final t in templates) {
    stdout.writeln('=== ${t.name} (${t.id}) ===');
    final r = _Result(t);
    results.add(r);
    final sw = Stopwatch()..start();
    try {
      final (proj, _) = await io.createProject(
        name: t.defaultName,
        parentDir: temp.path,
        template: t,
        log: (l, err) {
          if (err) stderr.writeln('  $l');
        },
      );
      stdout.writeln('  criado em ${proj.dir} (${proj.forms.length} formulários)');

      final pub = await _flutter(tool, ['pub', 'get'], proj.dir);
      if (pub.code != 0) {
        r.errors.add('flutter pub get falhou (código ${pub.code}):\n${pub.output}');
        continue;
      }

      final an = await _flutter(tool, ['analyze', '--no-pub'], proj.dir);
      for (final line in an.output.split('\n').map((l) => l.trim())) {
        if (line.startsWith('error ')) r.errors.add(line);
        if (line.startsWith('warning ')) r.warnings.add(line);
        if (line.startsWith('info ')) r.infos.add(line);
      }
      for (final l in [...r.errors, ...r.warnings, if (infos) ...r.infos]) {
        stdout.writeln('  $l');
      }
      stdout.writeln('  analyze: ${r.errors.length} erros, ${r.warnings.length} avisos, ${r.infos.length} sugestões');

      if (test) {
        // Um ficheiro por tamanho: cada ficheiro corre no seu isolate, por isso os dados
        // de exemplo (estáticos) começam iguais nos dois.
        Directory(p.join(proj.dir, 'test')).createSync(recursive: true);
        final files = <String>[];
        for (final (nome, w, h) in [('telemovel', 400, 800), ('computador', 1280, 800)]) {
          final rel = 'test/modelo_${nome}_test.dart';
          File(p.join(proj.dir, rel)).writeAsStringSync(_smokeTest(proj, t, w, h));
          files.add(rel);
        }
        final tr = await _flutter(tool, ['test', '--no-pub', ...files], proj.dir);
        r.testsOk = tr.code == 0;
        final summary = tr.output.split('\n').lastWhere((l) => l.trim().isNotEmpty, orElse: () => '');
        stdout.writeln('  teste de widgets: ${r.testsOk! ? 'passou' : 'FALHOU'}  ($summary)');
        if (!r.testsOk!) stdout.writeln(tr.output);
      }
    } catch (e) {
      r.errors.add('$e');
      stdout.writeln('  ERRO: $e');
    } finally {
      stdout.writeln('  (${(sw.elapsedMilliseconds / 1000).toStringAsFixed(0)} s)\n');
    }
  }

  stdout.writeln('Resumo:');
  for (final r in results) {
    final tests = r.testsOk == null ? '' : (r.testsOk! ? ', teste passou' : ', teste FALHOU');
    stdout.writeln(
      '  ${r.template.id.padRight(14)} ${r.errors.length} erros, ${r.warnings.length} avisos, '
      '${r.infos.length} sugestões$tests',
    );
  }
  if (keep) {
    stdout.writeln('\nOs projetos ficaram em ${temp.path}');
  } else {
    try {
      temp.deleteSync(recursive: true);
    } catch (_) {
      stdout.writeln('\n(Não consegui apagar ${temp.path}: apaga-a à mão.)');
    }
  }
  final failed = results.any((r) => r.errors.isNotEmpty || r.testsOk == false);
  exit(failed ? 1 : 0);
}

class _Result {
  _Result(this.template);
  final ProjectTemplate template;
  final errors = <String>[];
  final warnings = <String>[];
  final infos = <String>[];
  bool? testsOk;
}

/// A pasta do DartRAD (a atual, se for ela; senão a do script).
String _dartradDir() {
  bool isDartrad(String d) => File(p.join(d, 'lib', 'runtime', 'dartrad.dart')).existsSync();
  if (isDartrad(Directory.current.path)) return Directory.current.path;
  return p.dirname(p.dirname(p.fromUri(Platform.script)));
}

Future<({int code, String output})> _flutter(FlutterTool tool, List<String> args, String cwd) async {
  final out = StringBuffer();
  final code = await tool.exec(args, cwd, (l, _) => out.writeln(l));
  return (code: code, output: out.toString());
}

/// Um teste de widgets para o projeto criado, num ecrã de [w]×[h]: abre o formulário
/// principal (sem exceções) e percorre os ecrãs do modelo.
String _smokeTest(RadProject proj, ProjectTemplate t, int w, int h) {
  final pkg = proj.packageName;
  final main = formClassName(t.mainForm);
  final phone = w < 600;
  return '''
// Gerado por tool/verificar_modelos.dart (teste do modelo "${t.name}", ecrã ${w}x$h).
import 'package:flutter/material.dart';
import 'package:flutter_test/flutter_test.dart';
import 'package:$pkg/rad/dartrad.dart';
import 'package:$pkg/forms/${unitName(t.mainForm)}.dart';

const telemovel = $phone;

Future<void> abrir(WidgetTester tester) async {
  tester.view.physicalSize = const Size($w, $h);
  tester.view.devicePixelRatio = 1;
  addTearDown(tester.view.reset);
  await tester.pumpWidget(RadApp(title: 'Teste', form: $main()));
  await tester.pumpAndSettle();
}

/// Deixa passar o tempo aos poucos: animações, esperas e mensagens em baixo (SnackBar).
Future<void> esperar(WidgetTester tester, [int ms = 6000]) async {
  for (var t = 0; t < ms; t += 100) {
    await tester.pump(const Duration(milliseconds: 100));
  }
  await tester.pumpAndSettle();
}

/// Um destino da barra de navegação (em baixo no telemóvel, em cima no computador).
Finder destino(String texto) => find.descendant(
    of: telemovel ? find.byType(NavigationBar) : find.byWidgetPredicate((w) => w is TextButton),
    matching: find.text(texto));

/// Mostra o componente (desliza a página, se for preciso) e toca nele.
Future<void> tocar(WidgetTester tester, Finder f) async {
  await tester.ensureVisible(f);
  await tester.pumpAndSettle();
  await tester.tap(f);
  await tester.pumpAndSettle();
}

void main() {
  testWidgets('abre o formulário principal', (tester) async {
    await abrir(tester);
    expect(tester.takeException(), isNull);
  });

  testWidgets('percorre os ecrãs', (tester) async {
    await abrir(tester);
${_steps[t.id] ?? ''}
    await esperar(tester);
    expect(tester.takeException(), isNull);
  });
}
''';
}

/// Os passos de cada modelo (corpo do teste "percorre os ecrãs").
const _steps = <String, String>{
  'lista-detalhe': r'''
    expect(find.text('10 contactos'), findsOneWidget);
    await tester.enterText(find.byType(TextField).first, 'porto');
    await tester.pumpAndSettle();
    expect(find.text('2 contactos'), findsOneWidget);
    await tester.enterText(find.byType(TextField).first, '');
    await tester.pumpAndSettle();
    await tocar(tester, find.text('Ana Ribeiro'));
    expect(find.text('Cliente desde 2019. Prefere ser contactada por email.'), findsOneWidget);
    await tocar(tester, find.text('Guardar'));
    expect(find.text('10 contactos'), findsOneWidget);
    await esperar(tester);
    await tocar(tester, find.text('Novo'));
    expect(find.text('Novo contacto'), findsOneWidget);
    await tocar(tester, find.text('Guardar'));
    expect(find.text('Escreve o nome.'), findsOneWidget);
    await tester.enterText(find.byType(TextField).first, 'Zé Teste');
    await tocar(tester, find.text('Guardar'));
    expect(find.text('11 contactos'), findsOneWidget);
    await esperar(tester);
    await tocar(tester, find.text('Zé Teste'));
    await tocar(tester, find.text('Apagar'));
    await tocar(tester, find.widgetWithText(FilledButton, 'Apagar'));
    expect(find.text('10 contactos'), findsOneWidget);''',
  'login': r'''
    await tester.enterText(find.byType(TextField).at(0), 'ana');
    await tocar(tester, find.text('Entrar'));
    expect(find.text('O email não parece válido.'), findsOneWidget);
    expect(find.text('A palavra-passe tem pelo menos 4 caracteres.'), findsOneWidget);
    await tester.enterText(find.byType(TextField).at(0), 'ana@exemplo.pt');
    await tester.enterText(find.byType(TextField).at(1), 'errada');
    await tocar(tester, find.text('Entrar'));
    await esperar(tester, 1000);
    expect(find.text('Email ou palavra-passe errados.'), findsOneWidget);
    await tester.enterText(find.byType(TextField).at(1), '1234');
    await tocar(tester, find.text('Entrar'));
    await esperar(tester, 1000);
    expect(find.text('Olá, Ana!'), findsOneWidget);
    expect(find.text('Nova'), findsNWidgets(2));
    await tocar(tester, find.text('Bem-vindo à área reservada'));
    await tocar(tester, find.text('OK'));
    expect(find.text('Nova'), findsOneWidget);
    await tocar(tester, find.text('Agenda'));
    await tocar(tester, find.text('OK'));
    await tocar(tester, find.text('Terminar sessão'));
    await tocar(tester, find.text('Sair'));
    expect(find.text('Bem-vindo'), findsOneWidget);
    expect(find.text('ana@exemplo.pt'), findsNothing, reason: 'o email não foi lembrado');''',
  'loja': r'''
    expect(find.text('Café em grão (1 kg)'), findsOneWidget);
    await tocar(tester, find.text('Adicionar').first);
    expect(find.textContaining('Carrinho (1)'), findsOneWidget);
    await esperar(tester);
    await tocar(tester, find.widgetWithText(FilterChip, 'Livros'));
    expect(find.text('Café em grão (1 kg)'), findsNothing);
    expect(find.text('Os Lusíadas (edição de bolso)'), findsOneWidget);
    await tocar(tester, find.text('Os Lusíadas (edição de bolso)'));
    await tocar(tester, find.byIcon(Icons.add).last);
    expect(find.text('Subtotal: 19,80 €'), findsOneWidget);
    await tocar(tester, find.text('Adicionar ao carrinho'));
    await esperar(tester);
    expect(find.textContaining('Carrinho (3)'), findsOneWidget);
    await tocar(tester, find.textContaining('Carrinho (3)'));
    expect(find.text('38,70 €'), findsOneWidget);
    await tocar(tester, find.text('Finalizar encomenda'));
    await tocar(tester, find.text('Encomendar'));
    expect(find.textContaining('registada (38,70 €)'), findsOneWidget);
    await tocar(tester, find.text('OK'));
    expect(find.text('Carrinho'), findsOneWidget);''',
  'painel': r'''
    expect(find.text('Vendas de hoje'), findsOneWidget);
    expect(find.text('73,80 €'), findsWidgets);
    expect(find.text('3'), findsWidgets, reason: '3 encomendas por enviar (cartão e barra)');
    await tocar(tester, destino('Encomendas'));
    expect(find.text('1058'), findsOneWidget);
    await tocar(tester, find.text('Marcar como enviada'));
    expect(find.textContaining('(Enviada, 54,90 €)'), findsOneWidget);
    await esperar(tester);
    await tocar(tester, destino('Clientes'));
    expect(find.text('Bruno Costa'), findsWidgets);
    await tocar(tester, destino('Definições'));
    await tocar(tester, find.byType(Switch).last);
    expect(Application.themeMode, TThemeMode.tmDark);
    await tocar(tester, find.text('Guardar'));
    await esperar(tester);
    await tocar(tester, destino('Resumo'));
    expect(find.text('Vendas dos últimos 7 dias'), findsOneWidget);
    expect(find.text('2'), findsWidgets, reason: 'agora são 2 por enviar');''',
};
