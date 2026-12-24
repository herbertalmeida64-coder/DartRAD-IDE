// m5-ide-1-3-66b (ordem do Líder): o catálogo que se envia ao modelo tem de ser coerente com o validador. Os tipos
// NÃO VISUAIS que a seleção escolhe (TSupabaseStorage, do banco do LaLa, caso 9) têm de ir no catálogo e de ser aceites
// pelo validador; os menus (TMainMenu, TPopupMenu, caso 14) o validador recusa («Tipo "TMainMenu" não existe»,
// por desenho: os menus fazem-se no editor de menus), por isso não podem ir no catálogo nem ser escolhidos.
import 'dart:convert';

import 'package:dartrad_studio/assistant/form_from_description.dart';
import 'package:dartrad_studio/core/meta.dart';
import 'package:dartrad_studio/l10n/ide_l10n.dart' show ideLanguage;
import 'package:flutter_test/flutter_test.dart';

const _casos = {
  'caso 9 do banco do LaLa':
      'Enviar mensagem longa com título e botão Enviar. Ao clicar no botão, apresentar uma mensagem de confirmação.',
  'caso 14 do banco do LaLa': 'Vendas com gráfico de barras e categoria a escolher.',
  'nomeia o armazenamento': 'um ecrã que guarda a foto no supabasestorage',
  'nomeia o menu': 'um ecrã com o mainmenu e o popupmenu e um botão',
};

bool _hasLine(String prompt, String type) =>
    prompt.split('\n').any((l) => l.startsWith('$type:') || l.startsWith('$type ['));

void main() {
  for (final MapEntry(key: nome, value: descricao) in _casos.entries) {
    for (final local in [true, false]) {
      test('$nome (${local ? 'local' : 'nuvem'}): todo o tipo escolhido vai no catálogo e o validador aceita-o', () {
        final types = formSpecTypesFor(descricao, local: local);
        expect(types, isNotEmpty);
        for (final pares in [false, true]) {
          final prompt = formSpecSystemPrompt(pares: pares, types: types);
          for (final t in types) {
            expect(_hasLine(prompt, t), isTrue, reason: '$t falta no catálogo (pares: $pares)');
          }
        }
        for (final t in types) {
          final json = '{"componentes": [{"tipo": "$t", "nome": "Exemplo"}]}';
          final r = parseFormSpec(json, formName: 'Form1', sentTypes: types.toSet());
          expect(r.warnings.where((w) => w.contains('não existe no DartRAD')), isEmpty, reason: '$t foi escolhido e recusado');
          if (radMeta[t]!.nonVisual) {
            expect(r.root.descendants.map((c) => c.type), contains(t), reason: '$t (não visual) ficou de fora');
          }
        }
      });
    }
  }

  test('o TSupabaseStorage, não visual, é escolhido pelo nome e vai no catálogo', () {
    for (final local in [true, false]) {
      final types = formSpecTypesFor(_casos['nomeia o armazenamento']!, local: local);
      expect(types, contains('TSupabaseStorage'));
      expect(_hasLine(formSpecSystemPrompt(types: types), 'TSupabaseStorage'), isTrue);
    }
  });

  test('um menu pedido pelo modelo não desaparece em silêncio: a dica, em pt e en, uma só vez e sem pedir repetição', () {
    addTearDown(() => ideLanguage.value = 'pt');
    const json = '{"componentes": ['
        '{"tipo": "TMainMenu", "nome": "Menu", "filhos": [{"tipo": "TMenuItem", "nome": "Ficheiro"}, {"tipo": "TMenuItem", "nome": "Sair"}]},'
        '{"tipo": "TPopupMenu", "nome": "Contexto"},'
        '{"tipo": "TLabel", "nome": "Titulo"}]}';
    for (final (lang, dica) in [
      ('pt', 'O menu acrescenta-se no editor: largue um TMainMenu e faça duplo clique nele.'),
      ('en', 'Add the menu in the editor: drop a TMainMenu and double-click it.'),
    ]) {
      ideLanguage.value = lang;
      final r = parseFormSpec(json, formName: 'Form1');
      expect(r.warnings.where((w) => w == dica), hasLength(1), reason: lang);
      expect(r.warnings.where((w) => w.contains('TMenuItem') || w.contains('does not exist') || w.contains('não existe')), isEmpty, reason: lang);
      expect(r.errors, isEmpty, reason: '$lang: uma dica não é um erro que peça a repetição');
      expect(r.root.descendants.map((c) => c.type), contains('TLabel'), reason: lang);
    }
  });

  test('os menus não estão no catálogo nem no esquema: o validador recusa-os', () {
    final inteiro = formSpecCatalog();
    for (final t in ['TMainMenu', 'TPopupMenu', 'TMenuItem']) {
      expect(_hasLine(inteiro, t), isFalse, reason: t);
      expect(isMenuType(t) || t == 'TMenuItem', isTrue);
    }
    for (final local in [true, false]) {
      final types = formSpecTypesFor(_casos['nomeia o menu']!, local: local);
      expect(types.where(isMenuType), isEmpty);
    }
    expect(jsonEncode(formSpecSchema()), isNot(contains('TMainMenu')));
    expect(jsonEncode(formSpecSchema()), contains('TSupabaseStorage'));
  });
}
