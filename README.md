# TextNow Classic

An unofficial native Objective-C client for TextNow, designed for legacy 32-bit iOS devices such as the iPhone 4S running iOS 9.3.6.

> **Status: early development.** The repository currently contains the project overview, license, roadmap, API compatibility notes, and source-import guide. The full starter app source tree is packaged in the TextNow-Classic-Starter.zip artifact from the setup conversation but has not yet been expanded into this remote repository. No successful device build or live-account test has been claimed.

TextNow Classic is independent of TextNow, Inc. It is not endorsed by, affiliated with, or distributed by TextNow. Use only your own account and comply with TextNow's terms. TextNow's web API is not a stable public SDK and may change or reject legacy clients at any time.

## Target

| Item | Target |
| --- | --- |
| Device | iPhone 4S (iPhone4,1 / N94AP) |
| CPU | ARMv7, 32-bit |
| OS | iOS 7.0–9.x (iOS 9.3.6 target device) |
| Language/UI | Objective-C + UIKit; no Swift runtime |
| Build | Theos + iPhoneOS 9.3 SDK |
| Package | com.gabe284.textnowclassic |
| App location | /Applications/TextNowClassic.app |

The minimum deployment target is iOS 7 because the networking implementation uses NSURLSession. This app is not intended for iOS 6 or 64-bit-only devices.

## Source import

Follow [SOURCE_IMPORT.md](SOURCE_IMPORT.md) to copy the prepared Objective-C/UIKit starter tree into this repository. The import includes the native app source, Theos package layout, Docker toolchain, and GitHub Actions build workflow. Do not attempt a CI build until that import is complete.

## Planned feature work

See [the feature roadmap](docs/feature-roadmap.md). Initial priorities are a verified login/session, inbox, thread history, SMS sending, and read-state updates. Group messaging, photo/video attachments, call history, VoIP calls, and visual voicemail remain planned until their service contracts are verified.

## Build

After importing the source tree, build the iOS 9.3 ARMv7 package with Docker:

```sh
docker build -t textnow-classic-build -f docker/Dockerfile .
docker run --rm \
  -u "$(id -u):$(id -g)" \
  -e HOME=/tmp \
  -v "$PWD:/work" -w /work/packages/textnowclassic \
  textnow-classic-build \
  bash -lc 'make clean package FINALPACKAGE=1'
```

The resulting .deb is written under packages/textnowclassic/packages/ by Theos. Install it on a jailbroken test device only after reviewing the package and confirming the build:

```sh
scp packages/textnowclassic/packages/*.deb root@DEVICE_IP:/tmp/
ssh root@DEVICE_IP 'dpkg -i /tmp/com.gabe284.textnowclassic_*.deb && /usr/bin/uicache -p /Applications/TextNowClassic.app'
```

The imported GitHub Actions workflow builds the package on pushes and pull requests and uploads it as an artifact. The first successful CI run should be treated as the baseline before a release tag is created.

## API design and reference

The API client is isolated in TNAPIClient so endpoint changes do not require rewriting the UI. It follows the observed legacy web-session flow in the [LegacyFixes TextNow Legacy package](https://reviveshop-retendo.github.io/legacyfixes/): sign-in/session initialization, contact/conversation retrieval, message history, SMS submission, and read-state updates. These are web-app implementation details, not a supported API contract.

See [API compatibility notes](docs/api-compatibility.md) before changing request paths, headers, or payloads. Never disable TLS validation, add a certificate-pinning bypass, proxy user credentials, or bundle account credentials to make a request succeed.

## Security and account boundaries

- Credentials are submitted directly to https://www.textnow.com over HTTPS.
- Session cookies and optional saved passwords belong in the iOS Keychain.
- No API tokens or TextNow accounts are bundled.
- Do not circumvent MFA, account restrictions, paid features, number-reservation rules, or service-side eligibility checks.
- Do not collect, log, or commit message contents, credentials, cookies, phone numbers, or contact lists in diagnostics.

## License

MIT. See [LICENSE](LICENSE). The LegacyFixes project is credited as a technical reference; this repository does not copy its application source files.
