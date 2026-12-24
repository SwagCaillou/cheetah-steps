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
   - Bundle ID (Explicit): `com.shahpour.cheetahsteps`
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
   - The box **Include testing switches** adds the "Testing (beta only)" section to Settings (pretend Premium, pretend habitats). Leave it **unticked** for any build you send to the App Store.
2. Wait about 10 more minutes while Apple processes the build. You'll see it appear under App Store Connect › your app › **TestFlight**.
3. In TestFlight, add yourself under **Internal Testing**: click **+** next to the testers group and add your Apple ID email.
4. On your iPhone, install the **TestFlight** app, accept the invite, and tap **Install**.

Every later update is just step 6.1 again.

## 7. Friend invites (unlocks the Jungle), one time only
Invites need two things: Apple's free iCloud storage for the app, and a tiny public web page for the invite link.
Do part A before the next TestFlight run, or that run's signing step can fail.

**A. iCloud (on Apple's websites)**
1. Go to [developer.apple.com › Identifiers](https://developer.apple.com/account/resources/identifiers/list/cloudContainer). Make sure the menu on the right says **iCloud Containers**, then click **+**.
2. Choose **iCloud Containers**, click **Continue**. Description: `Cheetah Steps`. Identifier: `iCloud.com.shahpour.cheetahsteps`. Click **Continue**, then **Register**.
3. Switch the menu on the right to **App IDs** and click `com.shahpour.cheetahsteps`. Tick **iCloud**, choose **Include CloudKit support**, click **Edit** (or **Configure**) next to it, tick the `iCloud.com.shahpour.cheetahsteps` container, then **Continue** and **Save**.
4. Go to [icloud.developer.apple.com](https://icloud.developer.apple.com) › **CloudKit Database**, and pick `iCloud.com.shahpour.cheetahsteps` at the top.
5. Under **Schema › Record Types**, click **+**, name it `Invite`, and save. Click it, add a field named `code` of type **String**, and save.
6. Click **Deploy Schema Changes…** and confirm. This copies `Invite` to Production, which TestFlight and App Store builds use.

**B. The invite web page (on GitHub)**
1. Go to [github.com/new](https://github.com/new). Repository name: `pip-invite`. Choose **Public**, then click **Create repository**.
2. Click **uploading an existing file** and drag in `index.html` and `pip.png` from the `invite-page` folder of this repo. Click **Commit changes**.
3. In the new repo, open **Settings › Pages**. Under **Branch**, pick `main` and click **Save**. After a minute the page is live at `https://swagcaillou.github.io/pip-invite/`.

**Once the app is live on the App Store**, put its Apple ID number (App Store Connect › App Information) into `Invites.appStoreID` in the app and `APP_ID` in `index.html`. Until then, links search the App Store instead.

## 8. Instagram and Facebook tiles on the share card, one time only
Instagram and Facebook only open a ready-made story when they know which app it comes from. They recognize Cheetah Steps by a free number from Meta, the **App ID**. One number covers both apps.

Done in December 2026: the Meta app is called `Cheetah Steps Activity Tracker`, and its App ID `1144880935273028` is in `CheetahSteps-Info.plist`, right below `FacebookAppID`. It is the long number in the address of the app's [dashboard](https://developers.facebook.com/apps/1144880935273028/dashboard/).

Before the app goes live in the App Store, fill in the Meta app's own page and publish it, so Meta treats it as a finished app. It's free.

1. Open the [basic settings](https://developers.facebook.com/apps/1144880935273028/settings/basic/) (in the menu: **App settings › Basic**) and fill in:
   - Contact email: `cheetahstepsapp@gmail.com`
   - Privacy Policy URL, and also User data deletion: `https://swagcaillou.github.io/privacy.html`
   - Terms of Service URL: `https://www.apple.com/legal/internet-services/itunes/dev/stdeula/` (Apple's standard terms, the same ones the app links to)
   - App icon: the picture in `CheetahSteps/Assets.xcassets/AppIcon.appiconset`
   - Category: the one for health or fitness
2. Click **Save changes**.
3. In the menu, click **Publish**, and publish the app.

The App ID is not a secret. The **App Secret** on the same page is: never put it in this project or send it to anyone.

## 9. The $15 deal: a third purchase in App Store Connect
Free members see a popup with a golden ticket every 3 to 5 days: Lifetime for $15 instead of $17.99. Apple gives every purchase one price, so the deal is its own purchase that unlocks the same Premium. The app only shows the popup once this purchase exists and costs less than Lifetime.

1. App Store Connect › your app › **In-App Purchases** › **+** › **Non-Consumable**. Reference Name: `Lifetime deal`. Product ID: `com.shahpour.cheetahsteps.lifetime.sale` (exactly this, it can't be changed later).
2. Under **Price Schedule**, pick **United States** and the price. `$14.99` is in the normal list, `$15.00` is at the end of it, under **See Additional Prices**. The ticket shows whatever price you pick here.
3. Under **App Store Localization**, add **English (U.S.)**. Display Name: `Lifetime Premium deal`. Description: `All of Premium, forever. One payment.`
4. Under **Review Information**, upload a picture of the popup, and write in the notes how Apple can see it: finish the onboarding, set the iPhone's date 6 days ahead, and open the app again.
5. Submit it together with the app version and the other two purchases.

To show the popup more or less often, change `daysBetween` in `CheetahSteps/Services/SaleOffer.swift`.
