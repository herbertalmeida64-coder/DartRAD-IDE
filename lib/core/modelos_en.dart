// Os modelos de Ficheiro ▸ Novo a partir de modelo em inglês (traduções ALTA da 1.2.3, A5).
// Muda só o texto que se vê: os valores das propriedades de texto, os textos entre plicas do código e
// dos ficheiros de apoio, e os comentários do cabeçalho de cada unidade. Os nomes dos componentes, dos
// eventos, das classes e dos campos ficam. Os nomes de pessoas e de cidades também ficam.
import 'model.dart';

/// Os formulários de um modelo na língua [lang] (só há inglês; noutra língua ficam como vêm).
List<({CompModel root, String code})> formsNaLingua(List<({CompModel root, String code})> forms, String lang) {
  if (lang != 'en') return forms;
  return [for (final f in forms) (root: _comp(f.root), code: codigoNaLingua(f.code, lang))];
}

/// Um texto de código (unidade ou ficheiro de apoio) com os textos entre plicas em [lang].
String codigoNaLingua(String code, String lang) {
  if (lang != 'en') return code;
  var s = code;
  for (final e in _frasesEn.entries) {
    s = s.replaceAll(e.key, e.value);
  }
  for (final e in _textosEn.entries) {
    s = s.replaceAll("'${e.key}'", "'${e.value}'");
  }
  return s;
}

/// Um texto visível do modelo (título da janela, por exemplo) em [lang].
String textoNaLingua(String text, String lang) => lang == 'en' ? (_textosEn[text] ?? text) : text;

const _propsDeTexto = {'Caption', 'Text', 'TextHint', 'Hint', 'Items', 'Lines', 'Title'};

CompModel _comp(CompModel c) => CompModel(
      type: c.type,
      name: c.name,
      props: {
        for (final p in c.props.entries) p.key: _propsDeTexto.contains(p.key) ? _valor(p.value) : p.value,
      },
      events: Map.of(c.events),
      flows: Map.of(c.flows),
      children: [for (final k in c.children) _comp(k)],
    );

Object? _valor(Object? v) => switch (v) {
      String s => _textosEn[s] ?? s,
      List l => [for (final x in l) _valor(x)],
      _ => v,
    };

/// Frases que aparecem fora de plicas (os comentários do cabeçalho de cada unidade).
const _frasesEn = <String, String>{
  '// Unidade do formulário ': '// Unit of form ',
  '// O desenho está em ': '// The design is in ',
  '.rform e o código gerado em ': '.rform and the generated code in ',
  ': a lista de contactos, com pesquisa.': ': the contact list, with search.',
  ': a ficha de um contacto (criar, editar e apagar).': ': a contact record (create, edit and delete).',
  ': entrar com email e palavra-passe.': ': sign in with email and password.',
  ': a página inicial da área reservada.': ': the home page of the members area.',
  ': o catálogo da loja.': ': the shop catalog.',
  ': a ficha de um produto.': ': a product page.',
  ': o carrinho de compras.': ': the shopping cart.',
  ': a "concha" do painel (barra de navegação e o ecrã escolhido).':
      ': the dashboard "shell" (navigation bar and the chosen screen).',
  ': os números do dia em cartões e o gráfico das vendas.': ': the figures of the day in cards and the sales chart.',
  ': a tabela das encomendas, com filtros.': ': the orders table, with filters.',
  ': a lista de clientes.': ': the customer list.',
  ': as definições da loja e da aplicação.': ': the shop and app settings.',
};

