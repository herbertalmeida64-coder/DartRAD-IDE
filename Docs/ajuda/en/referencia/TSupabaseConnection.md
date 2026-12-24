# TSupabaseConnection

Connection to a Supabase project (URL and public key).

- On the palette: **Data** page.
- It is non-visual: in the designer it shows as an icon and in the application it is not visible.
- It lives in the optional unit **rest** (`lib/rad/dartrad_rest.dart`): on save, DartRAD adds `http` to pubspec.yaml only in the projects that use it.
- In code, the component `SupabaseConnection1` is called `supabaseConnection1`.

Keywords: TSupabaseConnection, SupabaseConnection.

## Properties

| Property | In code | Type | Default | What it is for |
|---|---|---|---|---|
| Url | `url` | text | '' | The URL of the Supabase project (https://xxxx.supabase.co). |
| AnonKey | `anonKey` | text | '' | The project's public (anon) key: it is safe in an app only with RLS rules enabled on the tables. Never the service_role key. |

## In code

Besides the properties above (with the name used in code), the component has:

- `accessToken`: property, `String?`.
- `className`: property, `String`. The name of the class (TButton…).
- `name`: property, `String`. The name given in the Object Inspector.
- `parent`: property, `TComponent?`. The container it is in.
- `tag`: property, `Object?`. A free value to store whatever you like (like Tag in Delphi).

