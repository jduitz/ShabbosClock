# Shabbos Clock — iOS 18

A native SwiftUI app targeting iOS 18.0 and later, including iOS 18.7.8. Choose dates and times, repeat every Saturday or over two/three consecutive days, select a bundled sound or import audio, and manage alarms locally.

## How alarms work on your phone

**Bedside:** plays through the silent switch using media audio, loops the chosen sound for 15 seconds, 29 seconds, or 1, 2, 3, 4, or 5 minutes, then stops automatically. You must tap **Start bedside mode** and leave that screen open with the phone unlocked and plugged in. The app prevents automatic screen locking while this screen is open. Manually locking the phone, switching apps, force-quitting, restarting, or audio interruptions can prevent playback. Set media volume above zero and check the audio output is your phone speaker, not headphones/Bluetooth.

**Lock screen (default):** schedules ordinary local notifications that can arrive with the app closed or phone locked. These require notification permission, Sounds enabled, the ringer on, and Focus configured to allow the app. Choose 15 seconds, 29 seconds, or 1, 2, 3, 4, or 5 minutes—the same choices as Bedside. For 15 or 29 seconds, iOS plays one finite sound. For minute durations, the app schedules 29-second sounds every 30 seconds for the selected period. Five minutes uses ten notifications, with the final sound ending at approximately 4 minutes 59 seconds. There are brief gaps, and no notifications are scheduled beyond the selected period for that occurrence. No running app or background timer is needed to end the sequence. Delivery timing is approximate; delayed delivery can also delay the final sound. Interacting with a notification or other system interruptions may silence it earlier. Notification delivery is controlled by iOS; these are not the Apple Clock alarm service. The app allows up to 60 pending requests. A five-minute weekly alarm uses ten slots; two-/three-day Yuntif alarms use twenty/thirty. Saving checks capacity before replacing the previous alarm, and reports how many slots are needed and available. Editing, disabling, and deleting manage the entire sequence. Notifications share a grouping identifier for each saved alarm; iOS controls their lock screen presentation.

iOS 18 does not include AlarmKit. This build removes that dependency entirely. It does not claim to deliver automatic-stop alarms through silent mode while closed. Critical alerts that bypass mute/Focus require a separate Apple-approved entitlement; this app does not request one.

## Install on your iPhone from your Mac

You need a Mac, Xcode, an Apple Account, and a cable for your iPhone. This is source code, not an App Store download or a signed IPA.

