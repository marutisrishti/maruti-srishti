# Maruti Srishti

Flutter Android prototype for society maintenance records.

## Current status
The current app is a demonstration only. It includes sample members, maintenance payment recording, expense entry, and balance calculations. Data is stored in memory and is lost when the app closes. The Admin/Resident choices are demo navigation, not secure login.

Do not enter real resident personal information, phone numbers, bank details, or actual society financial records in this prototype.

## Build an APK using GitHub Actions
Open the repository's **Actions** tab. Select **Build Android APK**, then choose **Run workflow**. When the workflow finishes successfully, open that run and download the `maruti-srishti-android-apk` artifact. Extract the downloaded artifact ZIP on your Android phone to find the APK.

## Not ready for real society use
Firebase Authentication, Firestore, server-side role permissions, receipt storage, audit history, backups, and production testing are not configured. These must be implemented and tested before entering real society records.
