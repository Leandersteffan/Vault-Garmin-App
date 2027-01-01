# Vault App — Build Roadmap

Incremental steps so you can **build → run in simulator → verify** after each part and report if something breaks.

**Current build:** `monkeyc` with `fenix6pro_sim`; BUILD SUCCESSFUL (warnings addressed in Phase 0).

---

## Phase 0: Clean build (no new features)

**Goal:** Fix current warnings so the app builds clean and runs as now.

- [x] **0.1** Manifest: add at least one language (e.g. `eng`) so language resources are used.
- [x] **0.2** VaultDelegate: initialize super class `Menu2InputDelegate` (e.g. `super.initialize({});`).
- [x] **0.3** VaultApp: type the `pair` from `getStartViewAndDelegate()` so container-access warning goes away (cast to `[WatchUi.View, WatchUi.InputDelegate]`).
- [ ] **0.4** (Optional) Launcher icon: provide 40×40 for fenix6pro or accept scaling warning.

**Check:** Build with `monkeyc: Building For Device` (fenix6pro_sim). Simulator shows Vault menu with “Read secret” and “Edit / Create”; selecting items still only logs. No new behavior yet.

---

## Phase 1: Crypto helpers (no UI yet)

**Goal:** Implement and unit-test crypto primitives. No new screens; can test via a temporary test view or by calling from existing menu and showing a result label.

- [x] **1.1** Add a **Crypto** module (e.g. `Crypto.mc` or under `source/`): constant-time compare for two byte arrays.
- [x] **1.2** Implement **HMAC-SHA256** (key, message) → 32-byte tag (use SDK crypto if available; otherwise document limitation).
- [x] **1.3** Implement **PBKDF2-HMAC-SHA256**(password, salt, iterations) → 64 bytes; split into K_enc (first 32) and K_mac (last 32).
- [x] **1.4** Implement **AES** layer: encrypt/decrypt with 16-byte IV, PKCS#7 padding; use SDK crypto (e.g. `Crypto` barrel or equivalent) if available.
- [x] **1.5** (Optional) Minimal in-simulator check: e.g. from main menu, show a “Crypto OK” or hash snippet so we know the module loads and runs.

**Check:** Build and run; app shows main menu with “Test crypto”. Select it → “Crypto OK” or “Crypto fail”; Back returns to menu.

**Note:** Connect IQ may not expose full crypto (e.g. AES/PBKDF2). If not, we’ll need a “stub” or alternative (e.g. XOR + HMAC for demo only) and document it; roadmap phases 2–4 will use the same interface.

---

## Phase 2: Blob format and storage

**Goal:** Define the on-device blob and read/write it; no real encryption yet (can use placeholder or fixed key).

- [x] **2.1** Define blob layout: `version (1B) || salt(16) || iv(16) || ciphertext || tag(32)`; add constants (e.g. VERSION, sizes).
- [x] **2.2** Implement **serialize**: build blob from version, salt, iv, ciphertext, tag (e.g. as ByteArray or base64 string for Storage).
- [x] **2.3** Implement **deserialize**: parse blob → version, salt, iv, ciphertext, tag; handle corrupted/too-short blob (treat as “no data” or MAC failure later).
- [x] **2.4** Persist via `Application.Storage` (or Properties if blob is small): one key for the vault blob; **overwrite** on save (no append).
- [x] **2.5** Add “no existing vault” state: if no blob or parse fails, treat as empty vault (Edit will “Create”, Read will show “Nothing stored” or “Unable to open” later).

**Check:** Build and run.  Main menu has **"Test storage"**: if vault empty, writes a dummy blob and shows "Stored OK" or "Save fail"; if vault exists, loads and shows "Stored OK" or "Load fail".
---

## Phase 3: Read flow (password → decrypt → view)

**Goal:** Read secret flow end-to-end in the simulator.

