// Projeto de exemplo ("Olá DartRAD"), criado pelo menu Ficheiro.
import 'model.dart';

CompModel sampleForm([String lang = 'pt']) => CompModel.fromJson(_naLingua({
      'type': 'TForm',
      'name': 'Form1',
      'props': {'Caption': 'Olá DartRAD', 'Width': 520, 'Height': 400},
      'events': {'OnCreate': 'formCreate'},
      'children': [
        {
          'type': 'TPanel',
          'name': 'PanelTopo',
          'props': {
            'Align': 'alTop',
            'Height': 56,
            'Width': 520,
            'Caption': 'Olá, DartRAD!',
            'Color': '#FF0B5CAD',
            'BevelOuter': 'bvNone',
            'Font.Size': 20,
            'Font.Color': 'clWhite',
            'Font.Bold': true,
          },
        },
        {
          'type': 'TLabel',
          'name': 'LabelNome',
          'props': {
            'Left': 16,
            'Top': 72,
            'Width': 200,
            'Height': 20,
            'Caption': 'Como te chamas?',
          },
        },
        {
          'type': 'TEdit',
          'name': 'EditNome',
          'props': {
            'Left': 16,
            'Top': 94,
            'Width': 300,
            'Height': 32,
            'TextHint': 'Escreve o teu nome',
            'Anchors': ['akLeft', 'akTop', 'akRight'],
          },
        },
        {
          'type': 'TButton',
          'name': 'BtnCumprimentar',
          'props': {
            'Left': 328,
            'Top': 94,
            'Width': 176,
            'Height': 32,
            'Caption': 'Cumprimentar',
            'Style': 'bsFilled',
            'Anchors': ['akTop', 'akRight'],
          },
          'events': {'OnClick': 'btnCumprimentarClick'},
        },
        {
          'type': 'TLabel',
          'name': 'LabelResposta',
          'props': {
            'Left': 16,
            'Top': 136,
            'Width': 488,
            'Height': 24,
            'Caption': '',
            'Font.Size': 16,
            'Font.Bold': true,
            'Font.Color': 'clNavy',
            'Anchors': ['akLeft', 'akTop', 'akRight'],
          },
        },
        {
          'type': 'TGroupBox',
          'name': 'GroupBox1',
          'props': {
            'Left': 16,
            'Top': 172,
            'Width': 488,
            'Height': 84,
            'Caption': 'Volume: 30%',
            'Anchors': ['akLeft', 'akTop', 'akRight'],
          },
          'children': [
            {
              'type': 'TTrackBar',
              'name': 'TrackBar1',
              'props': {
                'Left': 8,
                'Top': 28,
                'Width': 330,
                'Height': 40,
                'Max': 100,
                'Position': 30,
                'Anchors': ['akLeft', 'akTop', 'akRight'],
              },
              'events': {'OnChange': 'trackBar1Change'},
            },
            {
              'type': 'TProgressBar',
              'name': 'ProgressBar1',
              'props': {
                'Left': 352,
                'Top': 40,
                'Width': 120,
                'Height': 16,
                'Position': 30,
                'Anchors': ['akTop', 'akRight'],
              },
            },
          ],
        },
        {
          'type': 'TListBox',
          'name': 'ListBoxHistorico',
          'props': {
            'Left': 16,
            'Top': 268,
            'Width': 300,
            'Height': 96,
            'Anchors': ['akLeft', 'akTop', 'akRight', 'akBottom'],
          },
          'events': {'OnClick': 'listBoxHistoricoClick'},
        },
        {
          'type': 'TCheckBox',
          'name': 'ChkMaiusculas',
          'props': {
            'Left': 328,
            'Top': 268,
            'Width': 176,
            'Height': 24,
            'Caption': 'Em maiúsculas',
            'Anchors': ['akTop', 'akRight'],
          },
        },
        {
          'type': 'TButton',
          'name': 'BtnLimpar',
          'props': {
            'Left': 328,
            'Top': 300,
            'Width': 176,
            'Height': 32,
            'Caption': 'Limpar histórico',
            'Style': 'bsOutlined',
            'Anchors': ['akTop', 'akRight'],
          },
          'events': {'OnClick': 'btnLimparClick'},
        },
        {
          'type': 'TLabel',
          'name': 'LabelRelogio',
          'props': {
            'Align': 'alBottom',
            'Height': 28,
            'Width': 520,
            'Caption': '00:00:00',
            'Alignment': 'taRightJustify',
            'Layout': 'tlCenter',
            'Font.Color': 'clGray',
          },
        },
        {
          'type': 'TMainMenu',
          'name': 'MainMenu1',
          'props': {'Left': 432, 'Top': 58},
          'children': [
            {
              'type': 'TMenuItem',
              'name': 'MnuFicheiro',
              'props': {'Caption': '&Ficheiro'},
              'children': [
                {
                  'type': 'TMenuItem',
                  'name': 'MnuLimpar',
                  'props': {'Caption': '&Limpar histórico', 'ShortCut': 'Ctrl+L'},
                  'events': {'OnClick': 'btnLimparClick'},
                },
                {'type': 'TMenuItem', 'name': 'N1', 'props': {'Caption': '-'}},
                {
                  'type': 'TMenuItem',
                  'name': 'MnuSair',
                  'props': {'Caption': '&Sair', 'ShortCut': 'Ctrl+Q'},
                  'events': {'OnClick': 'mnuSairClick'},
                },
              ],
            },
            {
              'type': 'TMenuItem',
              'name': 'MnuAjuda',
              'props': {'Caption': '&Ajuda'},
              'children': [
                {
                  'type': 'TMenuItem',
                  'name': 'MnuSobre',
                  'props': {'Caption': '&Sobre…', 'ShortCut': 'F1'},
                  'events': {'OnClick': 'mnuSobreClick'},
                },
              ],
            },
          ],
        },
        {
          'type': 'TTimer',
          'name': 'Timer1',
          'props': {'Left': 472, 'Top': 58},
          'events': {'OnTimer': 'timer1Timer'},
        },
      ],
    }, lang));

