# Reply to Apple, Guideline 2.1(b), build 76 (2026-11-25)

Send in App Store Connect, App Review thread, together with the resubmission of build 76.
Before sending, check in App Store Connect: all three subscription items are in the submission
(group Orion, Orion Monthly, Orion Yearly), build 76 is selected, the review account password
in Information for review is updated, and Notes for Review is replaced with
`apple_review_notes_build74.md`.

---

Hello,

Thank you for the review of RIVA PSY 1.0.9 (71) on iPad Air 11-inch (M3), iPadOS 27.0.1.
We investigated the In-App Purchase error and fixed it in build 76. We also went through the
whole app against the current App Review Guidelines and corrected everything we found, so that
this submission does not need another round for smaller issues.

**What we fixed for the purchase error (Guideline 2.1(b))**

1. The payment sheet is now requested for the app's window scene (StoreKit 2 purchase with a
   window scene on iOS 17 and later). Before, the purchase call could fail with a generic
   StoreKitError on iPad.
2. Completed and old StoreKit transactions are now finished after our server has processed
   them. Before, an old transaction could be handed back instead of a new payment sheet, so a
   tap looked like it did nothing.
3. A purchase never ends silently: the user sees the payment sheet or a clear message in
   their language. Raw StoreKit errors are no longer shown to the user.
4. An account is required before a purchase starts (Sign in with Apple is available), on every
   screen where a subscription can be bought, so a subscription is always applied to the
   user's account.
5. A wrong password at sign-in now shows "wrong email or password" instead of a misleading
   network error.
6. Both subscriptions, Orion Monthly and Orion Yearly (group "Orion"), are included in this
   submission.

**What else we checked and changed**

- Subscription screen after the quiz (2.3.1, 3.1.2): this is the screen where the error was
  reported. On iOS this screen always charges the regular App Store price, and the discounted
  price, timer and discount badge were already hidden there. One line, "special offer, valid
  24 hours", was still shown by mistake, so we removed it. The screen now says "Choose a plan
  to unlock full access", and the price shown comes from the App Store.
- Purchases (3.1.1): on iOS the only way to unlock paid content is In-App Purchase. There are
  no external payment links, no promo or gift codes, and no keys or QR codes in the iOS build.
  Restore Purchases is on the subscription screen. A subscription bought elsewhere on the same
  account is recognised, which 3.1.3(b) allows because the same subscription is also sold
  in the app.
- Subscription terms (3.1.2): name, length, price, auto-renewal text, and links to the privacy
  policy and terms are next to the purchase buttons.
- Health content (1.4.1): the app states that it is self-help and education, does not
  diagnose or treat, and does not replace a doctor. Sources for the programs are shown in the
  app.
- Accounts and privacy (4.8, 5.1.1): Sign in with Apple is offered next to Google, account
  deletion is available in the app and revokes the Apple token, the privacy manifest is
  included, and the app does not use tracking or advertising.
- Notes for Review: updated with exact steps to test the purchase, why an account is needed
  for a subscription, and which program languages are available (one program in Russian,
  English and Spanish, two programs in Russian and Spanish).

**How we tested**

We tested the purchase in the sandbox on an iPhone (the subscription was applied after the
purchase) and in an iPad simulator (the App Store payment sheet opens). We could not test on a
physical iPad with iPadOS 27, so if the problem still occurs after this fix, please let us
know the exact step where it happens and whether you used a new account, and we will fix it
right away.

The review account already has an active Orion subscription, so tapping Subscribe there shows
a message that the subscription is active. To try the purchase flow, please use a new
account (Sign in with Apple works). The password of the review account was updated in the
review information.

Best regards,
Galina Egorova
