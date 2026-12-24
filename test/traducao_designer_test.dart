// Tradução dos textos da app no designer (m4-importador-1-1-8, achado 2 da prova do zero):
// cada texto (Caption, Hint, TextHint…) leva as versões por língua no próprio .rform
// ("Caption@en": "Customers"), o codegen escreve-as com translate(), e o Application.locale troca-as
// sem código. Os textos do código vêm de um TTextos (Lang + Items "texto=tradução") com TTextos.tr()/TTextos.trf().
import 'dart:io';

import 'package:dartrad_studio/core/codegen.dart';
import 'package:dartrad_studio/core/meta.dart';
import 'package:dartrad_studio/core/model.dart';
import 'package:dartrad_studio/core/prop_help.dart';
import 'package:dartrad_studio/runtime/dartrad.dart';
import 'package:flutter/material.dart';
import 'package:flutter_test/flutter_test.dart';

// Sem hide: o runtime não pode ter um tr nem um trf de topo (DECISÃO A do Líder), senão este
// ficheiro nem compila ("ambiguous_import"), como não compilaria a app.
import 'fixtures/app_com_tr/textos.dart';

void main() {
  tearDown(() => Application.locale = null);

  group('o .rform com "@língua"', () {
    CompModel form() {
      final f = newFormModel('FormLista', caption: 'Clientes')..props['Caption@en'] = 'Customers';
      final label = CompModel(type: 'TLabel', name: 'LabelTotal', props: {
        'Caption': 'Total',
        'Caption@en': 'Total (en)',
        'Hint@en': 'How many',
      });
      final edit = CompModel(type: 'TEdit', name: 'EditPesquisa', props: {
        'TextHint': 'Pesquisar',
        'TextHint@en': 'Search',
        'Width@en': 99, // não é texto: não se traduz
        'Caption@x!': 'mal escrito',
      });
      f.children.addAll([label, edit]);
      label.parent = f;
      edit.parent = f;
      return f;
    }

    test('abre e grava sem perder as versões (ida e volta, como na versão de hoje)', () {
      final f = form();
      final again = decodeForm(encodeForm(f));
      expect(again.props, f.props);
      expect(again.children[0].props, f.children[0].props);
      expect(again.children[1].props, f.children[1].props);
      expect(again.clone().children[1].props['TextHint@en'], 'Search');
    });

    test('o codegen escreve um translate() por versão de um texto; o resto não', () {
      final code = generateFormBase(form());
      expect(code, contains("translate('caption', 'en', 'Customers');"));
      expect(code, contains("..translate('caption', 'en', 'Total (en)')"));
      expect(code, contains("..translate('hint', 'en', 'How many')"));
      expect(code, contains("..translate('textHint', 'en', 'Search')"));
      expect(code, isNot(contains('Width')), reason: 'Width não é texto');
      expect(code, isNot(contains('mal escrito')), reason: 'uma língua mal escrita salta-se');
      expect(generateFormBase(newFormModel('Form1')), isNot(contains('translate(')));
    });

    test('só os textos se traduzem', () {
      expect(isTranslatable('Caption'), isTrue);
      expect(isTranslatable('TextHint'), isTrue);
      expect(isTranslatable('Width'), isFalse);
      expect(isTranslatable('JsonData'), isFalse);
    });
  });

  group('runtime: as versões por língua', () {
    test('cada texto mostra a versão da língua atual; sem ela, o do desenho', () {
      final l = TLabel()
        ..caption = 'Clientes'
        ..hint = 'Quantos'
        ..translate('caption', 'en', 'Customers')
        ..translate('hint', 'en', 'How many');
      final e = TEdit()
        ..textHint = 'Pesquisar'
        ..labelText = 'Nome'
        ..helperText = 'Obrigatório'
        ..translate('textHint', 'en', 'Search')
        ..translate('labelText', 'en', 'Name')
        ..translate('helperText', 'en', 'Required');
      Application.locale = const Locale('en');
      expect((l.caption, l.hint), ('Customers', 'How many'));
      expect((e.textHint, e.labelText, e.helperText), ('Search', 'Name', 'Required'));
      Application.locale = const Locale('pt');
      expect((l.caption, l.hint), ('Clientes', 'Quantos'));
      Application.locale = const Locale('fr');
      expect(l.caption, 'Clientes', reason: 'sem versão em francês, o texto do desenho');
    });

    test('a língua conta pelo código (en-US usa a versão en)', () {
      final l = TLabel()
        ..caption = 'Clientes'
        ..translate('caption', 'en', 'Customers');
      Application.locale = const Locale('en', 'US');
      expect(l.caption, 'Customers');
    });

    test('mudar o texto em código ganha às versões', () {
      final l = TLabel()
        ..caption = 'Clientes'
        ..translate('caption', 'en', 'Customers');
      l.caption = '3 clientes';
      Application.locale = const Locale('en');
      expect(l.caption, '3 clientes');
    });

    test('a CaptionKey com o Application.translate continua a ganhar', () {
      final l = TLabel()
        ..caption = 'Início'
        ..captionKey = 'home'
        ..translate('caption', 'en', 'Start');
      Application.translate = (k) => k == 'home' ? 'Home' : null;
      addTearDown(() => Application.translate = null);
      Application.locale = const Locale('en');
      expect(l.caption, 'Home');
    });

    test('TListView (EmptyText) e TListTile (Caption, Subtitle) também', () {
      final lv = TListView()
        ..emptyText = 'Sem clientes.'
        ..translate('emptyText', 'en', 'No customers.');
      final tile = TListTile()
        ..caption = 'Tema escuro'
        ..subtitle = 'Muda as cores'
        ..translate('caption', 'en', 'Dark theme')
        ..translate('subtitle', 'en', 'Changes the colours');
      Application.locale = const Locale('en');
      expect((lv.emptyText, tile.caption, tile.subtitle), ('No customers.', 'Dark theme', 'Changes the colours'));
    });

    testWidgets('na app, o Application.locale troca os textos sem código', (tester) async {
      final f = TForm()..titleBar = false;
      f.add(TLabel()
        ..caption = 'Clientes'
        ..width = 200
        ..translate('caption', 'en', 'Customers'));
      await tester.pumpWidget(RadApp(title: 'T', form: f));
      await tester.pumpAndSettle();
      expect(find.text('Clientes'), findsOneWidget);
      Application.locale = const Locale('en');
      await tester.pumpAndSettle();
      expect(find.text('Customers'), findsOneWidget);
    });
  });

  group('TTextos: os textos do código', () {
    TTextos textos(String lang, List<String> linhas) => TTextos()
      ..lang = lang
      ..items.assign(linhas);

    test('TTextos.tr() e TTextos.trf() traduzem pela língua atual; sem tradução, o texto original', () {
      final en = textos('en', ['Cliente gravado.=Customer saved.', '{0} clientes={0} customers']);
      en.loaded();
      addTearDown(en.destroying);
      Application.locale = const Locale('pt');
      expect(TTextos.tr('Cliente gravado.'), 'Cliente gravado.');
      Application.locale = const Locale('en');
      expect(TTextos.tr('Cliente gravado.'), 'Customer saved.');
      expect(TTextos.trf('{0} clientes', [4]), '4 customers');
      expect(TTextos.tr('Não há.'), 'Não há.');
      Application.locale = const Locale('pt');
      expect(TTextos.trf('{0} clientes', [4]), '4 clientes');
    });

    test('mudar os Items vale logo; um TTextos que sai deixa de contar', () {
      final en = textos('en', ['Sim=Yes']);
      en.loaded();
      Application.locale = const Locale('en');
      expect(TTextos.tr('Sim'), 'Yes');
      en.items.assign(['Sim=Yeah']);
      expect(TTextos.tr('Sim'), 'Yeah');
      en.destroying();
      expect(TTextos.tr('Sim'), 'Sim');
    });

    test('linhas sem "=" ou vazias ignoram-se; o "=" a mais fica na tradução', () {
      final en = textos('en', ['', 'sem igual', 'a=b=c']);
      en.loaded();
      addTearDown(en.destroying);
      Application.locale = const Locale('en');
      expect(TTextos.tr('sem igual'), 'sem igual');
      expect(TTextos.tr('a'), 'b=c');
    });

    test('uma app com o seu próprio tr()/trf() de topo junta-se ao runtime sem hide', () {
      final en = textos('en', ['Sim=Yes']);
      en.loaded();
      addTearDown(en.destroying);
      Application.locale = const Locale('en');
      expect(tr('Sim'), 'app:Sim', reason: 'o tr da app é o da app');
      expect(trf('{0} clientes', [2]), 'app:2 clientes');
      expect(TTextos.tr('Sim'), 'Yes');
    });

    test('o runtime não declara nada de topo chamado tr ou trf (DECISÃO A do Líder)', () {
      final runtime = File('lib/runtime/dartrad.dart')
          .readAsLinesSync()
          .where((l) => !l.trimLeft().startsWith('//'))
          .join('\n');
      // À coluna 0: uma função (também genérica), uma variável ou um getter com esse nome.
      final topo = RegExp(r'^(?:[A-Za-z][\w<>?, ]*[ \t]+)?(?:get[ \t]+)?trf?[ \t]*[(<=;]', multiLine: true);
      expect(topo.allMatches(runtime).map((m) => m.group(0)), isEmpty);
    });

    test('metadados e ajuda (pt e en)', () {
      final meta = radMeta['TTextos']!;
      expect(meta.nonVisual, isTrue);
      expect(meta.prop('Lang')!.def, 'en');
      expect(meta.prop('Items'), isNotNull);
      for (final prop in ['Lang', 'Items']) {
        expect(propHelp('TTextos', prop, lang: 'pt'), isNotEmpty);
        expect(propHelp('TTextos', prop, lang: 'en'), isNotEmpty);
      }
    });
  });
}
