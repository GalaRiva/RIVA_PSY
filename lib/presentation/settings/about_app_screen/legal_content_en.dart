import 'dart:io' show Platform;

import 'drop_text_model.dart';

// Verbatim from rivapsy.com/privacyen, fetched 2026-08-02. Mirrors only
// Privacy Policy + Terms of Use, matching legal_content_ru.dart's section
// breakdown and the app's existing two-document screen structure.
DropTextModel termsOfUseEn() => DropTextModel('Terms of Use', <DropTextModel>[
      DropTextModel('1. Acceptance of Terms', <String>[
        '''These Terms of Use constitute an agreement between the User and Galina Egorova, resident in Alicante, Spain (hereinafter "RIVA," "RIVA PSY," or "we"), and govern access to and use of the RIVA PSY mobile app, the rivapsy.com website, and any associated service.

Using the App, including creating an account, constitutes full acceptance of these Terms and our Privacy Policy. If you disagree, please do not use the Service.'''
      ]),
      DropTextModel('2. Minimum Age', <String>[
        '''The services are intended exclusively for individuals over 18 years of age. If you do not meet this requirement, you must not use the App or website.'''
      ]),
      DropTextModel('3. Purpose of the Service', <String>[
        '''RIVA PSY gives Users access to self-awareness and emotional wellbeing features, including: a personal journal (SMER entries — situation, thoughts, emotions, body, actions), emotional-state charts and analysis, personal voice recordings, psychoeducational recommendations and exercises, and guided audio meditations.

The App brings together approaches from several schools of psychology (CBT, DBT, rational emotive therapy, emotional-imagery therapy, body-oriented therapy, art therapy and others): the same problem can be worked on with different methods, and the User chooses what works best for them. The App is educational: it does not treat or diagnose, and it does not replace a psychotherapist.'''
      ]),
      DropTextModel('4. Nature of the Service — Important Mental Health Notice', <String>[
        '''RIVA PSY does not provide professional medical, psychological, or psychiatric services. The App is intended for relatively healthy individuals with no physical or mental health issues posing a life-threatening risk to themselves or others. RIVA does not guarantee any specific therapeutic outcome, and a mismatch between the result obtained and the User's expectations does not constitute grounds for a claim of inadequate service.

If you are experiencing a mental health emergency or having thoughts of self-harm, please contact your local emergency services immediately (in Spain: 112, or the Teléfono de la Esperanza: 717 003 717) or seek help from a qualified professional. RIVA PSY is not a crisis-management tool.'''
      ]),
      DropTextModel('5. Registration', <String>[
        '''To access certain features, the User must create an account by providing a username and email address, or authenticate via Google or Apple. The User warrants that the information provided is accurate and undertakes to keep it up to date. In the iOS app a subscription can be bought without an account: an account is only needed to use it on other devices.'''
      ]),
      DropTextModel('6. Subscriptions and Payments', <String>[
        (Platform.isIOS ? '''Full access to certain features (including the "Обретение" module and advanced content) requires a paid subscription. In the iOS app, subscriptions are purchased and paid for through the App Store (Apple In-App Purchase) and managed in your Apple ID settings. RIVA does not process or store payment data (see our Privacy Policy).''' : '''Full access to certain features (including the "Обретение" module and advanced content) requires a paid subscription. Subscriptions are purchased and paid for through our website (rivapsy.com), via an external payment provider. RIVA does not process or store full financial data (see our Privacy Policy).''')
      ]),
      DropTextModel('7. Prohibited Use', <String>[
        '''The User agrees not to:

upload, transmit, or distribute content containing viruses or malicious code;
interfere with the servers or networks associated with the Service;
rent, sublicense, adapt, or modify the App or its documentation;
reverse-engineer, decompile, or disassemble the App;
impersonate RIVA, its employees, or other users;
send unsolicited commercial communications or spam through the Service;
use the Service for market manipulation or any unlawful activity.'''
      ]),
      DropTextModel('8. Intellectual Property', <String>[
        '''All software, content, trademarks, text, graphics, and other elements of the Service are the property of RIVA or its legitimate licensors and are protected by applicable intellectual property law. Any unauthorized use of these elements is prohibited.

If you hold intellectual property rights and believe content in the Service infringes them, contact support@rivapsy.com, identifying yourself and the specific content concerned.'''
      ]),
      DropTextModel('9. Reliance on Published Information', <String>[
        '''Information provided in the Service is for informational and educational purposes only. We do not guarantee its accuracy, completeness, or suitability for any particular case. The User assumes sole responsibility for any decision based on such information.'''
      ]),
      DropTextModel('10. Links to Third-Party Sites', <String>[
        '''The Service may contain links to third-party websites. RIVA does not control or take responsibility for the content of such sites, nor for any damages arising from their use.'''
      ]),
      DropTextModel('11. Limitation of Liability', <String>[
        '''To the extent permitted by applicable law, RIVA shall not be liable for indirect, incidental, or consequential damages arising from use or inability to use the Service. RIVA's total liability to the User shall not, in any case, exceed the amount paid by the User for the subscription during the twelve (12) months preceding the event giving rise to the claim.

Nothing in this clause limits any non-waivable rights granted to the User under Spanish and European Union consumer protection law.'''
      ]),
      DropTextModel('12. Geographic Limitation', <String>[
        '''The Service may not be available or suitable in all jurisdictions. The User accesses the Service at their own risk and must comply with applicable local law.'''
      ]),
      DropTextModel('13. Indemnification', <String>[
        '''The User agrees to indemnify RIVA against any claim arising from breach of these Terms or misuse of the Service.'''
      ]),
      DropTextModel('14. Governing Law and Jurisdiction', <String>[
        '''These Terms are governed by Spanish law. Any dispute shall be submitted to the Courts of Alicante, without prejudice to any rights recognized by consumer protection law allowing the User to bring proceedings in the courts of their own domicile.'''
      ]),
      DropTextModel('15. Refund Policy', <String>[
        (Platform.isIOS
            ? '''A subscription bought in the App Store is cancelled and refunded through the App Store: cancel in your Apple ID settings and request a refund at reportaproblem.apple.com. EU residents generally have a 14-day right of withdrawal under consumer protection law, unless that right is lost due to the start of digital content delivery with the User's express consent.'''
            : '''A subscription bought in the App Store or Google Play is cancelled and refunded through that store: cancel in your account settings and request a refund on the store's support page (for the App Store, reportaproblem.apple.com). For a subscription bought on our website, see the terms shown at the time of purchase or contact support@rivapsy.com. EU residents generally have a 14-day right of withdrawal under consumer protection law, unless that right is lost due to the start of digital content delivery with the User's express consent.''')
      ]),
      DropTextModel('16. Other Conditions', <String>[
        '''Use while driving: the User must not interact with the App while driving. RIVA is not responsible for accidents or damages resulting from use of the App while driving.'''
      ]),
      DropTextModel('17. Changes to These Terms', <String>[
        '''We may modify these Terms at any time. The updated version will be published on this page. Continued use of the Service after changes are published constitutes acceptance of those changes.'''
      ]),
      DropTextModel('18. Contact', <String>[
        '''Galina Egorova
Alicante, Spain
Email: support@rivapsy.com'''
      ]),
    ]);

