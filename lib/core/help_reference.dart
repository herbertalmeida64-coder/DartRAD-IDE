// Referência dos componentes em Markdown, gerada a partir dos metadados (meta.dart),
// da ajuda do inspetor (prop_help.dart) e do Code Insight (insight.dart).
//
// É a fonte única da "Referência" da Ajuda do IDE e da biblioteca do Jarvis: o IDE
// mostra estas páginas e `tool/gerar_ajuda.dart` grava-as em Docs/ajuda/referencia/
// (e, em inglês, em Docs/ajuda/en/referencia/; há um teste que verifica que os ficheiros
// estão atualizados). Dart puro, sem Flutter.
//
// Línguas: o texto escreve-se em português; o inglês das frases fixas está em
// help_reference_text_en.dart e o dos textos por componente em help_reference_en.dart.
import '../l10n/marcas.dart';
import 'help_reference_en.dart';
import 'help_reference_text_en.dart';
import 'insight.dart';
import 'meta.dart';
import 'meta_hints_en.dart';
import 'model.dart' show CompModel;
import 'prop_help.dart';

/// As línguas em que a referência é gerada.
const referenceLanguages = ['pt', 'en'];

/// Os textos da referência na língua [lang].
class _Lang {
  const _Lang(this.lang);
  final String lang;

  bool get en => lang == 'en';

  /// A frase fixa [pt] (com {0}, {1}… trocados por [args]) na língua.
  String t(String pt, [List<Object?> args = const []]) {
    assert(!en || refTextEn.containsKey(pt), 'referência: falta o inglês de "$pt"');
    return preencheMarcas(en ? (refTextEn[pt] ?? pt) : pt, args);
  }

  /// A linha das palavras-chave (a pesquisa da Ajuda lê-a; não se mostra).
  String keywords(String words) => '${t('Palavras-chave')}: $words';

  Map<String, String> get titles => en ? refTitlesEn : _titles;
  Map<String, String> get pageInfo => en ? refPageInfoEn : _pageInfo;
  Map<String, String> get intro => en ? refIntroEn : _intro;
  Map<String, String> get keywordsOf => en ? refKeywordsEn : _keywords;
  Map<String, String> get notes => en ? refNotesEn : _notes;
  Map<String, String> get seeAlso => en ? refSeeAlsoEn : _seeAlso;
  Map<String, String> get examples => en ? refExamplesEn : _examples;
}

const _titles = <String, String>{
  'indice': 'Referência dos componentes',
  'TForm': 'TForm (o formulário)',
  'Application': 'Application (a aplicação)',
  'TStrings': 'TStrings (listas de texto)',
  'TAssets': 'TAssets (ficheiros da app)',
  'rotinas': 'Rotinas globais',
  'cores': 'Cores',
  'comuns': 'Propriedades comuns',
};

/// Páginas da referência: id (nome do ficheiro sem .md) → título.
Map<String, String> referencePages({String lang = 'pt'}) {
  final titles = _Lang(lang).titles;
  return {
    'indice': titles['indice']!,
    for (final c in radComponents) c.type: c.type,
    for (final id in ['TForm', 'Application', 'TStrings', 'TAssets', 'rotinas', 'cores', 'comuns']) id: titles[id]!,
  };
}

/// O Markdown da página [id] da referência na língua [lang] (null se não existir).
String? referenceMarkdown(String id, {String lang = 'pt'}) {
  final l = _Lang(lang);
  if (id == 'indice') return _index(l);
  if (id == 'rotinas') return _routines(l);
  if (id == 'cores') return _colors(l);
  if (id == 'comuns') return _common(l);
  if (id == 'Application' || id == 'TStrings' || id == 'TAssets') return _membersOnly(l, id);
  if (id == 'TForm') return _component(l, formMeta, title: l.titles['TForm']);
  final m = radMeta[id];
  return m == null ? null : _component(l, m);
}

const _pageInfo = {
  'Standard': 'componentes básicos: textos, botões, caixas de texto, listas e painéis',
  'Additional': 'componentes adicionais: imagens, listas ligadas a dados, grelhas, separadores, datas',
  'Layout': 'contentores que dispõem os filhos por ordem (ecrãs que se adaptam) e navegação',
  'Data': 'dados ligados aos controlos, como no Delphi: tabelas em memória, APIs REST e Supabase',
  'System': 'componentes não visuais: temporizador, som, ficheiros, gravação',
};

String _index(_Lang l) {
  final b = StringBuffer()
    ..writeln('# ${l.titles['indice']}')
    ..writeln()
    ..writeln(l.keywords(l.t('paleta, componentes, lista de componentes, propriedades, eventos, referência, API.')))
    ..writeln()
    ..writeln(
      l.t(
        'Cada página diz para que serve o componente, as propriedades do inspetor (com o nome em código), '
        'os eventos e os métodos que se usam no código. No IDE, selecionar um componente e carregar em **F1** '
        'abre a página dele.',
      ),
    )
    ..writeln();
  for (final page in radPages) {
    b
      ..writeln(l.t('## Página {0}', [page]))
      ..writeln()
      ..writeln(l.t('Na paleta, a página {0} tem os {1}.', [page, l.pageInfo[page] ?? '']))
      ..writeln();
    for (final c in radComponents.where((c) => c.page == page)) {
      b.writeln('- [${c.type}](${c.type}.md): ${paletteHint(c, lang: l.lang)}');
    }
    b.writeln();
  }
  final inner = radComponents.where((c) => c.page.isEmpty).toList();
  if (inner.isNotEmpty) {
    b
      ..writeln(l.t('## Componentes que vivem dentro de outros'))
      ..writeln()
      ..writeln(l.t('Não estão na paleta: criam-se a partir do componente que os contém (botão direito).'))
      ..writeln();
    for (final c in inner) {
      b.writeln('- [${c.type}](${c.type}.md): ${paletteHint(c, lang: l.lang)}');
    }
    b.writeln();
  }
  b
    ..writeln(l.t('## Outras páginas'))
    ..writeln()
    ..writeln('- [TForm](TForm.md): ${l.t('o formulário (ecrã), os seus eventos e como abrir e fechar formulários.')}')
    ..writeln('- [Application](Application.md): ${l.t('a aplicação inteira (tema, línguas, rotas, imagens).')}')
    ..writeln('- [TStrings](TStrings.md): ${l.t('as listas de texto (Items, Lines).')}')
    ..writeln('- [TAssets](TAssets.md): ${l.t('os ficheiros que a app leva, lidos em código (texto e bytes).')}')
    ..writeln('- [${l.titles['rotinas']}](rotinas.md): ${l.t('showMessage, confirmDlg, intToStr e companhia.')}')
    ..writeln(
      '- [${l.titles['cores']}](cores.md): ${l.t('clRed, clPrimary e as outras cores que se escrevem no código.')}',
    )
    ..writeln(
      '- [${l.titles['comuns']}](comuns.md): '
      '${l.t('posição, tamanho, Align, Anchors, Visible, Font… (iguais em todos).')}',
    );
  return b.toString();
}

