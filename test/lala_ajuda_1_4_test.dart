// lala-ide-1-4-7: a Ajuda, a FAQ e as Novidades dizem o que o LaLa do IDE é desde a 1.4 (fala direto com o
// Ollama deste PC, sem ponte nem «Ligar o LaLa») e que o LaLa completo se instala à parte (link do Marketing).
import 'dart:io';

import 'package:flutter_test/flutter_test.dart';

String _ler(String f) => File(f).readAsStringSync().replaceAll('\r\n', '\n');

void main() {
  for (final lang in ['pt', 'en']) {
    final pt = lang == 'pt';
    final dir = pt ? 'Docs/ajuda' : 'Docs/ajuda/en';

    test('o capítulo dos assistentes descreve o LaLa direto ao Ollama, sem a ponte ($lang)', () {
      final t = _ler('$dir/13-assistentes.md');
      for (final velho in pt ? ['ponte', 'Ligar o LaLa', '8765'] : ['bridge', 'Connect LaLa', '8765']) {
        expect(t, isNot(contains(velho)), reason: velho);
      }
      expect(t, contains('127.0.0.1:11434'));
      // O painel fala direto com o Ollama (opção C): não há um motor do LaLa no IDE.
      expect(t, isNot(contains(pt ? 'só o motor' : 'only the engine')));
      expect(t, contains(pt ? 'https://lala.vbcsoftsuite.com/pt/' : 'https://lala.vbcsoftsuite.com/'));
      expect(t, contains(pt ? 'O LaLa completo, com voz, instala-se à parte.' : 'The full LaLa, with voice, installs separately.'));
    });

    test('o Começar diz onde o setup instala e onde ficam as bibliotecas do LaLa do IDE ($lang)', () {
      final t = _ler('$dir/01-comecar.md');
      expect(t, contains(r'C:\VBC SoftSuite\DartRAD IDE'));
      expect(t, contains(r'%LOCALAPPDATA%\DartRAD\lala'));
      expect(t, isNot(contains('.openjarvis')));
      expect(t, isNot(contains(pt ? 'é desinstalada' : 'uninstalled first')));
      // Numa atualização o setup não mostra a página da pasta: não se promete essa escolha.
      expect(t, isNot(contains(pt ? 'escolheres outra' : 'pick another')));
      expect(_ler('$dir/novidades.md').split('\n## ')[1], isNot(contains(pt ? 'outra pasta' : 'different folder')));
      // m3-lancamento-13: o setup nunca corre o desinstalador da 0.4; a pasta antiga apaga-se à mão.
      expect(t, contains(pt ? 'não desinstala a versão 0.4' : 'does not uninstall version 0.4'));
    });

    test('o README descreve o LaLa do IDE sem a ponte nem o código de acesso ($lang)', () {
      final t = _ler(pt ? 'README.pt.md' : 'README.md');
      final sec = t.split(pt ? '\n## Assistente\n' : '\n## Assistant\n')[1].split('\n## ').first;
      // (o OpenJarvis é o projeto de origem e fica; «Jarvis» sozinho era o nome antigo do LaLa)
      expect(sec, isNot(matches(RegExp(r'\bJarvis\b'))));
      for (final velho in ['8765', 'ponte_token', '.openjarvis', pt ? 'ponte' : 'bridge']) {
        expect(sec, isNot(contains(velho)), reason: velho);
      }
      for (final novo in ['127.0.0.1:11434', 'qwen3:4b', r'%LOCALAPPDATA%\DartRAD\lala']) {
        expect(sec, contains(novo), reason: novo);
      }
    });

    test('a FAQ e o README avisam do que a desinstalação apaga na pasta do LaLa ($lang)', () {
      // m3-lancamento-23: perda de dados. Até à 1.3.0 a pasta sai inteira e convém copiá-la antes; a 1.4 tira por nome
      // quando não distingue o LaLa da pessoa do nosso (da 1.0.2 à 1.3.0); as nossas bibliotecas saem por inteiro.
      final partes = pt
          ? ['1.3.0', 'a pasta inteira', 'copia-a', 'da 1.0.2 à 1.3.0', 'pelo nome', r'acervo\flutter-dart', 'por inteiro', 'Não guardes ficheiros teus', 'Microsoft Store', 'antes de atualizar ou de desinstalar']
          : ['1.3.0', 'the whole folder', 'copy it', 'from 1.0.2 to 1.3.0', 'by name', r'acervo\flutter-dart', 'as a whole', 'Do not keep files of yours', 'Microsoft Store', 'before you update or uninstall'];
      for (final f in ['$dir/faq.md', pt ? 'README.pt.md' : 'README.md']) {
        final t = _ler(f).replaceAll(RegExp(r'\s+'), ' ');
        for (final parte in partes) {
          expect(t, contains(parte), reason: '$f: $parte');
        }
        // m3-lancamento-24: num LaLa que não é nosso o setup não mexe nos ficheiros, mas limita o acesso à pasta.
        expect(t, contains(pt ? 'limita o acesso à pasta' : 'limits access to the folder'), reason: f);
        // A consequência (decisão do Líder, 20/12): quem usa esse LaLa noutra conta pode perder o acesso.
        expect(t, contains(pt ? 'Outras contas deste Windows podem deixar de o conseguir abrir.'
            : 'Other accounts on this Windows PC may no longer be able to open it.'), reason: f);
        // A proteção da pasta corre em todas as instalações; sem o componente LaLa, o setup nem avisa (Setup, 20/12).
        expect(t, contains(pt ? 'mesmo que não escolhas o LaLa' : 'even if you do not select LaLa'), reason: f);
        expect(t, contains(pt ? 'sem ele, ou numa instalação silenciosa, não aparece aviso' : 'without it, or in a silent installation, no warning appears'), reason: f);
        expect(t, isNot(contains(pt ? 'não muda nem apaga nada' : 'does not change or delete anything')), reason: f);
        expect(t, isNot(contains(pt ? 'não toca num LaLa' : 'does not touch a LaLa')), reason: f);
      }
    });

    test('a FAQ diz como quem vem da 1.0.0 ou da 1.0.1 recebe o LaLa novo ($lang)', () {
      final t = _ler('$dir/faq.md').replaceAll(RegExp(r'\s+'), ' ');
      expect(t, contains(pt ? 'a 1.0.0 ou a 1.0.1 conta como se não fosse nosso' : '1.0.0 or 1.0.1 counts as not ours'));
      expect(t, contains(pt ? 'muda o nome dessa pasta e corre o setup outra vez' : 'rename that folder and run setup again'));
    });

    test('a FAQ já não manda carregar em «Ligar o LaLa» ($lang)', () {
      final t = _ler('$dir/faq.md');
      expect(t, isNot(contains(pt ? 'Ligar o LaLa' : 'Connect LaLa')));
      expect(t, isNot(contains(pt ? 'abre a ponte' : 'opens the bridge')));
      // A pergunta usa a frase que o painel mostra (assistant.dart, jarvisError).
      expect(t, contains(pt ? '**O painel do LaLa diz «O Ollama não responde».**' : '**The LaLa panel says "Ollama is not answering".**'));
    });

    test('as Novidades abrem a 1.4 em desenvolvimento com o que já está no master ($lang)', () {
      final t = _ler('$dir/novidades.md');
      final heads = RegExp(r'^## (.+)$', multiLine: true).allMatches(t).map((m) => m[1]!).toList();
      expect(heads.take(3), [pt ? '1.4.1 (dezembro de 2026)' : '1.4.1 (December 2026)', pt ? '1.4.0 (dezembro de 2026)' : '1.4.0 (December 2026)', startsWith('1.3.0')]);
      final sec141 = t.split('\n## ')[1];
      final sec = t.split('\n## ')[2];
      for (final parte in ['Ollama', 'TSegmentedButton', 'TScrollHeader', 'flutter.bat', 'Edge', 'C++', '0.4',
        pt ? 'Copiar sem nomes' : 'Copy without names']) {
        expect(sec, contains(parte), reason: parte);
      }
      expect(sec, contains(pt ? 'Uma atualização não apaga' : 'An update does not delete'));
      // m3-lancamento-23: a mudança na desinstalação e o aviso para quem ainda tem uma versão antiga.
      expect(sec, contains(pt ? 'deixa de apagar a pasta do LaLa que não foi instalada por ele' : 'no longer deletes a LaLa folder that it did not install'));
      // Regra do Líder: não se diz que a 1.4 não apaga ficheiros da pessoa sem a exceção das nossas bibliotecas.
      expect(sec, allOf(contains(r'acervo\dartrad'), contains(pt ? 'por inteiro' : 'as a whole')));
      expect(sec, isNot(contains(pt ? 'nunca apaga' : 'never deletes')));
      // O IDE não vigia o instalador da Microsoft: quem quer saber corre o Flutter doctor.
      expect(sec, isNot(contains(pt ? 'O IDE avisa' : 'The IDE lets you know')));
      expect(sec, contains('Flutter doctor'));
      // As alturas do Flutter na paleta (m5-ide-1-4-40) e na barra de título, só com a opção do projeto.
      // Saíram depois do corte da 1.4.0: estão na 1.4.1.
      for (final parte in ['TCheckBox', 'TRadioButton', 'TEdit', 'TitleBarHeight', '56 px', 'PaddingTop', pt ? 'Medidas fiéis ao Flutter' : 'Flutter-faithful sizing']) {
        expect(sec141, contains(parte), reason: parte);
      }
      // As duas alturas só valem no estilo Material: no Windows clássico nada muda, mesmo com a opção (radClassic).
      final estilo = pt ? 'com o estilo Material' : 'with the Material style';
      for (final titulo in pt ? ['Componentes da paleta', 'Barra de título'] : ['Palette components', 'Title bar']) {
        expect(sec141.split('\n').singleWhere((l) => l.startsWith('- **$titulo')), contains(estilo), reason: titulo);
      }
    });
  }

  test('os README e a Ajuda não têm pastas do PC de desenvolvimento nem nomes de conta', () {
    final ajuda = Directory('Docs/ajuda').listSync(recursive: true).whereType<File>().where((f) => f.path.endsWith('.md'));
    // Ficam os exemplos: C:\Users\... e a conta inventada das capturas, C:\Users\utilizador.
    final pessoal = RegExp(r'C:[\\/]Users[\\/](?!\.\.\.|utilizador\b)|C:[\\/]Projetos', caseSensitive: false);
    for (final f in [File('README.pt.md'), File('README.md'), ...ajuda]) {
      expect(pessoal.allMatches(_ler(f.path)).map((m) => m[0]), isEmpty, reason: f.path);
    }
  });

  test('a secção do instalador dos README diz a pasta e o nome do setup de hoje', () {
    for (final f in ['README.pt.md', 'README.md']) {
      final t = _ler(f);
      for (final certo in ['compilar_setup.ps1', 'DartRAD_IDE_', r'C:\VBC SoftSuite\DartRAD IDE', 'SHA-256']) {
        expect(t, contains(certo), reason: '$f: $certo');
      }
      for (final velho in ['DartRAD_Studio_', r'%LOCALAPPDATA%\Programs\DartRAD', 'Instalar.cmd']) {
        expect(t, isNot(contains(velho)), reason: '$f: $velho');
      }
    }
  });
}
