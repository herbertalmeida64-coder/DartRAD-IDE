# TPopupMenu

Context menu: right-click or long press (double-click: menu editor).

The items are made in the menu editor (double-click the icon), as with TMainMenu. Then choose the menu in the **PopupMenu** property of each control that should open it: right-click on a computer, long press on a phone. An item with sub-items opens them in the same place. The shortcuts (ShortCut) of the items work across the whole form. Text boxes (TEdit, TMemo) keep the system menu (copy, paste).

- On the palette: **Standard** page.
- It is non-visual: in the designer it shows as an icon and in the application it is not visible.
- In code, the component `PopupMenu1` is called `popupMenu1`.

Keywords: TPopupMenu, PopupMenu, context menu, right-click, right button, long press, showMenu, PopupMenuButton.

## Events

In the Object Inspector, Events tab: double-click the event to create the procedure in the code (`void popupMenu1Popup(TComponent sender)`).

| Event | In code | When it fires |
|---|---|---|
| OnPopup | `onPopup` | Fires before the context menu opens (popupComponent tells which component it was): a good place to enable, disable or check items. |

## In code

Besides the properties above (with the name used in code), the component has:

- `className`: property, `String`. The name of the class (TButton…).
- `items`: property, `List<TMenuItem>`.
- `name`: property, `String`. The name given in the Object Inspector.
- `parent`: property, `TComponent?`. The container it is in.
- `popup(x, y)`: method, `Future<void>`.
- `popupComponent`: property, `TComponent?`.
- `tag`: property, `Object?`. A free value to store whatever you like (like Tag in Delphi).

## Example

```dart
// In the inspector: ListView1.PopupMenu = PopupMenu1. Before it opens, adjust the items:
void popupMenu1Popup(TComponent sender) {
  mnuApagar.enabled = listView1.itemIndex >= 0;
}

void mnuApagarClick(TComponent sender) {
  showMessage('Delete item ${listView1.itemIndex}');
}

// Open it in code, at a point of the screen:
void buttonMaisClick(TComponent sender) {
  popupMenu1.popup(200, 120);
}
```