1. **Install Xcode** from the Mac App Store, or Apple's developer downloads if you need a version compatible with your Mac. Use Xcode 16 or newer with iOS device support for your phone. Open Xcode once, accept its license, and install the requested iOS components. You do not need to upgrade your phone to iOS 26.
2. **Download the app source.** On your Mac, open [the ShabbosClock repository](https://github.com/jduitz/ShabbosClock), click the green **Code** button, and choose **Download ZIP**. In Finder, open Downloads and double-click the ZIP to extract it if your browser has not already done so. The extracted folder is usually named `ShabbosClock-main`. No GitHub account or Terminal commands are needed for this download.
3. **Open the project.** Open the extracted folder and double-click `ShabbosClock.xcodeproj` to open it in Xcode. Open the project file, not just the inner `ShabbosClock` source folder.
4. **Add your Apple Account.** In Xcode → Settings → Accounts (called Apple Accounts in some versions), sign in. A free Personal Team can run the app on your own phone.
5. **Set signing.** Click the blue ShabbosClock project in the left sidebar. Under TARGETS choose ShabbosClock, open Signing & Capabilities, check Automatically manage signing, and choose your Personal Team. For a first installation on your own Personal Team, change the Bundle Identifier from `com.jackduitz.shabbosclock` to your own unique identifier, for example `com.yourname.shabbosclock`. If you are updating an existing installation, keep its signing team and bundle identifier to preserve its app data. Keep the deployment target at iOS 18.0.
6. **Connect and trust your iPhone.** Plug it into the Mac, unlock it, and choose Trust when prompted. In Xcode's run-destination menu at the top, select your actual iPhone rather than a simulator.
7. **Enable Developer Mode if prompted.** On iPhone, open Settings → Privacy & Security → Developer Mode, enable it, restart, and confirm. This option may appear only after connecting to Xcode. If iOS asks you to trust the developer, follow its prompt under Settings → General → VPN & Device Management.
8. **Install and launch.** Click the triangle Run button in Xcode, or press Command-R. Wait for the build and installation. Shabbos Clock should open on your phone and appear on the Home Screen.
9. **Test without the debugger.** Stop the run in Xcode and launch Shabbos Clock directly from the iPhone Home Screen. Perform the short test below before relying on it overnight.

**Optional: clone instead of downloading a ZIP.** If you already use Git, run the following in Terminal from the folder where you want to keep the project, then continue with step 4:

```sh
git clone https://github.com/jduitz/ShabbosClock.git
open ShabbosClock/ShabbosClock.xcodeproj
```

**Free-account expiration:** Apple's Personal Team provisioning profiles expire after seven days. Reconnect and run from Xcode again to refresh the installation, preferably before Shabbos/Yuntif. A free development install is not a permanent distribution method. Keep the same bundle identifier to retain app data; do not delete the app when refreshing it.

If Xcode says your device is unsupported or cannot mount a developer image, update Xcode to a release supporting your installed iOS version and install its requested components. If signing fails, check your account, team, unique bundle identifier, and network connection. If the latest Xcode cannot run on your Mac, check Apple's Xcode support table for a compatible release; a newer Mac/macOS may be needed.

## First alarm and overnight use

1. Tap **New alarm** and pick a time two or three minutes in the future today.
2. Leave Repeat at **Just once** and select **Bedside** as the Alarm mode. Set **Ring for** to 15 seconds.
3. Pick Dawn, Chimes, or Gentle. Tap the play triangle beside the sound controls and adjust the phone's media volume while it plays. Turn your ringer to silent for this test. Check that sound comes from the phone speaker.
4. Save, then tap **Start bedside mode**. Leave the phone unlocked on that screen. Check that the alarm starts and stops after about 15 seconds.
5. For weekly use, create or edit an alarm and select **Every Shabbos** (Saturday). For Yuntif, select **2 days** or **3 days** and choose the first calendar date. All days use the chosen local clock time.
6. Before Shabbos/Yuntif, check the alarm is enabled, connect power, open bedside mode, and leave it open. Saving an alarm alone does not arm bedside playback. Use the Brightness slider in bedside mode to dim the screen without locking the phone. The app restores the previous brightness when you exit bedside mode or leave the app, and reapplies your bedside level when you return.
7. To import your own sound, open **Sound library** → **Import audio from Files**. Choose an MP3, M4A, WAV, or another supported audio file; clips longer than 29 seconds are automatically trimmed to their first 29 seconds. Then select it in the Sound picker. Bedside mode loops it for the chosen duration.

Lock screens need a separate test with the app closed, ringer on, notification sounds allowed, and Focus off or configured to allow this app. Preview uses media volume; it does not verify notification/ringer volume. If you previously used the iOS 26 prototype, re-save old notification-mode plans to schedule them with the new notification backend.

## Development and validation

No external dependencies, server, or account within the app. Data stays in local JSON; imported audio is converted to PCM CAF in Library/Sounds. Dawn, Chimes, and Gentle are original synthesized audio. Electronic Beat, Rhythm, and Cabinet are licensed third-party audio; see [audio credits and license restrictions](THIRD_PARTY_AUDIO.md). Saved delivery raw values retain compatibility with the prototype, but the visible label now says Lock screen.

From this directory, run the Foundation-only tests:

```sh
swiftc -module-cache-path /private/tmp/shabbos-swift-cache ShabbosClock/AlarmPlan.swift Tests/main.swift -o /private/tmp/shabbos-tests
/private/tmp/shabbos-tests
swiftc -frontend -parse ShabbosClock/*.swift
plutil -lint ShabbosClock.xcodeproj/project.pbxproj
```

Coverage: Saturday recurrence, next week, Yuntif dates across fall daylight-saving changes, elapsed-date filtering, JSON round trip, default mode, legacy delivery decoding, all seven duration choices, finite notification sequence lengths and stop bounds, weekly midnight rollover, and multi-day notification date components. These checks do not type-check SwiftUI/UserNotifications against the iOS SDK.

The updated app builds successfully with Xcode 26.3 for iOS 18+. Automated audio tests verify all 30 bundled-sound/duration combinations, exact lengths, audio near the end, cache reuse, and rejection of 30-second notification audio. Physical iOS 18.7.8 notification playback still requires a test on your phone. Test notification permission denial, enabling sound permissions, recurrence, edits/deletions, imported sounds, bedside interruptions, and overlapping alarms. Overlapping bedside events share one player: the latest sound replaces the previous one and the later stop deadline wins. One-off notification dates retain their creation timezone; weekly reminders follow local wall time. The app does not calculate holidays or sunset.

## Apple references

- [Running on a device](https://developer.apple.com/documentation/xcode/running-your-app-on-simulated-or-physical-devices)
- [Developer accounts and Personal Team limits](https://developer.apple.com/help/account/basics/about-your-developer-account)
- [Xcode support and macOS requirements](https://developer.apple.com/support/xcode/)
- [Audio playback and silent mode](https://developer.apple.com/documentation/avfaudio/avaudiosession/category-swift.struct/playback)
- [Notification sounds](https://developer.apple.com/documentation/usernotifications/unnotificationsound)
- [Critical alerts entitlement](https://developer.apple.com/documentation/bundleresources/entitlements/com.apple.developer.usernotifications.critical-alerts)

## Updating the installed app

Connect and unlock your iPhone, open ShabbosClock.xcodeproj in Xcode, select your iPhone, and press Run (Command-R). Keep your existing signing team and bundle identifier. Do not delete the app; installing over it preserves saved alarms and imported sounds.

Both modes offer exactly 15 seconds, 29 seconds, 1 minute, 2 minutes, 3 minutes, 4 minutes, and 5 minutes. Edit and save an existing lock screen alarm to apply the new sequence; previously scheduled notifications remain unchanged until re-saved. Older unsupported durations map to the nearest supported choice when editing or saving (10/20 seconds become 15, and 25/30 seconds become 29). The default remains 29 seconds.

For a locked-screen test, create an alarm a few minutes ahead, choose Lock screen, select Ring for, and save. Allow notifications and sounds, turn the ringer on, turn off Focus or allow this app, then lock the phone. Preview plays one generated segment (up to 29 seconds), with an explanatory label for longer lock screen alarms. It uses media volume, so it does not test notification volume. Test a five-minute sequence on the physical phone while locked and disconnected from Xcode, including editing, disabling, deleting, and capacity exhaustion, before relying on it overnight.

## Alarm organization update

New alarms default to the current time and Lock screen mode. Choose a future time before saving an enabled alarm. Every new alarm is named Alarm by default. Names can repeat, including for enabled alarms.

Use Sound library on the home screen to preview and import clips. The alarm editor has the sound picker and the same play/pause, restart, and elapsed-time controls as the library. Each card includes a larger Edit button; tap it to edit an existing alarm. Tapping the time or name does not open the editor. Two-/three-day Yuntif alarms show a Start date picker and an inclusive end date; Every Shabbos shows its first upcoming occurrence. The white interface and blue icon with a circular light-orange sun retain the same app identity and local data.


## Sound library controls and Mac preview

Imported audio keeps its first 29 seconds at most. New imports keep their original display name; if it is already taken, the library adds #2, #3, and so on. Names are unique across bundled and imported sounds, ignoring capitalization, accents, and repeated whitespace. Tap the pencil next to an imported sound to rename it. Bundled sounds cannot be renamed or deleted. Use the trash button next to an imported sound to delete the app’s copy after confirming. Sounds used by any saved alarm (including disabled alarms) must be changed in those alarms before deletion. The original file outside the app is kept. Display names are stored separately from audio filenames, so existing alarms keep working after a rename.

In both Sound library and the alarm editor, tap the triangle to play. It changes to pause in the same position; tap again to resume. The circular arrow beside it resets the sound to the beginning and leaves it paused. Tap play to start it again. The seconds counter shows elapsed and total time. Lock screen previews play one segment of up to 29 seconds; library previews play the imported clip once.

To preview on your Mac:

1. Open `ShabbosClock.xcodeproj` in Xcode.
2. Select the **ShabbosClock** scheme and an installed iPhone simulator from the run-destination menu at the top. Install an iOS simulator runtime through Xcode if needed. The app targets iOS 18 and later.
3. Press **Command-R** to build and launch in Simulator.
4. Open **Sound library** to test the controls, or create an alarm and scroll to **Alarm sound**.
5. To try an import, use **Import audio from Files** and choose audio available in the simulator’s Files app.

Additional import/name regression tests:

```sh
swiftc -module-cache-path /private/tmp/shabbos-swift-cache ShabbosClock/SoundAssets.swift ShabbosClock/NotificationAudio.swift Tests/Imports/main.swift -o /private/tmp/shabbos-import-tests
/private/tmp/shabbos-import-tests
```

## Additional bundled alarm sounds

Electronic Beat (Alexander / Orange Free Sounds), Rhythm, and Cabinet (SoundReality / Jurij, via Pixabay) are available alongside the three original tones in both the library and alarm picker. The new sounds target -12 dBFS RMS with sample peaks no higher than -1 dBFS; they retain their stereo channels. Boundary near-silence was trimmed and 3 ms fades added to avoid abrupt edges. Originals retain their existing +10 dB gain.

Electronic Beat is licensed for noncommercial use with attribution. See [THIRD_PARTY_AUDIO.md](THIRD_PARTY_AUDIO.md) before distributing the app. Credits, source links, and license links are also in Sound library. Preparation measurements and hashes are in `Design/Audio/levels.json`.

Install the updated app over the existing installation. Select a new sound and save an alarm to schedule its notification audio; other saved alarms continue using their existing sounds. Test each choice in an actual locked-phone alarm, because previews use media volume.

Audio regression checks:

```sh
swiftc -module-cache-path /private/tmp/shabbos-swift-cache ShabbosClock/SoundAssets.swift ShabbosClock/NotificationAudio.swift Tests/Audio/main.swift -o /private/tmp/shabbos-audio-tests
/private/tmp/shabbos-audio-tests ShabbosClock/Resources
```

## Sound groups and date layout

Sound library and the alarm editor's sound selection use this order: `Loud Defaults` (Rhythm, Cabinet, Electronic Beat), `Quiet Defaults` (Dawn, Gentle, Chimes), and `Custom` (uploaded sounds). New alarms select Rhythm by default. Existing saved alarms retain their selected sounds. The library shows the Custom heading even before any uploads.

Alarm dates include abbreviated weekdays (for example, Sat, Oct 24, 2026) on the home cards and in the editor for one-off, Shabbos, and multi-day alarms. Tap the date row to expand the calendar. Home cards put the ring duration on its own line above the delivery mode.

New lock screen alarms default to 29 seconds and Rhythm. The sound selection screen uses plain section headers and selectable sound buttons; headings and empty-state text cannot be selected as sounds.
