// Traduções para inglês do aviso de confiança para executar um projeto de fora (o diálogo e as mensagens
// do controlador), à parte de ide_en.dart, que as junta.
const ideStringsEnConfianca = <String, String>{
  'Este projeto não foi criado neste PC': 'This project was not created on this PC',
  'Confias neste projeto?': 'Do you trust this project?',
  'Executar mesmo assim': 'Run anyway',
  'Sem Dart livre nos formulários.': 'No free Dart in the forms.',
  'Encontrámos: {0}.': 'We found: {0}.',
  '{0} ações «Código Dart»': '{0} "Dart code" actions',
  '{0} expressões': '{0} expressions',
  '{0} textos com expressões dentro': '{0} texts with expressions inside',
  '{0} widgets escritos à mão': '{0} hand-written widgets',
  'Texto com expressão': 'Text with expression',
  'Widget à mão': 'Hand-written widget',
  '{0} ficheiros .dart do projeto não foram verificados.': '{0} .dart files of the project were not checked.',
  'e mais {0}': 'and {0} more',
  'Executá-lo corre código Dart que veio dentro do projeto, incluindo texto dos formulários que parece dados mas é código. Só avances se confias em quem o fez.':
      'Running it runs Dart code that came inside the project, including form text that looks like data but is code. Only go on if you trust whoever made it.',
  'Compilá-lo corre código que veio dentro do projeto, incluindo texto dos formulários que parece dados mas é código. Só avances se confias em quem o fez.':
      'Building it runs code that came inside the project, including form text that looks like data but is code. Only go on if you trust whoever made it.',
  'Correr os testes corre código Dart que veio dentro do projeto, incluindo texto dos formulários que parece dados mas é código. Só avances se confias em quem o fez.':
      'Running the tests runs Dart code that came inside the project, including form text that looks like data but is code. Only go on if you trust whoever made it.',
  'O projeto importado traz código Dart de fora, incluindo texto dos formulários que parece dados mas é código. O código da app de origem fica nos ficheiros .dart das unidades, que a marca não verifica. Se confias, não se volta a perguntar até um destes ficheiros mudar; se não, pergunta-se no primeiro Executar.':
      'The imported project brings Dart code from outside, including form text that looks like data but is code. The code of the original app stays in the .dart files of the units, which the trust does not check. If you trust it, you are not asked again until one of these files changes; if not, you are asked on the first Run.',
  'Este projeto não foi criado neste PC e ainda não confiaste nele: não se executa.':
      'This project was not created on this PC and you have not trusted it yet: it is not run.',
  'Cancelado: o projeto não foi executado.': 'Canceled: the project was not run.',
  'O projeto mudou enquanto o via: tenta outra vez.': 'The project changed while you were looking at it: try again.',
  'O projeto mudou enquanto o via: o primeiro Executar volta a perguntar.':
      'The project changed while you were looking at it: the first Run asks again.',
  'Importado sem confiança: o primeiro Executar volta a perguntar.':
      'Imported without trust: the first Run asks again.',
  'O projeto tem caracteres invisíveis ou de direção do texto no código dos formulários: não se pede confiança.':
      'The project has invisible or text-direction characters in the form code: trust is not asked.',
  'Não foi possível guardar a confiança do projeto: {0}': 'Could not save the trust of the project: {0}',
  'Não foi possível atualizar a confiança do projeto: {0}': 'Could not update the trust of the project: {0}',
  ' ({0} linhas)': ' ({0} lines)',
  'O .dart_tool ou o build não são os que o IDE deixou: volta a perguntar.':
      'The .dart_tool or the build are not the ones the IDE left: asking again.',
  'Sim, apagar .dart_tool e build': 'Yes, delete .dart_tool and build',
  '{0} ficheiros .dart de dependências path: também não foram verificados.':
      '{0} .dart files of path: dependencies were not checked either.',
  'Corre na compilação e fica coberto pela confiança (ficheiros): {0}.':
      'Runs at build time and is covered by the trust (files): {0}.',
  'Não foi possível verificar a confiança do projeto: {0}': 'Could not check the trust of the project: {0}',
  'A confiança cobre os formulários, o .radproj, o dartrad_design, os pubspec, a pasta hook e tudo o que corre em windows e android (menos o gerado e os dados), e o mesmo nas dependências path:: se algum mudar, volta-se a perguntar. Os ficheiros .dart de lib e test não entram.':
      'The trust covers the forms, the .radproj, dartrad_design, the pubspec files, the hook folder and everything that runs in windows and android (except the generated and the data), and the same in the path: dependencies: if any changes, you are asked again. The .dart files in lib and test are not covered.',
  'O projeto traz pastas geradas de fora (há .dart_tool/build vindos de fora): o botão apaga-as e o IDE faz um pub get antes de executar.':
      'The project brings generated folders from outside (.dart_tool/build from outside): the button deletes them and the IDE runs a pub get before running.',
  'Há .dart_tool/build vindos de fora: o IDE apaga-os e faz um pub get antes de executar.':
      '.dart_tool/build from outside: the IDE deletes them and runs a pub get before running.',
  'Apagar .dart_tool e build e executar': 'Delete .dart_tool and build and run',
  'Apagar .dart_tool e build e compilar': 'Delete .dart_tool and build and build',
  'Apagar .dart_tool e build e correr os testes': 'Delete .dart_tool and build and run the tests',
  'Não foi possível apagar {0}: {1}': 'Could not delete {0}: {1}',
  'Dependências git: sem commit fixo no pubspec.lock ({0}): esta confiança não fica guardada, pergunta-se de cada vez.':
      'git: dependencies with no pinned commit in pubspec.lock ({0}): this trust is not saved, you are asked every time.',
  'A confiança não fica guardada (há uma ligação, ficheiros demais ou grandes demais, uma dependência git: sem commit fixo ou um pubspec que não se lê): volta-se a perguntar de cada vez.':
      'The trust is not saved (there is a link, too many or too large files, a git: dependency with no pinned commit or a pubspec that cannot be read): you are asked every time.',
  ' (cortado)': ' (cut)',
  'Dependências de fora (o pubspec):': 'Outside dependencies (the pubspec):',
  'O projeto tem mais Dart livre nos formulários do que o aviso consegue mostrar (mais de 500 coisas, ou um texto cortado): não se pede confiança.':
      'The project has more free Dart in the forms than the notice can show (over 500 things, or a cut text): trust is not asked.',
  'Um formulário do projeto não se pôde ler (grande demais, estragado ou estranho): não se pede confiança.':
      'A form of the project could not be read (too large, damaged or odd): trust is not asked.',
};
