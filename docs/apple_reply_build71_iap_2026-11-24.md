# Reply to Apple, Guideline 2.1(b), build 71 (2026-11-24)

Send in App Store Connect, App Review thread, only after checking the three points marked [CHECK] in App Store Connect.

Hello,

Thank you for the review of RIVA PSY 1.0.9 (71) on iPad Air 11-inch (M3), iPadOS 27.0.1. We want to fix the In-App Purchase error as quickly as possible, but the message does not say where it appeared, so we cannot reproduce it.

What we have checked on our side:
- Both auto-renewable subscriptions, Orion Monthly (riva_psy_orion_monthly) and Orion Yearly (riva_psy_orion_yearly), are in the subscription group "Orion" with localization, price and review screenshot, and were submitted with this version. [CHECK status of both]
- The Paid Apps Agreement is active. [CHECK Business section]
- Purchases of both products complete in the sandbox on our iPhone test device, and the subscription is applied after server-side verification of the signed transaction.
- Our server logs for the review period show no purchase reaching our verification service, so the failure happens before a transaction is created (product lookup or the payment sheet).

Could you please send us:
1. The exact text of the error, or a screenshot.
2. The step where it appeared: loading the price, tapping Subscribe, or the payment sheet.
3. Which subscription you tried (monthly or yearly) and the sandbox account storefront.

With this we will fix it right away and resubmit. Thank you for your help.

Best regards,
Galina Egorova