DropTextModel privacyPolicyEn() => DropTextModel('Privacy Policy', <DropTextModel>[
      DropTextModel('1. Data Controller', <String>[
        '''In accordance with Regulation (EU) 2016/679 (GDPR) and Spanish Organic Law 3/2018 on Data Protection and Digital Rights Guarantee (LOPDGDD), the User is informed that personal data will be processed by:

Data Controller: Galina Egorova
Address: Alicante, Spain
Email: support@rivapsy.com

Hereinafter, "RIVA," "RIVA PSY," "the App," "the Service," or "we."'''
      ]),
      DropTextModel('2. Scope', <String>[
        '''This Policy governs the processing of personal data of users of the RIVA PSY mobile app, the official website (rivapsy.com), and any associated digital service.

By using the App or website, the User declares having read and understood this Policy and agrees to the processing of their data under the terms described here. If you disagree, please refrain from using the Service.'''
      ]),
      DropTextModel('3. Definitions', <String>[
        '''Personal data: any information relating to an identified or identifiable natural person.
Processing: any operation performed on personal data (collection, recording, storage, consultation, use, disclosure, erasure, etc.).
User: any natural person using the App or website.
Processor: a natural or legal person that processes data on behalf of the Controller.
Third-party services: technology services from external companies necessary for the Service to operate.'''
      ]),
      DropTextModel('4. Data Minimization Principle', <String>[
        '''RIVA PSY is designed around the principle of data minimization: we collect only what is strictly necessary to provide the service, and we avoid access to sensitive information by design wherever technically possible. In particular:

The content of your emotional journal (SMER entries: situation, thoughts, emotions, body, actions) is stored exclusively on your device (local storage), and RIVA never has access to this content.
Voice recordings (the "Talk it out" feature) are created and stored exclusively on your device. They are never transmitted to, processed by, or stored on our servers.'''
      ]),
      DropTextModel('5. Personal Data We Collect', <String>[
        '''5.1 Data provided directly by the User

Email address
Username
Age
Gender (when the User chooses to provide it)
Preferred language
Subscription/plan status
Information voluntarily submitted when contacting support (suggestions, error reports)

5.2 Data collected automatically

IP address
Device identifiers
Operating system version and device model
Firebase identifiers
Technical logs and crash/error data
Push notification token (Firebase Cloud Messaging)

5.3 Authentication data

When logging in, we may process information from Firebase Authentication, Google Sign-In, or Sign in with Apple. Passwords are never stored by RIVA in plain text; authentication is handled through Firebase Authentication's secure mechanisms.'''
      ]),
      DropTextModel('6. Data We Do NOT Collect', <String>[
        '''RIVA does not request or collect:

The content of your emotional journal or voice recordings (they remain on your device, see Section 4)
Biometric or genetic data
Identity documents
Full bank account details or card numbers
Special categories of data under Art. 9 GDPR, unless the User voluntarily enters such information in free-text fields of the App, in which case it will be processed solely to provide the requested service and, if it is journal content, will likewise remain on the User's device.'''
      ]),
      DropTextModel('7. Purposes of Processing', <String>[
        '''Create and manage the User's account
Authenticate the User and recognize subscription status across devices
Provide the App's functionality
Send notifications and reminders when enabled by the User
Facilitate backups when the User explicitly activates that feature
Respond to support inquiries
Improve performance, stability, and security of the App
Detect technical errors and prevent fraudulent use
Comply with applicable legal obligations'''
      ]),
      DropTextModel('8. Legal Basis for Processing', <String>[
        '''Performance of a contract or the requested service (Art. 6(1)(b) GDPR)
User consent (Art. 6(1)(a) GDPR), revocable at any time
Compliance with legal obligations (Art. 6(1)(c) GDPR)
Legitimate interest of the Controller in ensuring security and continuous improvement (Art. 6(1)(f) GDPR)'''
      ]),
      DropTextModel('9. Third-Party Services', <String>[
        '''9.1 Firebase (Google LLC)

We use Firebase Authentication, Cloud Firestore, Firebase Cloud Messaging (FCM), and Firebase Storage (for recommendation/meditation audio files, not for the User's journal). Firestore stores only the account and subscription data described in Section 5 — never journal content.
Firebase may process: email address, unique identifiers, device identifiers, IP address, technical device information, logs, and push notification tokens.
RIVA does not currently use Firebase Analytics.

9.2 Google Sign-In

When signing in with Google, we only access information the User has authorized (name, email, unique identifier). RIVA never has access to the Google account password.

9.3 Sign in with Apple

Apple may provide a unique identifier, email address (real or private, depending on the User's configuration), and name. This is used solely to manage authentication.

9.4 Google Drive API (Backups)

RIVA lets the User create and restore backups generated and controlled by the User themselves, via their Google Drive account. Access:

is only requested after an explicit User action;
is used solely to create or restore the backup generated by the App;
does not allow access to, viewing, modification, or deletion of any other files in the User's account.

RIVA does not perform automatic or scheduled backups without User action. The User is responsible for managing and retaining their own backups.

''' + (Platform.isIOS ? '''9.5 Payments (App Store)

In the iOS app, paid subscriptions are purchased and processed through the App Store (Apple In-App Purchase). Apple processes the payment: RIVA does not collect or store card numbers, CVV/CVC codes, or financial credentials. RIVA only receives from Apple information about the subscription status, transaction ID and dates, in order to activate the corresponding access on the User's account.''' : '''9.5 Payments (processed via the website)

Paid subscriptions are purchased and processed through our website (rivapsy.com), via a specialized external payment provider (currently being integrated). RIVA does not collect or store full card numbers, CVV/CVC codes, or financial credentials. RIVA only receives information about payment status, transaction ID, and payment date, in order to activate the corresponding access on the User's account.''')
      ]),
      DropTextModel('10. International Data Transfers', <String>[
        '''Some technology providers may process data outside the European Economic Area (EEA), including the United States. Where this occurs, RIVA will implement safeguards equivalent to those required by the GDPR (adequacy decisions, Standard Contractual Clauses, and/or additional technical measures including encryption where appropriate).'''
      ]),
      DropTextModel('11. Data Retention', <String>[
        '''User account (email, subscription) — while the account remains active.
Journal content / voice recordings — not applicable, stays exclusively on the User's device.
Google Drive backups — under the User's exclusive control, until deleted by them.
Technical logs — up to 24 months, unless a longer period is required for security reasons.
Payment information — for the period required by applicable tax and accounting law.
Support inquiries — up to 24 months from the last communication.'''
      ]),
      DropTextModel('12. Security of Information', <String>[
        '''We apply appropriate technical and organizational measures, including: encrypted communications via HTTPS/TLS, secure authentication via Firebase Authentication, least-privilege access control, security rules for Cloud Firestore and Firebase Storage, and internal incident management procedures.

In the event of a security breach affecting Users' rights, RIVA will act in accordance with Articles 33 and 34 of the GDPR.'''
      ]),
      DropTextModel('13. Minors', <String>[
        '''RIVA's services are intended exclusively for individuals over 18 years of age, or the applicable digital age of consent in their country of residence. We do not knowingly collect data from minors. If we become aware that we have collected data from a minor without verifiable parental/guardian consent, we will delete it promptly.'''
      ]),
      DropTextModel('14. Future Use of Artificial Intelligence', <String>[
        '''RIVA does not currently use generative AI features. In the future, we may introduce an optional conversational AI assistant feature. When available, you will be specifically informed before it is activated, its use will be optional, and it will be governed by a dedicated AI Transparency Notice, available on our website.'''
      ]),
      DropTextModel('15. Cookies', <String>[
        '''The rivapsy.com website uses cookies. For more information, see our separate Cookie Policy. The mobile App does not use browser cookies, though the third-party SDKs described in Section 9 may use equivalent technical identifiers.'''
      ]),
      DropTextModel('16. User Rights', <String>[
        '''Under the GDPR, Users may exercise: the right of access, rectification, erasure, restriction of processing, objection, data portability, withdrawal of consent, and the right not to be subject to decisions based solely on automated processing that produce significant legal effects.

Exercising these rights is free of charge. Requests may be sent to support@rivapsy.com. RIVA may request additional information to verify the requester's identity and will respond within a maximum of one (1) month.'''
      ]),
      DropTextModel('17. Right to Lodge a Complaint', <String>[
        '''Users may file a complaint with the Spanish Data Protection Agency (AEPD), or with the competent data protection authority of their habitual EU country of residence.'''
      ]),
      DropTextModel('18. Changes to This Policy', <String>[
        '''We may update this Policy periodically. The updated version will be published on this page along with the last-updated date. We recommend reviewing this page periodically.'''
      ]),
      DropTextModel('19. Contact', <String>[
        '''For any questions regarding this Privacy Policy: support@rivapsy.com'''
      ]),
    ]);
