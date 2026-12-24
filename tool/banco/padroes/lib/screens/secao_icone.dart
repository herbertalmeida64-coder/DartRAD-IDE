// Caso reduzido do ícone que se perdia nas secções da app (fidelidade do banco todo, 05/12/2026;
// o padrão é o do ComponentDecoration do material_3_demo, 52 vezes). Escrito de raiz.
//
// InfoSectionScreen: uma secção da app (InfoSection, com estado) recebe `label`, `child` e
// `tooltipMessage`. O build dela põe o título numa linha ao centro, com um ícone de 16 px ao lado
// (dentro de um Tooltip com a mensagem), e o filho num Card por baixo. O importador atravessava a
// secção (ficava o título e o filho): o título ia para a esquerda e o ícone desaparecia.
import 'package:flutter/material.dart';

class InfoSection extends StatefulWidget {
  const InfoSection({super.key, required this.label, required this.child, this.tooltipMessage = ''});

  final String label;
  final Widget child;
  final String? tooltipMessage;

  @override
  State<InfoSection> createState() => _InfoSectionState();
}

class _InfoSectionState extends State<InfoSection> {
  final focusNode = FocusNode();

  @override
  Widget build(BuildContext context) {
    return Padding(
      padding: const EdgeInsets.symmetric(vertical: 4),
      // (a coluna estica: o cartão tem a largura toda, como no ComponentDecoration, que lhe dá a
      // largura com um ConstrainedBox; numa coluna ao centro sem largura, o Card encolhia ao
      // conteúdo, e isso a regra não cobre)
      child: Column(
        crossAxisAlignment: CrossAxisAlignment.stretch,
        children: [
          Row(
            mainAxisAlignment: MainAxisAlignment.center,
            children: [
              Text(widget.label, style: Theme.of(context).textTheme.titleMedium),
              Tooltip(
                message: widget.tooltipMessage,
                child: const Padding(
                  padding: EdgeInsets.symmetric(horizontal: 5.0),
                  child: Icon(Icons.info_outline, size: 16),
                ),
              ),
            ],
          ),
          Focus(
            focusNode: focusNode,
            child: Card(
              child: Padding(padding: const EdgeInsets.all(16), child: widget.child),
            ),
          ),
        ],
      ),
    );
  }
}

class InfoSectionScreen extends StatelessWidget {
  const InfoSectionScreen({super.key});

  @override
  Widget build(BuildContext context) {
    return Scaffold(
      body: ListView(
        children: const [
          InfoSection(
            label: 'Botões comuns',
            tooltipMessage: 'Usa o TextButton ou o FilledButton',
            child: Text('Conteúdo da secção'),
          ),
        ],
      ),
    );
  }
}
