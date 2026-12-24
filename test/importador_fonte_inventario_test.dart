// m4-importador-1-2-31: o inventário do texto-fonte que o importador copia para o código gerado.
// Lê lib/core/flutter_import*.dart como texto e falha:
//  1. se um argumento de `updates.add`/`addAll`/`insert` (o _updateTexts) tiver `text(` (texto da
//     origem direto, fora da barreira [fonte] de flutter_import_fonte.dart);
//  2. se as emissões para o _updateTexts mudarem (uma nova sem grau, ou uma que desapareceu sem sair
//     da lista);
//  3. se um método que tira texto da origem (`text(`) mudar de assinatura: quantas vezes o faz e para
//     que listas de código gerado escreve (updates, handlers, todos, campos, helpers…). Assim uma lista
//     nova (ou um `text(` novo) não se esconde: a lista abaixo tem de ser revista e o grau (ou o
//     «Fora») escrito. Os handlers, os TWidgetHost e os cartões têm a barreira de INTEGRIDADE
//     (m4-importador-1-2-33, importador_fonte_integridade_test).
// Para refazer as listas depois de rever: DARTRAD_INVENTARIO=escrever flutter test <este ficheiro>.
@Timeout(Duration(minutes: 2))
library;

import 'dart:io';

import 'package:flutter_test/flutter_test.dart';

/// Um método (ou função) de um ficheiro, pelo cabeçalho mais próximo acima da linha.
final _cabecalho = RegExp(r'^(?:  )?(?!(?:if|for|switch|while|return|final|const|var|late|static final)\b)[A-Za-z_][^=;]*?\b(_?[a-zA-Z]\w*)\s*(?:<[^>]*>)?\(');
final _getter = RegExp(r'^(?:  )?[\w<>?, ]+\s+get\s+(\w+)');

/// As listas de código gerado que um método escreve: `x.add(`, `x.addAll(`, `x.insert(`, `x[k] =`.
final _escreve = RegExp(r'\b(\w+)\.(?:add|addAll|insert)\(|\b(\w+)\[[^\]\n]+\]\s*=(?!=)');

/// (ficheiro, método) → (quantos `text(`, as listas que escreve), para os métodos com `text(`.
Map<String, String> _assinaturas() {
  final out = <String, String>{};
  final dir = Directory('lib/core');
  final ficheiros = dir.listSync().whereType<File>().where((f) {
    final n = f.uri.pathSegments.last;
    return n.startsWith('flutter_import') && n.endsWith('.dart') && n != 'flutter_import_fonte.dart';
  }).toList()
    ..sort((a, b) => a.path.compareTo(b.path));
  for (final f in ficheiros) {
    final nome = f.uri.pathSegments.last;
    var metodo = '(topo)';
    final textos = <String, int>{};
    final listas = <String, Set<String>>{};
    for (final l in f.readAsLinesSync()) {
      if (!l.trimLeft().startsWith('//')) {
        final g = _getter.firstMatch(l);
        final c = _cabecalho.firstMatch(l);
        if (g != null) {
          metodo = g[1]!;
        } else if (c != null && !l.trimLeft().startsWith('@')) {
          metodo = c[1]!;
        }
      }
      final n = RegExp(r'(?<![\w.])text\(').allMatches(l).length;
      if (n > 0) textos[metodo] = (textos[metodo] ?? 0) + n;
      for (final m in _escreve.allMatches(l)) {
        (listas[metodo] ??= {}).add(m[1] ?? m[2]!);
      }
    }
    for (final MapEntry(key: m, value: n) in textos.entries) {
      out['$nome:$m'] = '$n text(); escreve ${[...?listas[m]]..sort()}';
    }
  }
  return out;
}

