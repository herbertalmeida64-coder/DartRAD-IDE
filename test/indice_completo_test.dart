// m3-lancamento-21 (critério 5): o build pára se o índice de uma biblioteca ficar incompleto. O rag.py do
// LaLa engole um erro do Ollama a meio (a pesquisa fica só por palavras nesses trechos) e o indexador sai
// com 0; quem confere é o installer\conferir_indice.py: tantos vetores como trechos, de um só modelo.
@TestOn('windows')
library;

import 'dart:convert';
import 'dart:io';

import 'package:flutter_test/flutter_test.dart';
import 'package:path/path.dart' as p;

final _conferir = p.absolute('installer', 'conferir_indice.py');

// Os mesmos caminhos por omissão do preparar_biblioteca.ps1.
const _lala = r'C:\Projetos\DartRAD Studio\LaLa';
final _pythonDoLaLa = p.join(_lala, 'OpenJarvis', '.venv', 'Scripts', 'python.exe');
final _gui = p.join(_lala, 'gui');
final _semLaLa = !File(_pythonDoLaLa).existsSync() || !File(p.join(_gui, 'rag.py')).existsSync();

String _ler(String rel) => utf8.decode(File(rel).readAsBytesSync()).replaceAll('\r\n', '\n');

void main() {
  late Directory tmp;
  setUp(() => tmp = Directory.systemTemp.createTempSync('indice_completo_'));
  tearDown(() => tmp.deleteSync(recursive: true));

  Future<(int, String)> conferir(List<String> indices) async {
    final r = await Process.run('python', ['-I', _conferir, ...indices]);
    return (r.exitCode, '${r.stdout}${r.stderr}');
  }

  /// Um índice com a tabela `trechos` do rag.py; [linhas] são (modelo, número de bytes do vetor ou null).
  String indice(String nome, List<(String, int?)> linhas) {
    final f = p.join(tmp.path, nome);
    final r = Process.runSync('python', [
      '-I',
      '-c',
      'import json,sqlite3,sys\n'
          'db=sqlite3.connect(sys.argv[1])\n'
          'db.execute("CREATE TABLE trechos (id INTEGER PRIMARY KEY, rel TEXT, ini INT, fim INT, texto TEXT, modelo TEXT, vetor BLOB)")\n'
          'for m,n in json.loads(sys.argv[2]):\n'
          ' db.execute("INSERT INTO trechos (rel,ini,fim,texto,modelo,vetor) VALUES (?,1,1,?,?,?)",("a","t",m,None if n is None else b"x"*n))\n'
          'db.commit(); db.close()',
      f,
      jsonEncode([for (final (m, n) in linhas) [m, n]]),
    ]);
    expect(r.exitCode, 0, reason: '${r.stderr}');
    return f;
  }

  group('installer\\conferir_indice.py', () {
    test('um índice completo passa e diz os números', () async {
      final (codigo, saida) = await conferir([indice('bom.sqlite', [('m', 8), ('m', 8)])]);
      expect(codigo, 0, reason: saida);
      expect(saida, contains('2 de 2'));
    });

    test('um trecho sem vetor fecha (código 3)', () async {
      final (codigo, saida) = await conferir([indice('meio.sqlite', [('m', 8), ('', null)])]);
      expect(codigo, 3, reason: saida);
      expect(saida, contains('1 de 2'));
    });

    test('sem trechos, com dois modelos ou com vetores de tamanhos diferentes fecha (código 3)', () async {
      for (final mau in [
        indice('vazio.sqlite', []),
        indice('modelos.sqlite', [('m', 8), ('n', 8)]),
        indice('tamanhos.sqlite', [('m', 8), ('m', 4)]),
      ]) {
        final (codigo, saida) = await conferir([mau]);
        expect(codigo, 3, reason: '$mau: $saida');
      }
    });

    test('basta um índice mau entre vários para fechar', () async {
      final (codigo, _) = await conferir([
        indice('b1.sqlite', [('m', 8)]),
        indice('b2.sqlite', [('', null)]),
      ]);
      expect(codigo, 3);
    });

    test('um ficheiro que falta ou que não é um índice, ou nenhum ficheiro, dá código 2', () async {
      final lixo = File(p.join(tmp.path, 'lixo.sqlite'))..writeAsStringSync('não é sqlite');
      final falta = p.join(tmp.path, 'falta.sqlite');
      expect((await conferir([falta])).$1, 2);
      expect(File(falta).existsSync(), isFalse, reason: 'só lê: não cria o ficheiro');
      expect((await conferir([lixo.path])).$1, 2);
      expect((await conferir([])).$1, 2);
    });
  });

  test('com um Ollama falso que falha a meio, o indexador do LaLa sai sem erro e o conferir fecha', () async {
    var pedidos = 0;
    var falhar = true;
    final ollama = await HttpServer.bind(InternetAddress.loopbackIPv4, 0);
    addTearDown(() => ollama.close(force: true));
    ollama.listen((req) async {
      final corpo = await utf8.decoder.bind(req).join();
      Object resposta = {
        'models': [
          {'name': 'qwen3-embedding:0.6b'},
        ],
      };
      if (req.uri.path == '/api/embed') {
        final textos = (jsonDecode(corpo) as Map)['input'] as List;
        if (textos.isNotEmpty && ++pedidos == 2 && falhar) req.response.statusCode = 500;
        resposta = {
          'embeddings': [for (final _ in textos) List.filled(4, 1.0)],
        };
      }
      req.response.write(jsonEncode(resposta));
      await req.response.close();
    });
    // 30 ficheiros: dois lotes de 24 no rag.py.
    final projeto = Directory(p.join(tmp.path, 'projeto'))..createSync();
    for (var i = 0; i < 30; i++) {
      File(p.join(projeto.path, 'f$i.md')).writeAsStringSync('# Ficheiro $i\n\nTexto do ficheiro $i.\n');
    }
    final perfil = Directory(p.join(tmp.path, 'perfil', 'rag'))..createSync(recursive: true);
    Future<ProcessResult> indexar() => Process.run(
      _pythonDoLaLa,
      [
        '-c',
        'import json,sys\n'
            'sys.path.insert(0,sys.argv[1])\n'
            'import rag\n'
            'rag.OLLAMA=sys.argv[2]\n'
            'print(json.dumps(rag.indexar({"nome":"Prova","caminho":sys.argv[3]})))',
        _gui,
        'http://127.0.0.1:${ollama.port}',
        projeto.path,
      ],
      environment: {'OPENJARVIS_HOME': perfil.parent.path, 'PYTHONIOENCODING': 'utf-8', 'PYTHONDONTWRITEBYTECODE': '1'},
    );

    final sqlite = p.join(perfil.path, 'prova.sqlite');
    final r = await indexar();
    expect(r.exitCode, 0, reason: 'o erro é engolido: ${r.stderr}');
    final (codigo, saida) = await conferir([sqlite]);
    expect(codigo, 3, reason: saida);
    expect(saida, contains('24 de 30'));

    // Com o Ollama bom, a segunda passagem completa o índice.
    falhar = false;
    expect((await indexar()).exitCode, 0);
    final (bom, texto) = await conferir([sqlite]);
    expect(bom, 0, reason: texto);
    expect(texto, contains('30 de 30'));
  }, skip: _semLaLa ? 'precisa do Python e do rag.py do LaLa' : false);

  group('ligação aos guiões', () {
    test('o preparar_biblioteca confere os dois índices antes de os juntar ao pacote', () {
      final prep = _ler(p.join('installer', 'preparar_biblioteca.ps1'));
      final i = prep.indexOf('conferir_indice.py');
      expect(i, greaterThan(prep.indexOf(r'tool\jarvis_indexar.py')));
      expect(i, lessThan(prep.indexOf("Write-Host '3/3")));
    });

    test('o compilar_setup confere os do pacote antes do ISCC, também com -SemBiblioteca', () {
      final setup = _ler(p.join('installer', 'compilar_setup.ps1'));
      final i = setup.indexOf("'conferir_indice.py'");
      expect(i, greaterThan(setup.indexOf(r"foreach ($f in 'pacote\acervo\dartrad\BIBLIOTECA.json'")),
          reason: r'fora do if ($SemBiblioteca)');
      expect(i, lessThan(setup.indexOf('Invoke-IsccPeloTemp -Iscc')));
      expect(setup.substring(i), contains(r'pacote\rag\dartrad-studio.sqlite'));
      expect(setup.substring(i), contains(r'pacote\rag\flutter-e-dart.sqlite'));
    });
  });
}
