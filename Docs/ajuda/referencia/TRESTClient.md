# TRESTClient

Servidor de uma API REST (unidade opcional: http).

- Na paleta: página **Data**.
- É não visual: no designer aparece como um ícone e na aplicação não se vê.
- Vive na unidade opcional **rest** (`lib/rad/dartrad_rest.dart`): ao gravar, o DartRAD acrescenta `http` ao pubspec.yaml só nos projetos que o usam.
- No código, o componente `RestClient1` chama-se `restClient1`.

Palavras-chave: TRESTClient, RestClient.

## Propriedades

| Propriedade | Em código | Tipo | Predefinido | Para que serve |
|---|---|---|---|---|
| BaseUrl | `baseUrl` | texto | '' | O endereço base da API (por ex. https://api.exemplo.pt/v1); os pedidos juntam-lhe o Resource. |
| Headers | `headers` | TStrings | (vazio) | Cabeçalhos HTTP, um por linha, "Nome: valor" (por ex. Accept: application/json). Não ponhas aqui chaves secretas: ficam dentro da aplicação. |
| Timeout | `timeout` | número inteiro | 30 | Segundos de espera pela resposta antes de desistir. |

## Em código

Além das propriedades acima (com o nome em código), o componente tem:

- `className`: propriedade, `String`. O nome da classe (TButton…).
- `name`: propriedade, `String`. O nome dado no inspetor.
- `parent`: propriedade, `TComponent?`. O contentor onde está.
- `tag`: propriedade, `Object?`. Valor livre para guardares o que quiseres (como o Tag do Delphi).

