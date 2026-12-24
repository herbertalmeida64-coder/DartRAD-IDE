# TRESTRequest

Request to a REST API; the response can fill a dataset.

- On the palette: **Data** page.
- It is non-visual: in the designer it shows as an icon and in the application it is not visible.
- It lives in the optional unit **rest** (`lib/rad/dartrad_rest.dart`): on save, DartRAD adds `http` to pubspec.yaml only in the projects that use it.
- In code, the component `RestRequest1` is called `restRequest1`.

Keywords: TRESTRequest, RestRequest.

## Properties

| Property | In code | Type | Default | What it is for |
|---|---|---|---|---|
| Client | `client` | TRESTClient | null | The TRESTClient with the base URL and the common headers. |
| Method | `method` | TRESTMethod | rmGET | The HTTP method: rmGET (read), rmPOST (create), rmPUT/rmPATCH (update), rmDELETE (delete). |
| Resource | `resource` | text | '' | The path appended to BaseUrl; {name} is replaced by the parameter with that name (e.g. livros/{id}). |
| Params | `params` | TStrings | (empty) | Parameters, one per line, "name=value": those that appear in Resource as {name} go into the path, the others go in the query (?name=value). |
| Headers | `headers` | TStrings | (empty) | HTTP headers, one per line, "Name: value" (e.g. Accept: application/json). Do not put secret keys here: they end up inside the app. |
| Body | `body` | text | '' | The request body (usually JSON), for POST, PUT, and PATCH. |
| DataSet | `dataSet` | TDataSet | null | A dataset (TMemTable) that receives the records from the response. Empty = you read the response in code (json, content). |
| RootElement | `rootElement` | text | '' | Where the records are in the response, dot-separated (e.g. data.items). Empty = the response itself. |
| RaiseOnError | `raiseOnError` | True/False | True | An error response (4xx/5xx) throws an exception. When off, you check statusCode and carry on. |

Values of `TRESTMethod`: `rmGET`, `rmPOST`, `rmPUT`, `rmPATCH`, `rmDELETE` (in code: `TRESTMethod.rmGET`).

## Events

In the Object Inspector, Events tab: double-click the event to create the procedure in the code (`void restRequest1AfterExecute(TComponent sender)`).

| Event | In code | When it fires |
|---|---|---|
| OnAfterExecute | `onAfterExecute` | Fires when the response arrives: check statusCode, json, and content. |
| OnError | `onError` | Fires when the request fails or the response is an error: statusCode and content tell why. |

## In code

Besides the properties above (with the name used in code), the component has:

- `className`: property, `String`. The name of the class (TButton…).
- `content`: property, `String`.
- `execute()`: method, `Future<void>`.
- `json`: property, `Object?`.
- `name`: property, `String`. The name given in the Object Inspector.
- `parent`: property, `TComponent?`. The container it is in.
- `responseHeaders`: property, `Map<String, String>`.
- `statusCode`: property, `int`.
- `tag`: property, `Object?`. A free value to store whatever you like (like Tag in Delphi).

