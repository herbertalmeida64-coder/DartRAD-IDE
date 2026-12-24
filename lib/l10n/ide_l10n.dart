// Línguas do IDE (multilinguagem).
//
// Como funciona (pensado para ser simples de manter):
//  - O texto do IDE escreve-se em português, dentro de `tr('...')`. O português é a chave.
//  - Cada outra língua é um mapa português → tradução (lib/l10n/ide_en.dart para o inglês).
//    O que não estiver no mapa aparece em português (nunca fica um ecrã vazio).
//  - A língua escolhida está em `ideLanguage`; mudá-la redesenha o IDE inteiro.
//  - O teste test/l10n_test.dart procura todos os `tr('...')` do código e falha se faltar
//    alguma tradução, por isso não se esquece nenhuma.
//
// Para acrescentar uma língua: um ficheiro ide_<código>.dart com o mapa, uma entrada em
// `ideLanguages` e outra em `_tables`. Texto com valores: `trf('Versão {0}', [v])`.
import 'dart:io' show Platform;

import 'package:flutter/foundation.dart';

import 'ide_en.dart';
import 'ide_en_linhas_core.dart';
import 'marcas.dart';

/// Línguas disponíveis: código → nome na própria língua.
const ideLanguages = {'pt': 'Português', 'en': 'English'};

const _tables = <String, Map<String, String>>{'en': ideStringsEn};

/// A língua em uso ('pt', 'en'…). Mudar redesenha o IDE.
final ideLanguage = ValueNotifier<String>('pt');

/// A língua para uma definição ('system' segue a do Windows; o que não conhecer fica em inglês,
/// exceto o português).
String resolveIdeLanguage(String setting, {String? systemLocale}) {
  if (ideLanguages.containsKey(setting)) return setting;
  final sys = (systemLocale ?? Platform.localeName).toLowerCase();
  for (final code in ideLanguages.keys) {
    if (sys.startsWith(code)) return code;
  }
  return 'en';
}

/// O texto [pt] na língua do IDE.
String tr(String pt) {
  final lang = ideLanguage.value;
  if (lang == 'pt') return pt;
  return _tables[lang]?[pt] ?? pt;
}

/// Como [tr], com valores: `trf('{0} componentes', [n])`. Um valor [ComMarcas] (um erro do core)
/// também se traduz.
String trf(String pt, List<Object?> args) =>
    preencheMarcas(tr(pt), [for (final a in args) a is ComMarcas ? trf(a.modelo, a.valores) : a]);

/// O maior texto que o [trLinha] casa com os modelos.
const _maxLinha = 2000;

const _linhas = <String, Map<String, String>>{'en': ideLinhasEnCore};

final _linhasCompiladas = <String, List<(RegExp, String)>>{};

List<(RegExp, String)> _modelosLinha(String lang) => _linhasCompiladas.putIfAbsent(lang, () {
      return [
        for (final e in (_linhas[lang] ?? const <String, String>{}).entries)
          (RegExp('^${e.key.split(RegExp(r'\{\d+\}')).map(RegExp.escape).join('(.*?)')}\$', dotAll: true), e.value),
      ];
    });

/// Um texto que o core manda já preenchido em português (ex.: os erros do mapa de rotas), na língua
/// do IDE: pelo modelo de [ideLinhasEnCore] que o apanhe, com as partes que variam também traduzidas.
/// Sem modelo, passa pelo [tr] (e fica como está se não for uma chave).
String trLinha(String text, [int fundo = 0]) {
  final lang = ideLanguage.value;
  if (lang == 'pt') return text;
  // Um texto enorme (ex.: um caminho de um rotas.json hostil) não vai aos modelos: com duas marcas
  // o casamento é quadrático e congelava o IDE. Fica pelo tr.
  if (text.length > _maxLinha) return tr(text);
  if (fundo < 4) {
    for (final (re, en) in _modelosLinha(lang)) {
      final m = re.firstMatch(text);
      if (m == null) continue;
      return preencheMarcas(en, [for (var i = 1; i <= m.groupCount; i++) trLinha(m.group(i)!, fundo + 1)]);
    }
  }
  return tr(text);
}

/// As traduções que faltam para [lang], dadas as chaves (para o teste).
List<String> missingTranslations(String lang, Iterable<String> keys) {
  final t = _tables[lang] ?? const {};
  return [
    for (final k in keys)
      if (!t.containsKey(k)) k,
  ];
}
