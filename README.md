# Vault

**An encrypted, fully offline emergency kit for the one thing I never leave behind: my watch.**

![Six screens of the app: locked vault, list of entries, typing a password with a gap, strength of a new code, random code, settings](docs/screens.png)

I'm an ultramarathon runner and a Garmin fan. My watch is on my wrist when I run, when I sleep and when I travel. So picture the bad day: I'm in the middle of nowhere, my phone is dead or stolen, and my password manager is gone with it. Everything I need to get back on my feet should still be on my wrist. The access words of my password manager, the login of a small bank account, the code to a crypto wallet with 100 € in it.

The problem was trust. I don't want to hand secrets like these to an app that syncs them somewhere, asks for an account or wants to talk to my phone. So I built my own.

Vault stores them on a Garmin watch, encrypts them with AES-256 and never sends them anywhere. You type everything on the watch, with its own five buttons.

## Why you can trust it with a secret

**It can't talk to anyone.** On Garmin watches, an app needs a permission to use the internet, Bluetooth or the phone. Vault asks for none of them. You can check this yourself: the permission list in [`manifest.xml`](manifest.xml) is empty.

**Nothing is typed on the phone.** Settings of Garmin apps normally are, and then they are sent to the watch. That is convenient, and it means your secret has been on more devices than necessary. Vault has its own settings menu on the watch, inside the locked vault.

**There is no account, no cloud and no reset.** Your code isn't stored anywhere. If you forget it, I can't help you, and neither can anyone else.

**You don't have to take my word for it.** All of the code is here. The encryption is tested against a second implementation that shares no code with the app.

## What it does

- **Entries with names**, such as Passwords, Crypto wallet, Bank account or a name you type yourself. Each one holds up to 250 characters, all of them together about 2,000.
- **Your own code**, from 4 to 24 characters. Digits are enough, letters and symbols are allowed. While you type it, you see how long it would hold.
- **Explanations on the watch.** Scroll to `( i )` while you type a code or a password, or open Tips.

Everything below is optional:

- **Random code.** The watch picks 8, 12, 16 or 20 digits for you.
- **Split password.** Store only a part of a password and keep the rest in your head. A green `?` marks where your part belongs. Whoever opens the vault still can't use the password.
- **Auto-lock** after 30 seconds, 1, 2 or 5 minutes without a button press.
- **Self-erase.** Ten wrong codes in a row erase the vault.
- **Decoy code.** A second code that opens another vault with harmless entries, for the day somebody forces you to open it. You can only add it while you create a vault. After that, the decoy looks exactly like a vault that never had one, and nothing in it hints at the real one.

## What happens when somebody gets your watch

| They try to | Vault |
| --- | --- |
| Guess the code on the watch | makes them wait after the 5th wrong code, from 1 minute up to 1 hour per try, and erases itself after the 10th if you switched that on |
| Restart the app or change the clock to skip the wait | starts the wait again |
| Count your button presses | starts the wheel at a random character every time |
| Pick up the watch while the vault is open | locks after 1 minute, or the time you chose |
| Force you to open it | opens the decoy, if you set one up and enter its code |
| Copy the encrypted file | makes every guess slow, and the file alone is missing the ID of your watch |
| Change the encrypted file | notices it and refuses to open |

## Can it be hacked?

Every vault that opens with a code can be attacked by trying all codes. What you can do is make that take longer than anyone has. These are estimates for an attacker who has the encrypted file and the ID of the watch:

| Random code | One fast graphics card | 10,000 of them |
| --- | --- | --- |
| 4 digits | under a second | under a second |
| 8 digits | 17 minutes | under a second |
| 12 digits | 4 months | 17 minutes |
| 10 letters and digits | 1,200 years | 6 weeks |
| 16 digits | 3,200 years | 4 months |
| 20 digits | 32 million years | 3,200 years |

A 4-digit code is allowed. It stops somebody who finds your watch, because they have to wait after every few tries. It doesn't stop somebody who copies the file to a computer. For anything that would really hurt to lose, take 12 digits or more, or mix in letters.

Letters only help if your code has some. Attackers try the codes with just digits first, so `4711` is as weak here as anywhere else. Birthdays, names and real words are much weaker than the table says.

Vault can't protect you from somebody who watches you type, or who takes your watch, installs a fake version of the app and gives it back. [SECURITY.md](SECURITY.md) explains the encryption and every limit I know of.

## How to use it

| Button | What it does |
| --- | --- |
| UP / DOWN | Turn the wheel, change page |
| START | Take the character, open the menu |
| BACK | Delete the last character, go back, lock |
| Hold UP | Menu. When entering a code: OK |

1. Press START, choose a code and repeat it. Then decide if you want a decoy.
2. Choose `+ New entry`, pick a name and type your text. Above the first letter are `space`, `ABC` / `123` / `#$&`, `Done`, `gap [?]` and `( i )`.
3. Lock the vault and unlock it once, to make sure you know the code.

Digits are blue and symbols are orange, so you won't mix up `0` and `O` or `1` and `l`.

> Never keep your only copy of a secret on a watch. Watches break, get lost and end up at the bottom of lakes. And only keep as much money behind it as you need to get home.

## Install

Vault is made for the **fēnix 6 Pro**. You build it with Garmin's SDK and copy one file to the watch. [HOW-TO-RUN.md](HOW-TO-RUN.md) shows every step, and how to run the tests.

## Status

Everything runs in Garmin's simulator for the fēnix 6 Pro. The test on my own watch comes next. Vault has not been audited by a security company.

Found a weakness? Please open an issue.

Built by Leander Steffan.
