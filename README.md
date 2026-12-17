# TextNow Classic

An unofficial native Objective-C client for TextNow, designed for legacy 32-bit iOS devices such as the iPhone 4S (iPhone4,1 / N94AP) running iOS 9.3.6.

> **Status: early development.** The first implementation milestone covers a legacy UIKit app, TextNow web-session login, Keychain-backed session storage, inbox and SMS threads, message-history pagination, text sending, read-state updates, and a native VoIP provider boundary. The app must still pass the first real ARMv7 CI build and live-device tests.

TextNow Classic is independent of TextNow, Inc. It is not endorsed by, affiliated with, or distributed by TextNow. Use only your own account and comply with TextNow's terms. TextNow's web API is not a stable public SDK and may change or reject legacy clients at any time.

## Target

| Item | Target |
| --- | --- |
| Device | iPhone 4S (iPhone4,1 / N94AP) |
| CPU | ARMv7, 32-bit |
| OS | iOS 7.0–9.x; primary device iOS 9.3.6 |
| Language/UI | Objective-C + UIKit; no Swift runtime |
| Build | Theos + iPhoneOS 9.3 SDK |
| Package | `com.gabe284.textnowclassic` |
| App location | `/Applications/TextNowClassic.app` |

## Current application features

- TextNow web-session sign-in and Keychain-backed session-cookie storage.
- Inbox, search, thread view, SMS sending, read-state updates, and foreground polling.
- Pull-to-load previous message pages using the oldest loaded message ID.
- Deduplicated message merging and scroll-position preservation while older pages load.
- Native VoIP call screen and provider interface. Actual calling remains disabled until a verified SIP credential/signaling contract and native media provider are available.

See [the feature roadmap](docs/feature-roadmap.md) and [API compatibility notes](docs/api-compatibility.md).

## GitHub Actions builds

The workflow builds the app for ARMv7 against the iPhoneOS 9.3 SDK, creates a rootful jailbreak Debian package, and wraps the compiled .app in an **unsigned IPA**. Docker Buildx caches toolchain layers across runs.

On pushes to `main` that touch app, toolchain, script, workflow, README, or documentation files, on pull requests, and on manual dispatch, Actions runs the build.

On the first bootstrap run, the workflow verifies and expands the segmented starter-source bundle into normal repository files, removes the temporary archive fragments, and commits the expanded source tree to `main`. Subsequent changes work directly against the Objective-C sources.

After a successful run, open the repository's **Actions** tab, select the latest **Build TextNow Classic (ARMv7)** run, and download its artifact. It contains:

- `TextNowClassic-armv7-unsigned.ipa` — unsigned; not ready to install on a stock device without signing.
- `com.gabe284.textnowclassic_*.deb` — the jailbreak package for compatible rootful jailbreak environments.

An unsigned IPA generally needs a compatible signing/provisioning setup or a jailbreak installer that supports unsigned apps. This is not an App Store-ready package.

## Local build

With Docker installed:

```sh
./scripts/build.sh
```

Outputs appear in `packages/textnowclassic/packages/` and `dist/`.

## VoIP status and design

A community SIP.js/WebRTC proof-of-concept describes SIP signaling over WebSockets for TextNow. Its documented setup depends on a separate browser-side credential extraction step. This project does not execute external credential-extraction scripts, scrape SIP credentials, or treat web-session cookies as SIP credentials.

For iOS 9, a browser-based WebRTC implementation should not be assumed to provide a usable native phone client. The current code contains a call screen and provider interface, not an active call backend. A working implementation needs a verified SIP registration/signaling contract and a native ARMv7 media stack. PJSIP is being evaluated. CallKit is unavailable on iOS 9, so call presentation and incoming-call behavior need a separate legacy design.

## Security

- Keep TLS certificate validation enabled.
- Never commit passwords, cookies, session tokens, signing keys, provisioning profiles, or private account data.
- Do not bypass MFA, account restrictions, service limits, paid-feature checks, or number eligibility rules.
- Do not log credentials, phone numbers, contacts, or message bodies.

## License

MIT. See [LICENSE](LICENSE).

## Advanced Settings.app preferences

The app includes a Settings bundle at `Settings > TextNow Classic` with:

- **Theme:** System, Light, or Dark. iOS 7–9 has no native system dark appearance, so System resolves to the platform's standard light appearance; Light and Dark are explicit app themes.
- **Phone.app shortcuts:** adds a carrier-call action to a conversation's More menu using the `tel:` URL scheme.
- **Messages.app shortcuts:** adds a compose action using the `sms:` URL scheme.
- **Hide TextNow Classic Icon:** the preference is exposed and persisted, but is currently a placeholder. iOS 9 provides no public API for an app to hide its own SpringBoard icon; making this functional requires a separately installed, version-compatible jailbreak SpringBoard helper. Toggling it does not hide or uninstall the app.

Phone/Messages shortcuts launch the stock apps only. They do not route TextNow VoIP calls through the carrier, import TextNow conversations into Messages, or add TextNow activity to the stock call/SMS databases. The app's own Settings screen mirrors the theme and stock-app shortcut controls.
