# TActionList

Form actions and keyboard shortcuts.

Enter one action per line in Items, for example Save=Ctrl+S. Leave out the equals sign and key for an action without a shortcut. Read actionName and itemIndex in OnExecute. Menu shortcuts take precedence.

- On the palette: **System** page.
- It is non-visual: in the designer it shows as an icon and in the application it is not visible.
- In code, the component `ActionList1` is called `actionList1`.

Keywords: TActionList, ActionList, action list shortcuts keyboard commands.

## Properties

| Property | In code | Type | Default | What it is for |
|---|---|---|---|---|
| Items | `items` | TStrings | (empty) | One Name=Shortcut per line, for example Save=Ctrl+S. A name alone creates an action without a shortcut. |

It also has the [common properties](comuns.md): Enabled.

## Events

In the Object Inspector, Events tab: double-click the event to create the procedure in the code (`void actionList1Execute(TComponent sender)`).

| Event | In code | When it fires |
|---|---|---|
| OnExecute | `onExecute` | Fires when a shortcut or execute invokes the action. |

## In code

Besides the properties above (with the name used in code), the component has:

- `actionName`: property, `String`.
- `className`: property, `String`. The name of the class (TButton…).
- `execute(index)`: method, `bool`.
- `itemIndex`: property, `int`.
- `name`: property, `String`. The name given in the Object Inspector.
- `parent`: property, `TComponent?`. The container it is in.
- `tag`: property, `Object?`. A free value to store whatever you like (like Tag in Delphi).

## Example

```dart
actionList1.items.assign(['Save=Ctrl+S', 'Close']);
actionList1.onExecute = (_) => label1.caption = actionList1.actionName;
actionList1.execute(0);
```