String _component(_Lang l, CompMeta m, {String? title}) {
  final type = m.type;
  final b = StringBuffer()
    ..writeln('# ${title ?? type}')
    ..writeln();
  if (m.hint.isNotEmpty) b.writeln('${paletteHint(m, lang: l.lang)}.');
  if (l.intro[type] case final intro?) {
    b
      ..writeln()
      ..writeln(intro);
  }
  b.writeln();
  final facts = <String>[
    if (m.page.isNotEmpty) l.t('Na paleta: página **{0}**.', [m.page]),
    if (m.container && !m.flow) l.t('É um contentor: podes pôr outros componentes dentro.'),
    if (m.flow)
      l.t(
        'É um contentor que flui: os filhos ficam uns a seguir aos outros pela ordem da árvore Estrutura '
        '(Left e Top não contam; no designer, arrastar muda a ordem).',
      ),
    if (m.nonVisual) l.t('É não visual: no designer aparece como um ícone e na aplicação não se vê.'),
    if (m.unit != null && radUnits[m.unit]!.packages.isEmpty)
      l.t(
        'Vive na unidade opcional **{0}** (`lib/rad/{1}`): ao gravar, o DartRAD copia-a para o projeto só nos '
        'projetos que a usam; não precisa de nenhum pacote.',
        [m.unit, radUnits[m.unit]!.file],
      )
    else if (m.unit != null)
      l.t(
        'Vive na unidade opcional **{0}** (`lib/rad/{1}`): ao gravar, o DartRAD '
        'acrescenta {2} ao pubspec.yaml só nos '
        'projetos que o usam.',
        [m.unit, radUnits[m.unit]!.file, radUnits[m.unit]!.packages.keys.map((k) => '`$k`').join(', ')],
      ),
    if (type != 'TForm') l.t('No código, o componente `{0}1` chama-se `{1}1`.', [m.baseName, lowerFirst(m.baseName)]),
  ];
  for (final f in facts) {
    b.writeln('- $f');
  }
  b
    ..writeln()
    ..writeln(l.keywords('$type, ${m.baseName}${l.keywordsOf[type] == null ? '' : ', ${l.keywordsOf[type]}'}.'))
    ..writeln();

  final all = m.props.where((p) => !p.designOnly).toList();
  // As comuns (posição, tamanho, Font…) estão na página "Propriedades comuns"; aqui só
  // as próprias do componente, para a página ser curta e a pesquisa não se repetir.
  // O TMenuItem não é visual e Font.Size tem a sua própria omissão no menu.
  final showAll = type == 'TForm' || type == 'TMenuItem';
  final props = showAll ? all : all.where((p) => !_commonKeys.contains(p.key)).toList();
  final common = showAll ? const <PropDesc>[] : all.where((p) => _commonKeys.contains(p.key)).toList();
  if (props.isNotEmpty) {
    b
      ..writeln(l.t('## Propriedades'))
      ..writeln()
      ..writeln(l.t('| Propriedade | Em código | Tipo | Predefinido | Para que serve |'))
      ..writeln('|---|---|---|---|---|');
    for (final p in props) {
      b.writeln(_propRow(l, type, m, p));
    }
    b.writeln();
  }
  if (common.isNotEmpty) {
    // Com a opção do projeto, a paleta deixa a altura destes ao Flutter: o valor é o da própria lista dela.
    final natural = CompModel.flutterPaletteHeights[type];
    final size = !common.any((p) => p.key == 'Width')
        ? ''
        : natural == null
            ? l.t(' (tamanho ao criar: {0} × {1})', [m.width.round(), m.height.round()])
            : l.t(' (tamanho ao criar: {0} × {1}; com as Medidas fiéis ao Flutter, altura {2})',
                [m.width.round(), m.height.round(), natural]);
    b
      ..writeln(
        l.t('Também tem as [propriedades comuns](comuns.md): {0}{1}.', [common.map((p) => p.key).join(', '), size]),
      )
      ..writeln();
  }
  final enums = {for (final p in props) ?p.enumType}.where(radEnumNames.containsKey);
  for (final e in enums) {
    b.writeln(
      l.t('Valores de `{0}`: {1} (em código: `{2}`).', [
        e,
        radEnumNames[e]!.map((v) => '`$v`').join(', '),
        '$e.${radEnumNames[e]!.first}',
      ]),
    );
  }
  if (enums.isNotEmpty) b.writeln();

  if (m.events.isNotEmpty) {
    b
      ..writeln(l.t('## Eventos'))
      ..writeln()
      ..writeln(
        l.t(
          'No inspetor, separador Eventos: duplo clique no evento cria o procedimento no código '
          '(`{0}`).',
          ['void ${lowerFirst(m.baseName)}1${m.events.first.substring(2)}(TComponent sender)'],
        ),
      )
      ..writeln()
      ..writeln(l.t('| Evento | Em código | Quando acontece |'))
      ..writeln('|---|---|---|');
    for (final e in m.events) {
      b.writeln('| $e | `${lowerFirst(e)}` | ${(eventHelp(type, e, lang: l.lang) ?? '').replaceAll('|', '\\|')} |');
    }
    b.writeln();
  }

  final propNames = {for (final p in m.props) p.dart};
  final eventNames = {for (final e in m.events) lowerFirst(e)};
  final extra = membersOf(type)
      .where((x) => !propNames.contains(x.name) && !eventNames.contains(x.name) && x.kind != 'evento')
      .toList();
  if (extra.isNotEmpty) {
    b
      ..writeln(l.t('## Em código'))
      ..writeln()
      ..writeln(l.t('Além das propriedades acima (com o nome em código), o componente tem:'))
      ..writeln();
    for (final x in extra) {
      b.writeln('- `${x.label}`: ${l.t(x.kind)}, `${x.type}`${_memberNote(l, type, x.name)}');
    }
    b.writeln();
  }

  if (l.examples[type] case final ex?) {
    b
      ..writeln(l.t('## Exemplo'))
      ..writeln()
      ..writeln('```dart')
      ..writeln(ex.trim())
      ..writeln('```')
      ..writeln();
  }
  if (l.seeAlso[type] case final see?) {
    b
      ..writeln(l.t('Ver também: {0}', [see]))
      ..writeln();
  }
  return b.toString();
}

const _commonKeys = {
  'Left',
  'Top',
  'Width',
  'Height',
  'Align',
  'Anchors',
  'Visible',
  'Enabled',
  'Hint',
  'SemanticLabel',
  'ExcludeSemantics',
  'Opacity',
  'PopupMenu', //
  'LayerLeft', 'LayerTop', 'LayerRight', 'LayerBottom', 'LayerWidth', 'LayerHeight', 'LayerAlign', //
  'Font.Size', 'Font.Color', 'Font.Bold', 'Font.Italic', 'Font.Name',
};

String _propRow(_Lang l, String type, CompMeta m, PropDesc p, {bool genericSize = false}) {
  final help = (propHelp(type, p.key, lang: l.lang) ?? '').replaceAll('|', '\\|');
  final def = switch (p.key) {
    'Width' || 'Height' when genericSize => l.t('(do componente)'),
    'Width' when type != 'TForm' => m.width.round().toString(),
    'Height' when type != 'TForm' => m.height.round().toString(),
    _ => _def(l, p),
  };
  return '| ${p.key} | `${p.dart}` | ${propTypeLabel(p, lang: l.lang)} | $def | $help |';
}

/// As propriedades que (quase) todos os componentes visuais têm, explicadas uma vez.
String _common(_Lang l) {
  final b = StringBuffer()
    ..writeln('# ${l.titles['comuns']}')
    ..writeln()
    ..writeln(
      l.keywords(
        l.t(
          'Left, Top, Width, Height, Align, Anchors, Visible, Enabled, Hint, Opacity, Font, posição, '
          'tamanho, esconder, desativar, letra, tipo de letra.',
        ),
      ),
    )
    ..writeln()
    ..writeln(
      l.t(
        'Estas propriedades existem em quase todos os componentes visuais e funcionam sempre da mesma maneira. '
        'Nos contentores que fluem (TScrollBox, TFlowPanel, TGridPanel, TExpander), Left, Top e Anchors dos filhos '
        'não contam: conta a ordem.',
      ),
    )
    ..writeln()
    ..writeln(l.t('| Propriedade | Em código | Tipo | Predefinido | Para que serve |'))
    ..writeln('|---|---|---|---|---|');
  final m = radMeta['TEdit']!;
  for (final p in m.props.where((p) => _commonKeys.contains(p.key))) {
    b.writeln(_propRow(l, '', m, p, genericSize: true));
  }
  b
    ..writeln()
    ..writeln(
      l.t('Valores de `{0}`: {1} (em código: `{2}`).', [
        'TAlign',
        radEnumNames['TAlign']!.map((v) => '`$v`').join(', '),
        'label1.align = TAlign.alClient;',
      ]),
    )
    ..writeln()
    ..writeln(l.t('A propriedade **Color** (cor de fundo) também existe em quase todos; ver [Cores](cores.md).'));
  return b.toString();
}

String _def(_Lang l, PropDesc p) {
  final v = propDefaultLabel(p, lang: l.lang);
  return v.isEmpty ? '—' : v.replaceAll('|', '\\|');
}

String _memberNote(_Lang l, String type, String name) {
  final n = l.notes['$type.$name'] ?? l.notes[name];
  return n == null ? '.' : '. $n';
}

String _membersOnly(_Lang l, String id) {
  final b = StringBuffer()
    ..writeln('# ${l.titles[id]}')
    ..writeln()
    ..writeln(l.intro[id] ?? '')
    ..writeln()
    ..writeln(l.keywords('$id${l.keywordsOf[id] == null ? '' : ', ${l.keywordsOf[id]}'}.'))
    ..writeln()
    ..writeln(l.t('## Membros'))
    ..writeln();
  for (final x in membersOf(id)) {
    b.writeln('- `${x.label}`: ${l.t(x.kind)}, `${x.type}`${_memberNote(l, id, x.name)}');
  }
  b.writeln();
  if (l.examples[id] case final ex?) {
    b
      ..writeln(l.t('## Exemplo'))
      ..writeln()
      ..writeln('```dart')
      ..writeln(ex.trim())
      ..writeln('```')
      ..writeln();
  }
  return b.toString();
}

