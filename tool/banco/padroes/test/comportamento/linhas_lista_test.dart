// Testes de COMPORTAMENTO do formulário importado de lib/screens/linhas_lista.dart (as linhas
// de lista). Correm no portão (tool/portao.dart), na cópia da fixture, depois de importada:
// aqui o pacote `padroes` e a pasta lib/forms ainda não existem, por isso não entram na análise
// nem na suíte do DartRAD.
//
// Abre o ecrã ORIGINAL e o formulário importado a 400 px e compara onde começa cada texto e
// cada ícone. Foi escrito antes de o importador usar o TListTile, e falhava: as linhas tinham
// outras alturas e margens.
import 'package:flutter/material.dart';
import 'package:flutter_test/flutter_test.dart';
import 'package:padroes/forms/form_center_body.dart';
import 'package:padroes/forms/form_float.dart';
import 'package:padroes/forms/form_list_tiles.dart';
import 'package:padroes/forms/form_menu_child.dart';
import 'package:padroes/forms/form_notice_card.dart';
import 'package:padroes/forms/form_one_spacer.dart';
import 'package:padroes/forms/form_panel_sections.dart';
import 'package:padroes/forms/form_pill.dart';
import 'package:padroes/forms/form_plain_list.dart';
import 'package:padroes/forms/form_side_padding.dart';
import 'package:padroes/forms/form_spaced_column.dart';
import 'package:padroes/forms/form_spacers_in_app_list.dart';
import 'package:padroes/forms/form_study_cards.dart';
import 'package:padroes/forms/form_top_padding_list.dart';
import 'package:padroes/forms/form_tri_state.dart';
import 'package:padroes/rad/dartrad.dart';
import 'package:padroes/screens/erros_banco.dart' show FloatScreen, TriStateScreen;
import 'package:padroes/screens/linhas_lista.dart';
import 'package:padroes/screens/menus.dart' show MenuChildScreen;

Widget _form(TForm form) => Material(child: form.widget());

Future<Map<String, Offset>> _measure(WidgetTester tester, Widget home) async {
  tester.view.physicalSize = const Size(400, 800);
  tester.view.devicePixelRatio = 1;
  addTearDown(tester.view.reset);
  await tester.pumpWidget(MaterialApp(home: home));
  await tester.pump(const Duration(milliseconds: 50));
  final out = <String, Offset>{
    for (final t in ['Ana', 'Tesoureira', 'Rui', '3', 'Só título', 'Fim das linhas'])
      t: tester.getTopLeft(find.text(t).first),
    'pessoa': tester.getTopLeft(find.byIcon(Icons.person)),
    'seta': tester.getTopLeft(find.byIcon(Icons.chevron_right)),
  };
  await tester.pumpWidget(const SizedBox());
  return out;
}

void main() {
  mainLists();
  testWidgets('as linhas têm as margens e as alturas do ListTile', (tester) async {
    final original = await _measure(tester, const ListTilesScreen());
    final form = await _measure(tester, _form(TFormListTiles()));
    // (no original: 72 px a primeira linha, 56 as outras duas)
    expect(original['Fim das linhas']!.dy, 72 + 56 + 56);
    for (final k in original.keys) {
      expect(form[k]!.dx, closeTo(original[k]!.dx, 1), reason: '"$k" à esquerda: ${form[k]} contra ${original[k]}');
      expect(form[k]!.dy, closeTo(original[k]!.dy, 1), reason: '"$k" em cima: ${form[k]} contra ${original[k]}');
    }
  });
}

/// Onde começa cada texto (esquerda, cimo) a 400 px.
Future<Map<String, Offset>> _tops(WidgetTester tester, Widget home, List<String> texts) async {
  tester.view.physicalSize = const Size(400, 800);
  tester.view.devicePixelRatio = 1;
  addTearDown(tester.view.reset);
  await tester.pumpWidget(MaterialApp(home: home));
  await tester.pump(const Duration(milliseconds: 50));
  final out = {for (final t in texts) t: tester.getTopLeft(find.text(t))};
  await tester.pumpWidget(const SizedBox());
  return out;
}

void _sameTops(Map<String, Offset> form, Map<String, Offset> original) {
  for (final k in original.keys) {
    expect(form[k]!.dy, closeTo(original[k]!.dy, 1), reason: '"$k" em cima: ${form[k]} contra ${original[k]}');
  }
}

