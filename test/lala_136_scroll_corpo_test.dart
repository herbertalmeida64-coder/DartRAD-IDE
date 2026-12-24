// lala-1-3-6: o ScrollCorpo sem Align copiado do exemplo de pares não vai para dentro de outro TScrollBox.
// Os JSON são as respostas exatas do qwen3.5:9b-q4_K_M no banco do LaLa de 18/12/2026 (master c18643d9,
// «como o IDE», modo esquema), caso 2, repetições 1 e 0.
import 'package:analyzer/dart/analysis/utilities.dart';
import 'package:dartrad_studio/assistant/form_from_description.dart';
import 'package:flutter_test/flutter_test.dart';

// Caso 2, repetição 1: um só componente de topo, o ScrollCorpo sem Align.
const _umTopo = r'''
{
  "caption": "Entrar",
  "componentes": [
    {
      "tipo": "TScrollBox",
      "nome": "ScrollCorpo",
      "propriedades": [],
      "filhos": [
        {
          "tipo": "TEdit",
          "nome": "EditEmail",
          "propriedades": [
            {"nome": "TextHint", "valor": "email"},
            {"nome": "LabelText", "valor": "Email"}
          ],
          "filhos": []
        },
        {
          "tipo": "TEdit",
          "nome": "EditPassword",
          "propriedades": [
            {"nome": "TextHint", "valor": "password"},
            {"nome": "LabelText", "valor": "Senha"},
            {"nome": "Password", "valor": true}
          ],
          "filhos": []
        },
        {
          "tipo": "TButton",
          "nome": "BtnEntrar",
          "propriedades": [
            {"nome": "Caption", "valor": "Entrar"}
          ],
          "filhos": []
        }
      ]
    }
  ],
  "eventos": [
    {
      "componente": "BtnEntrar",
      "evento": "OnClick"
    },
    {
      "componente": "EditPassword",
      "evento": "OnChange"
    }
  ]
}''';

// Caso 2, repetição 0: o ScrollCorpo sem Align e um TLabel solto ao lado (dois componentes de topo).
const _doisTopos = r'''
{
  "caption": "Login",
  "componentes": [
    {
      "tipo": "TScrollBox",
      "nome": "ScrollCorpo",
      "propriedades": [],
      "filhos": [
        {
          "tipo": "TEdit",
          "nome": "EditEmail",
          "propriedades": [
            {"nome": "TextHint", "valor": "email"},
            {"nome": "LabelText", "valor": "Email"}
          ],
          "filhos": []
        },
        {
          "tipo": "TEdit",
          "nome": "EditSenha",
          "propriedades": [
            {"nome": "TextHint", "valor": "senha"},
            {"nome": "LabelText", "valor": "Senha"},
            {"nome": "Password", "valor": true}
          ],
          "filhos": []
        },
        {
          "tipo": "TButton",
          "nome": "BtnEntrar",
          "propriedades": [
            {"nome": "Caption", "valor": "Entrar"},
            {"nome": "Style", "valor": "bsFilled"}
          ],
          "filhos": []
        }
      ]
    },
    {
      "tipo": "TLabel",
      "nome": "LblConfirmacao",
      "propriedades": [
        {"nome": "Caption", "valor": ""},
        {"nome": "Visible", "valor": false}
      ],
      "filhos": []
    }
  ],
  "eventos": [
    {
      "componente": "BtnEntrar",
      "evento": "OnClick"
    },
    {
      "componente": "EditEmail",
      "evento": "OnChange"
    },
    {
      "componente": "EditSenha",
      "evento": "OnChange"
    }
  ]
}''';

void main() {
  test('um único contentor de topo sem Align enche o ecrã e não vai para outro TScrollBox', () {
    final r = parseFormSpec(_umTopo, formName: 'Form1');
    expect(r.warnings, isEmpty);
    final corpo = r.root.children.single;
    expect(corpo.name, 'ScrollCorpo');
    expect(corpo.type, 'TScrollBox');
    expect(corpo.props['Align'], 'alClient');
    expect([for (final c in corpo.children) c.name], ['EditEmail', 'EditPassword', 'BtnEntrar']);
    expect(r.root.descendants.where((c) => c.type == 'TScrollBox'), hasLength(1));
    expect(parseString(content: r.code, throwIfDiagnostics: false).errors, isEmpty);
  });

  test('vários componentes de topo sem Align continuam a ir para um TScrollBox novo, como antes', () {
    final r = parseFormSpec(_doisTopos, formName: 'Form1');
    final box = r.root.children.single;
    expect(box.type, 'TScrollBox');
    expect(box.props['Align'], 'alClient');
    expect([for (final c in box.children) c.name], ['ScrollCorpo', 'LblConfirmacao']);
    expect(r.root.find('ScrollCorpo')!.props.containsKey('Align'), isFalse);
    expect(r.warnings, contains('Nome "ScrollCorpo" inválido ou repetido: trocado.'));
  });

  test('o exemplo do pedido em pares traz o ScrollCorpo com Align alClient, como o de objeto', () {
    const comAlign = '"nome": "ScrollCorpo", "propriedades": [{"nome": "Align", "valor": "alClient"}]';
    expect(formSpecSystemPrompt(pares: true), contains(comAlign));
    expect(formSpecSystemPrompt(pares: true), isNot(contains('"nome": "ScrollCorpo", "propriedades": [],')));
    expect(formSpecSystemPrompt(), contains('"nome": "ScrollCorpo", "propriedades": {"Align": "alClient"}'));
  });
}
