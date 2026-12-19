<div align="center">

# 📚 kindle-kit

**Hand someone a Kindle that just works with your own book library.**

It boots straight into KOReader, has one **Download** button that opens your
self-hosted library as a wall of covers, and syncs reading progress on its own.
You build it once per person; they never see a settings menu.

[![License: MIT](https://img.shields.io/badge/license-MIT-blue.svg)](LICENSE)
![KOReader](https://img.shields.io/badge/KOReader-v2026.07.1-black)
![Kindle](https://img.shields.io/badge/Kindle-jailbroken-orange)
![Android](https://img.shields.io/badge/Android-supported-3ddc84)
[![Buy me a coffee on Ko-fi](https://img.shields.io/badge/Ko--fi-buy%20me%20a%20coffee-FF6433?logo=kofi&logoColor=white)](https://ko-fi.com/sergiogimenez)

</div>

<p align="center">
  <img src="docs/hero.png" alt="Home screen with the book being read, the Download button opening a grid of covers, and a book's details with a Download button" width="100%">
</p>

---

## Why

KOReader is the best reader for a jailbroken Kindle, and OPDS plus KOReader sync make
it a great client for a self-hosted library ([Grimmory](https://github.com/grimmory-tools/grimmory),
Booklore, Calibre-Web, Kavita…). But setting it up means a dozen menus, a password
typed on an e-ink keyboard, and a device that reboots into the Amazon UI.

That's fine for you. It's not fine for your partner, your parents or your in-laws.

**kindle-kit** turns that setup into a folder you copy over USB and two taps in KUAL.

## What they get

| | |
|---|---|
| 🚀 **Boots into KOReader** | After the Amazon home screen settles (~15 s), KOReader opens by itself. |
| 🏠 **A simple home screen** | [SimpleUI](https://github.com/doctorhetfield-cmd/simpleui.koplugin) with four buttons: Home · Download · Library · History. No settings, no power menu to get lost in. |
| ☁️ **One-tap downloads** | **Download** opens [OPDS Plus](https://github.com/greywolf1499/opds_plus.koplugin) directly on your library, as a grid of covers. Tap a book, it downloads. |
| 🔄 **Progress that follows them** | Reading position syncs to your server through the KOReader sync protocol, with their own account. |
| 🌍 **Their language** | Interface language set for them (Spanish by default). Wi-Fi turns on by itself when needed. |

## A closer look

<p align="center">
  <img src="docs/more.png" alt="Library on the device, a page of Pride and Prejudice, and the reader menu with an Exit button" width="100%">
</p>

<sub>Screenshots: KOReader v2026.07.1 with a kit built by this project, at Kindle Paperwhite
resolution, shown in e-ink grayscale. Books are public-domain editions from
[Project Gutenberg](https://www.gutenberg.org).</sub>

## How it works

```mermaid
flowchart LR
    subgraph you["Your computer"]
        S["site.env<br/>library URLs"] --> B["build.sh"]
        P["personas/alice.env<br/>her accounts"] --> B
        V["versions.env<br/>pinned versions + sha256"] --> B
        B -- "download + verify" --> GH[("GitHub releases<br/>KOReader · SimpleUI · OPDS Plus")]
        B --> O["out/alice/"]
    end
    O -- "USB copy" --> K1
    subgraph kindle["Kindle (jailbroken, KUAL)"]
        K1["KUAL: 1. Set up KOReader"] -- "merge settings,<br/>delete passwords" --> KO["KOReader + SimpleUI"]
        K2["KUAL: 2. Start KOReader on boot"] -- "/etc/init/koreader-autostart.conf" --> KO
    end
    KO -- "OPDS (Download button)" --> L[("Your library")]
    KO -- "KOSync (progress)" --> L
```

Nothing on the device is overwritten wholesale: each setting is merged into the
existing KOReader configuration with KOReader's own LuaJIT, after a backup.

## Quick start

**You need:** a jailbroken Kindle with [KUAL](https://kindlemodding.org) (this project
doesn't jailbreak; pick the method for your firmware at
[kindlemodding.org](https://kindlemodding.org)), a library server that speaks OPDS, and
`bash`, `curl`, `unzip` and `python3` on your computer. KOReader itself comes in the kit.

```sh
git clone https://github.com/sergio-gimenez/kindle-kit && cd kindle-kit

cp site.example.env site.env                # your server, once
cp personas/example.env personas/alice.env  # one file per person
$EDITOR site.env personas/alice.env

./build.sh alice
```

### On a Kindle

1. Plug the Kindle in over USB **from the Amazon home screen** (it doesn't show up as a
   drive while KOReader is running).
2. Copy **everything inside** `out/alice/` to the root of the Kindle drive, then eject.
3. Open KUAL → **kindle-kit** → **1. Set up KOReader**. KOReader opens, configured.
   SimpleUI greets you once with a short welcome: pick a layout or just close it.
4. Back in KUAL → **kindle-kit** → **2. Start KOReader on boot**. The Kindle reboots
   and comes back in KOReader.

Changed your mind? KUAL → **kindle-kit** → **Stop starting KOReader on boot**.

### On Android

Set `TARGET=android` in the persona file, then:

1. Install KOReader from [F-Droid](https://f-droid.org/packages/org.koreader.launcher.fdroid/)
   or its [GitHub releases](https://github.com/koreader/koreader/releases). **Don't open it yet.**
2. Copy `out/alice/koreader/` to the phone's internal storage (`/sdcard/koreader/`).
3. Open KOReader.

This is for a fresh install: on Android the files replace KOReader's settings instead of
being merged. There is no iOS version of KOReader.

## Configuration

**`site.env`**: your server, shared by everyone you build for.

| Variable | Example | |
|---|---|---|
| `OPDS_URL` | `https://books.example.com/api/v1/opds` | OPDS catalog. Grimmory/Booklore: `/api/v1/opds` |
| `KOSYNC_URL` | `https://books.example.com/api/koreader` | KOReader sync server. Grimmory/Booklore: `/api/koreader`. Empty = no sync |
| `LIBRARY_TITLE` | `Biblioteca` | Catalog name in OPDS Plus |
| `DOWNLOAD_LABEL` | `Descargar` | Label of the download button. Keep it short (≤ 10 characters) |
| `LANGUAGE` | `es` | KOReader interface language |
| `MAINTAINER_PUBKEY` | `ssh-ed25519 AAAA…` | Optional. Lets you SSH into KOReader (port 2222) to help remotely |

**`personas/<name>.env`**: one per person.

| Variable | |
|---|---|
| `OPDS_USER`, `OPDS_PASS` | Their OPDS account (leave empty for a public catalog) |
| `KOSYNC_USER`, `KOSYNC_PASS` | Their KOReader sync account (needed if `KOSYNC_URL` is set) |
| `TARGET` | `kindlehf` (Kindle firmware ≥ 5.16.3), `kindlepw2` (older firmware) or `android` |

**`versions.env`**: pinned KOReader, SimpleUI and OPDS Plus releases with their
sha256. Bump a version, set its hash, rebuild.

> **Grimmory / Booklore tip:** give each person their own user with only the *download*,
> *OPDS* and *KOReader sync* permissions, then create their OPDS and KOReader-sync
> credentials from their account settings.

## Security

- `site.env`, `personas/*.env` and `out/` hold passwords and are git-ignored. Don't share a
  built kit.
- On the Kindle, the kit deletes its own copy of the credentials once they're applied.
  KOReader then keeps the OPDS password in `settings/opdsplus.lua` and the sync key
  (the MD5 of the password, as the KOSync protocol requires) in `settings/kosync.lua`.
- The boot hook is the only change outside the user partition. It checks that
  `koreader.sh` exists before doing anything, so removing KOReader leaves a Kindle that
  boots normally.
- Every download is checked against the sha256 GitHub publishes for the release asset,
  and against the hash pinned in `versions.env`.
- With `MAINTAINER_PUBKEY` set, only that key can log in to KOReader's SSH server, and the
  server only runs when someone starts it from KOReader's menu.

## Troubleshooting

<details>
<summary><b>White screen right after a KOReader update</b></summary>

The first start after an update runs migrations and can exit to a blank screen. Start
KOReader again from KUAL, or hold the power button ~15 s to reboot.
</details>

<details>
<summary><b>The Kindle doesn't show up over USB</b></summary>

Exit KOReader first. With KOReader running (especially with the Amazon framework
stopped) the Kindle only charges.
</details>

<details>
<summary><b>The Download button can't reach the server</b></summary>

Check the URL in a browser from the same network. In Spain, sites behind Cloudflare are
blocked on some ISPs during football matches; a LAN address for the catalog works around
it at home.
</details>

<details>
<summary><b>Where are the logs?</b></summary>

`kindle-kit/kindle-kit.log` and `koreader/crash.log` on the Kindle drive.
</details>

## Project layout

| Path | What it does |
|---|---|
| `build.sh` | Downloads and verifies the pinned releases, assembles `out/<person>/` |
| `gen_profile.py` | Writes the person's settings as Lua tables (KOReader's LuaSettings format) |
| `device/kindle-kit/setup.lua` | Runs on the Kindle with KOReader's LuaJIT and merges each key into the existing settings |
| `device/extensions/kindlekit/` | KUAL menu and its shell actions |
| `device/kindle-kit/koreader-autostart.conf` | Upstart job: after the boot splash, start `koreader.sh --kual` |

## Status

Early release. The settings and the boot hook were tested by hand on a Kindle
Paperwhite (12th gen, firmware 5.18.1) with KOReader v2026.07.1, and a generated
profile drives the screenshots above; the one-tap KUAL actions are new. Issues and
pull requests are welcome.

## Credits

Built on [KOReader](https://github.com/koreader/koreader) (AGPL-3.0),
[SimpleUI](https://github.com/doctorhetfield-cmd/simpleui.koplugin) (GPL-3.0) and
[OPDS Plus](https://github.com/greywolf1499/opds_plus.koplugin) (AGPL-3.0). They are
downloaded from their own releases at build time; this repository doesn't redistribute
them. The boot-hook idea comes from
[Kindle-KOReader-On-Boot](https://github.com/meepcat55/Kindle-KOReader-On-Boot).

## License

[MIT](LICENSE)
