# TLinks

Open links and share (optional unit: url_launcher and share_plus).

It is not visible in the app: drop one on the form so the project takes the links unit (the url_launcher and share_plus packages and the Android `<queries>` are added on save). In code, `openUrl` opens an address outside the app (browser, phone, email or map) and `share` opens the system share sheet. The accepted schemes are in `Application.urlSchemes` (https, mailto, tel and geo by default; http is unencrypted and only fits the local network); the ones that run code or open files (javascript, file, data, intent…) never open. Nothing throws: `openUrl` returns false if the address is not allowed or did not open, and `share` returns a TShareResult (srShared, srDismissed when the sheet is closed without choosing, srOpened when the platform does not say what happened, srFailed when it did not open). openUrl only checks the scheme: if the address comes from outside, check the host too. Only share text the user can see.

- On the palette: **System** page.
- It is non-visual: in the designer it shows as an icon and in the application it is not visible.
- It lives in the optional unit **links** (`lib/rad/dartrad_links.dart`): on save, DartRAD adds `url_launcher`, `share_plus` to pubspec.yaml only in the projects that use it.
- In code, the component `Links1` is called `links1`.

Keywords: TLinks, Links, open link, open address, url, browser, share, phone, email, map, url_launcher, share_plus.

## In code

Besides the properties above (with the name used in code), the component has:

- `className`: property, `String`. The name of the class (TButton…).
- `name`: property, `String`. The name given in the Object Inspector.
- `parent`: property, `TComponent?`. The container it is in.
- `tag`: property, `Object?`. A free value to store whatever you like (like Tag in Delphi).

## Example

```dart
Future<void> btnSiteClick(TComponent sender) async {
  if (!await links1.openUrl('https://example.org/times')) {
    showSnackBar('Could not open the address.');
  }
}

Future<void> btnShareClick(TComponent sender) async {
  final r = await links1.share('Sunday service at 10:30', subject: 'Church');
  if (!r.opened) showSnackBar('Could not share.');
}
```

