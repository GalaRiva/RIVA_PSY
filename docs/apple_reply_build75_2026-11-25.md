# Reply to Apple, Guideline 2.1(b), after build 75 (2026-11-25)

Send in App Store Connect, App Review thread, together with the resubmission of build 75. Send only after checking that all three subscription items are in the submission and the review account password is updated.

Hello,

Thank you for the review of RIVA PSY 1.0.9 (71) on iPad Air 11-inch (M3). We reproduced and fixed the In-App Purchase problem in build 75:

1. The payment sheet is now requested for the app's window scene (StoreKit 2 purchase with a window scene on iOS 17 and later). Before, the purchase call could fail with a generic StoreKitError on iPad.
2. Completed and old StoreKit transactions are now finished after the server has processed them. Before, an old transaction could be handed back instead of a new payment sheet, so a tap appeared to do nothing.
3. A purchase never ends silently: the user sees the payment sheet or a clear message. Raw StoreKit errors are no longer shown.
4. An account is required before the purchase starts (Sign in with Apple is available), so a subscription is always applied to the user's account.
5. Both subscriptions, Orion Monthly and Orion Yearly (group "Orion"), are included in this submission.

We tested purchases in the sandbox on an iPhone (the subscription was applied after the purchase) and in an iPad simulator (the App Store payment sheet opens). If you still see a problem, please send the exact error text or a screenshot and the step where it appears, and we will fix it right away.

The test account for review has an active Orion subscription, so its purchase buttons are disabled; to try the purchase flow please use a new account (Sign in with Apple works). The password of the test account was updated in the review information.

Best regards,
Galina Egorova