String _routines(_Lang l) {
  final b = StringBuffer()
    ..writeln('# ${l.titles['rotinas']}')
    ..writeln()
    ..writeln(
      l.t(
        'Funções do runtime (`lib/rad/dartrad.dart`) que se usam em qualquer formulário, como as da VCL '
        '(ShowMessage, IntToStr…). No editor, **Ctrl+Espaço** mostra-as.',
      ),
    )
    ..writeln()
    ..writeln(
      l.keywords(
        l.t(
          'showMessage, ShowMessage, mensagem, diálogo, confirmar, MessageDlg, InputBox, '
          'converter número, IntToStr, StrToInt, data, hora, Now.',
        ),
      ),
    )
    ..writeln()
    ..writeln(l.t('| Rotina | Devolve | Para que serve |'))
    ..writeln('|---|---|---|');
  for (final g in globals.where((g) => g.kind == 'rotina')) {
    b.writeln('| `${g.label}` | `${g.type}` | ${l.notes[g.name] ?? ''} |');
  }
  b
    ..writeln()
    ..writeln(l.t('## Exemplo'))
    ..writeln()
    ..writeln('```dart')
    ..writeln(l.examples['rotinas']!.trim())
    ..writeln('```');
  return b.toString();
}

String _colors(_Lang l) {
  final b = StringBuffer()
    ..writeln('# ${l.titles['cores']}')
    ..writeln()
    ..writeln(l.keywords(l.t('cor, cores, Color, clRed, clPrimary, tema, modo escuro, #RRGGBB.')))
    ..writeln()
    ..writeln(
      l.t(
        'No inspetor, as propriedades de cor (Color, Font.Color, BorderColor…) aceitam um nome da lista, '
        '`#RRGGBB` ou `clDefault` (a cor do tema). Em código usam-se as mesmas constantes (`label1.fontColor = '
        'clRed;`) ou qualquer `Color` do Flutter (`Color(0xFF6C217E)`).',
      ),
    )
    ..writeln()
    ..writeln(l.t('## Cores do tema'))
    ..writeln()
    ..writeln(l.t('O tema do projeto fornece a cor de cada papel nos modos claro e escuro.'))
    ..writeln();
  final theme = radColorValues.entries.where((e) => e.value == null && e.key != 'clDefault').map((e) => '`${e.key}`');
  b
    ..writeln(l.t('Os 25 papéis já disponíveis nas versões anteriores são os seguintes.'))
    ..writeln()
    ..writeln(theme.take(25).join(', '))
    ..writeln()
    ..writeln(l.t('Os 21 papéis seguintes completam o `ColorScheme` do Material 3.'))
    ..writeln()
    ..writeln(theme.skip(25).join(', '))
    ..writeln()
    ..writeln(l.t('Para ajustar a transparência, abra a caixa de cor no inspetor e escreva '
        '`clSurfaceContainerHighest@77`. O número depois de `@` define o alfa de 0 (transparente) a 255 '
        '(opaco). Em Dart, use `clSurfaceContainerHighest.withAlpha(77)`. O papel continua a acompanhar o '
        'tema.'))
    ..writeln()
    ..writeln(l.t('O `TIconButton` de estilo `bsText` no corpo do formulário usa `clOnSurfaceVariant` no tema '
        'Material. Para escolher outra cor, defina `IconColor`.'))
    ..writeln()
    ..writeln(l.t('## Cores fixas'))
    ..writeln()
    ..writeln(l.t('Não mudam com o tema:'))
    ..writeln();
  for (final e in radColorValues.entries.where((e) => e.value != null)) {
    b.writeln('- `${e.key}` = #${(e.value! & 0xFFFFFF).toRadixString(16).padLeft(6, '0').toUpperCase()}');
  }
  return b.toString();
}

// ---------------------------------------------------------------------------
// Texto escrito à mão que os metadados não têm: introduções, palavras-chave para a
// pesquisa (inclui os nomes do Delphi e do Flutter), notas dos membros e exemplos.
// ---------------------------------------------------------------------------

