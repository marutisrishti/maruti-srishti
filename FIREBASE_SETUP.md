# Firebase setup for Maruti Srishti

This repository is a Flutter Android prototype. Firebase has NOT yet been connected, and no real resident or financial data should be entered.

## Planned Firebase services
- Firebase Authentication: account sign-in.
- Cloud Firestore: members, payments, expenses and published society summary.
- Cloud Storage: optional bill/receipt images (rules must be added before enabling uploads).

## Create the Firebase project
1. Sign in to Firebase Console using the society administrator's Google account.
2. Create a project named Maruti Srishti.
3. Register an Android app with package name `com.marutisrishti.maruti_srishti`.
4. Download the Android configuration file `google-services.json`.
5. Enable Email/Password sign-in in Authentication.
6. Create a Firestore database in a suitable region.
7. Publish the repository's `firestore.rules` rules in Firestore > Rules.

Do not use Firestore test mode and do not publish permissive rules.

## Initial administrator
The first admin must be provisioned by the project owner through a controlled setup process. Never let a public sign-up screen choose the admin role. Do not share passwords, service-account keys, private keys, or one-time codes in GitHub or chat.

## Data access model
- Admin: manage members, payments, expenses and published aggregate summary.
- Resident: read own member record and own payments; read only the published aggregate society summary.
- Residents cannot read other flats' payment records or detailed expense vouchers.
- Payment and expense records are append-only in the initial rules to preserve an audit trail. Corrections should be recorded as adjustment/reversal entries rather than silently editing old entries.

## Important
The rules file is a starting access-control policy and must be tested in the Firebase Emulator / Rules Playground before production. A production release also needs tested account provisioning, audit history, backup/restore, privacy notice and an agreed society data-retention policy.
