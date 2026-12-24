// O resumo do projeto que vai ao modelo (ver_projeto do Claude e dos compatíveis, e o pedido do LaLa) não leva a
// pasta do perfil do utilizador (que tem o nome da conta): vai como C:\Users\utilizador. A API local
// (/api/estado, só no PC) mantém o caminho verdadeiro (Segurança, 11/12).
import 'dart:io';

import 'package:dartrad_studio/assistant/assistant_settings.dart';
import 'package:dartrad_studio/assistant/assistant_tools.dart';
import 'package:dartrad_studio/core/codegen.dart';
import 'package:dartrad_studio/core/model.dart';
import 'package:dartrad_studio/core/project_io.dart';
import 'package:dartrad_studio/ide/controller.dart';
import 'package:flutter_test/flutter_test.dart';

void main() {
  final perfil = Platform.environment['USERPROFILE'] ?? r'C:\Users\ana';
  final pasta = '$perfil\\Documents\\DartRAD\\Lojas';

  AssistantTools tools() {
    final ctl = StudioController(settings: StudioSettings(), runtimeSource: '');
    ctl.loadInMemory(RadProject(dir: pasta, name: 'Lojas', forms: ['Form1'], mainForm: 'Form1'), [
      (root: newFormModel('Form1'), code: initialUserUnit('Form1')),
    ]);
    return AssistantTools(ctl, AssistantSettings());
  }

  test('o resumo para o modelo não leva a pasta do perfil', () {
    final t = tools().overviewText();
    expect(t.toLowerCase(), isNot(contains(perfil.toLowerCase())));
    expect(t, contains(r'C:\Users\utilizador\Documents\DartRAD\Lojas'));
  });

  test('a ferramenta ver_projeto (Claude e compatíveis) também não', () async {
    final r = await tools().run('ver_projeto', const {});
    expect(r.text.toLowerCase(), isNot(contains(perfil.toLowerCase())));
  });

  test('hideUserProfileIn troca a pasta do perfil em qualquer sítio de um texto, com \\ ou /, sem olhar a maiúsculas', () {
    const home = r'C:\Users\exemplo';
    expect(
      hideUserProfileIn(r'lib\x.dart: erro em C:\Users\exemplo\p\a.dart:3 e c:/users/EXEMPLO/p/b.dart', home: home),
      r'lib\x.dart: erro em C:\Users\utilizador\p\a.dart:3 e C:\Users\utilizador/p/b.dart',
    );
    expect(hideUserProfileIn(r'C:\Users\exemplot\x', home: home), r'C:\Users\exemplot\x', reason: 'só a pasta inteira');
    expect(hideUserProfileIn('sem caminhos', home: home), 'sem caminhos');
  });

  test('ler_mensagens (Claude e compatíveis) não leva a pasta do perfil, e os erros do resumo também não', () async {
    final t = tools();
    t.ctl.log('Erro: $pasta\\lib\\forms\\form1.dart:12: falta ;', MsgKind.error);
    t.ctl.log('flutter: a ler ${pasta.replaceAll(r'\', '/')}/pubspec.yaml');
    final r = await t.run('ler_mensagens', const {});
    expect(r.text.toLowerCase(), isNot(contains(perfil.toLowerCase())));
    expect(r.text.toLowerCase(), isNot(contains(perfil.replaceAll(r'\', '/').toLowerCase())));
    expect(r.text, contains(r'C:\Users\utilizador'));
    expect(t.overviewText().toLowerCase(), isNot(contains(perfil.toLowerCase())));
  });

  test('a API local (no PC) mantém o caminho verdadeiro', () {
    expect(tools().overviewText(null, true), contains(pasta));
  });
}
