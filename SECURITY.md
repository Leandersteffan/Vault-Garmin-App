# How the vault is protected

## What is stored

One Base64 value in the storage of the app:

```
header:  version(1) | flags(1) | units(4) | salt(16)
slot 0:  iv(16) | ciphertext(2048) | tag(32)
slot 1:  iv(16) | ciphertext(2048) | tag(32)
```

One slot holds your entries, and which one is chosen at random. The other slot holds the decoy or, if you have none, random bytes. Both look the same to somebody without the code.

The entries are padded to a fixed size before they are encrypted, so the file does not reveal how many there are or how long they are.

Outside of the encrypted part, the app stores the number of wrong codes in a row, the auto-lock time and whether self-erase is on.

## From the code to the key

```
seed = HMAC-SHA256(key = code || 0x00 || device ID, message = salt repeated units * 256 times)
kEnc = HMAC-SHA256(seed, "enc")
kMac = HMAC-SHA256(seed, "mac")
```

- **Slow on purpose.** When you create the vault, the watch hashes for about 3 seconds and stores how many 4 KB units it managed (2 to 32 MB). Every guess has to repeat that work. `Hold UP > About` shows the value for your vault.
- **Why not PBKDF2 with many rounds?** Every round would run through the slow Monkey C interpreter, which costs the watch time but costs an attacker nothing. One HMAC over a long message spends almost all the time in native hashing. It is the same idea as the iterated and salted key derivation in OpenPGP. It is not memory-hard like Argon2, which the watch cannot run in a useful way.
- **Device ID.** Garmin gives every app a different ID on every watch, and it stays the same after reinstalling. Somebody who only has a copy of the vault file is missing it. It is not a real secret though: a person who has the watch itself can find it out.
- **Changing the code** keeps the salt and the amount of work, because the other slot depends on them too.

Each slot is encrypted with AES-256-CBC and a new random IV on every save. The tag is an HMAC over the header, the slot number, the IV and the ciphertext. It is checked in constant time before anything is decrypted. All primitives and random numbers come from Garmin's `Toybox.Cryptography`.

## On the watch

- From the 5th wrong code on there is a waiting time: 1 minute, then doubling up to 1 hour. It only counts down while the app is open, so changing the clock or restarting does not help. A try is counted before the code is checked.
- The wheel for the code starts at a random character each time, so counting your button presses does not reveal the code.
- The vault locks after 1 minute without a button press (you can choose 30 seconds to 5 minutes, and while you type a text it is at least 3 minutes) and when the app closes. Codes, texts and keys are then overwritten in memory.

## How long should the code be?

The waiting times only apply on the watch. Somebody who gets the vault file **and** the device ID can guess on their own computer. Rough estimate for one fast graphics card (100,000 guesses per second, assuming 15 MB per guess):

| Random digits | Time to try all codes |
| --- | --- |
| 4 | under a second |
| 8 | 17 minutes |
| 10 | 28 hours |
| 12 | 4 months |
| 14 | 32 years |
| 16 | 3,200 years |
| 20 | 32 million years |

The app shows the same estimate while you type a new code. It counts how many codes of that length there are with the kinds of characters you used. It cannot know that `marathon2024` is easy to guess, so the number is only correct for random codes.

Short codes are allowed, because a code you forget is worse than useless. With 4 digits you rely on nobody copying the file.

## Self-erase

If it is on, the 10th wrong code in a row erases the vault and the decoy. Because of the waiting times, that takes more than 30 minutes of somebody trying on purpose.

It protects against guessing on the watch. It does nothing against somebody who copied the file before. It also means that anybody with enough time and your watch can destroy your data, which is one more reason for a second copy at home.

## Decoy

The decoy is a second vault with its own code in the other slot. A short decoy code does not make the encryption of the real vault weaker.

The app offers a decoy only once, while you create a vault. After that, the settings list it only in a real vault that has one. This is why:

- The code of this app is public. If the option were missing in the decoy but present in every other vault, a missing option would give the decoy away. Now a decoy and a vault without a decoy have exactly the same menus. A unit test checks this.
- Setting up a decoy inside the decoy would overwrite the real vault. There is no longer a way to do that.

If you want to add a decoy later, you have to erase the vault and create a new one.

Its limits:

- **People can read this page.** They may know that the app has decoys. They cannot prove that you use one, but they can keep asking.
- **Two copies of the file** from different days show which slot changed in between. Somebody who copies the file regularly can see that both are in use.
- **Erasing erases both.** The decoy cannot warn that there is another vault, because that would give it away.
- **The decoy code resets the count of wrong codes**, like every correct code. Somebody who has it can use it to skip the waiting times and self-erase while guessing the real code by hand. So if you use a decoy, give the real vault a long code.
- **An empty decoy convinces nobody.** Add a few believable entries.

## Split passwords

A gap in an entry is only a marker. The part in your head is not stored anywhere, so the vault cannot leak it. Somebody who opens the vault can still try to guess it, so make it 4 or more random characters.

This does not work for the words of a crypto wallet. One missing word out of 2,048 is found in seconds. Use the optional passphrase of the wallet for that, and keep it in your head.

## What it cannot protect against

- **A modified app.** Somebody with your watch, a USB cable and time could install a fake Vault that records the code the next time you enter it. Watch apps have no protection against this. If your watch was out of your hands for a while, be careful.
- **The firmware.** The fēnix 6 has no secure chip that apps can use, and Garmin's system could in theory read the memory of any app.
- **Old copies in the flash memory.** When the app overwrites or erases the vault, the watch decides where the new data goes. Older encrypted versions may survive for a while. A long code protects them as well, and an old version still opens with the old code.
- **Somebody looking at the screen** while you type or read a secret.
- **Copies in memory.** Garmin's crypto functions may keep internal copies that the app cannot overwrite. The names of the entries are shown as normal text objects, which cannot be overwritten either, so do not put a secret into a name.
- **Forgetting the code.** There is no reset and no backdoor.

The app has not been reviewed by an independent security expert.
