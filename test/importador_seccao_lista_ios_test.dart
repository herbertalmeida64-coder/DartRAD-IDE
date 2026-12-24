import 'package:dartrad_studio/core/flutter_import.dart';
import 'package:dartrad_studio/ide/controller.dart' show FormDoc;
import 'package:dartrad_studio/runtime/dartrad.dart' show RadApp, TListTile;
import 'package:flutter/widgets.dart';
import 'package:flutter_test/flutter_test.dart';

// Os três lembretes de list_section_base.0.dart e list_section_inset.0.dart,
// da amostra cupertino_ui. Os dois destinos de navegação têm callbacks distintos.
String _lembretes(bool agrupada) {
  final seccao = agrupada ? 'CupertinoListSection.insetGrouped' : 'CupertinoListSection';
  final linha = agrupada ? 'CupertinoListTile.notched' : 'CupertinoListTile';
  return '''
import 'package:cupertino_ui/cupertino_ui.dart';
class Lembretes extends StatelessWidget {
  const Lembretes({super.key});
  void abrirPedido() {}
  void verCommit() {}

  @override
  Widget build(BuildContext context) => CupertinoPageScaffold(
    child: $seccao(
      header: const Text('My Reminders'),
      children: <CupertinoListTile>[
        $linha(
          title: const Text('Open pull request'),
          leading: Container(width: double.infinity, height: double.infinity, color: CupertinoColors.activeGreen),
          trailing: const CupertinoListTileChevron(),
          onTap: abrirPedido,
        ),
        $linha(
          title: const Text('Push to master'),
          leading: Container(width: double.infinity, height: double.infinity, color: CupertinoColors.systemRed),
          additionalInfo: const Text('Not available'),
        ),
        $linha(
          title: const Text('View last commit'),
          leading: Container(width: double.infinity, height: double.infinity, color: CupertinoColors.activeOrange),
          additionalInfo: const Text('12 days ago'),
          trailing: const CupertinoListTileChevron(),
          onTap: verCommit,
        ),
      ],
    ),
  );
}
''';
}

void main() {
  for (final agrupada in [false, true]) {
    final estilo = agrupada ? 'insetGrouped' : 'base';
    testWidgets('a secção $estilo conserva as três linhas, as distâncias e os toques', (tester) async {
      final ecra = importFlutterSource(_lembretes(agrupada)).screens.single;
      final seccoes = ecra.form.descendants.where((c) => c.type == 'TListSection');
      expect(seccoes, hasLength(1));
      expect(seccoes.single.props['Header'], 'My Reminders');
      expect(seccoes.single.props['InsetGrouped'] == true, agrupada);
      final linhas = seccoes.single.descendants.where((c) => c.type == 'TListTile').toList();
      expect(linhas, hasLength(3));
      expect(linhas.map((l) => l.props['Caption']), ['Open pull request', 'Push to master', 'View last commit']);
      expect(linhas.map((l) => l.events['OnClick'] != null), [true, false, true]);
      expect(linhas.map((l) => l.props['Notched'] == true), everyElement(agrupada));
      expect(linhas.map((l) => l.props['AdditionalInfo']), [isNull, 'Not available', '12 days ago']);
      expect(linhas.map((l) => l.props['Chevron'] == true), [true, false, true]);
      expect(linhas.map((l) => l.props['LeadingColor']), ['#FF34C759', '#FFFF3B30', '#FFFF9500']);

      final doc = FormDoc(root: ecra.form, code: ecra.code);
      addTearDown(doc.code.dispose);
      addTearDown(doc.codeFocus.dispose);
      addTearDown(tester.view.reset);
      final toques = <String>[];
      for (final linha in [linhas.first, linhas.last]) {
        final tile = doc.mirror[linha]! as TListTile;
        tile.onClick = (_) => toques.add(tile.caption);
      }

      for (final tamanho in [const Size(400, 1000), const Size(1280, 900)]) {
        tester.view.devicePixelRatio = 1;
        tester.view.physicalSize = tamanho;
        await tester.pumpWidget(RadApp(title: 'Lembretes', form: doc.mirrorForm));
        await tester.pumpAndSettle();
        final cabecalho = find.text('My Reminders');
        final primeira = find.text('Open pull request');
        final segunda = find.text('Push to master');
        final terceira = find.text('View last commit');
        expect(find.text('Not available'), findsOneWidget);
        expect(find.text('12 days ago'), findsOneWidget);
        // Distâncias no original nas duas dimensões, incluindo o separador de 1 px.
        final recuo = tester.getTopLeft(primeira).dx - tester.getTopLeft(cabecalho).dx;
        expect(recuo, closeTo(agrupada ? 56 : 44, 1));
        final passo = agrupada ? 55 : 45;
        expect(tester.getCenter(segunda).dy - tester.getCenter(primeira).dy, closeTo(passo, 1));
        expect(tester.getCenter(terceira).dy - tester.getCenter(segunda).dy, closeTo(passo, 1));
        toques.clear();
        for (final alvo in [terceira, segunda, primeira]) {
          await tester.tap(alvo);
          await tester.pumpAndSettle();
        }
        expect(toques, ['View last commit', 'Open pull request']);
      }
    });
  }
}