/// As emissões para o _updateTexts: (ficheiro, método, n.º de ordem) → o campo.
Map<String, String> _emissoes() {
  final out = <String, String>{};
  for (final f in Directory('lib/core').listSync().whereType<File>().toList()..sort((a, b) => a.path.compareTo(b.path))) {
    final nome = f.uri.pathSegments.last;
    if (!nome.startsWith('flutter_import') || !nome.endsWith('.dart')) continue;
    var metodo = '(topo)';
    final ordem = <String, int>{};
    final linhas = f.readAsLinesSync();
    for (var i = 0; i < linhas.length; i++) {
      final l = linhas[i];
      final c = _cabecalho.firstMatch(l);
      if (c != null && !l.trimLeft().startsWith('//') && !l.trimLeft().startsWith('@')) metodo = c[1]!;
      if (!RegExp(r'\bupdates\.(?:add|addAll|insert)\(').hasMatch(l)) continue;
      // o argumento até ao `;` que fecha (pode ocupar várias linhas)
      var arg = l.substring(l.indexOf('updates.'));
      for (var k = i + 1; !arg.trimRight().endsWith(';') && k < linhas.length && k < i + 8; k++) {
        arg += ' ${linhas[k].trim()}';
      }
      final campo = RegExp(r"\.(\w+) = ").firstMatch(arg)?[1] ?? '(bloco)';
      final n = ordem[metodo] = (ordem[metodo] ?? 0) + 1;
      out['$nome:$metodo#$n'] = campo;
      expect(arg, isNot(contains('text(')),
          reason: '$nome:$metodo#$n: texto-fonte direto no _updateTexts; usa fonte(…) (flutter_import_fonte.dart)');
    }
  }
  return out;
}

