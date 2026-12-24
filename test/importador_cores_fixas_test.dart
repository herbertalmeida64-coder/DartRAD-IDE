// m4-importador-1-2-17 (notas a rever até 1480): cores fixas que ficavam com a nota «Cor … não convertida».
// O Colors.transparent (compass_app_app, 5 notas no lote 57) e o CupertinoColors.white e .black (date_planner)
// são cores fixas, iguais em claro e em escuro; as do sistema do Cupertino (systemBackground…) mudam com o tema
// e continuam com a nota.
import 'dart:io';

import 'package:dartrad_studio/core/flutter_import.dart';
import 'package:flutter_test/flutter_test.dart';

ImportedScreen _one(String body) => importFlutterSource("""
import 'package:flutter/cupertino.dart';
import 'package:flutter/material.dart';

class Cores extends StatelessWidget {
  const Cores({super.key});

  @override
  Widget build(BuildContext context) => Column(children: [$body]);
}
""").screens.single;

Object? _colorOf(ImportedScreen s, String text) {
  final label = s.form.descendants.firstWhere((c) => c.props['Caption'] == text, orElse: () => throw s.code);
  // (a caixa à volta do texto, ou o próprio texto se a cor passou para ele)
  final box = s.form.descendants.firstWhere(
    (c) => (identical(c, label) || c.children.contains(label)) && c.props.containsKey('Color'),
    orElse: () => throw s.form.descendants.map((c) => '${c.type} ${c.props}').join('\n'),
  );
  return box.props['Color'];
}

List<String> _colorNotes(ImportedScreen s) => s.todos.where((t) => t.contains('não convertida')).toList();

void main() {
  test('Colors.transparent: a cor transparente, sem a nota', () {
    final s = _one("Container(color: Colors.transparent, child: const Text('Vazio'))");
    expect(_colorOf(s, 'Vazio'), '#00000000');
    expect(_colorNotes(s), isEmpty, reason: s.todos.join('\n'));
  });

  test('CupertinoColors.white e .black: as cores fixas, sem a nota', () {
    final s = _one('''
      Container(color: CupertinoColors.white, child: const Text('Branco')),
      Container(color: CupertinoColors.black, child: const Text('Preto')),
    ''');
    expect(_colorOf(s, 'Branco'), '#FFFFFF');
    expect(_colorOf(s, 'Preto'), '#000000');
    expect(_colorNotes(s), isEmpty, reason: s.todos.join('\n'));
  });

  test('uma constante de cor da app (static const num AppColors): a cor dela, sem a nota', () {
    final s = importFlutterSource("""
import 'package:flutter/material.dart';

abstract final class AppColors {
  static const grey1 = Color(0xFFF2F2F2);
  static const grey3 = Color(
    0xFFA4A4A4,
  );
  static const scheme = ColorScheme.light();
}

class Cores extends StatelessWidget {
  const Cores({super.key});

  @override
  Widget build(BuildContext context) => Column(children: [
    Container(color: AppColors.grey1, child: const Text('Um')),
    Container(color: AppColors.grey3, child: const Text('Três')),
  ]);
}
""").screens.firstWhere((x) => x.className == 'Cores');
    expect(_colorOf(s, 'Um'), '#FFF2F2F2');
    expect(_colorOf(s, 'Três'), '#FFA4A4A4');
    expect(_colorNotes(s), isEmpty, reason: s.todos.join('\n'));
  });

  test('o índice das constantes de cor: só static const com um Color(0x…) escrito', () {
    final idx = appColorConsts('''
class AppColors {
  static const grey1 = Color(0xFFF2F2F2);
  static final grey2 = Color(0xFF4D4D4D);
  static const fromOther = grey1;
  const AppColors();
}
''');
    expect(idx, {'AppColors.grey1#argb': 0xFFF2F2F2.toDouble()});
  });

  test('o índice só guarda cores de 32 bits: um Color(0x…) maior fica de fora (LOW da Segurança no 10f5b7ef)', () {
    final idx = appColorConsts('''
class AppColors {
  static const ok = Color(0xFF000000);
  static const big = Color(0xFFFFFFFFFFFF);
}
''');
    expect(idx.keys, ['AppColors.ok#argb']);
  });

  test('o índice da lib não segue ligações para fora da pasta (followLinks: false)', () {
    final tmp = Directory.systemTemp.createTempSync('cores_ligacao_');
    addTearDown(() => tmp.deleteSync(recursive: true));
    final lib = Directory('${tmp.path}/app/lib')..createSync(recursive: true);
    File('${lib.path}/dentro.dart').writeAsStringSync('class Dentro {\n  static const a = Color(0xFF111111);\n}\n');
    final fora = Directory('${tmp.path}/fora')..createSync();
    File('${fora.path}/fora.dart').writeAsStringSync('class Fora {\n  static const b = Color(0xFF222222);\n}\n');
    // (no Windows, uma ligação a uma pasta é uma junção, que não pede administrador)
    Link('${lib.path}/ligacao').createSync(fora.path);
    final idx = cardIndex('${tmp.path}/app');
    expect(idx.containsKey('Dentro.a#argb'), isTrue, reason: '$idx');
    expect(idx.containsKey('Fora.b#argb'), isFalse, reason: '$idx');
  });

  test('uma cor do sistema do Cupertino (muda com o tema) continua com a nota', () {
    final s = _one("Container(color: CupertinoColors.systemBackground, child: const Text('Fundo'))");
    expect(_colorNotes(s), hasLength(1), reason: s.todos.join('\n'));
  });
}
