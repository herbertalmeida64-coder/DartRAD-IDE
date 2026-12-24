# Tema, línguas e arranque da aplicação

Palavras-chave: tema, cor principal, seedColor, modo escuro, dark mode, fonte, letra, fontFamily, tamanho da letra, textScale, línguas, tradução, internacionalização, CaptionKey, translate, locale, arranque, inicialização, main, base de dados, providers, design tokens, tokens, Figma, Figma Variables, Tokens Studio, W3C, importar tema.

## Opções do projeto

Em Projeto ▸ **Opções do projeto**, escolha **Medidas fiéis ao Flutter (Material 3 e iOS)** para que as dimensões automáticas e o estilo de texto sigam o Flutter, no designer e na aplicação. No Material muda: abas de 48, campo de seleção de 56, botões flutuantes de 56/40/96, barra de progresso de 4, círculo de 40 e separadores de 16. No iOS muda o estilo de texto das páginas (17, sem altura de linha). A opção está ligada nos projetos novos e nos convertidos pelo importador. Os projetos anteriores à 1.3 mantêm as medidas que tinham até ligar a opção e gravar o projeto.

Sem uma altura explícita, as abas passam de 28 para 48 px e a lista pendente de 25 para 56 px. Os botões flutuantes pequenos, normais e grandes passam a reservar 40, 56 e 96 px, respetivamente. As dimensões que definir têm prioridade. O estilo clássico mantém as medidas anteriores. Confira a disposição dos controlos antes de gravar.

O DartRAD guarda `m3Metrics` no `.radproj` e aplica a opção nos formulários gerados. As restantes escolhas incluem

- **Título** da aplicação.
- **Cor principal / secundária / terciária / de erro**: o Flutter calcula a paleta inteira (Material 3) a
  partir delas. Só a principal é precisa; as outras, vazias, também nascem dela.
- **Fonte**: as famílias que puseres em `assets/fonts/` (por ex. `assets/fonts/Fraunces-Regular.ttf`) são
  registadas sozinhas no `pubspec.yaml`, numa secção marcada. Se o pubspec já tiver `fonts:` escrito à mão, o
  DartRAD não lhe mexe.
- **Modo**: do sistema, claro ou escuro.
- **Estilo**: Material ou Windows clássico.
- **Arranque**: ver abaixo.

O designer desenha com a cor principal e a fonte do projeto.

## Importar o tema de design tokens (Figma)

Ferramentas ▸ **Importar tema (design tokens)…** lê um ficheiro JSON de tokens feito pelo designer e passa-o
para as Opções do projeto. Formatos lidos:

- **W3C Design Tokens** (`$value`, `$type`, grupos, aliases como `{color.primary}`). É também o que o Figma
  exporta em *Export variables*. Modos em `$extensions.mode` (`{"dark": "#121212"}`) ou em grupos
  `light`/`dark`.
- **Tokens Studio para Figma** (`value`, `type`, sets e `$themes`). Os sets ou temas com "light"/"dark" no
  nome são os modos.
- **Figma Variables** em JSON: o formato da API do Figma (coleções, modos, `valuesByMode`, cores RGBA de 0 a 1,
  aliases por id) e o dos plugins de exportação (`collections` → `modes` → `variables`).

Os aliases são resolvidos (também em cadeia e de uma coleção para outra) e as cores passam a `#RRGGBB`
(`#AARRGGBB` com transparência). O diálogo mostra todos os tokens e propõe um lugar para cada um, pelo nome:

| Nome do token tem… | Vai para |
|---|---|
| `primary`, `brand` | Cor principal |
| `secondary` | Cor secundária |
| `tertiary`, `accent` | Cor terciária |
| `error`, `danger`, `destructive`, `negative`, `critical` | Cor de erro |
| uma fonte (`fontFamily`, `fontFamilies`, tipografia, variável de texto "font family") | Fonte do texto (de preferência a do corpo) |