const _intro = <String, String>{
  'TPaintBox': 'Em OnPaint use canvas e paintSize. O desenho fica limitado à área do controlo. Chame repaint() fora de OnPaint quando os dados mudarem. O exemplo usa dart:ui.',
  'TChart': '**Stacked** — Empilha as séries ckBar pela ordem indicada, a partir de zero e por sinal. As linhas (ckLine) e as áreas (ckArea) conservam os seus valores. ShowTooltips mostra a soma com sinal e o valor de cada série de barras.'
      '\n\nCom **EmptyAsGap** ativo, `Mar=` deixa uma lacuna em março. Em `Mar=12;`, a primeira série vale 12 e a segunda tem uma lacuna. A legenda omite as fatias em falta e as séries sem valores.'
      '\n\n' r'Com **ShowTooltips** ativo e **TooltipFormat** definido como `{x}\n{valor} atendimentos`, o ponto `Jan=42` mostra `Jan` na primeira linha e `42 atendimentos` na segunda.',
  'TRating': 'Clique numa estrela para atribuir a classificação. Para apresentar uma nota sem permitir alterações, ative ReadOnly.',
  'TForm':
      'Cada ecrã da aplicação é um formulário: `lib/forms/form1.rform` (o desenho, como o .dfm), '
      '`form1.g.dart` (gerado, não editar) e `form1.dart` (o teu código, `class TForm1 extends TForm1Base`).',
  'Application':
      'O objeto global `Application` representa a aplicação inteira. Mudar uma propriedade volta a '
      'desenhar a aplicação. O sítio habitual para o configurar é a função de arranque (Projeto ▸ Opções do '
      'projeto ▸ Arranque) ou o ecrã de definições.',
  'TStepper': 'Em Items coloque um título por linha e em Descriptions as instruções correspondentes. A seta avança um passo e a marca de confirmação conclui o último.',
  'TAssets':
      'O TAssets lê, em código, os ficheiros que a app leva (Projeto ▸ Adicionar ficheiro à app): áudio, dados, '
      'fontes e documentos. É uma classe de métodos estáticos: não se cria nem está na paleta. Só servem os '
      'ficheiros da lista da app; qualquer outro caminho dá `Ficheiro não declarado na app.`',
  'TStrings':
      'As listas de texto dos componentes (`listBox1.items`, `memo1.lines`, `comboBox1.items`, '
      '`radioGroup1.items`) são TStrings, como na VCL. Mudar a lista redesenha o componente.',
  'TStatusBar': 'Ao largar na paleta o Align já vem alBottom. Sem painéis aparece Caption. Com painéis, itemIndex dá a posição do último toque a partir de zero.',
  'TLabel': 'Num contentor que flui, com AutoSize (o padrão) a altura é a do texto; liga WordWrap para mudar de linha.',
  'TMaskEdit': r'''Sintaxe do DartRAD, subconjunto da do Delphi. A máscara aplica-se ao escrever e colar. Text inclui os separadores. Deixe EditMask vazio para texto livre.

| Caráter | Entrada aceite |
|---|---|
| 0 ou # | Algarismo de 0 a 9 |
| L | Letra de A a Z ou de a a z |
| A | Letra ASCII ou algarismo |
| Outro | Separador literal |''',
  'TEdit':
      'O texto escrito lê-se e muda-se com `edit1.text`. Para validar, põe a mensagem em `errorText` '
      '(fica a vermelho por baixo) e limpa-a quando estiver certo.',
  'TCalendar': 'O mês fica visível no formulário. Use DateText, FirstDate e LastDate no formato AAAA-MM-DD. A data inicial é hoje se não a indicar. A seleção respeita os limites.',
  'TMemo': 'O texto está em `memo1.lines` (TStrings) ou, de uma vez, em `memo1.text`.',
  'THeaderControl': 'Em Sections escreva um título por linha. Arraste a divisão no fim de uma secção para lhe alterar a largura. Em OnSectionResize consulte widthOf(itemIndex) para ajustar a coluna correspondente.',
  'TButton': 'Duplo clique no botão, no designer, cria o `OnClick` e abre o código.',
  'TCheckGroup': 'Em Items escreva uma opção por linha. CheckedIndices guarda as posições marcadas a partir de zero. Em OnClick consulte itemIndex para saber qual mudou.',
  'TListView':
      'Para listas que vêm de dados (de uma API, de uma base de dados): preenche `items` em código com '
      'objetos `TListItem`. No inspetor, `Lines` dá itens fixos (`Título;Subtítulo`).',
  'TPageScroller': 'Coloque controlos na faixa. As setas deslocam o conteúdo pelo valor de Step e o arrasto permite um ajuste fino. Use Direction fdColumn para percorrer uma coluna.',
  'TScrollBox':
      'É o ecrã típico de telemóvel: põe um TScrollBox com Align = alClient no formulário e os '
      'componentes dentro dele, uns por baixo dos outros.',
  'TSplitter': 'Coloque o painel e o divisor no mesmo contentor, com o mesmo Align lateral. Ao largar na paleta o Align já vem alLeft. Em alLeft ou alRight a posição Left define a ordem. Em alTop ou alBottom use Top. O divisor ajusta o vizinho do lado exterior.',
  'TScrollHeader':
      'Dentro de um TScrollBox, o cabeçalho que recolhe ao rolar (o SliverAppBar do Flutter): o Caption é o '
      'título e os filhos são as ações, à direita. Com ele (ou com um TScrollSection) o TScrollBox passa a '
      'uma CustomScrollView, com os filhos pela ordem; sem eles fica como sempre.',
  'TActionList': 'Em Items escreva uma ação por linha, por exemplo Gravar=Ctrl+S. Para uma ação sem atalho basta o nome. Consulte actionName e itemIndex em OnExecute. Os atalhos dos menus têm prioridade.',
  'TScrollSection':
      'Uma secção de um TScrollBox (um sliver): ssBox põe os filhos num bloco, ssList numa lista preguiçosa, '
      'só com os que se veem. Um TItemList numa ssList dá os itens dele à rolagem do TScrollBox (ideal para '
      'um cabeçalho que recolhe por cima de uma lista comprida).',
  'TToolBar': 'Coloque botões ou outros controlos dentro da barra. Se faltar espaço pode deslizar até ao último botão. Ao largar na paleta o Align já vem alTop.',
  'TFlowPanel': 'Com Direction = fdRow é uma linha (ícone + texto, botões lado a lado); com fdColumn uma coluna.',
  'TAnimatedPanel':
      'Mude Width, Height, Color, Padding, Opacity ou Visible em código para animar o painel. O alinhamento '
      'continua a determinar as dimensões que ocupam todo o espaço disponível. Para trocar o conteúdo, '
      'oculte um filho e mostre outro. O AnimatedSwitcher do Flutter esbate um enquanto revela o outro.',
  'TLayerPanel':
      'O Stack do Flutter: os filhos ficam uns por cima dos outros, o primeiro por baixo (uma imagem de fundo e '
      'o texto por cima, um selo num canto). Uma camada com LayerLeft, LayerTop, LayerRight ou LayerBottom fica '
      'presa a essas arestas (o Positioned); com todas a -1 fica no Alignment do painel, ou no seu LayerAlign.',
  'TLayoutBox':
      'O LayoutBuilder do Flutter: os filhos ficam em coluna e escolhem-se pela largura da caixa, e não pela '
      'da janela. Põe o ramo largo com VisibleFromWidth 600 e o estreito com VisibleUntilWidth 600: num painel '
      'lateral ou num diálogo estreito aparece o estreito, mesmo numa janela larga. No designer vê-se o ramo da '
      'largura atual; os outros estão na árvore Estrutura.',
  'TGridPanel': 'Bom para cartões: o número de colunas muda sozinho com a largura do ecrã.',
  'TDBImage': 'Mostra a imagem do registo atual sem o editar. Ligue DataSource e indique em DataField o campo binário que contém o PNG ou JPEG.',
  'TDBRadioGroup': 'Use Items para os rótulos e Values para os códigos. A escolha atualiza o campo antes do OnClick. Post confirma a edição e Cancel repõe a seleção anterior.',
  'TDBDateEdit': 'Escolha uma data para o registo atual. A mudança inicia a edição. Post confirma a mudança e Cancel repõe a data anterior.',
  'TListTile':
      'Uma linha de lista do Material 3, como o `ListTile` do Flutter: título, subtítulo, ícone à esquerda e '
      'ícone ou texto à direita. Com `Control` vira uma linha com caixa, interruptor ou rádio (o '
      '`CheckboxListTile`, o `SwitchListTile` e o `RadioListTile`): tocar na linha muda o `Checked`. Tem as '
      'alturas do Flutter (56, 72 ou 88 px no telemóvel; 8 px menos no computador) e serve para ecrãs de '
      'definições e listas fixas; para listas ligadas a dados usa o TListView.',
  'TNavigationRail': 'Navegação lateral com pelo menos dois TNavItem visíveis. Clique com o botão direito na faixa e escolha Novo destino. Use Align alLeft e Width 256 para mostrar os rótulos ao lado dos ícones.',
  'TNavigationBar':
      'A barra de destinos de uma app (em baixo no telemóvel, em cima com texto nos ecrãs largos). '
      'Usa-se com um TFormHost: no OnChange da barra, troca o formulário do host.',
  'TFormHost':
      'Mostra outro formulário dentro deste. Os formulários já mostrados ficam vivos (o OnCreate corre '
      'uma vez; ao voltar corre o OnShow).',
  'TWidgetHost':
      'A porta para o Flutter: o que não existe como componente (um leitor de PDF, um mapa, um widget '
      'que já tinhas feito) entra num TWidgetHost, em código (`builder`) ou no inspetor (`WidgetCode` + `Imports`). '
      'Pode ter componentes lá dentro: o widget recebe-os em `child` (todos, em coluna) e `children` (a lista) '
      'e põe-nos onde quiser, por ex. `MeuCartao(child: child)`. No designer, o host com filhos mostra uma faixa '
      'com o nome e o código e os filhos por baixo; o widget de fora só se vê com a aplicação a correr.',
  'TListSection': 'Agrupa linhas com separadores do iOS. Coloque um TListTile por linha e escolha lsCupertino em Style para usar o aspeto do iOS. Cada linha conserva o seu OnClick.',
  'TExpander': 'Um painel recolhível: o cabeçalho com o Caption abre e fecha o conteúdo (por ex. "Mais opções").',
  'TSegmentedButton':
      'Enquanto cabem na largura do componente, os segmentos têm todos a largura do maior. Quando não cabem, '
      'cada um fica com a largura do seu texto e só os mais compridos encolhem: o texto deles passa para duas '
      'linhas e, no limite, corta com reticências. Para dar mais espaço, aumenta o Width (ou o Height, para as '
      'duas linhas).',
  'TLinks':
      'Não se vê na app: põe um no formulário para o projeto levar a unidade de links (os pacotes url_launcher e '
      'share_plus e as `<queries>` do Android entram ao gravar). Em código, `openUrl` abre um endereço fora da app '
      '(navegador, telefone, email ou mapa) e `share` abre a folha de partilha do sistema. Os esquemas aceites estão '
      'em `Application.urlSchemes` (por omissão https, mailto, tel e geo; o http vai sem cifra e só serve para a rede '
      'local); os que correm código ou abrem ficheiros (javascript, file, data, intent…) nunca abrem. Nada lança '
      'exceções: `openUrl` devolve false se o endereço não serve ou não abriu, e `share` devolve um TShareResult '
      '(srShared, srDismissed quando a folha é fechada sem escolher, srOpened quando a plataforma não diz o que '
      'aconteceu, srFailed quando não abriu). O openUrl só valida o esquema: se o endereço vem de fora, confere '
      'também o anfitrião. Partilha só texto que o utilizador possa ver.',
  'TColorDialog':
      'Abre-se em código com `execute()`, que devolve true se o utilizador escolheu uma cor (fica em **Color**) e '
      'false se cancelou. A caixa tem amostras, três deslizantes (R, G, B) e o valor em hexadecimal; abre na cor '
      'que estiver em Color. Vai no runtime principal: não acrescenta pacotes ao projeto.',
  'TWindowTitle':
      'Põe-se no formulário principal. Enquanto o formulário está aberto, o título da janela do Windows fica igual '
      'ao **Caption** dele: muda quando o código muda o Caption e quando a língua muda (com CaptionKey). Com '
      '**Title** preenchido, fica esse texto. Se abrir outro formulário que também tenha um TWindowTitle, manda '
      'esse até fechar. Na web muda o título do separador do navegador; no Android, o nome na lista de aplicações '
      'recentes; no macOS e no Linux não faz nada. No Windows procura a janela criada pelo `flutter create` '
      '(classe FLUTTER_RUNNER_WIN32_WINDOW); num projeto com um runner próprio, pode não a encontrar.',
  'TPopupMenu':
      'Os itens fazem-se no editor de menus (duplo clique no ícone), como no TMainMenu. Depois escolhe-se o menu '
      'na propriedade **PopupMenu** de cada controlo que o deve abrir: clique direito do rato no computador, toque '
      'longo no telemóvel. Um item com subitens abre-os no mesmo sítio. Os atalhos (ShortCut) dos itens valem no '
      'formulário todo. As caixas de texto (TEdit, TMemo) ficam com o menu do sistema (copiar, colar).',
};

