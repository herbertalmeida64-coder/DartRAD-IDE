# Começar

Palavras-chave: começar, primeiro projeto, novo projeto, instalar, olá mundo, executar, F9, tutorial, primeiros passos, modelo, modelos de projeto, template, a partir de modelo, lista com detalhe, login, loja, carrinho, painel de administração, dashboard.

O DartRAD IDE é um ambiente de desenvolvimento visual ao estilo do Delphi para criar aplicações **Flutter**:
desenhas os ecrãs (formulários) com a paleta de componentes, o inspetor de objetos e o designer, e escreves o
código dos eventos em **Dart**. O resultado é uma app Flutter normal para Windows, Android e Web.

## Instalação

O setup instala no ecossistema **VBC SoftSuite**:

- `C:\VBC SoftSuite\DartRAD IDE`: o IDE e, por omissão, o Flutter SDK (na subpasta `flutter`). Quem já tinha o IDE
  em `C:\VBC SoftSuite\DartRAD Studio` continua nessa pasta;
- `C:\VBC SoftSuite\LaLa`: o assistente local (opção "Tudo"), com as bibliotecas de conhecimento já indexadas.

Instala só para o teu utilizador, sem pedir administrador. Uma atualização fica na pasta onde o
IDE já estava. O setup não desinstala a versão 0.4: diz no fim em que pasta ficou, e podes apagá-la à mão. Os índices das bibliotecas do LaLa do IDE ficam em `%LOCALAPPDATA%\DartRAD\lala`.

## O que é preciso

- **Flutter SDK**: o instalador do DartRAD traz um (componente "Flutter SDK", escolhido por omissão). Se já
  tiveres o Flutter, o DartRAD também o encontra no PATH. Ferramentas ▸ **Preparar o ambiente…** mostra o que o computador já tem (Flutter, Git, Visual Studio com C++, Android SDK, JDK e navegador) e o que falta; só consulta, não instala nada. Ferramentas ▸ **Flutter doctor** diz o que falta ao Flutter.
  Com um projeto aberto, o resumo aparece em **Mensagens**, depois da saída do comando. Sem projeto,
  a janela mostra o resumo no idioma do IDE e a saída completa. **Copiar** copia ambos.
  Se faltarem licenças do Android SDK, corre `flutter doctor --android-licenses` no terminal e lê os termos
  antes de responder. O DartRAD não aceita licenças por ti.
- **Git**: o Flutter precisa dele no PATH.
- Para compilar para **Windows**: o Visual Studio ou as Build Tools do Visual Studio com «Desenvolvimento para desktop com C++».
- Para **Android**: o Android Studio (SDK do Android) e um telemóvel com a depuração USB ligada, ou um emulador.
- Opcional: o assistente **LaLa** (local, grátis) e uma chave da API do Claude.

## O primeiro projeto em 5 minutos

Se estás a começar, escolhe o destino **Web** antes de carregar em F9: a app abre no Chrome (ou no Edge, se o Chrome não estiver instalado) e não precisas de instalar o Visual Studio nem o Android Studio.

1. Ficheiro ▸ **Novo projeto…** (Ctrl+Shift+N). Escolhe a pasta e o nome (por ex. `Ola`). O DartRAD cria um
   projeto Flutter com o `Form1` vazio.
2. Na **paleta** (à esquerda), página Standard, clica em **TButton** e depois no formulário: o botão fica lá.
   Faz o mesmo com um **TEdit** e um **TLabel**.
3. Seleciona o botão e, no **inspetor de objetos**, muda o `Caption` para `Cumprimentar`.
4. Faz **duplo clique no botão**: o DartRAD cria o procedimento do evento OnClick e abre o código.
5. Escreve:

   ```dart
   void button1Click(TComponent sender) {
     label1.caption = 'Olá, ${edit1.text}!';
   }
   ```

6. Carrega em **F9**. O DartRAD grava tudo e abre a app no destino escolhido. Escreve o teu nome e
   toca no botão.
7. Com a app aberta, muda o texto no código e carrega outra vez em **F9** (ou Ctrl+R): a alteração aparece logo,
   sem fechar a app (recarregar a quente).

Também há o **Projeto de exemplo…** (um formulário "Olá DartRAD" já com eventos) e a **Galeria de componentes…**
(um formulário com todos os componentes, para veres como são).

## Começar a partir de um modelo

Ficheiro ▸ **Novo projeto a partir de modelo…** (ou **A partir de modelo** no ecrã de boas-vindas) cria uma app
pequena mas completa, pronta a executar com **F9**. Escolhe o modelo, o nome do projeto e a pasta, como num projeto
novo. Os dados de exemplo estão escritos em código, em `lib/app/`: a app corre sem internet nem chaves de API.

| Modelo | O que tem |
|---|---|
| **Lista com detalhe** | Contactos com pesquisa e secções por letra (`FormLista`), e uma ficha para criar, editar e apagar, com validação (`FormContacto`). |
| **Login e área reservada** | Entrada com email e palavra-passe validados e verificados em código (`FormLogin`); página inicial com atalhos, mensagens e "Terminar sessão" que pergunta antes de sair (`FormInicio`, OnCloseQuery). |
| **Loja** | Catálogo em grelha com filtros por categoria e pesquisa, com os cartões feitos em código (`FormCatalogo`); ficha do produto com quantidade (`FormProduto`); carrinho com o total e a encomenda simulada (`FormCarrinho`). |
| **Painel de administração** | Concha com TNavigationBar e TFormHost (`FormPainel`); resumo em cartões e gráfico de barras (`FormResumo`); tabela de encomendas com filtros (`FormEncomendas`); clientes (`FormClientes`); definições com modo escuro e tamanho da letra (`FormDefinicoes`). |

O projeto criado é um projeto DartRAD normal: muda os formulários no designer, o código nas unidades e troca os
dados de `lib/app/` pela tua base de dados ou API (ver [Listas e dados](08-listas-e-dados.md)). Os modelos usam só
componentes da paleta e mostram as técnicas dos outros capítulos: [layout que flui](05-layout-que-flui.md),
[navegação](06-formularios-e-navegacao.md) e [validação](07-campos-e-validacao.md).

## Como está organizado um projeto

```
Ola/
  Ola.radproj            o projeto: formulários, título, formulário principal, tema, arranque
  lib/main.dart          gerado pelo DartRAD (não editar)
  lib/rad/dartrad.dart   o runtime: TButton, TLabel… feitos sobre o Flutter (copiado ao gravar)
  lib/forms/form1.rform  o desenho do formulário, em JSON (como o .dfm do Delphi)
  lib/forms/form1.g.dart a classe TForm1Base, gerada (não editar)
  lib/forms/form1.dart   o TEU código: class TForm1 extends TForm1Base
  windows/ android/ web/ criados pelo flutter create
```

Um projeto DartRAD é um projeto Flutter normal: abre-se no VS Code ou no Android Studio e compila sem o DartRAD.

## A seguir

- [O IDE](02-o-ide.md): as janelas e os menus.
- [Desenhar formulários](03-designer.md).
- [Código e eventos](04-codigo-e-eventos.md).
- [Layout que flui](05-layout-que-flui.md): ecrãs que se adaptam a telemóvel, tablet e computador.
- Vens do Delphi? Lê [Do Delphi para o DartRAD](14-do-delphi-para-o-dartrad.md).
