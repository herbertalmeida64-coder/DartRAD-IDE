// O caso reduzido da regressão da E2 (dois projetos reais: 123 erros "Undefined name 'ref'"):
// um ecrã que herda de uma base que lhe dá membros. No Riverpod, o ConsumerState dá o `ref`, e o
// ConsumerWidget passa-o ao build. O formulário não tem esses membros: convertido, o código gerado
// não compilava. Com dúvida fica como estava (não é ecrã pelo supertipo), com o porquê nos avisos.
//
// 1: a base dá um membro (um getter) que o build lê: fica de fora.
// 2: a base é só uma base (nenhum membro lido): é ecrã pelo supertipo, como antes.
// (o caso 3, o build com mais do que o context, está em base_build_dois.dart: aqui as classes
// privadas dele ficavam de fora do EcraSimples, com uma nota que só existia por causa do caso)
import 'package:flutter/material.dart';

abstract class BaseComServico extends StatelessWidget {
  const BaseComServico({super.key});

  String get servico => 'Agenda';
}

/// 1. O build lê o `servico` da base.
class EcraComServico extends BaseComServico {
  const EcraComServico({super.key});

  @override
  Widget build(BuildContext context) => Scaffold(body: Text(servico));
}

abstract class BaseSimples extends StatelessWidget {
  const BaseSimples({super.key});
}

/// 2. Uma base sem nada: continua a ser ecrã.
class EcraSimples extends BaseSimples {
  const EcraSimples({super.key});

  @override
  Widget build(BuildContext context) => const Scaffold(body: Text('Simples'));
}
