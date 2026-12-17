# Notes for Review для сборки 1.0.9 (78)

Вставлять в App Store Connect, поле «Notes for Review». Пароль тестового аккаунта подставить самой.

```
RIVA PSY is a self-help and psychological education app (not a medical device and not a substitute for professional care). It helps people work through one problem at a time (emotions, anxiety, a breakup, eating habits, low mood) with audio practices, short written exercises, a private diary and step-by-step programs.

NO ACCOUNT IS NEEDED (Guideline 5.1.1(v), fixed in this build)
- The app opens without registration, and a subscription can now be bought without registration.
- To test: fresh install, do not sign in. Open Settings > Subscription (or any locked item) and tap a plan: the App Store payment sheet opens right away. (There is no subscription offer during onboarding.) After the purchase the paid content is open, and an optional "Create an account" offer appears with a "Not now" button.
- An account is only offered for account-specific things: using the same subscription on other devices, Google Drive backup, sending feedback from inside the app (without an account the feedback forms open the Mail app).
- Restore Purchases is on the subscription screen and next to the purchase buttons of locked content. It works without an account.

SUBSCRIPTIONS
- Group "Orion": Orion Monthly and Orion Yearly, both submitted with this version. Purchased only through In-App Purchase.
- Price and length are on the buttons. Renewal terms, Privacy Policy and Terms of Use are next to the buttons.
- On iOS there are no promo or gift codes, no links to external payment and no countdown discounts.

TECHNICAL NOTE
- Info.plist has an App Transport Security exception only because audio is played through a local loopback proxy on the device (http://127.0.0.1) for caching. All remote traffic (audio, Firebase, App Store) uses HTTPS.

TEST ACCOUNT (optional, already has an active Orion subscription)
- [email of the QA account], password: <пароль>
- Sign in with Apple and Google sign-in are also offered.
- Account deletion: Settings > Profile > Delete account. For Sign in with Apple accounts the app revokes the Apple token.

CONTENT
- Free: the first steps of each program, the "I'm struggling right now" tools and the help page.
- Programs (English, Spanish, Russian): "Eating Without Autopilot", "After a Breakup: Coming Back to Yourself", "Melancholia" (12 weeks of skills for hard states; a complement to professional help, not a treatment).
- The paid consultation with the author (Russian only) is NOT available on iOS.

HEALTH AND SAFETY
- "Does not diagnose or treat, not a substitute for a doctor or psychologist" is shown on the main screens and next to purchases. Sources are listed in Settings > Sources.
- A help screen with the emergency number 112 and helplines is free and needs no account.

TECHNICAL
- NSAllowsArbitraryLoads is used only so the audio player can stream through a local loopback proxy (http://127.0.0.1) for caching and offline playback.
- Background modes: "audio" for playback and lock screen controls; "fetch" and "processing" for the user's own local reminders and an on-device analysis of the user's own diary. No diary data leaves the device.
- Camera, location and Bluetooth strings exist only because third-party plugins reference these APIs; the app never requests them. The microphone is used only for optional voice notes, asked when the user taps record.
- No advertising, no tracking, no analytics SDKs.

Contact: support@rivapsy.com
```
