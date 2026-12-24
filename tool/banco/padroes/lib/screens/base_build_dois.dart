// O caso 3 da regressão da E2 (o ConsumerWidget do Riverpod: `build(context, ref)`): um ecrã cujo
// build recebe mais do que o context. O formulário não tem o que a base lhe passaria: com dúvida
// fica como estava (não é ecrã pelo supertipo), com o porquê nos avisos.
//
// A base é pública (num ficheiro sem nenhum ecrã público, o importador leva todas as classes, e um
// State privado da base entrava como formulário). O State dela é só um molde: desenha um SizedBox
// e não chama o build de dois parâmetros; o que o caso prova é o EcraComDois ficar de fora.
import 'package:flutter/material.dart';

/// Uma base cujo build recebe mais do que o context, como o ConsumerWidget.
abstract class BaseComDois extends StatefulWidget {
  const BaseComDois({super.key});

  Widget build(BuildContext context, String extra);

  @override
  State<BaseComDois> createState() => BaseComDoisEstado();
}

class BaseComDoisEstado extends State<BaseComDois> {
  @override
  Widget build(BuildContext context) => const SizedBox();
}

/// 3. O build recebe o `extra` da base: fica de fora.
class EcraComDois extends BaseComDois {
  const EcraComDois({super.key});

  @override
  Widget build(BuildContext context, String extra) => Scaffold(body: Text(extra));
}
