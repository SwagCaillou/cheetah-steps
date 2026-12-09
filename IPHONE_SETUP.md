# Getting Cheetah Steps on your iPhone (no Mac needed)

GitHub's cloud Macs build the app, and Apple's TestFlight app installs it on your phone.
You do every step below in a web browser or on your iPhone.

## 1. Join the Apple Developer Program ($99 a year)
1. On your iPhone, install the **Apple Developer** app from the App Store.
2. Open it, sign in with your Apple ID, then tap **Account › Enroll Now**.
   - Use your legal name exactly as it appears on your ID.
   - Use the same iPhone for the whole enrollment.
3. Pay the fee in the app. Approval usually takes from a few hours to two days. You'll get an email when it's done.

## 2. Find your Team ID
Go to <https://developer.apple.com/account>, open **Membership details**, and copy the **Team ID**. It's 10 characters, such as `AB12CD34EF`.

## 3. Create the app in App Store Connect
1. Go to <https://appstoreconnect.apple.com> › **Apps** › **+** › **New App**.
2. Fill it in like this:
   - Platform: **iOS**
   - Name: **Cheetah Steps**, or another name if that one is taken
   - Primary language: English
   - SKU: anything, such as `cheetahsteps1`
3. For the Bundle ID, Apple may ask you to register one first. If so, open <https://developer.apple.com/account/resources/identifiers/add/bundleId> and fill it in like this:
   - Choose **App IDs › App**.
   - Description: Cheetah Steps
   - Bundle ID (Explicit): `com.swagcaillou.cheetahsteps`
   - Under Capabilities, tick **HealthKit**.
   - Save, then go back to App Store Connect and pick that Bundle ID.

## 4. Create an App Store Connect API key
This key lets the cloud build sign and upload the app for you.
1. In App Store Connect, go to **Users and Access › Integrations › App Store Connect API › Team Keys › +**.
2. Name it `GitHub`, set Access to **Admin**, and click **Generate**.
3. Write down the **Issuer ID** (shown at the top of the page) and the key's **Key ID**.
4. Click **Download** to get the `AuthKey_XXXX.p8` file. Apple only lets you download it once, so keep it somewhere safe.

## 5. Add four secrets to the GitHub repo
In the repo, go to **Settings › Secrets and variables › Actions › New repository secret** and add:

| Name | Value |
|---|---|
| `APPLE_TEAM_ID` | Team ID from step 2 |
| `ASC_KEY_ID` | Key ID from step 4 |
| `ASC_ISSUER_ID` | Issuer ID from step 4 |
| `ASC_KEY_P8` | Open the .p8 file in Notepad and paste everything in it, including the `-----BEGIN PRIVATE KEY-----` and `-----END PRIVATE KEY-----` lines |

## 6. Build and install
1. In the repo, go to **Actions › TestFlight › Run workflow**. A build takes about 10–15 minutes.
2. Wait about 10 more minutes while Apple processes the build. You'll see it appear under App Store Connect › your app › **TestFlight**.
3. In TestFlight, add yourself under **Internal Testing**: click **+** next to the testers group and add your Apple ID email.
4. On your iPhone, install the **TestFlight** app, accept the invite, and tap **Install**.

Every later update is just step 6.1 again.
