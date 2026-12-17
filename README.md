# TextNow Classic

An unofficial native Objective-C client for TextNow, designed for legacy 32-bit iOS devices such as the iPhone 4S running iOS 9.3.6.

> **Status: early development.** The first scaffold contains a legacy UIKit app, Keychain-backed session persistence, inbox/search, SMS threads, sending, read-state updates, foreground polling, a Theos package target, and GitHub Actions build configuration. It has not yet been validated against a live TextNow account or successfully built with the iOS 9.3 SDK in this workspace.

TextNow Classic is independent of TextNow, Inc. It is not endorsed by, affiliated with, or distributed by TextNow. Use only your own account and comply with TextNow's terms. TextNow's web API is not a stable public SDK and may change or reject legacy clients at any time.

## Target

| Item | Target |
| --- | --- |
| Device | iPhone 4S (iPhone4,1 / N94AP) |
| CPU | ARMv7, 32-bit |
| OS | iOS 7.0–9.x (iOS 9.3.6 target device) |
| Language/UI | Objective-C + UIKit; no Swift runtime |
| Build | Theos + iPhoneOS 9.3 SDK |
| Package | `com.gabe284.textnowclassic` |
| App location | `/Applications/TextNowClassic.app` |

The minimum deployment target is iOS 7 because the networking implementation uses `NSURLSession`. This app is not intended for iOS 6 or 64-bit-only devices.

## Implemented in the scaffold

- TextNow username/password sign-in to the TextNow HTTPS host.
- Session cookie persistence in the iOS Keychain.
- Optional remembered password, also stored only in the Keychain.
- Conversation inbox with search across the conversations currently loaded.
- Conversation history and text-message sending.
- Conversation read-state update.
- Pull-to-refresh and low-frequency foreground polling in the inbox and active thread; no WebSocket or background polling requirement.
- Logout and expired-session handling.

## Planned feature work

See [the feature roadmap](docs/feature-roadmap.md). The next priority after confirming the current API contract is better contact selection and conversation management. Group messaging, photo/video attachments, call history, VoIP calls, and visual voicemail are intentionally not advertised as working yet.

## Build

The legacy SDK/toolchain lives in Docker so a current Linux machine does not need an old Xcode installation. The iOS 9.3 SDK is selected explicitly; Theos itself is currently installed from upstream during the image build and should be pinned to a tested commit after the first successful CI build.

```sh
docker build -t textnow-classic-build -f docker/Dockerfile .
docker run --rm \\
  -u "$(id -u):$(id -g)" \\
  -e HOME=/tmp \\
  -v "$PWD:/work" -w /work/packages/textnowclassic \\
  textnow-classic-build \\
  bash -lc 'make clean package FINALPACKAGE=1'
```

The resulting `.deb` is written under `packages/textnowclassic/packages/` by Theos. Install it on a jailbroken test device with:

```sh
scp packages/textnowclassic/packages/*.deb root@DEVICE_IP:/tmp/
ssh root@DEVICE_IP 'dpkg -i /tmp/com.gabe284.textnowclassic_*.deb && /usr/bin/uicache -p /Applications/TextNowClassic.app'
```

The GitHub Actions workflow performs the same Docker build on pushes and pull requests and uploads the `.deb` as a workflow artifact. The first successful CI run should be treated as the baseline before a release tag is created.

## GitHub repository

The project repository is at <https://github.com/Gabe284/TextNow-Classic> (public, default branch `main`). Clone the existing repository before making changes:

```sh
git clone https://github.com/Gabe284/TextNow-Classic.git
cd TextNow-Classic
```

Copy or merge the project files into that checkout, then commit and push:

```sh
git add .
git commit -m "Add TextNow Classic ARMv7 app scaffold"
git push origin main
```

`scripts/publish-to-github.sh` is intended to run from an existing clone; it does not create a remote repository. Do not add TextNow credentials, session cookies, provisioning profiles, signing keys, or personal device data to the repository.

## API design and reference

The API client is isolated in `TNAPIClient` so endpoint changes do not require rewriting the UI. It currently follows the legacy web-session flow described by the [LegacyFixes TextNow Legacy package](https://reviveshop-retendo.github.io/legacyfixes/) and its public source repository: sign-in/session initialization, contact/conversation retrieval, message history, SMS submission, and read-state updates. These are web-app implementation details, not a supported public API contract.

See [API compatibility notes](docs/api-compatibility.md) before changing request paths, headers, or payloads. Never disable TLS validation, add a certificate-pinning bypass, proxy user credentials, or bundle account credentials to make a request succeed.

## Security and account boundaries

- Credentials are submitted directly to `https://www.textnow.com` over HTTPS.
- Session cookies are stored in the iOS Keychain.
- Password saving is optional and off by default.
- No API tokens or TextNow accounts are bundled.
- No attempt is made to circumvent MFA, account restrictions, paid features, number-reservation rules, or service-side eligibility checks.
- Do not collect, log, or commit message contents, credentials, cookies, phone numbers, or contact lists in diagnostics.

## License

MIT. See [LICENSE](LICENSE). The LegacyFixes project is credited as the technical reference for the legacy client/API flow; this repository does not copy its application source files.