const _keywords = <String, String>{
  'TChart': 'barras empilhadas, barras agrupadas, séries, lacunas, valores em falta, dicas, TooltipFormat, TooltipValueFormat',
  'TStatusBar': 'barra estado rodape paineis mensagem',
  'TLabel': 'texto, rótulo, etiqueta, Text, título',
  'TButton': 'botão, ElevatedButton, FilledButton, clicar, tocar',
  'TMaskEdit': 'entrada mascara codigo postal telefone formato',
  'TEdit': 'caixa de texto, campo, input, TextField, entrada, escrever, senha, password, teclado',
  'TMemo': 'texto longo, várias linhas, multilinha, TextField multiline, notas',
  'TCheckGroup': 'caixas lista escolhas multiplas opcoes',
  'TCheckBox': 'caixa de seleção, checkbox, visto, marcar',
  'TListTile': 'linha de lista, ListTile, CheckboxListTile, SwitchListTile, RadioListTile, definições, rádio',
  'TComboBox': 'lista pendente, dropdown, DropdownButton, escolher',
  'TListBox': 'lista simples, itens, escolher da lista',
  'TRadioGroup': 'opções, rádio, escolha única, Radio',
  'TSplitter': 'divisor separador paineis arrastar largura altura',
  'TPanel': 'painel, caixa, cartão, Container, Card, fundo',
  'TAnimatedPanel': 'painel animado, transição, AnimatedContainer, AnimatedOpacity, AnimatedSwitcher',
  'TGroupBox': 'grupo, moldura, caixa com título',
  'TPaintBox': 'desenho tela pintar grafico canvas pincel',
  'TImage': 'imagem, foto, Image.network, Image.asset, logótipo, avatar, CircleAvatar, zoom, InteractiveViewer',
  'TListView': 'lista de dados, ListView, ListTile, itens, reordenar, deslizar, Dismissible',
  'TStepper': 'passos assistente etapas avancar voltar',
  'TPageControl': 'separadores, abas, tabs, TabBar, páginas',
  'THeaderControl': 'cabecalho colunas seccoes arrastar larguras',
  'TStringGrid': 'grelha, tabela, células, Cells, folha',
  'TSwitch': 'interruptor, ligar/desligar, Switch, toggle',
  'TRating': 'estrelas avaliacao classificacao nota',
  'TTrackBar': 'deslizante, Slider, valor, volume, intervalo, RangeSlider',
  'TProgressBar': 'progresso, carregar, aguarde, LinearProgressIndicator, CircularProgressIndicator, indeterminado',
  'TActionList': 'acoes atalhos teclado comandos',
  'TTimer': 'temporizador, intervalo, Timer, repetir, relógio',
  'TPageScroller': 'faixa controlos setas deslocar rolar paginar horizontal vertical',
  'TScrollBox': 'deslizar, scroll, SingleChildScrollView, ListView, ecrã de telemóvel, puxar para atualizar',
  'TScrollHeader': 'cabeçalho, recolher, SliverAppBar, CustomScrollView, sliver, pinned, floating, snap',
  'TScrollSection': 'secção, sliver, SliverList, SliverToBoxAdapter, CustomScrollView, lista preguiçosa',
  'TToolBar': 'barra ferramentas botoes comandos horizontal vertical',
  'TFlowPanel': 'coluna, linha, Column, Row, Wrap, layout, responsivo, rodapé, persistentFooterButtons, OverflowBar',
  'TLayerPanel': 'camadas, Stack, Positioned, Align, sobrepor, por cima, selo, emblema, imagem de fundo',
  'TLayoutBox': 'LayoutBuilder, ponto de quebra, responsivo, largura, constraints, maxWidth, largo e estreito',
  'TGridPanel': 'grelha responsiva, GridView, colunas, cartões',
  'TNavigationRail': 'faixa lateral, NavigationRail, destinos, indicador de seleção',
  'TNavigationBar': 'barra de navegação, NavigationBar, BottomNavigationBar, separadores em baixo, destinos',
  'TFormHost': 'formulário dentro de formulário, concha, shell, IndexedStack',
  'TWidgetHost': 'widget Flutter, código Flutter, builder, exceção, integrar',
  'TListSection': 'secção de lista, iOS, CupertinoListSection, insetGrouped, TListTile',
  'TExpander': 'recolhível, expandir, ExpansionTile, acordeão, TCategoryPanel, mais opções',
  'TChip': 'pílula, etiqueta, filtro, Chip, FilterChip',
  'TSegmentedButton': 'botões segmentados, SegmentedButton, escolha, tema',
  'TCalendar': 'calendario data mes dia ano',
  'TDateEdit': 'data, calendário, showDatePicker, dia, intervalo de datas, showDateRangePicker',
  'TTimeEdit': 'hora, relógio, showTimePicker',
  'TAudioPlayer': 'som, áudio, música, podcast, just_audio, tocar',
  'TOpenDialog': 'abrir ficheiro, escolher ficheiro, file_picker, upload, anexar',
  'TLinks': 'abrir link, abrir endereço, url, navegador, partilhar, compartilhar, share, telefone, email, mapa, url_launcher, share_plus',
  'TColorDialog': 'escolher cor, paleta, seletor de cor, color picker, hexadecimal, RGB',
  'TWindowTitle': 'título da janela, barra de título, Windows, SetWindowText, separador do navegador, língua',
  'TAudioRecorder': 'gravar, microfone, gravação, record, voz',
  'TBlocksView': 'conteúdo rico, blocos, artigo, parágrafos, JSON',
  'TIcon': 'ícone, Icon, Material Icons',
  'TIconButton': 'botão de ícone, IconButton',
  'TMainMenu': 'menu, barra de menus, MenuBar, atalhos',
  'TPopupMenu': 'menu de contexto, clique direito, botão direito, toque longo, showMenu, PopupMenuButton',
  'TForm': 'formulário, ecrã, página, janela, abrir, fechar, show, close, OnCreate, Scaffold',
  'Application': 'aplicação, tema, modo escuro, língua, tradução, rotas, terminar',
  'TStrings': 'lista de texto, TStringList, Items, Lines, add',
  'TAssets': 'ficheiros da app, assets, texto, bytes, json, áudio, fontes, adicionar ficheiro à app',
};

