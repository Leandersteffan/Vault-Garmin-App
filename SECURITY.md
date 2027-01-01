# How the vault is protected

## What is stored

One Base64 value in the storage of the app:

```
version(1) | flags(1) | units(4) | salt(16) | iv(16) | ciphertext(256) | tag(32)
```

The text is padded to a fixed size before it is encrypted, so the file does not reveal how long the secret is. Next to it, the app only stores the number of wrong codes in a row.

## From the code to the key

```
seed = HMAC-SHA256(key = code || 0x00 || device ID, message = salt repeated units * 256 times)
kEnc = HMAC-SHA256(seed, "enc")
kMac = HMAC-SHA256(seed, "mac")
```

- **Slow on purpose.** When you set a code, the watch hashes for about 3 seconds and stores how many 4 KB units it managed (2 to 32 MB). Every guess has to repeat that work. `Hold UP > About` shows the value for your vault.
- **Why not PBKDF2 with many rounds?** Every round would run through the slow Monkey C interpreter, which costs the watch time but costs an attacker nothing. One HMAC over a long message spends almost all the time in native hashing. It is the same idea as the iterated and salted key derivation in OpenPGP. It is not memory-hard like Argon2, which the watch cannot run in a useful way.
- **Device ID.** Garmin gives every app a different ID on every watch, and it stays the same after reinstalling. Somebody who only has a copy of the vault file is missing it. It is not a real secret though: a person who has the watch itself can find it out.

The text is encrypted with AES-256-CBC and a new random IV on every save. The tag is an HMAC over everything before it and is checked in constant time before anything is decrypted. All primitives and random numbers come from Garmin's `Toybox.Cryptography`.

## On the watch

- From the 5th wrong code on there is a waiting time: 1 minute, then doubling up to 1 hour. It only counts down while the app is open, so changing the clock or restarting does not help. A try is counted before the code is checked.
- The digit wheel starts at a random digit each time, so counting your button presses does not reveal the code.
- The vault locks after 45 seconds without a button press (3 minutes while typing) and when the app closes. Code, text and keys are then overwritten in memory.

## How long should the code be?

The waiting times only apply on the watch. Somebody who gets the vault file **and** the device ID can guess on their own computer. Rough estimate for one fast graphics card (100,000 guesses per second, assuming 15 MB per guess):

| Digits | Time to try all codes |
| --- | --- |
| 4 (the old version) | less than a second |
| 8 | 17 minutes |
| 10 | 1 day |
| 12 | 4 months |
| 14 | 32 years |
| 16 | 3,000 years |

Use 12 digits or more, chosen randomly. A date of birth or phone number is much weaker than this table suggests.

## What it cannot protect against

- **A modified app.** Somebody with your watch, a USB cable and time could install a fake Vault that records the code the next time you enter it. Watch apps have no protection against this. If your watch was out of your hands for a while, be careful.
- **The firmware.** The fēnix 6 has no secure chip that apps can use, and Garmin's system could in theory read the memory of any app.
- **Somebody looking at the screen** while you type or read the secret.
- **Copies in memory.** Garmin's crypto functions may keep internal copies that the app cannot overwrite.
- **Forgetting the code.** There is no reset and no backdoor.

The app has not been reviewed by an independent security expert.