/// Textos inteiros (o valor de uma propriedade, ou o que está entre plicas no código).
/// Sem plicas no inglês: o texto vai para dentro de '…' no código gerado.
const _textosEn = <String, String>{
  // Lista com detalhe
  'Contactos': 'Contacts',
  'Contacto': 'Contact',
  'Novo contacto': 'New contact',
  'Apagar contacto': 'Delete contact',
  'Contacto apagado.': 'Contact deleted.',
  'Contacto guardado.': 'Contact saved.',
  'Nenhum contacto encontrado.': 'No contacts found.',
  '1 contacto': '1 contact',
  r'${lista.length} contactos': r'${lista.length} contacts',
  'Pesquisar por nome, email ou cidade': 'Search by name, email or city',
  'Pesquisar por nome ou cidade': 'Search by name or city',
  'Nome *': 'Name *',
  'Nome e apelido': 'First and last name',
  'Escreve o nome.': 'Type the name.',
  'O email não parece válido.': 'The email does not look valid.',
  'Escolhe a cidade': 'Choose the city',
  r'Apagar "${c.nome}"? Não se pode desfazer.': r'Delete "${c.nome}"? This cannot be undone.',
  'Cliente desde 2019. Prefere ser contactada por email.': 'Customer since 2019. Prefers to be contacted by email.',
  'Ligar depois das 18h.': 'Call after 6 pm.',
  'Técnico de apoio': 'Support technician',
  'Administradora': 'Administrator',
  'Favorito': 'Favorite',
  'Cidade': 'City',
  'Telefone': 'Phone',
  'Notas': 'Notes',
  'Guardar': 'Save',
  'Apagar': 'Delete',
  'Novo': 'New',
  'Nova': 'New',
  // Login e área reservada
  'Área reservada': 'Members area',
  'Bem-vindo à área reservada': 'Welcome to the members area',
  'Entra com a tua conta para continuar.': 'Sign in with your account to continue.',
  'Contas de demonstração: ana@exemplo.pt / 1234 e rui@exemplo.pt / abcd':
      'Demo accounts: ana@exemplo.pt / 1234 and rui@exemplo.pt / abcd',
  'Escreve o teu email.': 'Type your email.',
  'A palavra-passe tem pelo menos 4 caracteres.': 'The password has at least 4 characters.',
  'Email ou palavra-passe errados.': 'Wrong email or password.',
  'Lembrar o email': 'Remember the email',
  'Entrar': 'Sign in',
  'A entrar…': 'Signing in…',
  'Olá!': 'Hello!',
  r'Olá, ${u.nome}!': r'Hello, ${u.nome}!',
  r'Sessão iniciada às ${timeToStr(Sessao.entrada ?? now())} com ${u.email}.':
      r'Signed in at ${timeToStr(Sessao.entrada ?? now())} as ${u.email}.',
  'Nesta área vês as tuas mensagens e os atalhos para os teus dados. ':
      'In this area you see your messages and shortcuts to your data. ',
  'O que podes fazer aqui.': 'What you can do here.',
  'Mensagens': 'Messages',
  'Sem mensagens.': 'No messages.',
  'Reunião de equipa': 'Team meeting',
  'Quinta-feira às 10h, na sala 2.': 'Thursday at 10 am, in room 2.',
  'A reunião semanal passa para quinta-feira às 10h, na sala 2. Traz as notas da semana.':
      'The weekly meeting moves to Thursday at 10 am, in room 2. Bring your notes for the week.',
  'Documentos atualizados': 'Documents updated',
  'Documentos': 'Documents',
  'O regulamento interno tem uma versão nova.': 'The internal rules have a new version.',
  'Já está disponível a versão 2.1 do regulamento interno, na pasta Documentos.':
      'Version 2.1 of the internal rules is now available, in the Documents folder.',
  'Agenda': 'Calendar',
  'Perfil': 'Profile',
  'Ajuda': 'Help',
  'Terminar sessão': 'Sign out',
  'Queres sair da área reservada?': 'Do you want to leave the members area?',
  'Sair': 'Sign out',
  r'Aqui abria o ecrã "$nome". Cria-o em Ficheiro ▸ Novo formulário e abre-o com show().':
      r'This would open the "$nome" screen. Create it in File ▸ New form and open it with show().',
  'Este ecrã é um modelo: muda-o no designer do DartRAD.': 'This screen is a template: change it in the DartRAD designer.',
  // Loja
  'Loja': 'Shop',
  'Loja Exemplo': 'Sample Shop',
  'Pesquisar produtos': 'Search products',
  'Nenhum produto com esse nome.': 'No product with that name.',
  'Todos': 'All',
  'Café': 'Coffee',
  'Livros': 'Books',
  'Casa': 'Home',
  'Tecnologia': 'Technology',
  'Categoria': 'Category',
  'Produto': 'Product',
  'Quantidade': 'Quantity',
  'Mais um': 'One more',
  'Menos um': 'One less',
  'Adicionar': 'Add',
  'Adicionar ao carrinho': 'Add to cart',
  r'$_quantidade × ${produto.nome} no carrinho.': r'$_quantidade × ${produto.nome} in the cart.',
  r'${p.nome} está no carrinho.': r'${p.nome} is in the cart.',
  'Carrinho': 'Cart',
  r'Carrinho ($n) · ${euros(Carrinho.total)}': r'Cart ($n) · ${euros(Carrinho.total)}',
  'O carrinho está vazio.': 'The cart is empty.',
  'Toca num produto para o tirar do carrinho.': 'Tap a product to remove it from the cart.',
  r'Tirar "${p.nome}" do carrinho?': r'Remove "${p.nome}" from the cart?',
  'Tirar do carrinho': 'Remove from cart',
  'Tirar': 'Remove',
  'Continuar a comprar': 'Keep shopping',
  'Finalizar encomenda': 'Check out',
  'Encomendar': 'Order',
  r'Confirmas a encomenda de $total?\n\nÉ uma simulação: nada é pago nem enviado.':
      r'Confirm the order of $total?\n\nThis is a simulation: nothing is paid or shipped.',
  r'Encomenda n.º $numero registada ($total). Obrigado!': r'Order no. $numero placed ($total). Thank you!',
  'Café em grão (1 kg)': 'Coffee beans (1 kg)',
  'Lote de arábica torrado em Lisboa, notas de chocolate e frutos secos.':
      'Arabica blend roasted in Lisbon, with notes of chocolate and nuts.',
  'Cafeteira italiana': 'Moka pot',
  'Em alumínio, para 6 chávenas. Funciona em todos os fogões exceto indução.':
      'Aluminium, for 6 cups. Works on every stove except induction.',
  'Chávenas (conjunto de 4)': 'Cups (set of 4)',
  'Chávenas de porcelana com pires, feitas em Portugal.': 'Porcelain cups with saucers, made in Portugal.',
  'Os Lusíadas (edição de bolso)': 'The Lusiads (pocket edition)',
  'A epopeia de Camões, com notas e glossário.': 'The epic by Camões, with notes and a glossary.',
  'Caderno pontilhado': 'Dotted notebook',
  'A5, 160 páginas de papel de 100 g, capa dura.': 'A5, 160 pages of 100 g paper, hardcover.',
  'Manta de lã': 'Wool blanket',
  'Manta de lã da Serra da Estrela, 130 × 170 cm.': 'Wool blanket from Serra da Estrela, 130 × 170 cm.',
  'Vaso de cerâmica': 'Ceramic vase',
  'Vaso pintado à mão, 15 cm de altura.': 'Hand-painted vase, 15 cm tall.',
  'Candeeiro de mesa': 'Desk lamp',
  'Candeeiro LED com três intensidades e braço articulado.': 'LED lamp with three brightness levels and an adjustable arm.',
  'Auscultadores sem fios': 'Wireless headphones',
  'Bluetooth, 30 horas de bateria e cancelamento de ruído.': 'Bluetooth, 30 hours of battery and noise cancelling.',
  'Teclado compacto': 'Compact keyboard',
  'Teclado sem fios com disposição portuguesa.': 'Wireless keyboard with a Portuguese layout.',
  // Painel de administração
  'Painel de administração': 'Admin dashboard',
  'Painel': 'Dashboard',
  r'Painel · ${Painel.nomeLoja}': r'Dashboard · ${Painel.nomeLoja}',
  'Resumo': 'Summary',
  'Encomendas': 'Orders',
  'Clientes': 'Customers',
  'Definições': 'Settings',
  'Vendas': 'Sales',
  'Vendas de hoje': 'Sales today',
  'Encomendas (7 dias)': 'Orders (7 days)',
  'Por enviar': 'To ship',
  'Pendentes': 'Pending',
  'Vendas dos últimos 7 dias': 'Sales in the last 7 days',
  'Últimas encomendas': 'Latest orders',
  r'Hoje, ${dataCurta(hoje)}': r'Today, ${dataCurta(hoje)}',
  'Pesquisar por cliente ou n.º': 'Search by customer or no.',
  'Todos os estados': 'All states',
  'Pendente': 'Pending',
  'Enviada': 'Shipped',
  'Entregue': 'Delivered',
  'Nenhuma encomenda com estes filtros.': 'No orders match these filters.',
  'Toca numa encomenda para mudar o estado.': 'Tap an order to change its state.',
  'Marcar como enviada': 'Mark as shipped',
  'Marcar como entregue': 'Mark as delivered',
  r'Escolhida: #${e.numero} de ${e.cliente} (${e.estado}, ${euros(e.total)}).':
      r'Selected: #${e.numero} from ${e.cliente} (${e.estado}, ${euros(e.total)}).',
  r'Encomenda #${e.numero}: ${e.estado.toLowerCase()}.': r'Order #${e.numero}: ${e.estado.toLowerCase()}.',
  r'${Painel.encomendasDe(c.nome).length} enc.': r'${Painel.encomendasDe(c.nome).length} ord.',
  r'${lista.length} encomenda(s), ${euros(gasto)} no total.': r'${lista.length} order(s), ${euros(gasto)} in total.',
  r'${c.nome}\n${c.email}\n${c.cidade}, cliente desde ${c.desde}\n\n':
      r'${c.nome}\n${c.email}\n${c.cidade}, customer since ${c.desde}\n\n',
  'Nenhum cliente encontrado.': 'No customers found.',
  'Nome da loja': 'Shop name',
  'Escreve o nome da loja.': 'Type the shop name.',
  'Moeda': 'Currency',
  'Dólar (\$)': 'Dollar (\$)',
  'Libra (£)': 'Pound (£)',
  'Email para os avisos': 'Email for notifications',
  'Avisar quando chega uma encomenda': 'Notify when an order arrives',
  'Modo escuro': 'Dark mode',
  'Tamanho da letra': 'Font size',
  'Grande': 'Large',
  'Muito grande': 'Very large',
  'Definições guardadas.': 'Settings saved.',
  '2 dias': '2 days',
  'Ver': 'View',
};