const _notes = <String, String>{
  'text': 'O texto (ler e mudar).',
  'clear': 'Apaga o conteúdo.',
  'selectAll': 'Seleciona todo o texto.',
  'controller': 'O TextEditingController do Flutter por baixo (para usos avançados).',
  'click': 'Faz o mesmo que tocar no componente (corre o OnClick).',
  'show': 'Mostra o componente (visible = true). Num TForm: abre o formulário por cima do atual.',
  'hide': 'Esconde o componente (visible = false).',
  'setBounds': 'Muda posição e tamanho de uma vez.',
  'name': 'O nome dado no inspetor.',
  'tag': 'Valor livre para guardares o que quiseres (como o Tag do Delphi).',
  'parent': 'O contentor onde está.',
  'className': 'O nome da classe (TButton…).',
  'TTreeView.nodes': 'Os nós de topo (só de leitura). Cada TTreeNode tem text, data, expanded, checked, parent, children (só de leitura), level, addChild(texto), add(nó), remove(nó).',
  'TTreeView.visibleNodes': 'Os nós que se veem, pela ordem do ecrã (os filhos de um nó fechado não entram).',
  'TTreeView.selectedNode': 'O nó selecionado (null = nenhum).',
  'TTreeView.selectedPath': 'A cadeia de textos até ao nó selecionado, como «Frutas/Maçãs» (vazio sem seleção).',
  'TTreeView.checkedNodes': 'Os nós com a caixa marcada.',
  'TTreeView.node': 'O nó do último evento (dentro do OnExpanded, OnCollapsed, OnNodeClick e OnCheck).',
  'TTreeView.addNode': 'Acrescenta um nó de topo e devolve-o. Os filhos acrescentam-se com node.addChild(texto). Mudar o Items refaz a árvore e perde os nós acrescentados em código.',
  'TTreeView.removeNode': 'Tira um nó de topo (e a seleção, se estava nele).',
  'TTreeView.findNode': 'Procura o primeiro nó com este texto (sem diferença de maiúsculas); null se não há.',
  'TTreeView.select': 'Seleciona o nó (abre os pais para ele se ver) e corre o OnChange; null limpa a seleção.',
  'TTreeView.toggle': 'Abre o nó se está fechado e fecha-o se está aberto (um nó sem filhos não muda).',
  'TTreeView.setChecked': 'Marca ou desmarca o nó e os filhos todos; os pais ficam marcados só se os filhos estão todos.',
  'TTreeView.expandAll': 'Abre todos os nós.',
  'TTreeView.collapseAll': 'Fecha todos os nós.',
  'TTreeView.nodesChanged': 'Avisa a árvore de que os nós mudaram em código (depois de mexer nos filhos de um nó).',
  'TTreeView.itemsProblems': 'Os avisos do último texto lido do Items (nós ou níveis a mais).',
  'TDialog.showModal': 'Abre a caixa e espera que feche; devolve o índice do botão em que se tocou (null se se fechou sem escolher).',
  'TDialog.show': 'Abre a caixa sem esperar pelo resultado.',
  'TDialog.hide': 'Fecha a caixa aberta (o par do show).',
  'TDialog.close': 'Fecha a caixa com este resultado (o índice do botão; null = sem escolher). Só fecha esta caixa, e uma vez.',
  'TDialog.isOpen': 'Se a caixa está aberta.',
  'TDialog.buttonIndex': 'O botão em que se tocou (dentro do OnButtonClick).',
  'TDialog.result': 'Como a caixa fechou (dentro do OnClose): o índice do botão, ou null.',
  'TBottomSheet.showModal': 'Abre a folha e espera que feche; devolve o que se passou ao close (null se se dispensou).',
  'TBottomSheet.show': 'Abre a folha sem esperar pelo resultado.',
  'TBottomSheet.hide': 'Fecha a folha aberta (o par do show).',
  'TBottomSheet.close': 'Fecha a folha com este resultado (qualquer valor). Só fecha esta folha, e uma vez.',
  'TBottomSheet.isOpen': 'Se a folha está aberta.',
  'TBottomSheet.result': 'O que se passou ao close (dentro do OnClose).',
  'TForm.show': 'Abre o formulário por cima do atual (o Voltar do telemóvel fecha-o).',
  'TForm.showModal': 'Abre e espera que feche; devolve o valor passado ao close(valor).',
  'TForm.close': 'Fecha o formulário (passa pelo OnCloseQuery, se existir). Num TFormHost não faz nada.',
  'TForm.replaceWith': 'Troca este formulário por outro (o Voltar não regressa a este). Bom depois de um login.',
  'TForm.findComponent': 'Procura um componente pelo nome.',
  'TForm.canClose': 'No OnCloseQuery, põe false para impedir o fecho.',
  'TForm.modalResult': 'O valor passado ao close().',
  'TForm.context': 'O BuildContext do Flutter, para chamar APIs do Flutter (Navigator, Theme…).',
  'TForm.mounted': 'Se o formulário ainda está no ecrã (verifica depois de um await).',
  'TForm.widget': 'O formulário como widget Flutter, para o mostrar numa app Flutter normal.',
  'add': 'Acrescenta e devolve a posição.',
  'TAssets.text': 'O texto (utf-8) de um ficheiro da lista da app, até 5 MB. Utf-8 inválido dá FormatException.',
  'TAssets.bytes':
      'Os bytes de um ficheiro da lista da app: até 25 MB em áudio e fontes (ttf, otf, mp3, wav, ogg, m4a), 5 MB nos restantes.',
  'TAssets.isDeclared': 'Diz se a chave é um ficheiro da lista da app. A chave tem a forma `assets/pasta/ficheiro`, com a pasta audio, data, fonts ou docs, até 3 níveis.',
  'TAssets.declare': 'Troca a lista de ficheiros; o arranque gerado chama-o com a lista do projeto. Quem o chama no próprio código alarga a lista por sua conta e risco.',
  'insert': 'Insere numa posição.',
  'postAndMove': 'Grava a edição em curso e só depois vai ao registo (a contar de 0); devolve false, e fica onde está, se a gravação falhou. O moveTo, com uma edição em curso, cancela-a.',
  'delete': 'Apaga a linha dessa posição.',
  'indexOf': 'Posição do texto, ou -1.',
  'count': 'Número de linhas.',
  'assign': 'Substitui todas as linhas pelas de outra lista.',
  'beginUpdate': 'Junta várias mudanças num só redesenho (fecha com endUpdate).',
  'showMessage': 'Mostra uma mensagem com OK e espera que a fechem.',
  'showSnackBar': 'Mensagem curta em baixo, que desaparece sozinha (com um botão opcional, ex. Desfazer).',
  'confirmDlg':
      'Pergunta Sim/Não com título; `destructive: true` pinta o botão de vermelho. Devolve true se confirmar.',
  'messageDlg': 'Pergunta com OK/Cancelar; devolve true com OK.',
  'inputBox': 'Pede um texto ao utilizador; devolve o texto (ou o valor inicial, se cancelar).',
  'pickDlg':
      'Pede uma escolha numa lista: um toque escolhe e fecha. Devolve o item, ou null se cancelar (botão, Esc ou tocar fora). `label` dá o texto de cada linha, `selected` fica com visto e `search` liga a pesquisa (por omissão, com mais de 12 itens).',
  'showLicenses':
      'Abre a página de licenças da aplicação (Flutter, Dart, pacotes e o runtime do DartRAD); `name`, `version` e `legalese` são opcionais (o nome é o da aplicação).',
  'now': 'A data e hora atuais.',
  'timeToStr': 'A hora como texto (HH:MM:SS).',
  'dateToStr': 'A data como texto (DD/MM/AAAA).',
  'formatDateTime':
      'A data segundo um padrão (o FormatDateTime do Delphi): `d`, `MM`, `MMM` (mês curto), `MMMM` (por extenso), `E`, `EEEE` (dia da semana), `y`, `yy`, `HH`, `mm`, `ss`; texto entre plicas sai tal e qual. Os nomes prontos são `TDateFormats.long` («8 de novembro de 2026»), `TDateFormats.weekday` («Quarta-feira, 9 de dezembro») e `TDateFormats.short` («8 NOV»); sem padrão, a data por extenso. A língua é a da aplicação (Application.locale: pt, en, es, fr; sem língua escolhida, português) ou a dada como `Locale(\'en\')`.',
  'intToStr': 'Número inteiro para texto.',
  'strToInt': 'Texto para número inteiro (erro se não for número).',
  'strToIntDef': 'Texto para número inteiro, ou o valor padrão se não for número.',
  'floatToStr': 'Número decimal para texto.',
  'strToFloat': 'Texto para número decimal (aceita vírgula).',
  'strToFloatDef': 'Texto para número decimal, ou o valor padrão.',
  'terminate': 'Fecha a aplicação.',
  'refresh': 'Volta a desenhar a aplicação inteira.',
  'TItemList.refresh': 'Refaz os itens à vista (corre de novo o modelo e o onItem): para quando os dados do '
      'código mudam sem o itemCount mudar. Com um DataSource não é preciso.',
  'TItemGrid.refresh': 'Refaz as células à vista (corre de novo o modelo e o onItem): para quando os dados do '
      'código mudam sem o itemCount mudar. Com um DataSource não é preciso.',
  'openRoute': 'Abre uma ligação interna: com um onRoute, é ele que decide; sem ele, abre o formulário da rota '
      'do mapa de rotas (routes) que casar. Devolve se alguém tratou o caminho.',
  'routes': 'O mapa de rotas do projeto (o rotas.json, ligado no main gerado): que formulário abre cada caminho, '
      'como "/livros/:id". Conta quando a app não tem um onRoute seu.',
  'TForm.routeParams': 'Os parâmetros da rota que abriu o formulário (os :nome do caminho e os da query, como '
      "routeParams['id']). Vazio se não abriu por uma rota.",
};