Entre vários candidatos ganha o token semântico (o que aponta para a paleta), o tom 500 e o que não é uma
variação (`hover`, `container`, `on-primary`…). Fundos, superfícies, textos, contornos, sucesso, aviso,
`on-…`, medidas, raios, espaçamentos e sombras ficam listados como **não usado**, com o motivo: o DartRAD
gera essas cores a partir da principal e o tema ainda não tem raios nem espaçamentos. Cada linha tem uma lista
para mudar o lugar ou escolher **ignorar**.

Com claro e escuro no ficheiro, escolhe em **Valores do modo** de que modo vêm as cores (por omissão o claro:
o modo escuro da app é gerado a partir delas) e em **Modo do tema** se a app segue o sistema, fica clara ou
escura. As amostras mostram como fica o tema nos dois modos. **Aplicar** muda as Opções do projeto (os lugares
sem token ficam como estavam) e o projeto fica por gravar, como quando se muda o tema à mão. A fonte tem de
estar em `assets/fonts/` para a app a usar.

## Tema do projeto: letra dos títulos e cor das barras

Em Projeto ▸ **Tema** (1.1) o tema ganha dois campos novos, além das cores, dos cantos e da densidade:

- **Letra dos títulos**: uma família só para os títulos (por exemplo Fraunces nos títulos e Geist no texto). Tem de
  ser uma família que o projeto já tenha registada em `assets/fonts/`; se não tiver, os títulos ficam com a letra do
  texto e o IDE avisa.
- **Cor da barra de topo e da barra de navegação**: escolhes entre os papéis do esquema de cores (primária, superfície,
  etc.) em vez de pôr uma cor à mão.

A letra dos títulos e as barras calculam-se quando a app arranca. Se o teu código mudar depois a cor principal,
chama outra vez `aplicarTema()` para elas acompanharem. Um projeto sem estes campos fica como estava. O IDE continua
a avisar quando o contraste de um par de cores fica abaixo do mínimo para ler (4,5:1), e as cores que puseres à mão
num componente não seguem o tema.

## Cores do tema

No inspetor, as cores `clPrimary`, `clOnPrimary`, `clPrimaryContainer`, `clSecondary`, `clTertiary`,
`clTertiaryContainer`, `clSurface`, `clSurfaceContainer`, `clOnSurface`, `clOutline`, `clError`,
`clErrorContainer`… seguem a cor principal e o modo claro/escuro. As cores fixas (`clRed`, `#RRGGBB`) não mudam.
Para que a app fique bem no modo escuro, usa cores do tema nos fundos e nos textos. Lista completa:
[Cores](referencia/cores.md).

## Mudar o tema em código

`Application` tem o tema da aplicação inteira; mudar uma propriedade volta a desenhar tudo:

```dart
void switchEscuroClick(TComponent sender) {
  Application.themeMode = switchEscuro.checked ? TThemeMode.tmDark : TThemeMode.tmLight;
}

void trackLetraChange(TComponent sender) {
  Application.textScale = trackLetra.position / 100;   // multiplica a escala do sistema
}
```

Também: `Application.seedColor`, `secondaryColor`, `tertiaryColor`, `errorColor`, `Application.fontFamily`, ou `Application.lightTheme` / `darkTheme` com um
`ThemeData` feito à mão.

Para mudar só parte do tema que nasce da cor principal há o bloco `tema` do `.radproj` (papéis por modo, raios dos
cantos e densidade), que o `main.dart` gerado aplica: `Application.lightColors` / `darkColors`,
`Application.controlRadius`, `cardRadius`, `dialogRadius` e `Application.density`.

