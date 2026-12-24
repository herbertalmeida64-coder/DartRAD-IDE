# TSupabaseConnection

Ligação a um projeto Supabase (endereço e chave pública).

- Na paleta: página **Data**.
- É não visual: no designer aparece como um ícone e na aplicação não se vê.
- Vive na unidade opcional **rest** (`lib/rad/dartrad_rest.dart`): ao gravar, o DartRAD acrescenta `http` ao pubspec.yaml só nos projetos que o usam.
- No código, o componente `SupabaseConnection1` chama-se `supabaseConnection1`.

Palavras-chave: TSupabaseConnection, SupabaseConnection.

## Propriedades

| Propriedade | Em código | Tipo | Predefinido | Para que serve |
|---|---|---|---|---|
| Url | `url` | texto | '' | O endereço do projeto Supabase (https://xxxx.supabase.co). |
| AnonKey | `anonKey` | texto | '' | A chave pública (anon) do projeto: é segura numa aplicação só com as regras RLS ligadas nas tabelas. Nunca a chave service_role. |

## Em código

Além das propriedades acima (com o nome em código), o componente tem:

- `accessToken`: propriedade, `String?`.
- `className`: propriedade, `String`. O nome da classe (TButton…).
- `name`: propriedade, `String`. O nome dado no inspetor.
- `parent`: propriedade, `TComponent?`. O contentor onde está.
- `tag`: propriedade, `Object?`. Valor livre para guardares o que quiseres (como o Tag do Delphi).

