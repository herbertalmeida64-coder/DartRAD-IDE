// Casos reduzidos da gaveta do Scaffold que chega por uma variável (m4-importador-1-1-13): o
// platform_design faz `drawer: widget.androidDrawer`, com a gaveta passada pelo construtor do ecrã.
// O importador segue a variável até à expressão que lhe dá o valor e faz o TDrawer dela; quando não
// a encontra no ficheiro, a nota do drawer fica (nunca uma gaveta inventada).
//
// 1: `drawer: widget.gaveta`, com o ecrã criado neste ficheiro com `gaveta: Drawer(child: …)`.
// 2: `drawer: _gaveta`, um getter do State que devolve o Drawer.
// 3: `drawer: gaveta`, com a gaveta numa classe da app cujo build é um Drawer (a forma do
//    platform_design: `androidDrawer: _AndroidDrawer()`).
// 4: `drawer: gaveta` sem ninguém no ficheiro a criar o ecrã: fica a nota.
import 'package:flutter/material.dart';

/// 1. A gaveta chega pelo construtor; quem cria o ecrã (o GavetaRaiz, abaixo) dá-lhe um Drawer.
class GavetaParametroScreen extends StatefulWidget {
  const GavetaParametroScreen({super.key, this.gaveta});

  final Widget? gaveta;

  @override
  State<GavetaParametroScreen> createState() => _GavetaParametroScreenState();
}

class _GavetaParametroScreenState extends State<GavetaParametroScreen> {
  @override
  Widget build(BuildContext context) {
    return Scaffold(
      drawer: widget.gaveta,
      body: const Center(child: Text('Corpo com gaveta do construtor')),
    );
  }
}

/// 2. A gaveta num getter do State.
class GavetaGetterScreen extends StatefulWidget {
  const GavetaGetterScreen({super.key});

  @override
  State<GavetaGetterScreen> createState() => _GavetaGetterScreenState();
}

class _GavetaGetterScreenState extends State<GavetaGetterScreen> {
  Widget get _gaveta => Drawer(
        width: 280,
        child: ListView(
          children: const [
            ListTile(title: Text('Início')),
            ListTile(title: Text('Perfil')),
          ],
        ),
      );

  @override
  Widget build(BuildContext context) {
    return Scaffold(
      drawer: _gaveta,
      body: const Center(child: Text('Corpo com gaveta num getter')),
    );
  }
}

/// 3. A gaveta é uma classe da app (o build dela é o Drawer), passada pelo construtor.
class GavetaClasseScreen extends StatelessWidget {
  const GavetaClasseScreen({super.key, required this.gaveta});

  final Widget gaveta;

  @override
  Widget build(BuildContext context) {
    return Scaffold(
      drawer: gaveta,
      body: const Center(child: Text('Corpo com gaveta de uma classe')),
    );
  }
}

class _GavetaDaApp extends StatelessWidget {
  const _GavetaDaApp();

  @override
  Widget build(BuildContext context) {
    return Drawer(
      child: ListView(
        children: const [
          ListTile(title: Text('Notícias')),
          ListTile(title: Text('Definições')),
          ListTile(title: Text('Sair')),
        ],
      ),
    );
  }
}

/// 4. Ninguém neste ficheiro cria o ecrã: a gaveta é desconhecida e a nota fica.
class GavetaDesconhecidaScreen extends StatelessWidget {
  const GavetaDesconhecidaScreen({super.key, this.gaveta});

  final Widget? gaveta;

  @override
  Widget build(BuildContext context) {
    return Scaffold(
      drawer: gaveta,
      body: const Center(child: Text('Corpo sem gaveta conhecida')),
    );
  }
}

/// Quem cria os ecrãs 1 e 3 (como o main do platform_design), com as gavetas deles.
class GavetaRaiz extends StatelessWidget {
  const GavetaRaiz({super.key, this.classe = false});

  final bool classe;

  @override
  Widget build(BuildContext context) {
    if (classe) return const GavetaClasseScreen(gaveta: _GavetaDaApp());
    return GavetaParametroScreen(
      gaveta: Drawer(
        backgroundColor: Colors.teal.shade50,
        child: ListView(
          children: const [
            ListTile(title: Text('Contas')),
            ListTile(title: Text('Ajuda')),
          ],
        ),
      ),
    );
  }
}
