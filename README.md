# Shabbos Clock

An iPhone app for alarms on Shabbos and Yuntif. Choose a one-time alarm, repeat every Saturday, or use the same time over two or three consecutive days. Requires **iOS 18 or later**.

## Get access to the private repository

This repository is private. Each family member needs their own free GitHub account and an invitation before they can view or download it.

**For the repository owner:** Open the repository's **Settings → Collaborators → Add people**, invite each family member by GitHub username or email, and ask them to accept the invitation. See [GitHub's invitation instructions](https://docs.github.com/en/repositories/managing-your-repositorys-settings-and-features/repository-access-and-collaboration/inviting-collaborators-to-a-personal-repository).

**For family members:** Create a free account at [GitHub](https://github.com/signup) if needed. Sign in with the account that was invited, accept the repository invitation, and open [ShabbosClock](https://github.com/jduitz/ShabbosClock). If the link shows a **404 / Page not found**, check that you are signed into the invited account and have accepted the invitation; ask the owner to resend it if needed.

## Install on your iPhone from your Mac

You need a Mac, Xcode, an Apple Account, and a cable for your iPhone. This is source code, not an App Store download or a signed IPA.

1. **Install Xcode** from the Mac App Store, or Apple's developer downloads if you need a version compatible with your Mac. Use Xcode 16 or newer with iOS device support for your phone. Open Xcode once, accept its license, and install the requested iOS components. You do not need to upgrade your phone to iOS 26.
2. **Download the app source.** On your Mac, sign into the GitHub account that accepted the invitation, open [the ShabbosClock repository](https://github.com/jduitz/ShabbosClock), click the green **Code** button, and choose **Download ZIP**. In Finder, open Downloads and double-click the ZIP to extract it if your browser has not already done so. The extracted folder is usually named `ShabbosClock-main`. Downloading the ZIP requires your invited GitHub account, but no Terminal commands or Git authentication setup.
3. **Open the project.** Open the extracted folder and double-click `ShabbosClock.xcodeproj` to open it in Xcode. Open the project file, not just the inner `ShabbosClock` source folder.
4. **Add your Apple Account.** In Xcode → Settings → Accounts (called Apple Accounts in some versions), sign in. A free Personal Team can run the app on your own phone.
5. **Set signing.** Click the blue ShabbosClock project in the left sidebar. Under TARGETS choose ShabbosClock, open Signing & Capabilities, check Automatically manage signing, and choose your Personal Team. For a first installation on your own Personal Team, change the Bundle Identifier from `com.jackduitz.shabbosclock` to your own unique identifier, for example `com.yourname.shabbosclock`. If you are updating an existing installation, keep its signing team and bundle identifier to preserve its app data. Keep the deployment target at iOS 18.0.
6. **Connect and trust your iPhone.** Plug it into the Mac, unlock it, and choose Trust when prompted. In Xcode's run-destination menu at the top, select your actual iPhone rather than a simulator.
7. **Enable Developer Mode if prompted.** On iPhone, open Settings → Privacy & Security → Developer Mode, enable it, restart, and confirm. This option may appear only after connecting to Xcode. If iOS asks you to trust the developer, follow its prompt under Settings → General → VPN & Device Management.
8. **Install and launch.** Click the triangle Run button in Xcode, or press Command-R. Wait for the build and installation. Shabbos Clock should open on your phone and appear on the Home Screen.
9. **Test without the debugger.** Stop the run in Xcode and launch Shabbos Clock directly from the iPhone Home Screen. Follow the Lock screen test below, and test Bedside too if you plan to use it, before relying on the app overnight.

**Optional: clone instead of downloading a ZIP.** If you already use Git, accept your invitation and configure Git authentication for your invited GitHub account first. Signing into GitHub in your browser alone does not authenticate Terminal. Then run the following from the folder where you want to keep the project and continue with step 4. For the simplest setup, use Download ZIP instead:

```sh
git clone https://github.com/jduitz/ShabbosClock.git
open ShabbosClock/ShabbosClock.xcodeproj
```

**Free-account expiration:** Apple's Personal Team provisioning profiles expire after seven days. Reconnect and run from Xcode again to refresh the installation, preferably before Shabbos/Yuntif. A free development install is not a permanent distribution method. Keep the same bundle identifier to retain app data; do not delete the app when refreshing it.

If Xcode says your device is unsupported or cannot mount a developer image, update Xcode to a release supporting your installed iOS version and install its requested components. If signing fails, check your account, team, unique bundle identifier, and network connection. If the latest Xcode cannot run on your Mac, check [Apple's Xcode support table](https://developer.apple.com/support/xcode/) for a compatible release; a newer Mac/macOS may be needed.

## Test your first alarm

Run these tests before Shabbos or Yuntif, with the iPhone disconnected from Xcode. Test the mode, sound, duration, and phone settings you intend to use overnight.

### Lock screen mode (default)

1. Open Shabbos Clock from the Home Screen. Tap **New alarm** and choose a time two or three minutes in the future today.
2. Leave Repeat at **Just once**, choose **Lock screen** as the Alarm mode, and set **Ring for** to **15 seconds**. Choose a sound, then tap **Save**. Allow notifications when prompted.
3. In **Settings → Notifications → Shabbos Clock**, enable **Allow Notifications**, **Sounds**, and **Lock Screen** alerts. If notification delivery options appear, choose immediate delivery rather than Scheduled Summary.
4. Turn Silent mode off so the ringer is on. In **Settings → Sounds & Haptics**, raise **Ringtone and Alerts** volume. The app's sound preview uses media volume and does not check your notification volume.
5. Turn Focus off for this first test, or configure it to allow Shabbos Clock using the steps below.
6. Return to the Home Screen and lock the phone. You do not need to start Bedside mode or leave the app onscreen. Check that the notification sounds at approximately the chosen time and stops after about 15 seconds.
7. Repeat with your intended sound and duration. For a duration of one to five minutes, expect a sequence of sounds with brief gaps that ends automatically. Leave the test notifications untouched while checking the full sequence.

**Airplane Mode:** Lock screen alarms work in Airplane Mode. Once saved, they are scheduled on the iPhone itself and do not require cellular service, Wi-Fi, or an internet connection. This follows from the app's use of local notifications; see [Apple's explanation of local notification delivery](https://developer.apple.com/library/archive/documentation/Performance/Conceptual/EnergyGuide-iOS/NotificationBestPractices.html). Airplane Mode does not replace the notification, ringer, and Focus settings above.

**Do Not Disturb and other Focus modes:** Lock screen alarms also work while Do Not Disturb is on **if you allow notifications from Shabbos Clock in that Focus**:

1. Open **Settings → Focus → Do Not Disturb → Apps** (under Allow Notifications).
2. Choose **Allow Notifications From**, tap **Add Apps**, select **Shabbos Clock**, and confirm. Make sure you are adding it to the allowed list, rather than the list of apps to silence.
3. Keep **Allow Notifications** and **Sounds** enabled in the app's notification settings, keep Silent mode off, and leave **Ringtone and Alerts** volume audible.
4. If you use another Focus, such as Sleep, allow Shabbos Clock in that Focus too. Each Focus has its own app list. See [Apple's Focus instructions](https://support.apple.com/guide/iphone/allow-or-silence-notifications-for-a-focus-iph21d43af5b/18.0/ios/18.0).

To check your overnight setup, save another test alarm a few minutes ahead, turn on Airplane Mode and your configured Do Not Disturb, and lock the phone. If you intend to have Wi-Fi off overnight, turn it off for this test too. Confirm that the sound plays and stops before relying on those settings overnight.

### Bedside mode

1. Tap **New alarm** and choose a time two or three minutes in the future today.
2. Leave Repeat at **Just once**, choose **Bedside** as the Alarm mode, and set **Ring for** to **15 seconds**.
3. Choose a sound and tap the play triangle beside the sound controls. Adjust the phone's **media volume** while it plays, and check that audio comes from the phone speaker rather than headphones or Bluetooth. You can turn Silent mode on for this test; Bedside uses media audio.
4. Save the alarm, connect the phone to power, and tap **Start bedside mode** on the home screen. Leave the phone unlocked on that screen. Check that the alarm starts and stops after about 15 seconds.
5. Use the Brightness slider in Bedside mode to dim the screen without locking it. The app prevents automatic screen locking while this screen is open and restores your previous brightness when you leave it.

Saving an alarm alone does not start Bedside playback. Manually locking the phone, switching apps, force-quitting, restarting, or audio interruptions can prevent it from playing.

## Everyday use

- **Repeat and dates:** Choose **Every Shabbos** for Saturdays, or **2 days** / **3 days** for Yuntif and select the first date. All days use the chosen local clock time. Tap the date row to expand the calendar. The app does not calculate holidays or sunset.
- **Sounds and duration:** Both modes offer 15 seconds, 29 seconds, or one to five minutes. New alarms default to Lock screen mode, 29 seconds, and Rhythm. Choose a future time before saving.
- **Edit alarms:** Tap **Edit** on an alarm card to change it. Use its switch to enable or disable it, or the trash button to delete it.
- **Before overnight use:** Check the dates, times, and enabled switches. For Lock screen mode, check notification sounds, ringer volume, and your Focus allow list. For Bedside mode, connect power, start Bedside mode, and leave the phone unlocked on that screen. Check that a free-account installation has not expired.

Lock screen mode uses ordinary iPhone notifications, so the ringer must be on. Delivery timing is controlled by iOS and can be delayed or silenced; these notifications do not behave like Apple's Clock alarms. For durations of one to five minutes, the app plays 29-second sounds every 30 seconds, with brief gaps, then stops automatically. Interacting with notifications or other interruptions can silence them earlier. If you try to save too many lock screen alarms, the app explains how many notification slots are available; shorten a duration or disable another alarm.

## Sound library

Open **Sound library** to listen to bundled sounds or choose **Import audio from Files** for your own MP3, M4A, WAV, or another supported audio file. Imported clips keep their first 29 seconds at most. Select the imported sound in an alarm's sound picker to use it.

Tap the triangle to play or pause; the circular arrow resets playback to the beginning and leaves it paused. The seconds counter shows elapsed and total time. A Lock screen preview plays one segment of up to 29 seconds, even for a longer alarm, and uses media volume rather than notification volume.

Use the pencil to rename an imported sound or the trash button to delete the app's copy. Change any alarms using that sound first, including disabled alarms. The original file outside the app is kept. Bundled sounds cannot be renamed or deleted.

## Refresh or update the installed app

Connect and unlock your iPhone, open `ShabbosClock.xcodeproj` in Xcode, select your iPhone, and press **Command-R**. Use this to refresh the free installation before its seven-day expiration. Keep your existing signing team and bundle identifier, and do not delete the app; installing over it preserves saved alarms and imported sounds. Test your alarms again after an update.

## Development and credits

The app has no server or account to sign into; saved alarms and imported audio stay on the device. See [DEVELOPMENT.md](DEVELOPMENT.md) for build and test commands, Mac simulator preview instructions, implementation details, and compatibility notes.

Bundled sounds include original tones and third-party audio. Keep the [audio credits and license restrictions](THIRD_PARTY_AUDIO.md) with the project when sharing it; credits are also available in Sound library.
