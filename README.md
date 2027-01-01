# Vault for Garmin watches

Stores a secret, for example the master password of your password manager, encrypted on the watch. Built for the **fēnix 6 Pro**.

- Everything is typed on the watch. There are no app settings, so nothing passes through your phone or Garmin's servers.
- The app has no permissions at all. It cannot use the internet, Bluetooth or your phone.
- AES-256 encryption with a code of 8 to 24 digits. The code is not stored anywhere.
- Waiting times after wrong codes, and automatic locking.

How it protects your data, and what it cannot protect against, is described in [SECURITY.md](SECURITY.md).

> Never keep your only copy of a secret in this app. If you forget the code or the watch breaks, nobody can recover it.

## Buttons

| Button | What it does |
| --- | --- |
| UP / DOWN | Turn the wheel, change page |
| START | Take the character, open the menu |
| BACK | Delete the last character, go back, lock |
| Hold UP | Menu. When entering a code: OK |

While typing, the wheel also has `Done`, `ABC` / `123` / `#$&` to switch the characters, and `space`. They are just above the first character.

Digits are shown in blue and symbols in orange, so `0` and `O` or `1` and `l` are easy to tell apart.

## Install and develop

See [HOW-TO-RUN.md](HOW-TO-RUN.md).
