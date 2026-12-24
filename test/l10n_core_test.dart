// Línguas fora de lib/ui: o que o núcleo escreve para o IDE (resumos dos cartões do
// fluxograma, nomes dos tipos, ajudas das propriedades, dicas da paleta) também tem inglês.
// O núcleo não depende do Flutter, por isso recebe a língua em `lang` em vez de usar tr().
import 'package:dartrad_studio/core/flow.dart';
import 'package:dartrad_studio/core/meta.dart';
import 'package:dartrad_studio/core/meta_hints_en.dart';
import 'package:dartrad_studio/core/prop_help.dart';
import 'package:dartrad_studio/core/prop_help_en.dart';
import 'package:flutter_test/flutter_test.dart';

final _portuguese = RegExp('[áàâãéêíóôõúçÁÀÂÃÉÊÍÓÔÕÚÇ]');

void main() {
  test('flowSummary: as palavras do resumo saem em inglês', () {
    final validate = FlowStep('validate', {'comp': 'editNome'});
    expect(flowSummary(validate), 'editNome: obrigatório');
    expect(flowSummary(validate, lang: 'en'), 'editNome: required');
    expect(flowSummary(FlowStep('validate', {'comp': 'e', 'rule': 'número'}), lang: 'en'), 'e: number');
    expect(flowSummary(FlowStep('validate', {'comp': 'e', 'rule': 'email'}), lang: 'en'), 'e: email');

    expect(flowSummary(FlowStep('form', {'form': 'Form2'})), 'Form2 (mostra)');
    expect(flowSummary(FlowStep('form', {'form': 'Form2'}), lang: 'en'), 'Form2 (shows)');
    expect(flowSummary(FlowStep('form', {'form': 'Form2', 'mode': 'replace'})), 'Form2 (substitui este)');
    expect(
      flowSummary(FlowStep('form', {'form': 'Form2', 'mode': 'replace'}), lang: 'en'),
      'Form2 (replaces this one)',
    );
    expect(flowSummary(FlowStep('form', {'form': 'Form2', 'mode': 'modal'}), lang: 'en'), 'Form2 (modal)');

    // Nenhuma ação deixa português no resumo em inglês (com os parâmetros por omissão).
    for (final a in flowActions.keys) {
      expect(flowSummary(FlowStep(a), lang: 'en'), isNot(matches(_portuguese)), reason: a);
    }
  });

  test('propTypeLabel e propDefaultLabel em inglês', () {
    PropDesc prop(String type, String key) => metaOf(type).prop(key)!;
    expect(propTypeLabel(prop('TButton', 'Caption')), 'texto');
    expect(propTypeLabel(prop('TButton', 'Caption'), lang: 'en'), 'text');
    expect(propTypeLabel(prop('TButton', 'Left'), lang: 'en'), 'integer');
    expect(propTypeLabel(prop('TButton', 'Anchors'), lang: 'en'), 'set');
    expect(propTypeLabel(prop('TLabel', 'Alignment'), lang: 'en'), 'TAlignment');
    expect(propDefaultLabel(prop('TMemo', 'Lines')), '(vazio)');
    expect(propDefaultLabel(prop('TMemo', 'Lines'), lang: 'en'), '(empty)');
    for (final m in [...radComponents, formMeta]) {
      for (final p in m.props) {
        expect(propTypeLabel(p, lang: 'en'), isNot(matches(_portuguese)), reason: '${m.type}.${p.key}');
        expect(propDefaultLabel(p, lang: 'en'), isNot(anyOf('(vazio)', '(nenhum)')), reason: '${m.type}.${p.key}');
      }
    }
  });

  test('todas as propriedades e todos os eventos têm ajuda em inglês', () {
    String? en(String type, String key) => propHelp(type, key, lang: 'en');
    for (final m in [formMeta, ...radComponents]) {
      for (final p in m.props.where((p) => !p.designOnly)) {
        expect(propHelpEn['${m.type}.${p.key}'] ?? propHelpEn[p.key], isNotNull, reason: '${m.type}.${p.key}');
        expect(en(m.type, p.key), isNot(propHelp(m.type, p.key)), reason: '${m.type}.${p.key}');
        if (p.group.isNotEmpty) expect(propHelpEn[p.group], isNotNull, reason: p.group);
      }
      for (final e in m.events) {
        expect(eventHelpEn['${m.type}.$e'] ?? eventHelpEn[e], isNotNull, reason: '${m.type}.$e');
        expect(eventHelp(m.type, e, lang: 'en'), isNot(eventHelp(m.type, e)), reason: '${m.type}.$e');
      }
    }
    for (final a in radAnchorNames) {
      expect(propHelpEn['Anchors.$a'], isNotNull);
    }
    // As mesmas entradas nas duas línguas, e nenhuma ficou em português.
    expect(propHelpEn.keys.toSet(), propHelpKeys.toSet());
    expect(eventHelpEn.keys.toSet(), eventHelpKeys.toSet());
    for (final e in [...propHelpEn.entries, ...eventHelpEn.entries]) {
      expect(e.value, isNot(matches(_portuguese)), reason: e.key);
      expect(e.value.trim(), isNotEmpty, reason: e.key);
    }
    expect(en('TForm', 'Caption'), contains('window'));
    expect(en('TPanel', 'Caption'), contains('panel'));
    expect(en('TButton', 'Name'), isNotNull);
    expect(propHelp('TForm', 'Caption'), contains('janela'), reason: 'por omissão continua em português');
  });

  test('todas as dicas da paleta têm inglês', () {
    for (final m in radComponents) {
      if (m.hint.isEmpty) continue;
      expect(paletteHintsEn[m.type], isNotNull, reason: m.type);
      expect(paletteHint(m, lang: 'en'), isNot(m.hint), reason: m.type);
      expect(paletteHint(m, lang: 'en'), isNot(matches(_portuguese)), reason: m.type);
      expect(paletteHint(m), m.hint);
    }
    expect(paletteHintsEn.keys.toSet(), {
      for (final m in radComponents)
        if (m.hint.isNotEmpty) m.type,
    });
  });
}
