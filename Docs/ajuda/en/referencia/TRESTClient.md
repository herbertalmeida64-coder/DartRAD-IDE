# TRESTClient

REST API server (optional unit: http).

- On the palette: **Data** page.
- It is non-visual: in the designer it shows as an icon and in the application it is not visible.
- It lives in the optional unit **rest** (`lib/rad/dartrad_rest.dart`): on save, DartRAD adds `http` to pubspec.yaml only in the projects that use it.
- In code, the component `RestClient1` is called `restClient1`.

Keywords: TRESTClient, RestClient.

## Properties

| Property | In code | Type | Default | What it is for |
|---|---|---|---|---|
| BaseUrl | `baseUrl` | text | '' | The base URL of the API (e.g. https://api.exemplo.pt/v1); requests append Resource to it. |
| Headers | `headers` | TStrings | (empty) | HTTP headers, one per line, "Name: value" (e.g. Accept: application/json). Do not put secret keys here: they end up inside the app. |
| Timeout | `timeout` | integer | 30 | Seconds to wait for the response before giving up. |

## In code

Besides the properties above (with the name used in code), the component has:

- `className`: property, `String`. The name of the class (TButton…).
- `name`: property, `String`. The name given in the Object Inspector.
- `parent`: property, `TComponent?`. The container it is in.
- `tag`: property, `Object?`. A free value to store whatever you like (like Tag in Delphi).