/// O grau de cada emissão para o _updateTexts (ESCOPO, ESTRITO ou NENHUM: sem texto-fonte), pela
/// assinatura. Revista à mão a cada mudança; o desenho está na história m4-importador-1-2-31.
const Map<String, String> _graus = {
  'flutter_import_app_cupertino.dart:_seletorNativo#1': 'color | ESCOPO',
  'flutter_import_app_cupertino.dart:_seletorNativo#2': 'selectedColor | ESCOPO',
  'flutter_import_app_cupertino.dart:_seletorNativo#3': 'thumbColor | ESCOPO',
  'flutter_import_app_cupertino.dart:_seletorNativo#4': 'cupertinoItemPadding | NENHUM',
  'flutter_import_app_cupertino.dart:_seletorNativo#5': 'cupertinoOuterPadding | NENHUM',
  'flutter_import_app_cupertino.dart:_seletorNativo#6': 'cupertinoTrackColor | NENHUM',
  'flutter_import_app_cupertino.dart:_seletorNativo#7': 'cupertinoInheritFont | NENHUM',
  'flutter_import_app_cupertino.dart:_seletorNativo#8': 'itemIndex | ESCOPO',
  'flutter_import.dart:_setLiveColor#1': 'color | ESCOPO',
  // (m4-importador-1-4-20: a cor condicional; as duas cores vêm do color() e a condição do fonte() em ESCOPO)
  'flutter_import.dart:_corCondicional#1': 'color | ESCOPO',
  'flutter_import.dart:handler#1': 'enabled | ESCOPO',
  'flutter_import.dart:caption#1': 'caption | ESCOPO',
  'flutter_import.dart:_branchPanel#1': '(bloco) | ESCOPO',
  'flutter_import.dart:_branchPanel#2': '(bloco) | ESCOPO',
  'flutter_import.dart:_branchPanel#3': 'visible | ESCOPO',
  'flutter_import.dart:_branchPanel#4': '(bloco) | ESCOPO',
  'flutter_import.dart:load#1': '(bloco) | ESCOPO',
  'flutter_import.dart:load#2': '(bloco) | ESCOPO',
  'flutter_import.dart:_itemList#1': 'itemCount | ESCOPO',
  'flutter_import.dart:_itemList#2': '(bloco) | NENHUM: só o refresh() da lista',
  'flutter_import.dart:_listPanel#1': '(bloco) | ESCOPO',
  'flutter_import.dart:_convWidget#1': '(bloco) | ESCOPO',
  'flutter_import.dart:_convWidget#2': 'caption | ESCOPO',
  'flutter_import.dart:_convWidget#3': 'width | ESCOPO',
  'flutter_import.dart:_convWidget#4': 'icon | ESCOPO',
  'flutter_import.dart:_convWidget#5': 'enabled | ESCOPO',
  'flutter_import.dart:_convWidget#6': 'icon | ESCOPO',
  'flutter_import.dart:_convWidget#7': 'hint | ESCOPO',
  'flutter_import.dart:_convWidget#8': 'icon | ESCOPO',
  'flutter_import.dart:_convWidget#9': 'iconColor | ESCOPO',
  'flutter_import.dart:_convWidget#10': '(bloco) | ESCOPO',
  'flutter_import.dart:_convWidget#11': 'helperText | ESCOPO',
  'flutter_import.dart:_convWidget#12': 'errorText | ESCOPO',
  'flutter_import.dart:_convWidget#13': '(bloco) | ESCOPO',
  'flutter_import.dart:_convWidget#14': 'password | ESCOPO',
  'flutter_import.dart:_convWidget#15': 'enabled | ESCOPO',
  'flutter_import.dart:_convWidget#16': 'checked | ESCOPO',
  'flutter_import.dart:_convWidget#17': 'checked | ESCOPO',
  'flutter_import.dart:_convWidget#18': '(bloco) | ESCOPO',
  'flutter_import.dart:_convWidget#19': 'selectedIndexes | ESCOPO',
  'flutter_import.dart:_convWidget#20': 'itemIndex | ESCOPO',
  'flutter_import.dart:_convWidget#21': 'position | ESCOPO',
  'flutter_import.dart:_convWidget#22': 'position | ESCOPO',
  'flutter_import.dart:_convWidget#23': 'bytes | ESCOPO',
  'flutter_import.dart:_convWidget#24': '(bloco) | ESCOPO',
  'flutter_import.dart:_convWidget#25': '(bloco) | ESCOPO',
  'flutter_import.dart:_convWidget#26': 'caption | NENHUM: texto fixo do conversor (o erro do carregamento)',
  'flutter_import.dart:_convWidget#27': 'hint | ESCOPO',
  'flutter_import.dart:_convWidget#28': 'visible | ESCOPO',
  'flutter_import.dart:_convWidget#29': '(bloco) | ESCOPO',
  'flutter_import.dart:_convWidget#30': '(bloco) | ESCOPO',
  'flutter_import.dart:_children#1': 'visible | ESCOPO',
  'flutter_import.dart:_children#2': '(bloco) | ESCOPO',
  'flutter_import.dart:_subtitleLabel#1': 'visible | ESCOPO',
  'flutter_import.dart:_chip#1': 'checked | ESCOPO',
  'flutter_import.dart:_listTile#1': 'caption | ESCOPO',
  'flutter_import.dart:_listTile#2': '(bloco) | ESCOPO',
  'flutter_import.dart:_listTile#3': '(bloco) | ESCOPO',
  'flutter_import.dart:_listTile#4': 'avatarColor | ESCOPO',
  'flutter_import.dart:_listTile#5': 'avatarIcon | ESCOPO',
  'flutter_import.dart:_listTile#6': 'trailingIcon | ESCOPO',
  'flutter_import.dart:_listTile#7': 'checked | ESCOPO',
  'flutter_import.dart:_listTile#8': 'checked | ESCOPO',
  'flutter_import.dart:_sideNavigation#1': 'itemIndex | ESCOPO',
  'flutter_import.dart:_sideNavigation#2': 'extended | ESCOPO',
  'flutter_import.dart:_sideNavigation#3': 'visible | ESCOPO',
  'flutter_import.dart:_sideNavigation#4': '(bloco) | NENHUM: ligação a um controlo do formulário pela sua visibilidade',
  'flutter_import.dart:_sideNavigation#5': 'labelType | ESCOPO',
  'flutter_import_rail.dart:_railWithLiveAlignment#1': 'visible | ESCOPO',
  'flutter_import_rail.dart:_railWithLiveAlignment#2': 'groupAlignment | ESCOPO',
  'flutter_import_rail.dart:_railWithLiveAlignment#3': 'visible | NENHUM: visibilidade complementar no formulário',
  'flutter_import_rail.dart:_railWithLiveAlignment#4': 'width | NENHUM: largura da faixa no formulário',
  'flutter_import.dart:_cupertinoTile#1': '(bloco) | ESCOPO',
  'flutter_import.dart:_navigationBar#1': 'badge | ESCOPO',
  'flutter_import.dart:_navigationBar#2': 'itemIndex | ESCOPO',
  'flutter_import.dart:_menuOf#1': 'visible | ESCOPO',
  'flutter_import.dart:_menuOf#2': 'enabled | ESCOPO',
  'flutter_import.dart:_menuOf#3': 'visible | ESCOPO',
  'flutter_import.dart:_menuOf#4': 'checked | ESCOPO',
  'flutter_import.dart:_scrollHeader#1': 'caption | ESCOPO',
  'flutter_import.dart:_scrollHeader#2': 'flexibleColor | ESCOPO',
  'flutter_import.dart:convert#1': '(bloco) | ESCOPO',
  'flutter_import.dart:convert#2': '(bloco) | ESCOPO',
  'flutter_import.dart:convert#3': '(bloco) | ESCOPO',
  'flutter_import.dart:convert#4': '(bloco) | ESCOPO',
  'flutter_import.dart:convert#5': 'visible | ESCOPO',
  'flutter_import_chart.dart:chartComponent#1': '(bloco) | ESCOPO',
  'flutter_import_estado.dart:stateTree#1': '(bloco) | ESCOPO',
  'flutter_import_estilo.dart:runtimeTextStyle#1': 'fontSize | ESTRITO (o estilo do passo D)',
  'flutter_import_variantes.dart:iconBadge#1': 'badge | ESCOPO',
};

