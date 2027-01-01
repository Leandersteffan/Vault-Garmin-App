# How to Run the Vault App

To build and run this Connect IQ app in the **simulator**, you need the Garmin tools and to open the right folder.

## 1. Install the Connect IQ SDK

- Go to **[developer.garmin.com/connect-iq/sdk/](https://developer.garmin.com/connect-iq/sdk/)**
- Download and install the **Connect IQ SDK** for Windows.
- The **Monkey C** extension needs **SDK 4.0.6 or newer**.

## 2. Install the Monkey C extension (VS Code / Cursor)

- In Cursor (or VS Code): **Extensions** (Ctrl+Shift+X).
- Search for **"Monkey C"** by **Garmin**.
- Install **Monkey C** (official Garmin extension).

It provides syntax highlighting, build, run, and simulator support.

## 3. Open the correct project folder

The extension looks for `manifest.xml` in the **current workspace folder**.

- **Open the `Vault` folder** as your project (the folder that contains `manifest.xml`, `monkey.jungle`, and `source/`).
- In Cursor: **File → Open Folder** → select the **Vault** folder (e.g. `...\Vault app\Vault`).

If you open the parent "Vault app" folder, add the **Vault** folder to the workspace (**File → Add Folder to Workspace**) and make sure the **Vault** folder is the one you build/run from.

## 4. Run the app in the simulator

- **Have a project file open** (e.g. `VaultApp.mc` or any file under `source/`). Run without debugging often only works when the active editor is part of the Vault project.
- **Run without debugging:** press **Ctrl+F5** (or **Run → Run Without Debugging**).
- Or use the **Run and Debug** sidebar (Ctrl+Shift+D), then start **Run Without Debugging**.

The first time you run, the extension will ask you to **choose a device** (e.g. fenix 6 Pro, to match your `manifest.xml`). The simulator window will open and load your app.

To change the device later: **Ctrl+Shift+P** → **"Monkey C: Build Current Project"** — you’ll be prompted to pick a device again.

## 5. Simulator buttons (Fenix-style)

In the **simulator**, the app receives button input from the on-screen labels:

- **UP / DOWN** (left side) — move highlight in menus (e.g. “Read secret” / “Edit / Create” / “Test crypto”).
- **START** (top right) — **select** the highlighted menu item (this is the “enter” or “confirm” key).
- **BACK** (bottom right) — go back or exit (e.g. from “Test crypto” result screen back to the menu).

The **menu button** (middle left) is often used by the **watch system**, not by the app; in our app you use **START** to select.

If you see the blue **IQ!** error screen instead of the Vault menu, the app crashed on startup (see Troubleshooting).

## 6. What you should see

When the app runs, the simulator shows the **Vault** menu with four options:

- **Read secret**
- **Edit / Create**
- **Test crypto**
- **Test storage**

Use **UP/DOWN** to move, **START** to select. “Test crypto” shows “Crypto OK” or “Crypto fail”; **BACK** returns to the menu.

## 7. How storage works (Test storage)

The app stores the encrypted vault as a **single blob** in Garmin’s **Application.Storage** (key `"v"`). The blob is a byte array with this layout:

- **1 byte** version  
- **16 bytes** salt  
- **16 bytes** IV  
- **ciphertext** (variable length)  
- **32 bytes** MAC tag  

**When you run “Test storage”:**

- **First time (no vault yet):** The app creates a dummy blob (random salt/iv/tag, empty ciphertext), writes it with `Application.Storage.setValue("v", blob)`, then immediately reads it back. If the read succeeds, you see **“Stored OK”**.
- **Next times (vault already there):** The app does **not** write again. It only calls `Application.Storage.getValue("v")` and parses the blob. If that succeeds, you see **“Stored OK”** — so the second “Stored OK” is from **reading the existing blob** saved the first time.

Storage persists in the simulator between runs, so after one successful “Test storage” the vault is there until you clear it (or reset simulator storage).

---

**Troubleshooting**

- **Blue “IQ!” screen:** The app crashed before showing the menu. A common cause was pushing the initial view twice (fixed: only `getInitialView()` is used now). Rebuild and run again. If it still crashes, the simulator log may show the exception.
- **Extension can’t find the project:** Ensure the folder you opened contains `manifest.xml` and `monkey.jungle` (i.e. the **Vault** folder).
- **Simulator/device issues on Windows:** Check [Garmin Connect IQ forums](https://forums.garmin.com/developer/connect-iq/) for API level and simulator compatibility for your SDK version.
- **Developer key:** For device testing (not just simulator), you may need to set **Monkey C: Developer Key Path** in settings (Command Palette → Open User Settings).
