# TNavItem


- It is non-visual: in the designer it shows as an icon and in the application it is not visible.
- In code, the component `NavItem1` is called `navItem1`.

Keywords: TNavItem, NavItem.

## Properties

| Property | In code | Type | Default | What it is for |
|---|---|---|---|---|
| Caption | `caption` | text | '' | Destination text. |
| CaptionKey | `captionKey` | text | '' | Translation key for Caption (e.g. homeTitle). With Application.translate set (at startup), shows the text in the current language; Caption is the fallback and is what the designer shows. |
| Icon | `icon` | icon | circle_outlined | Material icon by name (church, menu_book, play_arrow…; also _outlined/_rounded). … opens the searchable list. |
| SelectedIcon | `selectedIcon` | icon | (none) | Icon when the destination is selected (e.g. the filled version of the icon). Empty = the same Icon. |
| SectionHeader | `sectionHeader` | text | '' | In nbDrawer, show this heading before the destination. The heading has no index. |
| DividerBefore | `dividerBefore` | True/False | False | In nbDrawer, draw a divider before the heading and destination. This leaves ItemIndex unchanged. |
| Badge | `badge` | text | '' | Text over the destination icon, including when selected. Counts above 999 appear as 999+ without changing the saved value. Leave empty to hide the text. |
| BadgeDot | `badgeDot` | True/False | False | Shows a dot instead of the Badge text. Turn off to restore the saved text. |

It also has the [common properties](comuns.md): Visible.

## Events

In the Object Inspector, Events tab: double-click the event to create the procedure in the code (`void navItem1Click(TComponent sender)`).

| Event | In code | When it fires |
|---|---|---|
| OnClick | `onClick` | Fires when this destination is selected in the bar. |

## In code

Besides the properties above (with the name used in code), the component has:

- `className`: property, `String`. The name of the class (TButton…).
- `name`: property, `String`. The name given in the Object Inspector.
- `parent`: property, `TComponent?`. The container it is in.
- `tag`: property, `Object?`. A free value to store whatever you like (like Tag in Delphi).

