# Roadmap

## Done in 3.0

- Several entries with names
- Settings menu on the watch
- Codes of 4 to 24 characters with letters and symbols, and an estimate of how long they hold
- Optional: random code, split passwords with a gap, self-erase, decoy code
- Tips and explanations on the watch

## Done in 2.0

- Everything typed on the watch
- AES-256 with authentication, slow key derivation, device binding
- Waiting times after wrong codes, auto-lock, wiping of memory
- Unit tests against a second implementation

## Not tested yet

- On a real fēnix 6 Pro. So far everything ran in Garmin's simulator for that watch. Worth checking first: how many MB per guess the watch reaches (`Hold UP > About`) and how long unlocking takes.

## Ideas

- Characters outside of English, such as ä, ö, ü and ß
- More watches (the other fēnix 6 models should only need an entry in `manifest.xml` and a look at the layout)
