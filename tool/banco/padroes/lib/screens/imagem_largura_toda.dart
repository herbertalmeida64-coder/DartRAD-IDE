// Casos reduzidos de uma imagem que enche a largura (`width: double.infinity`) dentro de uma
// coluna que não estica os filhos (`crossAxisAlignment: CrossAxisAlignment.start`). No Flutter, a
// imagem pede a largura toda e a coluna fica com ela; no formulário, o filho que a leva fica com
// Align = alTop (enche a largura numa coluna que não estica), e não preso aos 360 do Width.
//
// Achado de uma app real (ecrã dos Estudos, cabeçalho da série): a imagem tema ficava com 360 de
// largura e de altura nas duas larguras; no original tem a largura do conteúdo (368 a 400 px,
// 788 a 1280 px) e a altura pela proporção. O título da série ficava −8 e −428.
//
// Também a descrição da série: um texto alinhado à esquerda numa coluna assim parte as linhas na
// largura da coluna; saía num painel de 360 e partia-se em duas linhas a 1280 px (+20 no estudo
// seguinte).
//
// 1: a imagem, com margem e cantos, diretamente na coluna.
// 2: a imagem num cartão (widget privado) com um FutureBuilder, como o cabeçalho da série, e a
//    descrição por baixo do título.
import 'dart:typed_data';

import 'package:flutter/material.dart';

/// Uma imagem PNG de 1×1 (quadrada, um píxel roxo), válida: na medida de fidelidade a imagem é
/// descodificada e fica com a altura das proporções (a largura da coluna).
final Uint8List squarePng = Uint8List.fromList(const [
  0x89, 0x50, 0x4E, 0x47, 0x0D, 0x0A, 0x1A, 0x0A, 0x00, 0x00, 0x00, 0x0D, 0x49, 0x48, 0x44, 0x52, //
  0x00, 0x00, 0x00, 0x01, 0x00, 0x00, 0x00, 0x01, 0x08, 0x06, 0x00, 0x00, 0x00, 0x1F, 0x15, 0xC4,
  0x89, 0x00, 0x00, 0x00, 0x0D, 0x49, 0x44, 0x41, 0x54, 0x78, 0x9C, 0x63, 0x48, 0x0F, 0x58, 0xF2,
  0x1F, 0x00, 0x04, 0xD8, 0x02, 0x5B, 0x15, 0xE2, 0x3C, 0xDE, 0x00, 0x00, 0x00, 0x00, 0x49, 0x45,
  0x4E, 0x44, 0xAE, 0x42, 0x60, 0x82,
]);

/// 1. A imagem diretamente na coluna que não estica.
class FullWidthCoverScreen extends StatelessWidget {
  const FullWidthCoverScreen({super.key});

  @override
  Widget build(BuildContext context) {
    return Scaffold(
      appBar: AppBar(title: const Text('Capa a toda a largura')),
      body: Padding(
        padding: const EdgeInsets.all(16),
        child: Column(
          crossAxisAlignment: CrossAxisAlignment.start,
          children: [
            Padding(
              padding: const EdgeInsets.only(bottom: 10),
              child: ClipRRect(
                borderRadius: BorderRadius.circular(16),
                child: Image.memory(squarePng, width: double.infinity, fit: BoxFit.cover),
              ),
            ),
            const Text('Título da série'),
          ],
        ),
      ),
    );
  }
}

/// 2. A imagem num cartão com um FutureBuilder (o cabeçalho da série dos Estudos).
class SeriesCoverScreen extends StatefulWidget {
  const SeriesCoverScreen({super.key});

  @override
  State<SeriesCoverScreen> createState() => _SeriesCoverScreenState();
}

class _SeriesCoverScreenState extends State<SeriesCoverScreen> {
  // (o Future fica guardado: criado no build, a imagem piscava a cada desenho)
  final Future<Uint8List?> _cover = Future.value(squarePng);

  @override
  Widget build(BuildContext context) {
    return Scaffold(
      appBar: AppBar(title: const Text('Série')),
      body: ListView(
        padding: const EdgeInsets.all(16),
        children: [
          _CoverHeader(title: 'Série de Advento', cover: _cover),
          const Text('Primeira mensagem'),
        ],
      ),
    );
  }
}

class _CoverHeader extends StatelessWidget {
  const _CoverHeader({required this.title, required this.cover});
  final String title;
  final Future<Uint8List?> cover;

  @override
  Widget build(BuildContext context) {
    return Padding(
      padding: const EdgeInsets.only(top: 20, bottom: 8),
      child: Column(
        crossAxisAlignment: CrossAxisAlignment.start,
        children: [
          FutureBuilder<Uint8List?>(
            future: cover,
            builder: (context, snap) {
              final bytes = snap.data;
              if (bytes == null) return const SizedBox.shrink();
              return Padding(
                padding: const EdgeInsets.only(bottom: 10),
                child: ClipRRect(
                  borderRadius: BorderRadius.circular(16),
                  child: Image.memory(bytes, width: double.infinity, fit: BoxFit.cover),
                ),
              );
            },
          ),
          Text(title, style: Theme.of(context).textTheme.titleLarge),
          // A descrição parte as linhas na largura da coluna (a da imagem), não nos 360.
          const Padding(
            padding: EdgeInsets.only(top: 4),
            child: Text('Quatro semanas de leituras para a preparação do Natal, uma por domingo.'),
          ),
        ],
      ),
    );
  }
}