- [ ] **3.1** **Password entry screen:** Tap “Read secret” → push a view with **full keyboard** (numbers/symbols, delete); on confirm (tick) → get password and derive key (PBKDF2) + verify MAC.
- [ ] **3.2** **Verify-then-decrypt:** Compute HMAC over stored (version\|salt\|iv\|ciphertext); constant-time compare with stored tag. If fail → show **generic** “Unable to open” (no hint); apply cooldown (Phase 4).
- [ ] **3.3** If MAC OK: decrypt ciphertext → UTF-8 plaintext; show in a **scrollable view** (read-only). Back button → return to main menu.
- [ ] **3.4** If no blob / empty vault: show same generic “Unable to open” (or “Nothing stored”) so we don’t leak existence of data.
- [ ] **3.5** Never show partial plaintext on error; clear password from memory when leaving screen.

**Check:** In simulator: “Read secret” → password screen → enter password → either secret text (scrollable) or “Unable to open”. Back returns to Vault menu.

---

## Phase 4: Edit / Create flow (editor → password → encrypt & save)

**Goal:** Create or overwrite the secret from the watch.

- [ ] **4.1** **Editor screen:** Tap “Edit / Create” → push **multiline text entry** (with delete); tick → proceed to password step.
- [ ] **4.2** **Password step:** Show password keyboard to set encryption password (optional: second field to confirm). On confirm: derive key (PBKDF2), generate **fresh salt and IV**, encrypt plaintext (AES), compute **MAC**, serialize blob, **overwrite** storage.
- [ ] **4.3** **Overwrite warning:** If a vault already exists, before overwriting show a short warning (“This will replace existing secret. Continue?”); if user confirms, then do encrypt + save.
- [ ] **4.4** Enforce **max text size** (e.g. few KB); if exceeded, show “Text too long” and don’t save.
- [ ] **4.5** After save: return to main menu; no plaintext or password stored.

**Check:** In simulator: “Edit / Create” → type text → set password → (optional confirm) → save. Then “Read secret” with same password shows that text. Back from viewer returns to menu.

---

## Phase 5: Wrong-password policy (cooldown & lockout)

**Goal:** Cooldown and lockout without leaking info.

- [ ] **5.1** **Cooldown:** After each failed Read (MAC fail): add ~2 s delay before next attempt; cap at ~10 s.
- [ ] **5.2** **Lockout:** After 5 consecutive failures: lock Read for 60–300 s (e.g. exponential backoff); show generic “Unable to open” or “Try again later.”
- [ ] **5.3** **Persistence:** Store failure count and “next allowed time” (or lockout end time) in Application.Storage/Properties so lockout survives app restart.
- [ ] **5.4** On successful Read: reset failure count.

**Check:** In simulator: fail Read 5 times → lockout. Wait (or advance simulator time if possible) → Read works again with correct password. Restart app → lockout still in effect until time expires.

---

## Phase 6: Polish and edge cases

**Goal:** UX and safety.

- [ ] **6.1** Corrupted blob: deserialize fails or MAC fail → same generic “Unable to open” + cooldown/lockout.
- [ ] **6.2** Strings: move all user-visible text to `resources/strings` (e.g. “Unable to open”, “Text too long”, “Nothing stored”, overwrite warning).
- [ ] **6.3** Launcher icon: 40×40 (or all required sizes) for target devices to clear icon warning.
- [ ] **6.4** (Optional) “Password lost” warning when overwriting existing vault: remind user that data is irrecoverable without the password.

**Check:** Full pass in simulator: Read (success/fail/lockout), Edit/Create (new + overwrite), size limit, back navigation. Build remains warning-free.

---

## How to use this roadmap

- Work **phase by phase**; complete and check off items in order where it makes sense.
- After each phase (or sub-step): **Build → Run in simulator (fenix6pro_sim) → verify** the “Check” for that phase.
- If something goes wrong: note the **phase and step** (e.g. “Phase 3.2 – MAC verify”) and what you see (e.g. “App crashes when I press tick on password screen”); we can fix before moving on.
- When you’re ready for the next phase, say e.g. “Phase 0 is done, let’s do Phase 1” or “Phase 3.2 failed: …”.

---

## Build command (reference)

```text
monkeyc -o bin\Vault.prg -f monkey.jungle -y <developer_key_path> -d fenix6pro_sim -w
```

Or use your existing task: **Executing task: monkeyc: Building For Device** (with fenix6pro_sim).
