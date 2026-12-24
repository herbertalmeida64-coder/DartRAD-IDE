// Testes de COMPORTAMENTO dos formulários importados de lib/screens/chaves_listas.dart. Correm
// no portão (tool/portao.dart), na cópia da fixture, depois de importada: aqui o pacote
// `padroes` e a pasta lib/forms ainda não existem, por isso não entram na análise nem na suíte
// do DartRAD.
//
// O que guardam: uma lista só refaz os itens quando a chave muda, e a chave tem de ter a
// coleção de origem MAIS o que os itens leem. Três perguntas por lista:
//   - nada mudou → os itens são os mesmos objetos (não se refazem a cada aviso);
//   - mudou a língua (ou o dia) → os itens refazem-se, com os textos novos;
//   - a coleção ganhou um elemento → ele aparece.
import 'package:flutter/cupertino.dart' show CupertinoLocalizations, DefaultCupertinoLocalizations;
import 'package:flutter/material.dart';
import 'package:flutter_test/flutter_test.dart';
import 'package:padroes/forms/form_board.dart';
import 'package:padroes/forms/form_series.dart';
import 'package:padroes/rad/dartrad.dart';
import 'package:padroes/screens/chaves_listas.dart';
import 'package:provider/provider.dart';
import 'package:provider/single_child_widget.dart';

/// Os textos do Material em inglês para qualquer língua (o teste não traz flutter_localizations).
class _Material extends LocalizationsDelegate<MaterialLocalizations> {
  const _Material();
  @override
  bool isSupported(Locale locale) => true;
  @override
  Future<MaterialLocalizations> load(Locale locale) => DefaultMaterialLocalizations.load(locale);
  @override
  bool shouldReload(_Material old) => false;
}

class _Cupertino extends LocalizationsDelegate<CupertinoLocalizations> {
  const _Cupertino();
  @override
  bool isSupported(Locale locale) => true;
  @override
  Future<CupertinoLocalizations> load(Locale locale) => DefaultCupertinoLocalizations.load(locale);
  @override
  bool shouldReload(_Cupertino old) => false;
}

Widget _app(ValueNotifier<Locale> locale, TForm form, List<SingleChildWidget> providers) => MultiProvider(
  providers: providers,
  child: ValueListenableBuilder<Locale>(
    valueListenable: locale,
    builder: (_, l, _) => MaterialApp(
      localizationsDelegates: const [_Material(), _Cupertino()],
      supportedLocales: const [Locale('pt'), Locale('en')],
      locale: l,
      home: Material(child: form.widget()),
    ),
  ),
);

/// Muda a língua como uma app DartRAD: a do MaterialApp e a da Application.
Future<void> _setLanguage(WidgetTester tester, ValueNotifier<Locale> locale, String code) async {
  locale.value = Locale(code);
  Application.locale = Locale(code);
  await tester.pump();
  await tester.pump(const Duration(milliseconds: 20));
}

int _n(String text) => find.text(text).evaluate().length;
int _has(String part) => find.textContaining(part).evaluate().length;

bool _same(List<TControl> a, List<TControl> b) =>
    a.isNotEmpty && a.length == b.length && [for (var i = 0; i < a.length; i++) identical(a[i], b[i])].every((x) => x);