void mainLists() {
  testWidgets('os filhos de um ListView ficam encostados, como no Flutter', (tester) async {
    const texts = ['Faturado', 'este mês', 'Por faturar', 'Custos'];
    final original = await _tops(tester, const PlainListScreen(), texts);
    _sameTops(await _tops(tester, _form(TFormPlainList()), texts), original);
  });

  testWidgets('a Column de um SingleChildScrollView fica com o spacing dela', (tester) async {
    const texts = ['Primeiro', 'Segundo', 'Terceiro'];
    final original = await _tops(tester, const SpacedColumnScreen(), texts);
    _sameTops(await _tops(tester, _form(TFormSpacedColumn()), texts), original);
  });

  testWidgets('os espaços de cada filho, também os de dentro de um if, são os do original', (tester) async {
    const texts = ['Categoria', 'Título do aviso', 'Ensaio às 19h', 'Sábado', 'Fim do cartão'];
    final original = await _tops(tester, const NoticeCardScreen(), texts);
    _sameTops(await _tops(tester, _form(TFormNoticeCard()), texts), original);
  });

  testWidgets('o cartão cujo conteúdo é uma variável com Padding não leva margem a mais', (tester) async {
    const texts = ['Estudo de Marcos', 'Estudo de Rute', 'Fim dos estudos'];
    final original = await _tops(tester, const StudyCardsScreen(), texts);
    _sameTops(await _tops(tester, _form(TFormStudyCards()), texts), original);
  });

  testWidgets('a pílula com margens diferentes na horizontal e na vertical tem a altura do original', (tester) async {
    const texts = ['Encerrado', 'Depois da pílula'];
    final original = await _tops(tester, const PillScreen(), texts);
    _sameTops(await _tops(tester, _form(TFormPill()), texts), original);
  });

  testWidgets('as margens por lado: o cartão 14/12, a linha com contentPadding zero e a que não cabe', (tester) async {
    const texts = [
      'Estudo da semana',
      'Editor',
      'Pode publicar avisos',
      'Correio',
      'Ligado',
      'Verificado hoje',
      'Fim das margens',
    ];
    final original = await _tops(tester, const SidePaddingScreen(), texts);
    final form = await _tops(tester, _form(TFormSidePadding()), texts);
    // (na linha que não cabe no TListTile, o título leva a altura de linha do bodyLarge, 24 px,
    // com o Font.LineHeight: antes o que vinha depois dele subia 4 px)
    _sameTops(form, original);
    for (final t in texts) {
      expect(form[t]!.dx, closeTo(original[t]!.dx, 1), reason: '"$t" à esquerda: ${form[t]} contra ${original[t]}');
    }
  });

  testWidgets('um só espaçador entre dois filhos não afasta os outros', (tester) async {
    const texts = ['Cabeçalho', 'Período: trimestre', 'Datas pedidas: 0', 'Fim'];
    final original = await _tops(tester, const OneSpacerScreen(), texts);
    _sameTops(await _tops(tester, _form(TFormOneSpacer()), texts), original);
  });

  testWidgets('a lista que rola com margem de cima diferente da de baixo começa no sítio', (tester) async {
    const texts = ['Primeira linha', 'Segunda linha'];
    final original = await _tops(tester, const TopPaddingListScreen(), texts);
    _sameTops(await _tops(tester, _form(TFormTopPaddingList()), texts), original);
  });

  testWidgets('um Center como corpo da página põe o texto ao meio do ecrã', (tester) async {
    const texts = ['Sem contas'];
    final original = await _tops(tester, const CenterBodyScreen(), texts);
    _sameTops(await _tops(tester, _form(TFormCenterBody()), texts), original);
  });

  testWidgets('a linha com caixa de três estados tem a altura do CheckboxListTile', (tester) async {
    const texts = ['Option 1', 'Option 2'];
    final original = await _tops(tester, const TriStateScreen(), texts);
    _sameTops(await _tops(tester, _form(TFormTriState()), texts), original);
  });

  testWidgets('o botão de um PopupMenuButton com um texto tem a altura do texto', (tester) async {
    const texts = ['Opções', 'Escolha: 0'];
    final original = await _tops(tester, const MenuChildScreen(), texts);
    final form = await _tops(tester, _form(TFormMenuChild()), texts);
    // (a letra do botão é a do TButton, 14 px, ao meio dos 20: até 3 px do texto original)
    expect(form['Opções']!.dy, closeTo(original['Opções']!.dy, 3));
    expect(form['Escolha: 0']!.dy, closeTo(original['Escolha: 0']!.dy, 1));
  });

  testWidgets('uma lista da app com espaçadores escritos: o espaço entre vizinhos é o deles', (tester) async {
    const texts = ['Nome da app', 'Versão 1.0', 'Sobre o conteúdo', 'Atribuições', 'Ícones', 'Licenças'];
    final original = await _tops(tester, const SpacersInAppListScreen(), texts);
    final form = await _tops(tester, _form(TFormSpacersInAppList()), texts);
    // a distância de cada texto ao de cima (o que a fasquia conta), não só o sítio
    for (var i = 1; i < texts.length; i++) {
      final a = original[texts[i]]!.dy - original[texts[i - 1]]!.dy;
      final b = form[texts[i]]!.dy - form[texts[i - 1]]!.dy;
      expect(b, closeTo(a, 1), reason: '"${texts[i]}" ao de cima: $b contra $a');
    }
  });

  testWidgets('lista e secções da app sem espaço entre os filhos: a margem e os espaços delas', (tester) async {
    const texts = ['Senha', 'Mínimo de oito caracteres', 'Salvar', 'Biometria', 'Desligada'];
    final original = await _tops(tester, const PanelSectionsScreen(), texts);
    final form = await _tops(tester, _form(TFormPanelSections()), texts);
    for (var i = 0; i < texts.length; i++) {
      final a = original[texts[i]]!, b = form[texts[i]]!;
      expect(b.dx, closeTo(a.dx, 1), reason: '"${texts[i]}" à esquerda: ${b.dx} contra ${a.dx}');
      if (i == 0) continue;
      final da = a.dy - original[texts[i - 1]]!.dy, db = b.dy - form[texts[i - 1]]!.dy;
      expect(db, closeTo(da, 1), reason: '"${texts[i]}" ao de cima: $db contra $da');
    }
  });

  testWidgets('a AppBar guardada numa variável do build também dá a barra de título', (tester) async {
    const texts = ['Flutua', 'Desce'];
    final original = await _tops(tester, const FloatScreen(), texts);
    _sameTops(await _tops(tester, _form(TFormFloat()), texts), original);
  });
}
