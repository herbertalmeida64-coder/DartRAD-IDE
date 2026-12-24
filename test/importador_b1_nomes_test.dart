// m4-importador-1-1-35 (B1): a unidade de um formulário junta os imports do ecrã, o do próprio
// ecrã, os de cada widget de fora aceite e os dos tipos resolvidos. Um nome que fique a chegar a duas
// classes (o modelo `Jogador` e o widget `Jogador`, como o LeaderboardPlayer do io_flip) dava
// ambiguous_import e o ecrã deixava de compilar. Os três casos da história, cada um analisado no
// pacote de teste depois de gerado.
// (o analisador do Dart: o primeiro caso de cada ficheiro carrega o SDK e o Flutter, e com os
// ficheiros em paralelo passava dos 30 s de omissão; o lote 31, 11/12)
@Timeout(Duration(minutes: 3))
library;

import 'dart:convert';
import 'dart:io';

import 'package:analyzer/dart/analysis/results.dart';
import 'package:analyzer/dart/analysis/utilities.dart';
import 'package:dartrad_studio/core/flutter_import.dart';
import 'package:dartrad_studio/core/flutter_types.dart';
import 'package:flutter_test/flutter_test.dart';
import 'package:path/path.dart' as p;

const _pkg = 'amostra';

Future<String> _flutterPackage() async {
  final tmp = await Directory.systemTemp.createTemp('dartrad_b1');
  addTearDown(() => tmp.delete(recursive: true));
  final root = tmp.path;
  File('$root/pubspec.yaml').writeAsStringSync('name: $_pkg\nenvironment:\n  sdk: ^3.7.0\n');
  final config = jsonDecode(File('.dart_tool/package_config.json').readAsStringSync()) as Map<String, Object?>;
  final packages = [
    for (final p in (config['packages']! as List).cast<Map<String, Object?>>())
      if (p['name'] != 'dartrad_studio') p,
    {'name': _pkg, 'rootUri': '../', 'packageUri': 'lib/', 'languageVersion': '3.7'},
  ];
  File('$root/.dart_tool/package_config.json')
    ..createSync(recursive: true)
    ..writeAsStringSync(jsonEncode({'configVersion': 2, 'packages': packages}));
  void write(String f, String text) => File('$root/lib/$f')
    ..createSync(recursive: true)
    ..writeAsStringSync(text);
  // (o modelo e o widget com o mesmo nome, em dois ficheiros)
  write('modelo.dart', 'class Jogador {\n  const Jogador(this.nome);\n  final String nome;\n}\n');
  // (o getter tira-o dos widgets de fora: fica no código da unidade pelo nome)
  write('jogador.dart', '''
import 'package:flutter/widgets.dart';

class Jogador extends StatelessWidget {
  const Jogador({super.key, required this.nome});
  final String nome;
  String get rotulo => nome;
  @override
  Widget build(BuildContext context) => Text(rotulo);
}
''');
  write('servico.dart', '''
import 'package:flutter/widgets.dart';
import 'package:$_pkg/modelo.dart';

class Contador extends ChangeNotifier {
  int valor = 0;
  List<Jogador> jogadores = const [];
}

extension Ver on BuildContext {
  T watch<T>() => throw UnimplementedError();
}
''');
  // (o runtime que a unidade importa, vazio: só contam os nomes ambíguos)
  write('rad/dartrad.dart', '');
  return root;
}

/// O código do ecrã [cls] de [ecraFile] (em lib/), convertido com os tipos do analisador.
Future<String> _convert(String root, String ecraFile, String cls) async {
  final ecra = File('$root/lib/$ecraFile');
  final text = ecra.readAsStringSync();
  final resolved = await resolveTypes(ecra.path);
  return importFlutterSource(text, resolved: resolved, sourceImport: 'package:$_pkg/$ecraFile')
      .screens
      .firstWhere((x) => x.className == cls)
      .code;
}