void main() {
  setUp(() => Application.locale = const Locale('pt'));

  group('Avisos (lista sobre groups.current; o cartão lê a tradução e a língua)', () {
    late PostsModel vm;
    late Clock clock;
    late ValueNotifier<Locale> locale;
    late TFormBoard form;

    Future<void> open(WidgetTester tester) async {
      vm = PostsModel(const [
        Post('Culto de domingo', '2026-12-06', pinned: true),
        Post('Retiro', '2026-12-20'),
        Post('Bazar', '2026-11-28', pinned: true),
      ]);
      clock = Clock('2026-12-05');
      locale = ValueNotifier(const Locale('pt'));
      form = TFormBoard();
      await tester.pumpWidget(
        _app(locale, form, [ChangeNotifierProvider<PostsModel>.value(value: vm), Provider<Clock>.value(value: clock)]),
      );
      await tester.pump(const Duration(milliseconds: 20));
    }

    testWidgets('abre em português, com os atuais e os anteriores', (tester) async {
      await open(tester);
      expect(form.listaCurrent.controls, hasLength(2));
      expect(form.listaPrevious.controls, hasLength(1));
      expect(_n('Fixado'), 2);
      expect(_has('Publicado em'), 3);
      expect(_n('Anteriores'), 1);
    });

    testWidgets('nada mudou: os cartões são os mesmos', (tester) async {
      await open(tester);
      final current = [...form.listaCurrent.controls], previous = [...form.listaPrevious.controls];
      vm.touch();
      await tester.pump();
      vm.touch();
      await tester.pump();
      expect(_same(current, form.listaCurrent.controls), isTrue, reason: 'os atuais refizeram-se sem nada mudar');
      expect(_same(previous, form.listaPrevious.controls), isTrue, reason: 'os anteriores refizeram-se sem nada mudar');
    });

    testWidgets('mudar a língua refaz os cartões, com os textos novos', (tester) async {
      await open(tester);
      await _setLanguage(tester, locale, 'en');
      expect(_n('Earlier'), 1, reason: 'o texto do ecrã');
      expect(_n('Pinned'), 2, reason: 'os cartões ficaram na língua antiga');
      expect(_n('Fixado'), 0);
      expect(_has('Published on'), 3);
      expect(_has('Publicado em'), 0);
      expect(_has('(en)'), 3, reason: 'a língua que o cartão lê');
      // e depois disso voltam a ficar estáveis
      final current = [...form.listaCurrent.controls];
      vm.touch();
      await tester.pump();
      expect(_same(current, form.listaCurrent.controls), isTrue);
    });

    testWidgets('um aviso novo aparece', (tester) async {
      await open(tester);
      vm.add(const Post('Ensaio do coro', '2026-12-12'));
      await tester.pump();
      expect(form.listaCurrent.controls, hasLength(3));
      expect(_n('Ensaio do coro'), 1);
    });

    testWidgets('outro dia: o que acabou passa para os anteriores', (tester) async {
      await open(tester);
      clock.today = '2026-12-07';
      vm.touch();
      await tester.pump();
      expect(form.listaCurrent.controls, hasLength(1));
      expect(form.listaPrevious.controls, hasLength(2));
    });
  });

  group('Estudos (lista sobre uma coleção que vem de um controller que avisa)', () {
    late SeriesController c;
    late Clock clock;
    late ValueNotifier<Locale> locale;
    late TFormSeries form;

    Future<void> open(WidgetTester tester) async {
      c = SeriesController(const [
        Section('Série Um', ['Estudo 1', 'Estudo 2']),
        Section(null, ['Estudo solto']),
      ]);
      clock = Clock('2026-12-05');
      locale = ValueNotifier(const Locale('pt'));
      form = TFormSeries();
      await tester.pumpWidget(
        _app(locale, form, [
          ChangeNotifierProvider<SeriesController>.value(value: c),
          Provider<Clock>.value(value: clock),
        ]),
      );
      await tester.pump(const Duration(milliseconds: 20));
    }

    testWidgets('abre em português, com as duas secções', (tester) async {
      await open(tester);
      expect(form.listaSections.controls, hasLength(2));
      expect(_n('Série Um'), 1);
      expect(_n('Outros estudos'), 1);
      expect(_has('2026-12-05 (pt)'), 3);
    });

    testWidgets('nada mudou: as secções são as mesmas', (tester) async {
      await open(tester);
      final sections = [...form.listaSections.controls];
      c.touch();
      await tester.pump();
      c.touch();
      await tester.pump();
      expect(_same(sections, form.listaSections.controls), isTrue, reason: 'as secções refizeram-se sem nada mudar');
    });

    testWidgets('uma secção nova (do controller, que avisa) aparece', (tester) async {
      await open(tester);
      c.add(const Section('Série Dois', ['Estudo 3']));
      await tester.pump();
      expect(form.listaSections.controls, hasLength(3), reason: 'a lista ficou estável demais');
      expect(_n('Série Dois'), 1);
      expect(_n('Estudo 3'), 1);
    });

    testWidgets('mudar a língua refaz as secções, com os textos novos', (tester) async {
      await open(tester);
      await _setLanguage(tester, locale, 'en');
      expect(_n('Other studies'), 1);
      expect(_n('Outros estudos'), 0);
      expect(_has('(en)'), 3, reason: 'a língua que a linha do estudo lê');
    });

    testWidgets('um cartão fora das listas também muda de língua, e acompanha os dados', (tester) async {
      await open(tester);
      expect(_n('Séries: 2'), 1);
      await _setLanguage(tester, locale, 'en');
      expect(_n('Series: 2'), 1, reason: 'o cartão ficou na língua antiga');
      c.add(const Section('Série Dois', ['Estudo 3']));
      await tester.pump();
      expect(_n('Series: 3'), 1);
    });

    testWidgets('outro dia refaz as linhas dos estudos', (tester) async {
      await open(tester);
      clock.today = '2026-12-07';
      c.touch();
      await tester.pump();
      expect(_has('2026-12-07'), 3);
    });
  });
}