Tudo isto edita-se em **Projeto ▸ Tema do projeto…**: as cores principal, secundária, terciária e de erro, os
raios dos cantos, a densidade e os papéis por modo, com uma amostra clara e uma escura lado a lado. Cada campo
mostra o valor herdado, e **Repor** volta a ele. Por baixo das cores, o diálogo avisa de cada par de cor de texto e
de fundo abaixo do contraste mínimo para ler (4,5:1), com o modo e o par. Um bloco de tema escrito por uma versão
mais nova do DartRAD IDE vê-se, mas não se muda aqui. As cores postas à mão num componente não seguem o tema.

No mesmo diálogo há a **Letra dos títulos** e as **Barras**:

- **Letra dos títulos**: uma segunda família, só para os títulos grandes (os estilos `display` e `headline`; os
  `title` dos cartões, listas e diálogos ficam com a letra do texto). A lista só tem as famílias de `assets/fonts`,
  as que o IDE regista no `pubspec.yaml` ao gravar. Se a família escolhida deixar de estar lá, o diálogo avisa e,
  na app, os títulos ficam com a letra do texto, sem erro. **A do texto** tira a letra dos títulos.
- **Barras**: o fundo e o texto da barra de topo, e o fundo e o indicador da barra de navegação. Cada uma escolhe
  um papel do esquema (por exemplo `primary` e `onPrimary`), que muda com o modo claro e escuro, ou fica
  **Herdada** (a do Material). Não há cores livres aqui. Os pares das barras entram nos avisos de contraste: um
  fundo e um texto com o mesmo papel, por exemplo, aparecem lá.

As amostras mostram uma barra de topo e um título com tudo isto aplicado. Um projeto sem estes dois campos grava
o bloco `tema` como antes (versão 1); com eles, o bloco passa à versão 2, que uma versão antiga do IDE mostra sem a
mudar.

No `main.dart` gerado, a letra dos títulos e as barras aplicam-se por cima do tema de cada modo, que fica calculado
no arranque (`Application.lightTheme` e `darkTheme`). Se o teu código mudar depois `Application.seedColor` ou outra
propriedade do tema, chama de novo o `aplicarTema()` do `lib/app/tema.dart` exportado, que volta a calcular tudo.

## Línguas

1. Dá a cada componente com texto uma **CaptionKey** (no inspetor, por ex. `homeTitle`). O `Caption` escrito
   fica como reserva e é o que o designer mostra.
2. No arranque, diz como traduzir uma chave:

```dart
Future<void> arrancar() async {
  final pt = {'homeTitle': 'Início', 'save': 'Guardar'};
  final en = {'homeTitle': 'Home', 'save': 'Save'};
  Application.supportedLocales = const [Locale('pt'), Locale('en')];
  Application.translate = (chave) => (Application.locale?.languageCode == 'en' ? en : pt)[chave];
}
```

3. Para mudar de língua: `Application.locale = const Locale('en');`. Os componentes com CaptionKey mudam
   sozinhos; os textos montados em código refazem-se no evento **OnLocaleChange** do formulário.

Atribuir o `caption` em código ganha à tradução (a CaptionKey desse componente é limpa). Para usar ficheiros
ARB do Flutter (`flutter gen-l10n`), põe os teus delegates em `Application.localizationsDelegates` e usa-os no
`translate`.

## Arranque

Em Opções do projeto ▸ **Arranque**, `app/arranque.dart#arrancar` quer dizer: a função
`Future<void> arrancar()` do ficheiro `lib/app/arranque.dart`, corrida com `await` antes do primeiro formulário.
É lá que se abre a base de dados, se preparam serviços, se lê a configuração guardada e se definem tema e
línguas:

```dart
// lib/app/arranque.dart
import 'package:flutter/material.dart';
import '../rad/dartrad.dart';

Future<void> arrancar() async {
  Application.title = 'A minha app';
  Application.themeMode = TThemeMode.tmSystem;
  await Servicos.iniciar();   // os teus serviços
}
```

## Embrulhar a aplicação (providers)

`Application.builder = (context, child) => MultiProvider(providers: [...], child: child!);` embrulha a app
inteira, por exemplo com os providers de estado que já tinhas.