/// Os nomes ambíguos da unidade [code], escrita em lib/forms do pacote e analisada.
Future<List<String>> _ambiguous(String root, String code) async {
  final file = File(p.join(root, 'lib', 'forms', 'form_b1.dart'))
    ..createSync(recursive: true)
    ..writeAsStringSync(code);
  // (o SDK do Dart do Flutter que corre o teste, como o resolveTypes)
  final fr = Platform.environment['FLUTTER_ROOT'];
  final coll = newAnalysisCollection([root], sdkPath: fr == null ? null : p.join(fr, 'bin', 'cache', 'dart-sdk'));
  addTearDown(coll.dispose);
  final r = await coll.contextFor(file.path).currentSession.getResolvedUnit(file.path);
  if (r is! ResolvedUnitResult) fail('a unidade não se analisou');
  return [
    for (final d in r.diagnostics)
      if (d.diagnosticCode.lowerCaseName.startsWith('ambiguous')) '${d.diagnosticCode.lowerCaseName}: ${d.message}',
  ];
}

void main() {
  // (a cache do analisador partilhada no ficheiro: o SDK e o Flutter analisam-se uma vez)
  setUpAll(shareAnalysisCache);

  test('caso 1: o ecrã usa o widget e um widget de fora importa o modelo com o mesmo nome', () async {
    final root = await _flutterPackage();
    File('$root/lib/painel.dart').writeAsStringSync('''
import 'package:flutter/material.dart';
import 'package:$_pkg/modelo.dart';
import 'package:$_pkg/servico.dart';

class Painel extends StatelessWidget {
  const Painel({super.key});

  @override
  Widget build(BuildContext context) {
    final contador = context.watch<Contador>();
    final valor = contador.valor;
    final jogadores = contador.jogadores;
    if (valor < 0) {
      return const Center(child: Text('Nada'));
    }
    return Column(children: [Text('Valor \$valor'), for (final j in jogadores) Text(j.nome)]);
  }
}
''');
    File('$root/lib/ecra.dart').writeAsStringSync('''
import 'package:flutter/material.dart';
import 'package:$_pkg/jogador.dart';
import 'package:$_pkg/painel.dart';

class Ecra extends StatelessWidget {
  const Ecra({super.key});

  @override
  Widget build(BuildContext context) {
    return Scaffold(body: Column(children: [const Jogador(nome: 'Ana'), const Painel()]));
  }
}
''');
    final code = await _convert(root, 'ecra.dart', 'Ecra');
    expect(await _ambiguous(root, code), isEmpty, reason: code);
    expect(code, contains('Jogador(nome:'), reason: 'o widget do ecrã continua lá: $code');
    // (o Painel traz o modelo: fica como estava, no host, sem a moldura e sem o import do modelo)
    expect(code, isNot(contains('TFramePainel')), reason: code);
    expect(code, contains('const Painel()'), reason: code);
    expect(code, isNot(contains("import 'package:$_pkg/modelo.dart'")), reason: code);
  });

  test('caso 2: dois widgets de fora, um importa o widget e o outro o modelo', () async {
    final root = await _flutterPackage();
    File('$root/lib/lista.dart').writeAsStringSync('''
import 'package:flutter/material.dart';
import 'package:$_pkg/jogador.dart';

class Lista extends StatelessWidget {
  const Lista({super.key});

  @override
  Widget build(BuildContext context) {
    return Column(children: [const Text('Lista'), const Jogador(nome: 'Rui')]);
  }
}
''');
    File('$root/lib/ficha.dart').writeAsStringSync('''
import 'package:flutter/material.dart';
import 'package:$_pkg/modelo.dart';

class Ficha extends StatelessWidget {
  const Ficha({super.key});

  @override
  Widget build(BuildContext context) {
    return Column(children: [const Text('Ficha'), Text(const Jogador('Eva').nome)]);
  }
}
''');
    File('$root/lib/ecra.dart').writeAsStringSync('''
import 'package:flutter/material.dart';
import 'package:$_pkg/ficha.dart';
import 'package:$_pkg/lista.dart';

class Ecra extends StatelessWidget {
  const Ecra({super.key});

  @override
  Widget build(BuildContext context) {
    return Scaffold(body: Column(children: [const Lista(), const Ficha()]));
  }
}
''');
    final code = await _convert(root, 'ecra.dart', 'Ecra');
    expect(await _ambiguous(root, code), isEmpty, reason: code);
    // (o primeiro, pela ordem do código, entra; o segundo fica como estava)
    expect(code, contains("Jogador(nome: 'Rui')"), reason: 'a Lista entrou: $code');
    expect(code, contains('const Ficha()'), reason: code);
    expect(code, isNot(contains("import 'package:$_pkg/modelo.dart'")), reason: code);
  });

  test('caso 3: o ecrã deduz o modelo e um widget de fora traz o import do widget', () async {
    final root = await _flutterPackage();
    File('$root/lib/lista.dart').writeAsStringSync('''
import 'package:flutter/material.dart';
import 'package:$_pkg/jogador.dart';

class Lista extends StatelessWidget {
  const Lista({super.key});

  @override
  Widget build(BuildContext context) {
    return Column(children: [const Text('Lista'), const Jogador(nome: 'Rui')]);
  }
}
''');
    File('$root/lib/ecra.dart').writeAsStringSync('''
import 'package:flutter/material.dart';
import 'package:$_pkg/lista.dart';
import 'package:$_pkg/servico.dart';

class Ecra extends StatelessWidget {
  const Ecra({super.key});

  @override
  Widget build(BuildContext context) {
    final contador = context.watch<Contador>();
    final jogadores = contador.jogadores;
    return Scaffold(
      body: Column(children: [Text('\${jogadores.length} jogadores'), const Lista()]),
    );
  }
}
''');
    final code = await _convert(root, 'ecra.dart', 'Ecra');
    expect(await _ambiguous(root, code), isEmpty, reason: code);
    // (o tipo deduzido chega na unidade ao widget: escreve-se com o modelo importado com prefixo, e o
    // import solto do modelo não entra; antes da m4-importador-1-1-37 ficava dynamic)
    expect(code, matches(RegExp(r'List<radt\d+\.Jogador> jogadores')), reason: code);
    expect(code, isNot(contains('List<Jogador>')), reason: code);
    expect(code, isNot(contains("import 'package:$_pkg/modelo.dart';")), reason: code);
    expect(code, contains("Jogador(nome: 'Rui')"), reason: 'a Lista entrou: $code');
  });

  // (o ALTO 1 do parecer da B1: extensões na unidade que o widget de fora não vê não o derrubam; só
  // uma com um membro com o nome que o código dele chama)
  const painelVer = '''
import 'package:flutter/material.dart';
import 'package:$_pkg/servico.dart';

class Painel extends StatelessWidget {
  const Painel({super.key});

  @override
  Widget build(BuildContext context) {
    final contador = context.watch<Contador>();
    final valor = contador.valor;
    if (valor < 0) {
      return const Center(child: Text('Nada'));
    }
    return Column(children: [Text('Valor \$valor')]);
  }
}
''';
  String ecraCom(String extra) => '''
import 'package:flutter/material.dart';
import 'package:$_pkg/outras.dart';
import 'package:$_pkg/painel.dart';

class Ecra extends StatelessWidget {
  const Ecra({super.key});

  @override
  Widget build(BuildContext context) {
    $extra
    return Scaffold(body: Column(children: [const Text('Topo'), const Painel()]));
  }
}
''';

  test('uma extensão do ecrã que o widget de fora não vê, sem membros com o mesmo nome, não o derruba', () async {
    final root = await _flutterPackage();
    File('$root/lib/outras.dart').writeAsStringSync('''
import 'package:flutter/widgets.dart';

extension Ler on BuildContext {
  T ler<T>() => throw UnimplementedError();
}
''');
    File('$root/lib/painel.dart').writeAsStringSync(painelVer);
    File('$root/lib/ecra.dart').writeAsStringSync(ecraCom('final n = context.ler<int>();'));
    final code = await _convert(root, 'ecra.dart', 'Ecra');
    expect(await _ambiguous(root, code), isEmpty, reason: code);
    expect(code, contains('TFramePainel'), reason: 'o Painel entra: $code');
  });

  test('uma extensão do ecrã com um membro que o widget de fora chama de outra fica de fora', () async {
    final root = await _flutterPackage();
    File('$root/lib/outras.dart').writeAsStringSync('''
import 'package:flutter/widgets.dart';

extension Olhar on BuildContext {
  T watch<T>() => throw UnimplementedError();
}
''');
    File('$root/lib/painel.dart').writeAsStringSync(painelVer);
    File('$root/lib/ecra.dart').writeAsStringSync(ecraCom(''));
    final code = await _convert(root, 'ecra.dart', 'Ecra');
    expect(await _ambiguous(root, code), isEmpty, reason: code);
    expect(code, isNot(contains('TFramePainel')), reason: code);
    expect(code, contains('const Painel()'), reason: code);
  });

  // (MEDIUM 2 da revisão: o Color chega à unidade pelo material; o exportNamespace do dart:ui, que
  // também tem TextStyle, não pode fazer de um `Color` um dynamic)
  test('um tipo que a unidade já vê pelo mesmo elemento escreve-se, sem o import da biblioteca dele', () async {
    final root = await _flutterPackage();
    File('$root/lib/ecra.dart').writeAsStringSync('''
import 'dart:ui' as ui;

import 'package:flutter/material.dart';

class Ecra extends StatelessWidget {
  const Ecra({super.key});

  @override
  Widget build(BuildContext context) {
    final cor = Theme.of(context).colorScheme.primary;
    return Scaffold(
      body: ImageFiltered(
        imageFilter: ui.ImageFilter.blur(sigmaX: 2, sigmaY: 2),
        child: Text('Ola', style: TextStyle(color: cor)),
      ),
    );
  }
}
''');
    final code = await _convert(root, 'ecra.dart', 'Ecra');
    expect(await _ambiguous(root, code), isEmpty, reason: code);
    expect(code, contains('Color cor'), reason: code);
    expect(code, isNot(contains('dynamic cor')), reason: code);
  });

  // (MEDIUM 1 da revisão: a gaveta dada noutro ficheiro traz os imports dela para a unidade; um tipo
  // deduzido do ecrã não pode chocar com eles)
  test('um tipo do ecrã que choca com um import da gaveta de fora escreve-se com prefixo', () async {
    final root = await _flutterPackage();
    File('$root/lib/ecra.dart').writeAsStringSync('''
import 'package:flutter/material.dart';
import 'package:$_pkg/servico.dart';

class Ecra extends StatelessWidget {
  const Ecra({super.key, this.gaveta});
  final Widget? gaveta;

  @override
  Widget build(BuildContext context) {
    final contador = context.watch<Contador>();
    final jogadores = contador.jogadores;
    return Scaffold(drawer: gaveta, body: Text('\${jogadores.length} jogadores'));
  }
}
''');
    File('$root/lib/main.dart').writeAsStringSync('''
import 'package:flutter/material.dart';
import 'package:$_pkg/ecra.dart';
import 'package:$_pkg/jogador.dart';

void main() => runApp(MaterialApp(home: Ecra(gaveta: Drawer(child: const Jogador(nome: 'Ana')))));
''');
    final code = await _convert(root, 'ecra.dart', 'Ecra');
    expect(code, contains("Jogador(nome: 'Ana')"), reason: 'a gaveta entrou: $code');
    expect(await _ambiguous(root, code), isEmpty, reason: code);
    // (com prefixo, desde a m4-importador-1-1-37; antes ficava dynamic)
    expect(code, matches(RegExp(r'List<radt\d+\.Jogador> jogadores')), reason: code);
  });

  // (HIGH da 2.ª revisão: um tipo aceite antes, que o conversor nem escreve, não garante o import de
  // outro que escreve; `List<Jogador>` ficava sem o import do modelo, undefined_class)
  test('o import de um tipo escrito não se apoia no de um tipo anterior que talvez não se escreva', () async {
    final root = await _flutterPackage();
    File('$root/lib/destaque.dart').writeAsStringSync('''
import 'package:flutter/widgets.dart';
import 'package:$_pkg/modelo.dart';

class Quadro extends ChangeNotifier {
  Jogador destaque = const Jogador('Ana');
  List<Jogador> jogadores = const [];
}

extension Ver on BuildContext {
  T watch<T>() => throw UnimplementedError();
}
''');
    File('$root/lib/ecra.dart').writeAsStringSync('''
import 'package:flutter/material.dart';
import 'package:$_pkg/destaque.dart';

class Ecra extends StatelessWidget {
  const Ecra({super.key});

  @override
  Widget build(BuildContext context) {
    final quadro = context.watch<Quadro>();
    final nome = quadro.destaque.nome;
    final lista = quadro.jogadores;
    return Scaffold(body: Text('\$nome e mais \${lista.length}'));
  }
}
''');
    final code = await _convert(root, 'ecra.dart', 'Ecra');
    expect(code, contains('List<Jogador> lista'), reason: code);
    expect(await _undefined(root, code, 'Jogador'), isEmpty, reason: code);
  });

  // (o completo de 257ecc6f, finamp FormCustomizationSettings: o ContentType do dart:io perde para o do
  // projeto, sem ambiguidade; o tipo não pode ficar dynamic)
  test('um nome de uma biblioteca dart: perde para o do projeto, como no Dart', () async {
    final root = await _flutterPackage();
    File('$root/lib/tipos.dart').writeAsStringSync('''
import 'package:flutter/widgets.dart';

enum ContentType { musica, livro }

class Fonte extends ChangeNotifier {
  ContentType tipo = ContentType.musica;
}

extension Ver on BuildContext {
  T watch<T>() => throw UnimplementedError();
}
''');
    File('$root/lib/ecra.dart').writeAsStringSync('''
import 'dart:io';

import 'package:flutter/material.dart';
import 'package:$_pkg/tipos.dart';

class Ecra extends StatelessWidget {
  const Ecra({super.key});

  @override
  Widget build(BuildContext context) {
    final tipo = context.watch<Fonte>().tipo;
    return Scaffold(body: Text('\${tipo.name} \${Platform.pathSeparator}'));
  }
}
''');
    final code = await _convert(root, 'ecra.dart', 'Ecra');
    expect(code, contains('ContentType tipo'), reason: code);
    expect(await _ambiguous(root, code), isEmpty, reason: code);
  });

  // (o completo de 257ecc6f, io_flip FormClashScene e FormSelectedCard: o `hide Card, Element` do
  // import do material contava como nomes usados, e os tipos do projeto ficavam dynamic)
  test('os nomes de um hide não contam como escritos pelo código', () async {
    final root = await _flutterPackage();
    File('$root/lib/cartas.dart').writeAsStringSync('''
import 'package:flutter/widgets.dart';

class Card {
  const Card(this.nome);
  final String nome;
}

class Mesa extends ChangeNotifier {
  Card? escolhida;
}

extension Ver on BuildContext {
  T watch<T>() => throw UnimplementedError();
}
''');
    File('$root/lib/ecra.dart').writeAsStringSync('''
import 'package:flutter/material.dart' hide Card;
import 'package:$_pkg/cartas.dart';

class Ecra extends StatelessWidget {
  const Ecra({super.key});

  @override
  Widget build(BuildContext context) {
    final carta = context.watch<Mesa>().escolhida;
    return Scaffold(body: Text(carta?.nome ?? 'nenhuma'));
  }
}
''');
    final code = await _convert(root, 'ecra.dart', 'Ecra');
    expect(code, contains('Card? carta'), reason: code);
    expect(await _ambiguous(root, code), isEmpty, reason: code);
  });

  // (o completo de 257ecc6f, wonderous _info_column: num `part of` os imports são os da biblioteca; o
  // ecrã ficava sem extensões vistas e os widgets de fora que traziam outra com o mesmo membro saíam)
  test('num part of, os imports e as extensões da biblioteca contam como vistos pelo ecrã', () async {
    final root = await _flutterPackage();
    File('$root/lib/efeitos.dart').writeAsStringSync('''
import 'package:flutter/widgets.dart';

extension Efeito on Widget {
  Widget brilho() => this;
}

extension EfeitoTexto on Text {
  Widget brilho() => this;
}
''');
    File('$root/lib/painel.dart').writeAsStringSync('''
import 'package:flutter/material.dart';
import 'package:$_pkg/efeitos.dart';

class Painel extends StatelessWidget {
  const Painel({super.key});

  @override
  Widget build(BuildContext context) {
    return Column(children: [const Text('Dentro'), const Icon(Icons.star).brilho()]);
  }
}
''');
    File('$root/lib/biblio.dart').writeAsStringSync('''
import 'package:flutter/material.dart';
import 'package:$_pkg/efeitos.dart';
import 'package:$_pkg/painel.dart';

part 'ecra.dart';
''');
    File('$root/lib/ecra.dart').writeAsStringSync('''
part of 'biblio.dart';

class Ecra extends StatelessWidget {
  const Ecra({super.key});

  @override
  Widget build(BuildContext context) {
    return Scaffold(body: Column(children: [const Text('Fora').brilho(), const Painel()]));
  }
}
''');
    final code = await _convert(root, 'ecra.dart', 'Ecra');
    expect(code, isNot(contains('const Painel()')), reason: 'o Painel entra: $code');
  });

  // (HIGH da 4.ª revisão: os imports da biblioteca de um ecrã que está num `part of` não vão para a
  // unidade, o conversor só copia os do ficheiro; não podem dar como visto o tipo que ele escreve)
  test('os imports da biblioteca de um ecrã numa parte não garantem o import de um tipo', () async {
    final root = await _flutterPackage();
    File('$root/lib/detalhe.dart').writeAsStringSync('''
import 'package:flutter/material.dart';
import 'package:$_pkg/modelo.dart';
import 'package:$_pkg/servico.dart';

part 'ecra.dart';

const Jogador reserva = Jogador('Zé');
''');
    File('$root/lib/ecra.dart').writeAsStringSync('''
part of 'detalhe.dart';

class Ecra extends StatelessWidget {
  const Ecra({super.key});

  @override
  Widget build(BuildContext context) {
    final lista = context.watch<Contador>().jogadores;
    return Scaffold(body: Text('\${lista.length} \${reserva.nome}'));
  }
}
''');
    final code = await _convert(root, 'ecra.dart', 'Ecra');
    expect(code, contains('List<Jogador> lista'), reason: code);
    expect(code, contains("import 'package:$_pkg/modelo.dart'"), reason: code);
  });

  // (o completo de 73491a31, wonderous _bottom_text_content: o ecrã num `part of` escreve TextStyle, que a
  // unidade nem define, e o dart:ui (do TextAlign) também tem um TextStyle; o tipo ficava dynamic e o
  // import do dart:ui não entrava)
  test('um nome que a unidade não define não impede o import de um tipo (ecrã numa parte)', () async {
    final root = await _flutterPackage();
    File('$root/lib/detalhe.dart').writeAsStringSync('''
import 'package:flutter/material.dart';

part 'ecra.dart';
''');
    File('$root/lib/ecra.dart').writeAsStringSync('''
part of 'detalhe.dart';

class Ecra extends StatelessWidget {
  const Ecra({super.key});

  @override
  Widget build(BuildContext context) {
    final alinhamento = TextAlign.center;
    return Scaffold(body: Text('Ola', textAlign: alinhamento, style: const TextStyle(fontSize: 12)));
  }
}
''');
    final code = await _convert(root, 'ecra.dart', 'Ecra');
    expect(code, contains('TextAlign alinhamento'), reason: code);
    expect(code, contains("import 'dart:ui'"), reason: code);
  });

  // (m4-importador-1-1-37: o io_flip FormLeaderboard. O ecrã escreve o widget `Jogador` e deduz
  // `List<Jogador>` do modelo; a B1 deixava o tipo dynamic. O modelo importa-se com prefixo e o tipo
  // escreve-se com ele, sem chocar com o widget)
  test('um tipo que choca na unidade escreve-se com um import com prefixo', () async {
    final root = await _flutterPackage();
    File('$root/lib/ecra.dart').writeAsStringSync('''
import 'package:flutter/material.dart';
import 'package:$_pkg/jogador.dart';
import 'package:$_pkg/servico.dart';

class Ecra extends StatelessWidget {
  const Ecra({super.key});

  @override
  Widget build(BuildContext context) {
    final lista = context.watch<Contador>().jogadores;
    return Scaffold(
      body: Column(children: [Text('\${lista.length}'), const Jogador(nome: 'Ana')]),
    );
  }
}
''');
    final code = await _convert(root, 'ecra.dart', 'Ecra');
    expect(code, contains('Jogador(nome:'), reason: 'o widget continua escrito: $code');
    expect(code, matches(RegExp(r'List<radt\d+\.Jogador> lista')), reason: code);
    expect(code, matches(RegExp(r"import 'package:amostra/modelo\.dart' as radt\d+;")), reason: code);
    expect(await _ambiguous(root, code), isEmpty, reason: code);
    expect(await _undefined(root, code, 'Jogador'), isEmpty, reason: code);
  });

  // (LOW antigo da Segurança: o URI de um import ia para um literal de texto sem validar; um ficheiro
  // `o'neil.dart` partia a linha. Só passa ^(dart|package):[A-Za-z0-9_./-]+$)
  test('um ficheiro com um nome hostil não entra numa linha import (analisador e índice de texto)', () async {
    final root = await _flutterPackage();
    File("$root/lib/o'neil.dart").writeAsStringSync('''
import 'package:flutter/widgets.dart';

class Placar {
  const Placar(this.pontos);
  final int pontos;
}

class Jogo extends ChangeNotifier {
  Placar placar = const Placar(0);
}

extension Ver on BuildContext {
  T watch<T>() => throw UnimplementedError();
}
''');
    File('$root/lib/ecra.dart').writeAsStringSync('''
import 'package:flutter/material.dart';
import "package:$_pkg/o'neil.dart";

class Ecra extends StatelessWidget {
  const Ecra({super.key});

  @override
  Widget build(BuildContext context) {
    final placar = context.watch<Jogo>().placar;
    return Scaffold(body: Text('\${placar.pontos}'));
  }
}
''');
    final code = await _convert(root, 'ecra.dart', 'Ecra');
    // (o import do próprio ecrã, copiado do original, compila; nenhum outro leva o nome hostil)
    final imports = RegExp(r"^import .*$", multiLine: true).allMatches(code).map((m) => m[0]!).toList();
    expect(imports.where((l) => l.contains('neil') && !l.startsWith('import "package:amostra/o\'neil.dart"')), isEmpty, reason: code);
    expect(code, isNot(contains('Placar placar')), reason: 'o tipo dessa biblioteca não se escreve: $code');
    expect(typeImports(root, _pkg).values.where((u) => u.contains('neil')), isEmpty);
  });

  test('o filtro dos URIs: só dart: e package: com nomes simples ou codificados', () {
    expect(safeImportUri('package:amostra/modelo.dart'), isTrue);
    expect(safeImportUri('dart:async'), isTrue);
    // (um acento, codificado pelo Uri: continua a passar, como antes do filtro)
    expect(safeImportUri('package:amostra/a%C3%A7ao.dart'), isTrue);
    expect(safeImportUri("package:amostra/o'neil.dart"), isFalse);
    expect(safeImportUri(r'package:amostra/a$b.dart'), isFalse);
    expect(safeImportUri('package:amostra/a b.dart'), isFalse);
    expect(safeImportUri('file:///c/app/lib/x.dart'), isFalse);
    expect(safeImportUri('package:amostra/x.dart\nimport'), isFalse);
  });

  // (LOW 1 da revisão do filtro: o import do próprio ecrã e os relativos dele levavam o caminho tal como
  // estava; um `'` ou um `$` na pasta ou no nome partia o literal. Escrevem-se com o dartQuote)
  test("o import do próprio ecrã com ' ou \$ no caminho não parte a unidade", () {
    const src = '''
import 'package:flutter/material.dart';
import 'cartoes.dart';

class Ecra extends StatelessWidget {
  const Ecra({super.key});

  @override
  Widget build(BuildContext context) => const Scaffold(body: Text('Ola'));
}
''';
    final code = importFlutterSource(src, sourceImport: r"package:amostra/o'ne$il/ecra.dart")
        .screens
        .firstWhere((x) => x.className == 'Ecra')
        .code;
    final parsed = parseString(content: code, throwIfDiagnostics: false);
    expect(parsed.errors, isEmpty, reason: code);
    expect(code, contains(r"import 'package:amostra/o\'ne\$il/ecra.dart';"), reason: code);
    expect(code, contains(r"import 'package:amostra/o\'ne\$il/cartoes.dart';"), reason: code);
  });
}


/// Os diagnósticos da unidade [code] que falam de [name] (indefinido, não é um tipo…).
Future<List<String>> _undefined(String root, String code, String name) async {
  final file = File(p.join(root, 'lib', 'forms', 'form_b1.dart'))
    ..createSync(recursive: true)
    ..writeAsStringSync(code);
  final fr = Platform.environment['FLUTTER_ROOT'];
  final coll = newAnalysisCollection([root], sdkPath: fr == null ? null : p.join(fr, 'bin', 'cache', 'dart-sdk'));
  addTearDown(coll.dispose);
  final r = await coll.contextFor(file.path).currentSession.getResolvedUnit(file.path);
  if (r is! ResolvedUnitResult) fail('a unidade não se analisou');
  return [
    for (final d in r.diagnostics)
      if (d.message.contains("'$name'"))
        '${d.diagnosticCode.lowerCaseName}: ${d.message}',
  ];
}
