# Roadmap

## Done in 2.0

- Create, read, edit and erase one secret of up to 250 characters, typed on the watch
- Change the code
- AES-256 with authentication, slow key derivation, device binding
- Waiting times after wrong codes, auto-lock, wiping of memory
- Unit tests against a second implementation

## Not tested yet

- On a real fēnix 6 Pro. So far everything ran in Garmin's simulator for that watch. Worth checking first: how many MB per guess the watch reaches (`Hold UP > About`) and how long unlocking takes.

## Ideas

- Several entries with names instead of one text
- Option to erase the vault after 10 wrong codes
- Characters outside of English, such as ä, ö, ü and ß
- More watches (the other fēnix 6 models should only need an entry in `manifest.xml` and a look at the layout)
