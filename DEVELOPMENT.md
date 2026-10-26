# Shabbos Clock development notes

For installation, alarm tests, and everyday use, see the [README](README.md). This document collects implementation details, validation commands, compatibility notes, and audio preparation information.

## Notification implementation

**Lock screen (default):** schedules ordinary local notifications that can arrive with the app closed or phone locked. These require notification permission, Sounds enabled, the ringer on, and Focus configured to allow the app. Choose 15 seconds, 29 seconds, or 1, 2, 3, 4, or 5 minutes—the same choices as Bedside. For 15 or 29 seconds, iOS plays one finite sound. For minute durations, the app schedules 29-second sounds every 30 seconds for the selected period. Five minutes uses ten notifications, with the final sound ending at approximately 4 minutes 59 seconds. There are brief gaps, and no notifications are scheduled beyond the selected period for that occurrence. No running app or background timer is needed to end the sequence. Delivery timing is approximate; delayed delivery can also delay the final sound. Interacting with a notification or other system interruptions may silence it earlier. Notification delivery is controlled by iOS; these are not the Apple Clock alarm service. The app allows up to 60 pending requests. A five-minute weekly alarm uses ten slots; two-/three-day Yuntif alarms use twenty/thirty. Saving checks capacity before replacing the previous alarm, and reports how many slots are needed and available. Editing, disabling, and deleting manage the entire sequence. Notifications share a grouping identifier for each saved alarm; iOS controls their lock screen presentation.

iOS 18 does not include AlarmKit. This build removes that dependency entirely. It does not claim to deliver automatic-stop alarms through silent mode while closed. Critical alerts that bypass mute/Focus require a separate Apple-approved entitlement; this app does not request one.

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

Previously recorded validation: the app built successfully with Xcode 26.3 for iOS 18+. Automated audio tests verify all 30 bundled-sound/duration combinations, exact lengths, audio near the end, cache reuse, and rejection of 30-second notification audio. Physical iOS 18.7.8 notification playback still requires a test on your phone. Test notification permission denial, enabling sound permissions, recurrence, edits/deletions, imported sounds, bedside interruptions, and overlapping alarms. Overlapping bedside events share one player: the latest sound replaces the previous one and the later stop deadline wins. One-off notification dates retain their creation timezone; weekly reminders follow local wall time. The app does not calculate holidays or sunset.

## Apple references

- [Running on a device](https://developer.apple.com/documentation/xcode/running-your-app-on-simulated-or-physical-devices)
- [Developer accounts and Personal Team limits](https://developer.apple.com/help/account/basics/about-your-developer-account)
- [Xcode support and macOS requirements](https://developer.apple.com/support/xcode/)
- [Audio playback and silent mode](https://developer.apple.com/documentation/avfaudio/avaudiosession/category-swift.struct/playback)
- [Notification sounds](https://developer.apple.com/documentation/usernotifications/unnotificationsound)
- [Critical alerts entitlement](https://developer.apple.com/documentation/bundleresources/entitlements/com.apple.developer.usernotifications.critical-alerts)

## Update compatibility and device checks

If you previously used the iOS 26 prototype, re-save old notification-mode plans to schedule them with the iOS 18 notification backend.

Connect and unlock your iPhone, open ShabbosClock.xcodeproj in Xcode, select your iPhone, and press Run (Command-R). Keep your existing signing team and bundle identifier. Do not delete the app; installing over it preserves saved alarms and imported sounds.

Both modes offer exactly 15 seconds, 29 seconds, 1 minute, 2 minutes, 3 minutes, 4 minutes, and 5 minutes. Edit and save an existing lock screen alarm to apply the new sequence; previously scheduled notifications remain unchanged until re-saved. Older unsupported durations map to the nearest supported choice when editing or saving (10/20 seconds become 15, and 25/30 seconds become 29). The default remains 29 seconds.

For a locked-screen test, create an alarm a few minutes ahead, choose Lock screen, select Ring for, and save. Allow notifications and sounds, turn the ringer on, turn off Focus or allow this app, then lock the phone. Preview plays one generated segment (up to 29 seconds), with an explanatory label for longer lock screen alarms. It uses media volume, so it does not test notification volume. Test a five-minute sequence on the physical phone while locked and disconnected from Xcode, including editing, disabling, deleting, and capacity exhaustion, before relying on it overnight.

## Alarm organization and defaults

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

## Sound groups and date presentation

Sound library and the alarm editor's sound selection use this order: `Loud Defaults` (Rhythm, Cabinet, Electronic Beat), `Quiet Defaults` (Dawn, Gentle, Chimes), and `Custom` (uploaded sounds). New alarms select Rhythm by default. Existing saved alarms retain their selected sounds. The library shows the Custom heading even before any uploads.

Alarm dates include abbreviated weekdays (for example, Sat, Oct 24, 2026) on the home cards and in the editor for one-off, Shabbos, and multi-day alarms. Tap the date row to expand the calendar. Home cards put the ring duration on its own line above the delivery mode.

New lock screen alarms default to 29 seconds and Rhythm. The sound selection screen uses plain section headers and selectable sound buttons; headings and empty-state text cannot be selected as sounds.