const sampleCode = r'''// Unidade do formulário Form1.
// O desenho está em form1.rform e o código gerado em form1.g.dart.
// Escreve aqui os procedimentos de evento: duplo clique num componente no
// designer cria o método e traz-te para aqui.
// ignore_for_file: unused_import

import 'package:flutter/material.dart';
import '../rad/dartrad.dart';
import 'form1.g.dart';

class TForm1 extends TForm1Base {
  int contador = 0;

  void formCreate(TComponent sender) {
    labelResposta.caption = 'Escreve um nome e carrega em Cumprimentar.';
    labelRelogio.caption = timeToStr(now());
  }

  void btnCumprimentarClick(TComponent sender) {
    var nome = editNome.text.trim();
    if (nome.isEmpty) {
      showMessage('Escreve primeiro o teu nome.');
      return;
    }
    if (chkMaiusculas.checked) nome = nome.toUpperCase();
    contador++;
    labelResposta.caption = 'Olá, $nome! (cumprimento n.º $contador)';
    listBoxHistorico.items.add('${timeToStr(now())}  $nome');
  }

  void btnLimparClick(TComponent sender) {
    listBoxHistorico.items.clear();
    labelResposta.caption = '';
  }

  void listBoxHistoricoClick(TComponent sender) {
    final i = listBoxHistorico.itemIndex;
    if (i >= 0) editNome.text = listBoxHistorico.items[i].split('  ').last;
  }

  void trackBar1Change(TComponent sender) {
    progressBar1.position = trackBar1.position;
    groupBox1.caption = 'Volume: ${trackBar1.position.round()}%';
  }

  void timer1Timer(TComponent sender) {
    labelRelogio.caption = '${timeToStr(now())}  ';
  }

  void mnuSairClick(TComponent sender) {
    Application.terminate();
  }

  void mnuSobreClick(TComponent sender) {
    showMessage('Feito com o DartRAD IDE: formulários ao estilo Delphi em Flutter.');
  }
}
''';