/// Os métodos que tiram texto da origem, com as listas que escrevem (as «Fora» incluídas).
// (a categoria depois da barra: «o _updateTexts recebe-o só por fonte()» quando o método também escreve
// no updates, que o 1.º teste guarda; «Fora do _updateTexts» para handlers, TWidgetHost, cartões, notas
// e leituras, que a barreira INTEGRIDADE vai rever noutra história)
const Map<String, String> _metodos = {
  'flutter_import.dart:_appHome': '2 text(); escreve [out, rest] | Fora do _updateTexts',
  'flutter_import.dart:_wrapAround': '1 text(); escreve [aroundCode, todos] | Fora do _updateTexts',
  'flutter_import.dart:_confirmDialogs': '7 text(); escreve [_subs] | Fora do _updateTexts',
  'flutter_import.dart:_isStreamable': '5 text(); escreve [params, reads] | Fora do _updateTexts',
  'flutter_import.dart:_builderParams': '3 text(); escreve [params] | Fora do _updateTexts',
  'flutter_import.dart:_providedBlocs': '2 text(); escreve [out] | Fora do _updateTexts',
  'flutter_import.dart:text': '1 text(); escreve [] | Fora do _updateTexts',
  'flutter_import.dart:_exprCaption': '1 text(); escreve [] | Fora do _updateTexts',
  'flutter_import.dart:color': '1 text(); escreve [todos] | Fora do _updateTexts',
  'flutter_import.dart:_infinite': '1 text(); escreve [] | Fora do _updateTexts',
  'flutter_import.dart:_imageSpace': '1 text(); escreve [props] | Fora do _updateTexts',
  'flutter_import.dart:handler': '7 text(); escreve [handlers, todos, updates] | o _updateTexts recebe-o só por fonte(); os handlers pela INTEGRIDADE (m4-importador-1-2-33)',
  'flutter_import.dart:_ctorDefaults': '1 text(); escreve [out] | Fora do _updateTexts',
  'flutter_import.dart:_onMaterial': '2 text(); escreve [] | Fora do _updateTexts',
  'flutter_import.dart:_hostable': '1 text(); escreve [] | Fora do _updateTexts',
  'flutter_import.dart:_scrollsIn': '1 text(); escreve [] | Fora do _updateTexts',
  // _layoutGaps só seleciona nós. Após integro, parts recebe os painéis e slots os nomes gerados.
  // text(gap) serve apenas à contagem. O builder continua em createLines.
  'flutter_import.dart:host': '6 text(); escreve [_viewportHosts, createLines, hostRoots, parts, props, slots, todos] | Fora do _updateTexts; INTEGRIDADE (1-5-5: props recebe apenas Slot gerado e ParentFont literal)',
  'flutter_import.dart:_slotHost': '1 text(); escreve [createLines, cuts, todos] | Fora do _updateTexts; INTEGRIDADE quando o Importador 2 entrar (m4-importador-1-2-33)',
  'flutter_import.dart:_builderChild': '1 text(); escreve [] | Fora do _updateTexts',
  'flutter_import.dart:_animation': '3 text(); escreve [p, todos] | Fora do _updateTexts',
  'flutter_import.dart:_enumOf': '1 text(); escreve [] | Fora do _updateTexts',
  'flutter_import.dart:_structuredHost': '2 text(); escreve [createLines, todos] | Fora do _updateTexts; INTEGRIDADE quando o Importador 2 entrar (m4-importador-1-2-33)',
  'flutter_import.dart:_selfWrapper': '1 text(); escreve [] | Fora do _updateTexts',
  'flutter_import.dart:_readsTabController': '2 text(); escreve [] | Fora do _updateTexts',
  'flutter_import.dart:_cardForFn': '1 text(); escreve [_inlining, cards] | Fora do _updateTexts',
  'flutter_import.dart:_versioned': '3 text(); escreve [_builderLocals, _listenVersions, _subs, declaredTypes, listened, todos] | Fora do _updateTexts',
  'flutter_import.dart:_inferType': '4 text(); escreve [resolvedImports] | Fora do _updateTexts',
  'flutter_import.dart:_addLoader': '1 text(); escreve [initialLines, loaders, todos] | Fora do _updateTexts',
  'flutter_import.dart:_branches': '1 text(); escreve [] | Fora do _updateTexts',
  'flutter_import.dart:_condHint': '1 text(); escreve [] | Fora do _updateTexts',
  'flutter_import.dart:_frameForClass': '2 text(); escreve [_blocTypes, copies, extTypes, fps, frameClasses, frameImports, frames, hostRoots, named, names, novosSet, pos, todos] | Fora do _updateTexts; o novosSet (o novosDe da moldura) só leva os nomes dos campos dela (this.x = o.x), nunca texto da origem: importador_moldura_args_novos_test (m4-importador-1-2-7)',
  'flutter_import.dart:_iosBarButtons': '2 text(); escreve [todos] | Fora do _updateTexts',
  'flutter_import.dart:_cardFrom': '1 text(); escreve [_blocTypes, _guardFalse, _guardTrue, _inlining, _subs, cardBodies, cardCode, cardParams, cardReads, cardVars, chaveRecusada, declaredTypes, extTypes, handlers, hostRoots, loaderFns, localFns, localWidgets, mp0, names, nullableNames, rowCards, todos, updates] | o _updateTexts recebe-o só por fonte(); as linhas copiadas pela INTEGRIDADE (m4-importador-1-2-33)',
  'flutter_import.dart:_cardForClass': '4 text(); escreve [_inlining, cardStatics, cards, named, opt, pos] | INTEGRIDADE (m4-importador-1-2-33)',
  'flutter_import.dart:_listOf': '7 text(); escreve [destructure] | Fora do _updateTexts',
  'flutter_import.dart:_itemList': '3 text(); escreve [createLines, updates] | o _updateTexts recebe-o só por fonte()',
  'flutter_import.dart:_oneOfSeveral': '4 text(); escreve [] | Fora do _updateTexts',
  'flutter_import.dart:_elementMap': '1 text(); escreve [] | Fora do _updateTexts',
  'flutter_import.dart:_convWidget': '59 text(); escreve [_blocTypes, _builderLocals, _casts, _expanding, _fillsParent, _fixedWidth, _frameHolders, _inlining, _refreshers, _subs, assigns, cardCode, col, controllers, createLines, declaredTypes, fbGuardados, fbNomes, fbOk, fp, frameImports, handlers, hostRoots, inlinedWidgets, ip, kids, loaders, localWidgets, lp, m, mProps, mp, p, panel, props, services, sheets, startLines, todos, updates, validators] | _builderLocals guarda só nomes de campos do builder, o _updateTexts recebe-o só por fonte()',
  'flutter_import.dart:_children': '3 text(); escreve [_guardTrue, out, p, parentProps, todos, updates] | o _updateTexts recebe-o só por fonte()',
  'flutter_import.dart:_barButtons': '1 text(); escreve [left, mp, out, todos] | Fora do _updateTexts',
  'flutter_import.dart:_controllerText': '3 text(); escreve [] | Fora do _updateTexts',
  'flutter_import.dart:_flat': '1 text(); escreve [out] | Fora do _updateTexts',
  'flutter_import.dart:_spreadOnlyLists': '1 text(); escreve [out] | Fora do _updateTexts',
  'flutter_import.dart:_hostElement': '3 text(); escreve [createLines, hostRoots, todos] | INTEGRIDADE (m4-importador-1-2-33)',
  'flutter_import.dart:_listKey': '1 text(); escreve [ambient, extra] | Fora do _updateTexts',
  'flutter_import.dart:_avatar': '1 text(); escreve [props] | Fora do _updateTexts',
  'flutter_import.dart:_chip': '1 text(); escreve [props, updates] | o _updateTexts recebe-o só por fonte()',
  'flutter_import.dart:_listTile': '2 text(); escreve [handlers, props, todos, updates] | o _updateTexts recebe-o só por fonte()',
  'flutter_import.dart:_sectionTitleRow': '2 text(); escreve [children, icons, lp, props, todos] | Fora do _updateTexts',
  'flutter_import.dart:_themeStyleName': '1 text(); escreve [] | Fora do _updateTexts',
  'flutter_import.dart:_sectionCard': '3 text(); escreve [] | Fora do _updateTexts',
  'flutter_import.dart:_drawerHeader': '1 text(); escreve [] | Fora do _updateTexts',
  'flutter_import.dart:_isChevron': '1 text(); escreve [] | Fora do _updateTexts',
  'flutter_import.dart:_sectionTitleAsWritten': '1 text(); escreve [] | Fora do _updateTexts',
  'flutter_import.dart:_menuToggle': '2 text(); escreve [] | Fora do _updateTexts',
  'flutter_import.dart:_menuOf': '1 text(); escreve [handlers, props, todos, updates] | o _updateTexts recebe-o só por fonte()',
  'flutter_import.dart:_tabsOnly': '1 text(); escreve [sheets] | Fora do _updateTexts',
  'flutter_import.dart:_iconName': '1 text(); escreve [] | Fora do _updateTexts',
  'flutter_import.dart:_findSelfBuild': '1 text(); escreve [] | Fora do _updateTexts',
  'flutter_import.dart:_cardBorder': '2 text(); escreve [out, todos] | Fora do _updateTexts',
  'flutter_import.dart:_enchesLargura': '1 text(); escreve [valores] | Fora do _updateTexts: o text() só vê se o mainAxisSize acaba em min; valores guarda expressões da chamada (m4-importador-1-3-28), nada vai para o código',
  // Com FlexibleSpaceBar, as notas sobre o título da barra e as ações omitidas são literais do importador.
  'flutter_import.dart:_scrollHeader': '7 text(); escreve [locals, todos, updates] | o _updateTexts recebe-o só por fonte()',
  'flutter_import.dart:_popScopeQuery': '2 text(); escreve [] | Fora do _updateTexts',
  'flutter_import.dart:convert': '39 text(); escreve [_blocTypes, _subs, ap, aroundCode, branchVars, buildDerived, buildLocalInits, buildLocalLists, buildLocals, chain, chaveRecusada, children, consumed, createLines, declaredTypes, early, earlyBefore, earlyConds, fabProps, foreignPrivate, form, handlers, hoist, hoisted, listDecls, localFns, localStyles, localWidgets, members, menus, merged, mp, nullableNames, params, parts, prepare, props, railSlots, removable, renames, resolvedImports, selfWrapped, todos, updates, widgetVars] | railSlots guarda componentes do formulário; o _updateTexts recebe texto-fonte só por fonte()',
  'flutter_import.dart:_sameKey': '2 text(); escreve [aliveMembers, alivePrivates, form, members, seen, services, todos] | Fora do _updateTexts',
  'flutter_import.dart:_add': '1 text(); escreve [found] | Fora do _updateTexts',
  'flutter_import_app_cupertino.dart:_homeCupertino': '1 text(); escreve [argumentos, frameImports] | Fora do _updateTexts: moldura da página',
  'flutter_import_app_cupertino.dart:_temaCupertinoGuardavel': '1 text(); escreve [] | Fora do _updateTexts: leitura do brilho do tema',
  'flutter_import_app_raiz.dart:_homeMaterial': '1 text(); escreve [argumentos, frameImports] | Fora do _updateTexts',
  'flutter_import_barra.dart:leadingOpensDrawer': '1 text(); escreve [] | Fora do _updateTexts',
  'flutter_import_chart.dart:_chartPlanOf': '4 text(); escreve [notes, props] | Fora do _updateTexts',
  'flutter_import_chart.dart:_chartHasTip': '1 text(); escreve [] | Fora do _updateTexts',
  'flutter_import_chart.dart:_chartLabel': '1 text(); escreve [] | Fora do _updateTexts',
  'flutter_import_chart.dart:_chartAppBottom': '1 text(); escreve [] | Fora do _updateTexts',
  'flutter_import_chart.dart:_chartAppLabel': '1 text(); escreve [] | Fora do _updateTexts',
  'flutter_import_chart.dart:_barPlan': '1 text(); escreve [props, rows, series, values] | Fora do _updateTexts',
  'flutter_import_chart.dart:_chartRods': '1 text(); escreve [names, out] | Fora do _updateTexts',
  'flutter_import_chart.dart:_chartSub': '2 text(); escreve [] | Fora do _updateTexts',
  'flutter_import_chart.dart:_linePlan': '6 text(); escreve [names, props, rows, series, sx, sy, ys] | Fora do _updateTexts',
  'flutter_import_chart.dart:_piePlan': '3 text(); escreve [props, rows] | Fora do _updateTexts',
  'flutter_import_chart.dart:_pieLimit': '3 text(); escreve [conds] | Fora do _updateTexts',
  'flutter_import_chart.dart:_piePercentOf': '6 text(); escreve [] | Fora do _updateTexts',
  'flutter_import_chart.dart:_chartY': '2 text(); escreve [live, props] | Fora do _updateTexts',
  'flutter_import_chart.dart:_chartRefs': '1 text(); escreve [refs] | Fora do _updateTexts',
  'flutter_import_chart.dart:_chartBuildFns': '1 text(); escreve [] | Fora do _updateTexts',
  'flutter_import_chart.dart:_chartFonte': '2 text(); escreve [] | Fora do _updateTexts',
  'flutter_import_chart_eixo.dart:chartHalfStepOk': '1 text(); escreve [] | Fora do _updateTexts',
  'flutter_import_estado.dart:builderFields': '1 text(); escreve [assigns, conds, fields, guardRoots, guarded, names, types] | Fora do _updateTexts',
  'flutter_import_layout.dart:layoutCalc': '2 text(); escreve [seen] | Fora do _updateTexts',
  'flutter_import_variantes.dart:indexedStackOk': '2 text(); escreve [] | Fora do _updateTexts',
  'flutter_import_variantes.dart:indexedStack': '1 text(); escreve [todos] | Fora do _updateTexts',
};