const _seeAlso = <String, String>{
  'TScrollBox': '[TFlowPanel](TFlowPanel.md), [TGridPanel](TGridPanel.md) e o capítulo "Layout que flui" do manual.',
  'TFlowPanel': '[TScrollBox](TScrollBox.md), [TGridPanel](TGridPanel.md).',
  'TNavigationRail': '[TNavigationBar](TNavigationBar.md) e [TFormHost](TFormHost.md).',
  'TNavigationBar': '[TFormHost](TFormHost.md) e o capítulo "Navegação" do manual.',
  'TFormHost': '[TNavigationBar](TNavigationBar.md).',
  'TForm': '[Application](Application.md), [Rotinas globais](rotinas.md).',
  'TEdit': '[TMemo](TMemo.md), [TDateEdit](TDateEdit.md).',
  'TListView': '[TBlocksView](TBlocksView.md), [TStringGrid](TStringGrid.md).',
  'TListSection': '[TListTile](TListTile.md), [TScrollBox](TScrollBox.md).',
  'TDBImage': '[TImage](TImage.md), [TDataSource](TDataSource.md).',
  'TDBRadioGroup': '[TRadioGroup](TRadioGroup.md), [TDataSource](TDataSource.md).',
  'TDBDateEdit': '[TDateEdit](TDateEdit.md), [TDataSource](TDataSource.md).',
  'TListTile': '[TListView](TListView.md), [TCheckBox](TCheckBox.md), [TSwitch](TSwitch.md).',
};

const _examples = <String, String>{
  'TStatusBar': r'''
statusBar1.panels.assign(['Pronto', 'Linha 1']);
statusBar1.panels[1] = 'Linha 2';''',
  'TLabel': r'''
void formCreate(TComponent sender) {
  label1.caption = 'Olá, ${Application.title}!';
  label1.fontSize = 20;
  label1.fontBold = true;
  label1.fontColor = clPrimary;
}''',
  'TRating': r'''
rating1.starCount = 5;
rating1.value = 4;
rating1.readOnly = true;''',
  'TButton': r'''
void button1Click(TComponent sender) {
  button1.enabled = false;           // evita dois toques
  label1.caption = 'Obrigado, ${edit1.text}!';
  button1.enabled = true;
}''',
  'TMaskEdit': r'''
maskEdit1.labelText = 'Código postal';
maskEdit1.editMask = '0000-000';''',
  'TEdit': r'''
void btnEntrarClick(TComponent sender) {
  if (!editEmail.text.contains('@')) {
    editEmail.errorText = 'Escreve um email válido';
    return;
  }
  editEmail.errorText = '';
  showMessage('Bem-vindo, ${editEmail.text}');
}''',
  'TSplitter': r'''
splitter1.minSize = 80;
splitter1.maxSize = 300;
splitter1.onMoved = (_) => label1.caption = panel1.width.toString();''',
  'TMemo': r'''
void btnGuardarClick(TComponent sender) {
  memo1.lines.add('Linha nova às ${timeToStr(now())}');
  final todas = memo1.text;          // o texto inteiro
  showSnackBar('${memo1.lines.count} linhas');
}''',
  'TCheckGroup': r'''
checkGroup1.caption = 'Contactos';
checkGroup1.items.assign(['Email', 'SMS', 'Telefone']);
checkGroup1.columns = 2;
checkGroup1.checkedIndices = '0,2';''',
  'TCheckBox': r'''
void checkBox1Click(TComponent sender) {
  btnContinuar.enabled = checkBox1.checked;
}''',
  'TToolBar': r'''
toolBar1.gap = 4;
toolBar1.add(TButton()..caption = 'Abrir');
toolBar1.add(TButton()..caption = 'Gravar');''',
  'TDBImage': r'''
dbImage1
  ..dataSource = dataSource1
  ..dataField = 'foto'
  ..fit = TImageFit.ifCover;''',
  'TDBRadioGroup': r'''
dbRadioGroup1
  ..items.assign(['Aberto', 'Fechado'])
  ..values.assign(['1', '2'])
  ..dataSource = dataSource1
  ..dataField = 'estado';''',
  'TDBDateEdit': r'''
dbDateEdit1
  ..dataSource = dataSource1
  ..dataField = 'dia'
  ..allowClear = true;''',
  'TListTile': r'''
// tileEscuro: Control = tcSwitch, Caption = 'Modo escuro'
void tileEscuroChange(TComponent sender) {
  Application.themeMode = tileEscuro.checked ? TThemeMode.tmDark : TThemeMode.tmLight;
}

// tilePt e tileEn: Control = tcRadio, GroupName = 'lingua' (marcar um desmarca o outro)
void tileEnChange(TComponent sender) => Application.locale = const Locale('en');''',
  'TComboBox': r'''
void formCreate(TComponent sender) {
  comboBox1.items.assign(['Lisboa', 'Porto', 'Faro']);
  comboBox1.itemIndex = 0;
}

void comboBox1Change(TComponent sender) {
  label1.caption = 'Escolheste ${comboBox1.text}';
}''',
  'TListBox': r'''
void btnJuntarClick(TComponent sender) {
  if (edit1.text.isNotEmpty) listBox1.items.add(edit1.text);
  edit1.clear();
}''',
  'TRadioGroup': r'''
void radioGroup1Click(TComponent sender) {
  label1.caption = 'Opção: ${radioGroup1.text} (posição ${radioGroup1.itemIndex})';
}''',
  'TMenuItem': r'''
// No OnPopup do menu de contexto, antes de abrir o histórico.
mnuGuardar
  ..caption = 'Guardar'
  ..subtitle = 'Ver mais tarde'
  ..itemHeight = 48
  ..iconSize = 16
  ..iconGap = 6
  ..fontSize = 13;''',
  'TPopupMenu': r'''
// No inspetor: ListView1.PopupMenu = PopupMenu1. Antes de abrir, acerta os itens:
void popupMenu1Popup(TComponent sender) {
  mnuApagar.enabled = listView1.itemIndex >= 0;
}

void mnuApagarClick(TComponent sender) {
  showMessage('Apagar o item ${listView1.itemIndex}');
}

// Abrir em código, num ponto do ecrã:
void buttonMaisClick(TComponent sender) {
  popupMenu1.popup(200, 120);
}''',
  'TActionList': r'''
actionList1.items.assign(['Gravar=Ctrl+S', 'Fechar']);
actionList1.onExecute = (_) => label1.caption = actionList1.actionName;
actionList1.execute(0);''',
  'TTimer': r'''
void timer1Timer(TComponent sender) {
  labelHora.caption = timeToStr(now());   // Interval = 1000 → todos os segundos
}''',
  'TListView': r'''
void formCreate(TComponent sender) {
  listView1.items = [
    TListItem(title: 'Culto de domingo', subtitle: '10:30', icon: Icons.church, data: 1),
    TListItem(title: 'Estudo bíblico', subtitle: 'Quarta, 20:00', icon: Icons.menu_book, data: 2),
  ];
}

void listView1ItemClick(TComponent sender) {
  showMessage('Escolheste o item ${listView1.selectedItem?.data}');
}

void listView1SwipeLeft(TComponent sender) {
  // Retirar da lista da aplicação a linha que foi deslizada.
  listView1.items = [...listView1.items]..removeAt(listView1.itemIndex);
}''',
  'THeaderControl': r'''
headerControl1.sections.assign(['Nome', 'Cidade']);
headerControl1.onSectionResize = (_) {
  final i = headerControl1.itemIndex;
  label1.caption = headerControl1.widthOf(i).toString();
};''',
  'TStringGrid': r'''
void formCreate(TComponent sender) {
  stringGrid1.setCell(0, 0, 'Nome');
  stringGrid1.setCell(1, 0, 'Idade');
  stringGrid1.setCell(0, 1, 'Ana');
  stringGrid1.setCell(1, 1, '31');
}''',
  'TStepper': r'''
stepper1.items.assign(['Conta', 'Resumo']);
stepper1.itemIndex = 0;
stepper1.onFinish = (_) => label1.caption = 'Concluído';''',
  'TPageControl': r'''
void btnSeguinteClick(TComponent sender) {
  pageControl1.activePageIndex = 1;   // ou tabSheet2.activate();
}''',
  'TPageScroller': r'''
pageScroller1.direction = TFlowDirection.fdColumn;
pageScroller1.step = 80;''',
  'TScrollBox': r'''
// Puxar para atualizar: se o evento for async, o círculo fica até acabar.
Future<void> scrollBox1Refresh(TComponent sender) async {
  await carregarAvisos();
}''',
  'TNavigationRail': r'''
void formCreate(TComponent sender) {
  navigationRail1.leading = button1;
  navigationRail1.trailing = label1;
}

void navigationRail1Change(TComponent sender) {
  hostMain.form = navigationRail1.itemIndex == 0 ? TFormInicio() : TFormAgenda();
}''',
  'TNavigationBar': r'''
void navBar1Change(TComponent sender) {
  hostMain.form = switch (navBar1.itemIndex) {
    0 => TFormInicio(),
    1 => TFormAgenda(),
    _ => TFormDefinicoes(),
  };
}''',
  'TWidgetHost': r'''
// import 'package:flutter/material.dart'; no topo da unidade
void formCreate(TComponent sender) {
  widgetHost1.builder = (context) => const Center(child: FlutterLogo(size: 96));
  // Com componentes dentro do host: buildChild dá-os em coluna, buildChildren dá a lista.
  hostCartao.builder = (context) => Card(child: hostCartao.buildChild(context));
}''',
  'TListSection': r'''
listSection1
  ..insetGrouped = true
  ..header = 'Conta'
  ..footer = 'Toque para alterar os dados.';
listSection1.add(TListTile()
  ..style = TListTileStyle.lsCupertino
  ..caption = 'Perfil'
  ..chevron = true);''',
  'TExpander': r'''
void expander1Change(TComponent sender) {
  label1.caption = expander1.expanded ? 'Aberto' : 'Fechado';
}''',
  'TSwitch': r'''
void switchEscuroClick(TComponent sender) {
  Application.themeMode = switchEscuro.checked ? TThemeMode.tmDark : TThemeMode.tmLight;
}''',
  'TPaintBox': r'''
// import 'dart:ui';
void paintBox1Paint(TComponent sender) {
  final box = sender as TPaintBox;
  box.canvas!.drawCircle(box.paintSize.center(Offset.zero), 12, Paint());
}''',
  'TImage': r'''
void formCreate(TComponent sender) {
  image1.picture = 'https://picsum.photos/400/200';   // assets/… ou http…; espera e erro já desenhados
  image1.fit = TImageFit.ifCover;
}''',
  'TCalendar': r'''
calendar1.firstDate = '2026-01-01';
calendar1.lastDate = '2026-12-31';
calendar1.date = DateTime(2026, 4, 16);''',
  'TAnimatedPanel': r'''
void mostrarResumo() {
  animatedPanel1.width = 320;
  animatedPanel1.padding = 16;
  titulo1.visible = false;
  resumo1.visible = true;
}''',
  'TDateEdit': r'''
void dateEdit1Change(TComponent sender) {
  final d = dateEdit1.date;            // DateTime? (null = vazio)
  final fim = dateEdit1.range ? dateEdit1.endDate : null;
  label1.caption = d == null ? 'Sem data' : dateToStr(d);
  if (d != null && fim != null) label1.caption += ' – ${dateToStr(fim)}';
}''',
  'TColorDialog': r'''
Future<void> btnCorClick(TComponent sender) async {
  colorDialog1.color = panel1.color ?? clWhite;   // abre na cor atual
  if (await colorDialog1.execute()) {
    panel1.color = colorDialog1.color;
  }
}''',
  'TWindowTitle': r'''
// Basta pôr o componente no formulário principal. O título acompanha o Caption:
void listView1Change(TComponent sender) {
  caption = 'Clientes (${listView1.items.length})';   // a janela passa a dizer o mesmo
}''',
  'TLinks': r'''
Future<void> btnSiteClick(TComponent sender) async {
  if (!await links1.openUrl('https://exemplo.org/horarios')) {
    showSnackBar('Não foi possível abrir o endereço.');
  }
}

Future<void> btnPartilharClick(TComponent sender) async {
  final r = await links1.share('Culto de domingo às 10:30', subject: 'Igreja');
  if (!r.opened) showSnackBar('Não foi possível partilhar.');
}''',
  'TOpenDialog': r'''
Future<void> btnAnexarClick(TComponent sender) async {
  if (await openDialog1.execute()) {
    final bytes = await openDialog1.files.first.readBytes();
    showSnackBar('${openDialog1.files.first.name}: ${bytes.length} bytes');
  }
}''',
  'TAudioPlayer': r'''
void formCreate(TComponent sender) {
  audioPlayer1.url = 'https://exemplo.org/hino.mp3';
  audioPlayer1.title = 'Hino de entrada';
}''',
  'TForm': r'''
// Abrir outro formulário (import 'form2.dart'; é acrescentado sozinho ao gravar):
void btnAbrirClick(TComponent sender) {
  TForm2().show();
}

// Abrir e esperar pela resposta:
Future<void> btnEscolherClick(TComponent sender) async {
  final r = await TFormEscolha().showModal();   // no outro: close('azul');
  if (r != null) label1.caption = 'Escolheu $r';
}

// Perguntar antes de fechar (também no Voltar do telemóvel):
Future<void> formCloseQuery(TComponent sender) async {
  if (alterado) canClose = await confirmDlg('Sair sem guardar?', 'As alterações perdem-se.');
}''',
  'Application': r'''
// lib/app/arranque.dart (Projeto ▸ Opções do projeto ▸ Arranque: app/arranque.dart#arrancar)
Future<void> arrancar() async {
  Application.title = 'A minha app';
  Application.seedColor = const Color(0xFF6C217E);
  Application.themeMode = TThemeMode.tmSystem;
}''',
  'TStrings': r'''
listBox1.items.beginUpdate();
listBox1.items.clear();
for (final nome in ['Ana', 'Bruno', 'Carla']) {
  listBox1.items.add(nome);
}
listBox1.items.endUpdate();
final i = listBox1.items.indexOf('Bruno');   // 1''',
  'TAssets': r'''
Future<void> btnCarregarClick(TComponent sender) async {
  // Ficheiros da lista da app (Projeto ▸ Adicionar ficheiro à app)
  final texto = await TAssets.text('assets/data/horarios.json');
  final hino = await TAssets.bytes('assets/audio/hino.mp3');
  memo1.text = '${texto.length} caracteres, ${hino.length} bytes';
}''',
  'rotinas': r'''
Future<void> btnApagarClick(TComponent sender) async {
  final idade = strToIntDef(editIdade.text, 0);
  if (idade < 18) {
    await showMessage('Só para maiores de idade.');
    return;
  }
  if (await confirmDlg('Apagar o registo?', 'Não dá para desfazer.', confirm: 'Apagar', destructive: true)) {
    showSnackBar('Apagado às ${timeToStr(now())}');
  }
}''',
};

