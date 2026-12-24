// Nenhum teste, portão ou guião corre com o APPDATA nem o LOCALAPPDATA verdadeiros (regra do Líder, 09/12):
// uma corrida de testes sobre o 626688c reescreveu o settings.json do utilizador. Aqui prova-se a guarda
// (test/flutter_test_config.dart) e o ambiente com que o portão se relança, sem gravar nada no APPDATA.
import 'package:flutter_test/flutter_test.dart';
import 'package:path/path.dart' as p;

import '../tool/appdata_isolado.dart';

void main() {
  const perfil = r'C:\Users\alguem';
  const real = {
    'USERPROFILE': perfil,
    'APPDATA': r'C:\Users\alguem\AppData\Roaming',
    'LOCALAPPDATA': r'C:\Users\alguem\AppData\Local',
  };

  group('a guarda dos testes', () {
    test('acusa as definições no APPDATA verdadeiro', () {
      final v = appDataViolations(real, [r'C:\Users\alguem\AppData\Roaming\DartRAD\settings.json']);
      expect(v, hasLength(1));
    });

    test('acusa um ficheiro no LOCALAPPDATA verdadeiro, mesmo com outra caixa nas letras', () {
      final v = appDataViolations(real, [r'c:\users\ALGUEM\appdata\local\DartRAD\x.json']);
      expect(v, hasLength(1));
    });

    test('deixa passar o APPDATA temporário', () {
      final tmp = {...real, 'APPDATA': r'C:\Temp\iso\Roaming', 'LOCALAPPDATA': r'C:\Temp\iso\Local'};
      final v = appDataViolations(tmp, [r'C:\Temp\iso\Roaming\DartRAD\settings.json']);
      expect(v, isEmpty);
    });

    test('sem USERPROFILE (fora do Windows) não acusa nada', () {
      expect(appDataViolations(const {}, ['/home/x/.config/DartRAD/settings.json']), isEmpty);
    });

    test('a mensagem diz o que fazer', () {
      final m = appDataGuardMessage([r'C:\Users\alguem\AppData\Roaming\DartRAD\settings.json']);
      expect(m, contains('APPDATA'));
      expect(m, contains('LOCALAPPDATA'));
      expect(m, contains('PUB_CACHE'));
    });
  });

  group('o ambiente do portão', () {
    test('troca o APPDATA e o LOCALAPPDATA e fixa o PUB_CACHE no verdadeiro', () {
      final env = isolatedEnvironment(real, r'C:\Temp\iso')!;
      expect(env['APPDATA'], p.join(r'C:\Temp\iso', 'Roaming'));
      expect(env['LOCALAPPDATA'], p.join(r'C:\Temp\iso', 'Local'));
      expect(env['PUB_CACHE'], p.join(r'C:\Users\alguem\AppData\Local', 'Pub', 'Cache'));
      expect(env[isolatedMarker], '1');
      // A cache do analisador vive no LOCALAPPDATA verdadeiro (.dartServer): sem ela, o banco demora o dobro.
      expect(env['ANALYZER_STATE_LOCATION_OVERRIDE'], p.join(real['LOCALAPPDATA']!, '.dartServer'));
      expect(appDataViolations(env, [p.join(env['APPDATA']!, 'DartRAD', 'settings.json')]), isEmpty);
    });

    test('mantém um PUB_CACHE já escolhido', () {
      final env = isolatedEnvironment({...real, 'PUB_CACHE': r'D:\pub'}, r'C:\Temp\iso')!;
      expect(env['PUB_CACHE'], r'D:\pub');
    });

    test('mantém uma cache do analisador já escolhida', () {
      final env = isolatedEnvironment({...real, 'ANALYZER_STATE_LOCATION_OVERRIDE': r'D:\ds'}, r'C:\Temp\iso')!;
      expect(env['ANALYZER_STATE_LOCATION_OVERRIDE'], r'D:\ds');
    });

    test('já isolado: não se relança outra vez', () {
      expect(isolatedEnvironment({...real, isolatedMarker: '1'}, r'C:\Temp\iso'), isNull);
    });
  });

  group('pastas do utilizador fora do APPDATA', () {
    test('o TEMP do Windows (dentro do LOCALAPPDATA) é uma pasta temporária: passa', () {
      final tmp = {...real, 'APPDATA': r'C:\Users\alguem\AppData\Local\Temp\iso\Roaming'};
      expect(appDataViolations(tmp, [r'C:\Users\alguem\AppData\Local\Temp\iso\Roaming\DartRAD\settings.json']),
          isEmpty);
    });

    test('o OPENJARVIS_HOME só conta como isolado fora do perfil', () {
      expect(isOutsideUserProfile(real, 'OPENJARVIS_HOME'), isFalse, reason: 'não definido: ~/.openjarvis');
      expect(isOutsideUserProfile({...real, 'OPENJARVIS_HOME': r'C:\Users\alguem\.openjarvis'}, 'OPENJARVIS_HOME'),
          isFalse);
      expect(isOutsideUserProfile({...real, 'OPENJARVIS_HOME': r'D:\oj'}, 'OPENJARVIS_HOME'), isTrue);
    });
  });

  // m5-ide-1-2-9 (ordem do Líder, 11/12 20:47): o portão perdeu pastas temporárias a meio no %TEMP% partilhado.
  // Cada corrida (portão, frente, testes) leva o seu TEMP/TMP numa pasta própria, como o APPDATA.
  group('o TEMP de cada corrida', () {
    const temp = r'C:\Users\alguem\AppData\Local\Temp';

    test('o ambiente isolado leva o TEMP e o TMP numa pasta própria, dentro da pasta da corrida', () {
      final env = isolatedEnvironment({...real, 'TEMP': temp, 'TMP': temp}, r'C:\Temp\iso')!;
      expect(env['TEMP'], p.join(r'C:\Temp\iso', 'Temp'));
      expect(env['TMP'], env['TEMP'], reason: 'o Windows lê primeiro o TMP');
      expect(tempViolation(env), isNull);
    });

    test('a guarda acusa o TEMP partilhado (o do perfil), mesmo com outra caixa nas letras', () {
      expect(tempViolation({...real, 'TEMP': temp, 'TMP': temp}), isNotNull);
      expect(tempViolation({...real, 'TEMP': r'c:\users\ALGUEM\appdata\local\temp\', 'TMP': r'C:\x'}), isNotNull);
      expect(tempViolation({...real, 'TEMP': r'C:\x', 'TMP': temp}), isNotNull);
    });

    test('uma subpasta própria passa; sem TEMP nem TMP acusa; fora do Windows não acusa', () {
      expect(tempViolation({...real, 'TEMP': '$temp\\dartrad_iso_1\\Temp', 'TMP': '$temp\\dartrad_iso_1\\Temp'}), isNull);
      expect(tempViolation(real), isNotNull);
      expect(tempViolation(const {}), isNull);
    });

    test('a mensagem da guarda diz como pôr o TEMP e o TMP', () {
      final m = appDataGuardMessage([temp]);
      expect(m, contains(r'$env:TEMP='));
      expect(m, contains(r'$env:TMP='));
    });
  });
}
