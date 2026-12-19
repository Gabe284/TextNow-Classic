# Feature roadmap

TextNow Classic targets 32-bit ARM devices running iOS 7 through iOS 9. The current device target is iPhone 4S (iPhone4,1 / N94AP), iOS 9.3.6.

## Milestone 0 — legacy baseline

- [x] Objective-C/UIKit application structure
- [x] TextNow web-session login flow scaffold
- [x] Keychain-backed session-cookie storage
- [x] Conversation inbox and text search
- [x] Individual conversation history
- [x] Outgoing SMS request scaffold
- [x] Conversation read-state request scaffold
- [x] Foreground refresh/polling approach
- [ ] Compile and install on an iPhone 4S
- [ ] Verify login, inbox, history, send, and read state against a live account

## Milestone 1 — messaging parity

- [ ] Robust contact picker and address-book permission handling
- [ ] Compose to known contacts and manually entered numbers
- [x] Older-message pagination and deduplication
- [ ] Message delivery/error states
- [ ] Incoming-message polling tuned for battery and API rate limits
- [ ] Group conversation support after its API contract is verified
- [ ] Photo/video attachments after upload and media retrieval are verified

## Milestone 2 — account and telephony parity

- [ ] Account profile and assigned-number display
- [ ] Call history
- [ ] Voicemail playback and deletion
- [ ] Voicemail transcription display, if the service exposes it
- [ ] Call preferences and blocked-number management
- [ ] VoIP calling feasibility study for ARMv7/iOS 9

## Milestone 3 — legacy integration and appearance

- [x] Settings.app preference pane (Settings.bundle)
- [x] System/Light/Dark app theme preferences (System maps to light on iOS 9)
- [x] Optional Phone.app carrier-call shortcut
- [x] Optional Messages.app SMS-compose shortcut
- [ ] Functional SpringBoard icon hiding (requires a separate jailbreak helper; the Settings toggle is currently a documented placeholder)

## Milestone 4 — reliability and distribution

- [ ] Unit tests for parsing and URL/form encoding
- [ ] API contract fixtures with credentials and personal data removed
- [ ] CI build against the iOS 9.3 SDK
- [ ] Install/upgrade/uninstall testing on a clean device
- [ ] Battery, memory, and network usage review
- [ ] Signed package and release notes

## Compatibility rules

- Keep the deployment target at iOS 7.0 or newer.
- Compile for armv7; do not add a Swift runtime dependency.
- Prefer UIKit/Foundation/Security APIs available on iOS 7–9.
- Use NSURLSession; avoid modern-only APIs without availability checks.
- Never disable TLS validation or bypass account security controls.
- Keep TextNow network logic behind one API client so endpoint changes do not spread through UI code.
- Treat unsupported endpoints as unavailable; do not display fake successful states.

## Proposed architecture — optional jailbreak integration

Target design: keep one shared TextNow Classic application for stock and jailbroken devices. Add an optional, separately packaged jailbreak companion only for capabilities that genuinely require jailbreak privileges. This is a proposed direction; no companion package, daemon, or integration API exists yet.

- [ ] Define a versioned app-to-helper capability API, including protocol version, helper health, and supported capability flags.
- [ ] Detect a compatible, functioning helper rather than enabling privileged features from a jailbreak heuristic alone.
- [ ] Keep Phone integration distinct from the current carrier `tel:` shortcut; investigate the iOS 9 telephony integration boundary before choosing hooks or APIs.
- [ ] Keep Messages integration distinct from the current `sms:` compose shortcut; investigate safe, supported message handoff and any system database implications.
- [ ] Implement icon hiding as a separate SpringBoard-level capability, with a recovery path that does not make the app inaccessible.
- [ ] Keep the main app fully usable when the helper is absent, outdated, disabled, or crashes.
- [ ] Build and package the optional helper independently for compatible rootful jailbreak environments; do not duplicate the main app target.

Until these tasks are complete, the existing Phone and Messages switches are shortcut preferences only, and the Hide Icon preference remains a nonfunctional placeholder.
