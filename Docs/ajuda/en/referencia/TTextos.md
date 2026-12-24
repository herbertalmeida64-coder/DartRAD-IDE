# TTextos

The texts used in code in one language (text=translation), for TTextos.tr() and TTextos.trf().

- On the palette: **System** page.
- It is non-visual: in the designer it shows as an icon and in the application it is not visible.
- In code, the component `Textos1` is called `textos1`.

Keywords: TTextos, Textos.

## Properties

| Property | In code | Type | Default | What it is for |
|---|---|---|---|---|
| Lang | `lang` | text | 'en' | The language of the translations, by its code: en, es, fr… The texts apply when Application.locale is this language. There can be one TTextos per language. |
| Items | `items` | TStrings | (empty) | The texts used in code, one per line: text=translation (the text as it is in the code; after the first "=", the translation). In code, TTextos.tr("Cliente gravado.") and TTextos.trf("{0} clientes", [n]). The design texts (Caption, Hint…) are translated in the inspector. |

## In code

Besides the properties above (with the name used in code), the component has:

- `className`: property, `String`. The name of the class (TButton…).
- `name`: property, `String`. The name given in the Object Inspector.
- `parent`: property, `TComponent?`. The container it is in.
- `tag`: property, `Object?`. A free value to store whatever you like (like Tag in Delphi).