/// Pesquisa da paleta: os componentes (os que estão na paleta) cujo nome, dica ou
/// palavras-chave na língua [lang] contêm [query], sem contar maiúsculas nem acentos. Primeiro os
/// que começam pelo texto ("but" → TButton), depois os que o têm no nome, depois os outros.
List<CompMeta> paletteSearch(String query, {String lang = 'pt'}) {
  final q = _fold(query);
  if (q.isEmpty) return const [];
  final l = _Lang(lang);
  final ranked = <(int, int, CompMeta)>[];
  for (var i = 0; i < radComponents.length; i++) {
    final c = radComponents[i];
    if (c.page.isEmpty) continue;
    final type = _fold(c.type);
    final bare = type.startsWith('t') ? type.substring(1) : type;
    final int rank;
    if (bare.startsWith(q) || type.startsWith(q)) {
      rank = 0;
    } else if (type.contains(q)) {
      rank = 1;
    } else if (_fold('${paletteHint(c, lang: lang)} ${l.keywordsOf[c.type] ?? ''}').contains(q)) {
      rank = 2;
    } else {
      continue;
    }
    ranked.add((rank, i, c));
  }
  ranked.sort((a, b) => a.$1 != b.$1 ? a.$1.compareTo(b.$1) : a.$2.compareTo(b.$2));
  return [for (final r in ranked) r.$3];
}

const _accents = {
  'á': 'a', 'à': 'a', 'â': 'a', 'ã': 'a', 'ä': 'a', 'é': 'e', 'è': 'e', 'ê': 'e', 'ë': 'e', 'í': 'i', 'ì': 'i',
  'î': 'i', 'ï': 'i', 'ó': 'o', 'ò': 'o', 'ô': 'o', 'õ': 'o', 'ö': 'o', 'ú': 'u', 'ù': 'u', 'û': 'u', 'ü': 'u',
  'ç': 'c', 'ñ': 'n',
};

String _fold(String s) => s.trim().toLowerCase().split('').map((ch) => _accents[ch] ?? ch).join();
