import 'package:dartrad_studio/core/codegen.dart';
import 'package:dartrad_studio/core/flutter_import.dart';
import 'package:dartrad_studio/core/model.dart';
import 'package:dartrad_studio/ide/controller.dart' show FormDoc;
import 'package:dartrad_studio/runtime/dartrad.dart';
import 'package:flutter/material.dart';
import 'package:flutter_test/flutter_test.dart';

ImportedScreen _pagina(String corpo) => importFlutterSource('''
import 'package:flutter/material.dart';
class Pagina extends StatelessWidget {
  const Pagina({super.key});
  final bool ativo = true;
  @override
  Widget build(BuildContext context) => Scaffold(body: $corpo);
}
''').screens.single;

const _chips = [
  "Chip(label: Text('Hoje'))",
  "ActionChip(label: Text('Abrir'), onPressed: () {})",
  "FilterChip(label: Text('Ativos'), selected: ativo, onSelected: (v) {})",
];

ThemeData _temaFlutter(TargetPlatform platform) => radTheme().copyWith(
  platform: platform,
  visualDensity: VisualDensity.defaultDensityForPlatform(platform),
  materialTapTargetSize: switch (platform) {
    TargetPlatform.android || TargetPlatform.fuchsia || TargetPlatform.iOS => MaterialTapTargetSize.padded,
    _ => MaterialTapTargetSize.shrinkWrap,
  },
);

void main() {
  test('Chip, ActionChip e FilterChip soltos ocupam apenas o seu espaço na página', () {
    for (final origem in _chips) {
      final pagina = _pagina(origem);
      final chip = pagina.form.descendants.singleWhere((c) => c.type == 'TChip');
      expect(chip.props['FlutterMetrics'], isTrue);
      expect(chip.props.containsKey('Height'), isFalse);
      expect(chip.props.containsKey('Width'), isFalse);
      expect(chip.props['Align'], isNot('alClient'), reason: origem);
      expect(generateFormBase(pagina.form), contains('..flutterMetrics = true'));
    }
  });

  testWidgets('o ActionChip importado fica no topo da página, mede como o ActionChip no mesmo tema e recebe o toque na área toda', (tester) async {
    final tema = _temaFlutter(TargetPlatform.android);
    Finder faceDe(Finder chip) => find.descendant(of: chip, matching: find.byType(Material)).first;

    await tester.pumpWidget(MaterialApp(
      theme: tema,
      home: Scaffold(
        body: Align(
          alignment: Alignment.topLeft,
          child: ActionChip(label: const Text('Abrir'), onPressed: () {}),
        ),
      ),
    ));
    await tester.pumpAndSettle();
    final original = find.byType(ActionChip);
    final alvoOriginal = tester.getSize(original);
    final faceOriginal = tester.getSize(faceDe(original));

    final pagina = _pagina(_chips[1]);
    final doc = FormDoc(root: pagina.form, code: pagina.code);
    addTearDown(doc.code.dispose);
    addTearDown(doc.codeFocus.dispose);
    final chip = doc.mirror.values.whereType<TChip>().single;
    var toques = 0;
    chip.onClick = (_) => toques++;
    await tester.pumpWidget(MaterialApp(
      theme: tema,
      home: Scaffold(body: RadLayout(container: doc.mirrorForm)),
    ));
    await tester.pumpAndSettle();
    final acao = find.byType(ActionChip);
    final area = tester.getRect(acao);
    expect(tester.getSize(faceDe(acao)), faceOriginal);
    expect(area.size, alvoOriginal);
    expect(area.top, tester.getTopLeft(find.byType(Scaffold)).dy);
    await tester.tapAt(area.bottomCenter - const Offset(0, 2));
    await tester.pumpAndSettle();
    expect(toques, 1);
  });

  test('o Wrap mantém os três tipos, a seleção do filtro e os eventos', () {
    final pagina = _pagina('Wrap(children: [${_chips.join(',')}])');
    final chips = pagina.form.descendants.where((c) => c.type == 'TChip').toList();
    expect(chips.map((c) => c.props['Kind']), ['ckLabel', 'ckAction', 'ckFilter']);
    for (final chip in chips) {
      expect(chip.props['FlutterMetrics'], isTrue);
      expect(chip.props.containsKey('Height'), isFalse);
      expect(chip.props.containsKey('Width'), isFalse);
    }
    expect(chips[1].events['OnClick'], isNotNull);
    expect(chips[2].events['OnClick'], isNotNull);
    expect(pagina.code, contains('.checked = ativo;'));
  });

  test('o chip de tamanho explícito mantém as medidas no formulário e no código', () {
    final pagina = _pagina('Column(children: [SizedBox(width: 120, height: 36, child: ${_chips.first})])');
    final bytes = encodeForm(pagina.form);
    final reaberto = decodeForm(bytes);
    final chip = reaberto.descendants.singleWhere((c) => c.type == 'TChip');
    expect(chip.props['Height'], 36);
    expect(chip.props['Width'], 120);
    expect(encodeForm(reaberto), bytes);
    expect(generateFormBase(reaberto), contains('..height = 36'));
  });
}
