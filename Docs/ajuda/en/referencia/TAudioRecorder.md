# TAudioRecorder

Microphone audio recorder (optional unit: record).

- On the palette: **System** page.
- It is non-visual: in the designer it shows as an icon and in the application it is not visible.
- It lives in the optional unit **recorder** (`lib/rad/dartrad_recorder.dart`): on save, DartRAD adds `record` to pubspec.yaml only in the projects that use it.
- In code, the component `AudioRecorder1` is called `audioRecorder1`.

Keywords: TAudioRecorder, AudioRecorder, record, microphone, recording, voice.

## Properties

| Property | In code | Type | Default | What it is for |
|---|---|---|---|---|
| MaxSeconds | `maxSeconds` | integer | 0 | Recording stops by itself after this many seconds (0 = no limit). |
| BitRate | `bitRate` | integer | 64000 | Quality in bits per second: 64000 is enough for voice; 128000 for music. |
| Mono | `mono` | True/False | True | Records a single channel (voice): half the size. |

## Events

In the Object Inspector, Events tab: double-click the event to create the procedure in the code (`void audioRecorder1Tick(TComponent sender)`).

| Event | In code | When it fires |
|---|---|---|
| OnTick | `onTick` | Fires about 4 times per second during recording: display elapsed and level. |
| OnStateChange | `onStateChange` | Fires when recording starts, pauses, resumes, or stops (check state). |

## In code

Besides the properties above (with the name used in code), the component has:

- `className`: property, `String`. The name of the class (TButton…).
- `name`: property, `String`. The name given in the Object Inspector.
- `parent`: property, `TComponent?`. The container it is in.
- `tag`: property, `Object?`. A free value to store whatever you like (like Tag in Delphi).