void main() {
  final escrever = Platform.environment['DARTRAD_INVENTARIO'] == 'escrever';

  test('nenhuma emissão para o _updateTexts tira texto da origem sem a barreira, e cada uma tem grau', () {
    final atuais = _emissoes();
    if (escrever) {
      for (final MapEntry(key: k, value: v) in atuais.entries) {
        // ignore: avoid_print
        print("EMISSAO  '$k': '$v',");
      }
      return;
    }
    expect(atuais.keys.toSet().difference(_graus.keys.toSet()), isEmpty,
        reason: 'emissão nova sem grau: escreve-a em _graus');
    expect(_graus.keys.toSet().difference(atuais.keys.toSet()), isEmpty,
        reason: 'emissão que desapareceu: tira-a de _graus');
  });

  test('os métodos que tiram texto da origem não mudam de assinatura sem revisão', () {
    final atuais = _assinaturas();
    if (escrever) {
      for (final MapEntry(key: k, value: v) in atuais.entries) {
        // ignore: avoid_print
        print("METODO  '$k': '$v',");
      }
      return;
    }
    for (final MapEntry(key: k, value: v) in atuais.entries) {
      expect(_metodos.containsKey(k), isTrue, reason: '$k tira texto da origem e não está no inventário');
      expect(_metodos[k]!.split(' | ').first, v, reason: '$k mudou: era «${_metodos[k]}», é «$v»');
    }
    expect(_metodos.keys.toSet().difference(atuais.keys.toSet()), isEmpty,
        reason: 'método que já não tira texto da origem: tira-o do inventário');
  });
}
