# TRESTRequest

Pedido a uma API REST; a resposta pode encher um conjunto de dados.

- Na paleta: página **Data**.
- É não visual: no designer aparece como um ícone e na aplicação não se vê.
- Vive na unidade opcional **rest** (`lib/rad/dartrad_rest.dart`): ao gravar, o DartRAD acrescenta `http` ao pubspec.yaml só nos projetos que o usam.
- No código, o componente `RestRequest1` chama-se `restRequest1`.

Palavras-chave: TRESTRequest, RestRequest.

## Propriedades

| Propriedade | Em código | Tipo | Predefinido | Para que serve |
|---|---|---|---|---|
| Client | `client` | TRESTClient | null | O TRESTClient com o endereço base e os cabeçalhos comuns. |
| Method | `method` | TRESTMethod | rmGET | O método HTTP: rmGET (ler), rmPOST (criar), rmPUT/rmPATCH (alterar), rmDELETE (apagar). |
| Resource | `resource` | texto | '' | O caminho a juntar ao BaseUrl; {nome} é trocado pelo parâmetro com esse nome (por ex. livros/{id}). |
| Params | `params` | TStrings | (vazio) | Parâmetros, um por linha, "nome=valor": os que aparecem no Resource como {nome} entram no caminho, os outros vão na query (?nome=valor). |
| Headers | `headers` | TStrings | (vazio) | Cabeçalhos HTTP, um por linha, "Nome: valor" (por ex. Accept: application/json). Não ponhas aqui chaves secretas: ficam dentro da aplicação. |
| Body | `body` | texto | '' | O corpo do pedido (normalmente JSON), para POST, PUT e PATCH. |
| DataSet | `dataSet` | TDataSet | null | Um conjunto de dados (TMemTable) que recebe os registos da resposta. Vazio = lês a resposta em código (json, content). |
| RootElement | `rootElement` | texto | '' | Onde estão os registos na resposta, com pontos (por ex. data.items). Vazio = a própria resposta. |
| RaiseOnError | `raiseOnError` | True/False | True | Uma resposta de erro (4xx/5xx) lança uma exceção. Desligado, vês statusCode e segues. |

Valores de `TRESTMethod`: `rmGET`, `rmPOST`, `rmPUT`, `rmPATCH`, `rmDELETE` (em código: `TRESTMethod.rmGET`).

## Eventos

No inspetor, separador Eventos: duplo clique no evento cria o procedimento no código (`void restRequest1AfterExecute(TComponent sender)`).

| Evento | Em código | Quando acontece |
|---|---|---|
| OnAfterExecute | `onAfterExecute` | Acontece quando a resposta chega: vê statusCode, json e content. |
| OnError | `onError` | Acontece quando o pedido falha ou a resposta é um erro: statusCode e content dizem porquê. |

## Em código

Além das propriedades acima (com o nome em código), o componente tem:

- `className`: propriedade, `String`. O nome da classe (TButton…).
- `content`: propriedade, `String`.
- `execute()`: método, `Future<void>`.
- `json`: propriedade, `Object?`.
- `name`: propriedade, `String`. O nome dado no inspetor.
- `parent`: propriedade, `TComponent?`. O contentor onde está.
- `responseHeaders`: propriedade, `Map<String, String>`.
- `statusCode`: propriedade, `int`.
- `tag`: propriedade, `Object?`. Valor livre para guardares o que quiseres (como o Tag do Delphi).

