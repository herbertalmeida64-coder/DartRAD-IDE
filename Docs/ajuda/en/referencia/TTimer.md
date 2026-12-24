# TTimer

Timer (non-visual).

- On the palette: **System** page.
- It is non-visual: in the designer it shows as an icon and in the application it is not visible.
- In code, the component `Timer1` is called `timer1`.

Keywords: TTimer, Timer, timer, interval, Timer, repeat, clock.

## Properties

| Property | In code | Type | Default | What it is for |
|---|---|---|---|---|
| Interval | `interval` | integer | 1000 | Milliseconds between OnTimer events (1000 = one second). |

It also has the [common properties](comuns.md): Enabled.

## Events

In the Object Inspector, Events tab: double-click the event to create the procedure in the code (`void timer1Timer(TComponent sender)`).

| Event | In code | When it fires |
|---|---|---|
| OnTimer | `onTimer` | Fires every Interval milliseconds, while Enabled is on. |

## In code

Besides the properties above (with the name used in code), the component has:

- `className`: property, `String`. The name of the class (TButton…).
- `name`: property, `String`. The name given in the Object Inspector.
- `parent`: property, `TComponent?`. The container it is in.
- `tag`: property, `Object?`. A free value to store whatever you like (like Tag in Delphi).

## Example

```dart
void timer1Timer(TComponent sender) {
  labelHora.caption = timeToStr(now());   // Interval = 1000 → every second
}
```

