# Senha

**One secret. Every password.** Senha is a deterministic, offline password generator.
You remember a master password and a PIN; Senha derives a strong, unique password for
every site from them. Nothing is stored and nothing leaves your device.

<p align="center">
  <img src="assets/icons/senha.png" width="96" alt="Senha icon">
</p>

<p align="center">
  <img src="docs/screenshots/overview.webp" alt="Senha: credentials and context, generated password, Vault list and backup merge">
</p>

## How it works

| You type | What it is |
|---|---|
| **Master password + PIN** | Your only secrets. Never saved, never sent anywhere. |
| **Site** | Just the name: `github`, `netflix`… (no `https://`, `www` or `.com`). |
| **Email / username** | The account you use on that site. |
| **Version** | Bump it (1 → 2) when a site forces you to change the password. |

Same inputs → same password, on any device, every time.

- **Key derivation:** PBKDF2-HMAC-SHA256, 600,000 iterations (OWASP recommendation),
  computed in parallel isolates so it stays fast on phones.
- **Unique ID:** a short fingerprint of site + email + version, so you can check at a glance
  that you typed the context right before generating.
- **Profiles:** `Standard` (20 chars, symbols), `Complex` (64 chars), `Legacy` (8 chars,
  alphanumeric, for old sites).
- **Readable output:** grouped, color-coded blocks (digits and symbols stand out). Copy clears
  the clipboard automatically after 30 seconds.

> There is no reset and no recovery. If you forget your master password or PIN, the
> passwords cannot be regenerated.

## Vault

Vault remembers your **contexts** (site, email, version), never your secrets.

- Search a context and tap it: Senha fills in everything, you only type your secret.
- Stored encrypted at rest (AES-256-GCM). The key lives in the system keychain
  (Keychain / Keystore / Secret Service), with a fallback when none is available.
- **Encrypted backups:** export to a `.senhavault` file and import it on another device.
- **Merge:** importing one or several backups shows a summary (new / updated / unchanged)
  and lets you merge them into your Vault instead of replacing it.

## Make it yours

<p align="center">
  <img src="docs/screenshots/themes.webp" alt="The four themes: Breu, Brasa, Papel and Cal">
</p>

- 4 themes: **Breu** and **Brasa** (dark), **Papel** and **Cal** (light).
- 19 languages: English, Español, Português, Français, Deutsch, Italiano, Nederlands, Polski,
  Русский, Українська, Türkçe, العربية, हिन्दी, বাংলা, Bahasa Indonesia, Tiếng Việt, 日本語,
  한국어, 中文.
- Built-in site picker with 1,500+ known sites and a short video tutorial.

## Download

Grab the latest build from [**Releases**](https://github.com/Axl-STD/Senha/releases):

| Platform | File | Notes |
|---|---|---|
| Android | `senha-vX.Y.Z-android.apk` | Allow installs from unknown sources. |
| Linux x64 | `senha-vX.Y.Z-linux-x64.tar.gz` | Extract and run `senha/senha`. Needs **libmpv** (`mpv` package) and GTK 3. |
| Windows x64 | `senha-vX.Y.Z-windows-x64.zip` | Extract and run `senha.exe`. |

iOS and macOS are supported by the code base but must be built from source (they need
your own Apple signing team).

> **Upgrading from 1.0.0:** the app id changed to `io.github.axlstd.senha`, so 1.1.0 installs
> as a new app. Export your Vault from the old version, import it in the new one, then
> uninstall the old app.

## Build from source

Requires Flutter **3.50** (stable).

```bash
flutter pub get
flutter run                      # debug on a connected device
flutter test                     # unit + golden tests (crypto output is pinned)

flutter build apk --release      # Android
flutter build linux --release    # Linux  (apt: libgtk-3-dev libmpv-dev libsecret-1-dev libjsoncpp-dev)
flutter build windows --release  # Windows (on Windows)
```

Releases are built by GitHub Actions (`.github/workflows/release.yml`) when a `v*` tag is
pushed.

## What's new in 1.1.0

- **Much faster:** parallel PBKDF2 (same output, verified by golden tests), lighter startup,
  WebP animations instead of Lottie, static splash.
- **Vault merge:** combine backups from several devices instead of overwriting.
- **Vault key in the system keychain**, migrated automatically without data loss.
- **New look:** Geologica + Source Code Pro typography (Syne kept for the title), 4 themes,
  swipe-to-close sheets everywhere, redesigned site picker, new tutorial video.
- **8 new languages** (19 total).
- **Linux:** fixed a crash and stuttering when playing the tutorial video.
- New app id `io.github.axlstd.senha`.

## License

Fonts are licensed under the SIL Open Font License (see `assets/fonts/OFL-*.txt`).
