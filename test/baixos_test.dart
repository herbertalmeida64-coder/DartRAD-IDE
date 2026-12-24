// Três LOW pré-existentes que a Segurança registou na L1b (11/12): o moveTo que cancela a edição em silêncio, os
// inteiros não finitos de um .rform no designer e o _numLiteral que troca números enormes sem aviso.
import 'package:dartrad_studio/core/codegen.dart';
import 'package:dartrad_studio/core/meta.dart';
import 'package:dartrad_studio/core/model.dart';
import 'package:dartrad_studio/ide/registry_ui.dart' show jsonToRuntime;
import 'package:dartrad_studio/runtime/dartrad.dart';
import 'package:flutter_test/flutter_test.dart';

TMemTable _tabela() => TMemTable()
  ..setRows([
    {'nome': 'Ana'},
    {'nome': 'Bruno'},
    {'nome': 'Carlos'},
  ]);

void main() {
  group('moveTo com uma edição em curso', () {
    test('por omissão o moveTo cancela a edição (como sempre)', () {
      final t = _tabela()..moveTo(0);
      t.edit();
      t['nome'] = 'Mudado';
      t.moveTo(1);
      expect(t.index, 1);
      expect(t.state, TDataSetState.dsBrowse);
      expect(t.rows.first['nome'], 'Ana');
    });

    test('postAndMove grava a edição e só depois muda de registo (como as caixas de dados do Delphi)', () async {
      final t = _tabela()..moveTo(0);
      t.edit();
      t['nome'] = 'Mudado';
      final ok = await t.postAndMove(2);
      expect(ok, isTrue);
      expect(t.rows.first['nome'], 'Mudado');
      expect(t.index, 2);
      expect(t.state, TDataSetState.dsBrowse);
    });

    test('postAndMove com uma inserção em curso grava o novo registo e vai ao pedido', () async {
      final t = _tabela();
      t.insert({'nome': 'Novo'});
      expect(await t.postAndMove(0), isTrue);
      expect(t.rows.map((r) => r['nome']), ['Ana', 'Bruno', 'Carlos', 'Novo']);
      expect(t.index, 0);
    });

    test('postAndMove: se a gravação falha, a edição fica, não se muda de registo e devolve false', () async {
      final t = _FalhaAoGravar()
        ..setRows([
          {'nome': 'Ana'},
          {'nome': 'Bruno'},
        ]);
      t.onError = (_) {};
      t.moveTo(0);
      t.edit();
      t['nome'] = 'Mudado';
      expect(await t.postAndMove(1), isFalse);
      expect(t.state, TDataSetState.dsEdit, reason: 'a edição não se perdeu');
      expect(t.index, 0);
      expect(t.lastError, isNotNull);
    });

    test('um laço while (!eof) next() com uma edição em curso termina (o moveTo nunca espera pela rede)', () {
      final t = _tabela()..moveTo(0);
      t.edit();
      t['nome'] = 'Mudado';
      var voltas = 0;
      while (!t.eof && voltas < 100) {
        t.next();
        voltas++;
      }
      expect(t.eof, isTrue);
      expect(voltas, lessThan(10));
    });

    test('dois postAndMove seguidos: o segundo recusa-se (há um a gravar) e nada se corrompe', () async {
      final t = _tabela()..moveTo(0);
      t.edit();
      t['nome'] = 'Ana2';
      final a = t.postAndMove(1);
      final b = t.postAndMove(2);
      expect(await b, isFalse);
      expect(await a, isTrue);
      expect(t.rows.map((r) => r['nome']), ['Ana2', 'Bruno', 'Carlos']);
      expect(t.index, 1);
    });

    test('sem edição o moveTo continua síncrono', () {
      final t = _tabela();
      t.moveTo(2);
      expect(t.index, 2);
    });
  });

  group('um inteiro não finito num .rform não parte o espelho do designer', () {
    test('jsonToRuntime: infinito e NaN dão o valor por omissão; um número enorme fica dentro do int', () {
      const d = PropDesc('Decimal', PType.integer, def: 2);
      expect(jsonToRuntime(d, double.infinity), 2);
      expect(jsonToRuntime(d, double.negativeInfinity), 2);
      expect(jsonToRuntime(d, double.nan), 2);
      expect(jsonToRuntime(d, 1e30), isA<int>());
      expect(jsonToRuntime(d, 7), 7);
      const n = PropDesc('Value', PType.number, def: 5);
      expect(jsonToRuntime(n, double.infinity), 5.0);
      expect(jsonToRuntime(n, double.nan), 5.0);
      expect(jsonToRuntime(n, 1.5), 1.5);
    });
  });

  group('_numLiteral e os inteiros enormes no código gerado', () {
    String codigo(String tipo, String prop, num v) {
      final form = CompModel(type: 'TForm', name: 'Form1', children: [
        CompModel(type: tipo, name: 'Comp1')..props[prop] = v,
      ]);
      return generateFormBase(form);
    }

    test('um número enorme (double) não se troca por 9223372036854775807', () {
      final c = codigo('TProgressBar', 'Max', 1e19);
      expect(c, isNot(contains('9223372036854775807')));
      expect(c, contains('..max = 10000000000000000000.0'));
    });

    test('um número inteiro normal e um com casas continuam como estavam', () {
      expect(codigo('TProgressBar', 'Max', 250), contains('..max = 250'));
      expect(codigo('TProgressBar', 'Max', 2.5), contains('..max = 2.5'));
      expect(codigo('TProgressBar', 'Max', 9007199254740991), contains('..max = 9007199254740991'));
    });

    test('um inteiro de JSON acima de 2^53 escreve-se como double exato (compila) e o inteiro da prop integer fica por omissão', () {
      expect(codigo('TProgressBar', 'Max', 9007199254740993), contains('..max = 9007199254740992.0'));
      expect(codigo('TProgressBar', 'Max', 9223372036854775807), isNot(contains('9223372036854775807;')));
      expect(codigo('TLabel', 'Left', 9007199254740993), contains('REVER'));
      expect(codigo('TLabel', 'Left', 9007199254740991), contains('..left = 9007199254740991'));
    });

    test('um inteiro que não cabe no int de 64 bits fica o valor por omissão, com a nota de rever', () {
      final c = codigo('TLabel', 'Left', 1e19);
      expect(c, isNot(contains('9223372036854775807')));
      expect(c, contains('REVER'));
    });
  });
}

class _FalhaAoGravar extends TMemTable {
  @override
  Future<TRecord?> doUpdate(TRecord before, TRecord after) async => throw StateError('sem rede');
}
