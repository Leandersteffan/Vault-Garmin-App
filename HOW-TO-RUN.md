# Install, run and test

You need the [Connect IQ SDK](https://developer.garmin.com/connect-iq/sdk/), the fēnix 6 Pro device files (both through the SDK Manager), Java and a developer key. In VS Code, install the **Monkey C** extension by Garmin and open this folder (the one with `manifest.xml`).

## On the watch

1. Build the release version. In VS Code: `Ctrl+Shift+P` > **Monkey C: Build for Device** > fenix6pro > Release. Or in a terminal:

   ```
   monkeyc -f monkey.jungle -d fenix6pro -r -o bin/Vault.prg -y <path to developer_key>
   ```

2. Connect the watch with the USB cable. After a moment it appears in the Explorer under **This PC** as `fenix 6 Pro`.
3. Open it and the storage inside, and copy `Vault.prg` to the folder `GARMIN\Apps`.
4. Disconnect the watch. Vault is now in the list that opens with START.

To update, copy the new file over the old one. Your vault stays, as long as the app is not deleted from the watch.

A vault made with version 2.0 cannot be opened by 3.0. Hold UP, choose Erase and create a new one.

Try it with a harmless text first. Encrypting should take about 3 seconds and unlocking about the same.

## In the simulator

`Ctrl+F5` in VS Code, or:

```
connectiq
monkeydo bin/Vault.prg fenix6pro
```

Click the buttons on the picture of the watch. To hold UP, keep the mouse button pressed.

## Tests

```
monkeyc -f monkey.jungle -d fenix6pro -t -o bin/VaultTest.prg -y <path to developer_key>
monkeydo bin/VaultTest.prg fenix6pro /t
```

The expected values for the encryption tests come from `node tools/make-test-vectors.mjs`, a second implementation that shares no code with the app.

## If the app crashes on the watch

The watch shows the "IQ!" triangle and writes the reason to `GARMIN\Apps\LOGS\CIQ_LOG.YAML`. It contains the file and line of the error, never your secret.