/// Formulário com todos os componentes (para ver os dois estilos).
CompModel galleryForm([String lang = 'pt']) => CompModel.fromJson(_naLingua({
      'type': 'TForm',
      'name': 'Form1',
      'props': {'Caption': 'Galeria DartRAD', 'Width': 600, 'Height': 440},
      'children': [
        {
          'type': 'TPanel',
          'name': 'PanelTopo',
          'props': {'Align': 'alTop', 'Height': 40, 'Width': 600, 'Caption': 'Galeria de componentes', 'Font.Bold': true},
        },
        {'type': 'TLabel', 'name': 'Label1', 'props': {'Left': 16, 'Top': 58, 'Width': 56, 'Height': 20, 'Caption': 'Nome:'}},
        {'type': 'TEdit', 'name': 'Edit1', 'props': {'Left': 72, 'Top': 52, 'Width': 208, 'Height': 28, 'Text': 'Ana Silva'}},
        {'type': 'TButton', 'name': 'BtnGravar', 'props': {'Left': 296, 'Top': 52, 'Width': 90, 'Height': 28, 'Caption': 'Gravar', 'Style': 'bsFilled'}},
        {'type': 'TButton', 'name': 'BtnCancelar', 'props': {'Left': 396, 'Top': 52, 'Width': 90, 'Height': 28, 'Caption': 'Cancelar'}},
        {'type': 'TCheckBox', 'name': 'CheckBox1', 'props': {'Left': 16, 'Top': 92, 'Width': 120, 'Height': 24, 'Caption': 'Ativo', 'Checked': true}},
        {'type': 'TSwitch', 'name': 'Switch1', 'props': {'Left': 136, 'Top': 90, 'Width': 170, 'Height': 28, 'Caption': 'Notificações', 'Checked': true}},
        {
          'type': 'TComboBox',
          'name': 'ComboBox1',
          'props': {'Left': 320, 'Top': 90, 'Width': 166, 'Height': 28, 'Items': ['Lisboa', 'Porto', 'Faro'], 'ItemIndex': 0},
        },
        {
          'type': 'TRadioGroup',
          'name': 'RadioGroup1',
          'props': {'Left': 16, 'Top': 128, 'Width': 180, 'Height': 100, 'Caption': 'Tamanho', 'Items': ['Pequeno', 'Médio', 'Grande'], 'ItemIndex': 1},
        },
        {
          'type': 'TGroupBox',
          'name': 'GroupBox1',
          'props': {'Left': 208, 'Top': 128, 'Width': 376, 'Height': 100, 'Caption': 'Progresso'},
          'children': [
            {'type': 'TProgressBar', 'name': 'ProgressBar1', 'props': {'Left': 12, 'Top': 30, 'Width': 350, 'Height': 18, 'Position': 60}},
            {'type': 'TTrackBar', 'name': 'TrackBar1', 'props': {'Left': 12, 'Top': 56, 'Width': 350, 'Height': 34, 'Position': 6}},
          ],
        },
        {
          'type': 'TListBox',
          'name': 'ListBox1',
          'props': {'Left': 16, 'Top': 240, 'Width': 180, 'Height': 96, 'Items': ['Primeiro item', 'Segundo item', 'Terceiro item'], 'ItemIndex': 0},
        },
        {
          'type': 'TMemo',
          'name': 'Memo1',
          'props': {'Left': 16, 'Top': 348, 'Width': 180, 'Height': 76, 'Lines': ['Memo com', 'várias linhas']},
        },
        {
          'type': 'TPageControl',
          'name': 'PageControl1',
          'props': {'Left': 208, 'Top': 240, 'Width': 376, 'Height': 184},
          'children': [
            {
              'type': 'TTabSheet',
              'name': 'TabDados',
              'props': {'Caption': 'Dados'},
              'children': [
                {
                  'type': 'TStringGrid',
                  'name': 'StringGrid1',
                  'props': {
                    'Align': 'alClient',
                    'ColCount': 3,
                    'RowCount': 4,
                    'FixedCols': 0,
                    'DefaultColWidth': 118,
                    'Rows': ['Nome;Idade;Cidade', 'Ana;30;Lisboa', 'Rui;41;Porto', 'Eva;25;Faro'],
                  },
                },
              ],
            },
            {
              'type': 'TTabSheet',
              'name': 'TabNotas',
              'props': {'Caption': 'Notas'},
              'children': [
                {'type': 'TLabel', 'name': 'Label2', 'props': {'Left': 12, 'Top': 12, 'Width': 300, 'Height': 20, 'Caption': 'Segunda página'}},
              ],
            },
          ],
        },
      ],
    }, lang));

/// O código do exemplo na língua do IDE: só os textos e os comentários mudam; os nomes ficam.
String sampleCodeFor(String lang) {
  if (lang != 'en') return sampleCode;
  var code = sampleCode;
  for (final e in _codigoEn.entries) {
    code = code.replaceAll(e.key, e.value);
  }
  return code;
}

/// O desenho com os textos (Caption, Text, TextHint, Items, Lines) na língua [lang].
/// Só há inglês; noutra língua fica o português. Os nomes dos componentes não mudam.
Map<String, Object?> _naLingua(Map<String, Object?> json, String lang) {
  if (lang != 'en') return json;
  Object? traduz(Object? v) => switch (v) {
        String s => _textosEn[s] ?? s,
        List l => [for (final x in l) traduz(x)],
        _ => v,
      };
  Map<String, Object?> comp(Map<String, Object?> c) => {
        for (final e in c.entries)
          e.key: switch (e.key) {
            'props' => {
                for (final p in (e.value as Map<String, Object?>).entries)
                  p.key: const {'Caption', 'Text', 'TextHint', 'Items', 'Lines'}.contains(p.key)
                      ? traduz(p.value)
                      : p.value,
              },
            'children' => [for (final f in e.value as List) comp(f as Map<String, Object?>)],
            _ => e.value,
          },
      };
  return comp(json);
}

const _textosEn = <String, String>{
  'Olá DartRAD': 'Hello DartRAD',
  'Olá, DartRAD!': 'Hello, DartRAD!',
  'Como te chamas?': "What's your name?",
  'Escreve o teu nome': 'Type your name',
  'Cumprimentar': 'Greet',
  'Em maiúsculas': 'Uppercase',
  'Limpar histórico': 'Clear history',
  '&Ficheiro': '&File',
  '&Limpar histórico': '&Clear history',
  '&Sair': 'E&xit',
  '&Ajuda': '&Help',
  '&Sobre…': '&About…',
  'Galeria DartRAD': 'DartRAD gallery',
  'Galeria de componentes': 'Component gallery',
  'Nome:': 'Name:',
  'Gravar': 'Save',
  'Cancelar': 'Cancel',
  'Ativo': 'Active',
  'Notificações': 'Notifications',
  'Tamanho': 'Size',
  'Pequeno': 'Small',
  'Médio': 'Medium',
  'Grande': 'Large',
  'Progresso': 'Progress',
  'Primeiro item': 'First item',
  'Segundo item': 'Second item',
  'Terceiro item': 'Third item',
  'Memo com': 'Memo with',
  'várias linhas': 'several lines',
  'Dados': 'Data',
  'Notas': 'Notes',
  'Segunda página': 'Second page',
};

const _codigoEn = <String, String>{
  '// Unidade do formulário Form1.': '// Unit of form Form1.',
  '// O desenho está em form1.rform e o código gerado em form1.g.dart.':
      '// The design is in form1.rform and the generated code in form1.g.dart.',
  '// Escreve aqui os procedimentos de evento: duplo clique num componente no':
      '// Write the event procedures here: double-clicking a component in the',
  '// designer cria o método e traz-te para aqui.': '// designer creates the method and brings you here.',
  "'Escreve um nome e carrega em Cumprimentar.'": "'Type a name and click Greet.'",
  "'Escreve primeiro o teu nome.'": "'Type your name first.'",
  "'Olá, \$nome! (cumprimento n.º \$contador)'": "'Hello, \$nome! (greeting no. \$contador)'",
  "'Feito com o DartRAD IDE: formulários ao estilo Delphi em Flutter.'":
      "'Made with DartRAD IDE: Delphi-style forms in Flutter.'",
};
