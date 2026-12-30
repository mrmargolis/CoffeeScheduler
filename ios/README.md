# CoffeeScheduler for iOS

A SwiftUI version of the scheduler that runs on the phone. It is built with
[xtool](https://github.com/xtool-org/xtool), so it builds and installs from
Linux (or Windows via WSL) with no Mac or Xcode project.

## Layout

```
ios/
  Package.swift         App package; xtool packages its CoffeeScheduler product as the app
  xtool.yml             Bundle ID, product, Info.plist path
  Support/Info.plist    Merged into the generated Info.plist (ZIP document type for the share sheet)
  Support/AppIcon.png   App icon (xtool.yml `iconPath`), rendered from AppIcon.svg
  Sources/CoffeeScheduler/   SwiftUI app
  Sources/CoffeeWidget/      Home screen widget (xtool.yml `extensions`)
  Support/CoffeeWidget-Info.plist   Marks the extension as a WidgetKit one
  Support/AppGroup.entitlements     The App Group the app and widget share
  CoffeeCore/           Platform-independent package, tested on Linux
    Sources/CoffeeCore/      Scheduler, BeanConqueror parser, SQLite store
    Tests/CoffeeCoreTests/
```

`CoffeeCore` holds everything that doesn't need iOS: the scheduler, the
BeanConqueror parser, bean queries, freeze logic, the import, and the SQLite
schema. Scheduling rules and their tests belong there, where they run on
Linux.

## Setup

1. Install the Swift toolchain, `usbmuxd`, and xtool, and run `xtool setup`
   (Apple ID login plus the Xcode.xip it turns into an iOS SDK). Follow
   xtool's [Linux install guide](https://github.com/xtool-org/xtool/blob/main/Documentation/xtool.docc/Installation-Linux.md).
2. Change `bundleID` in `xtool.yml` if you want a different one (xtool
   registers it under a per-account prefix). With a free Apple ID the install
   expires after 7 days and needs another `xtool dev`; with a paid membership
   it lasts a year.
3. Plug in the phone (Developer Mode on) and run:

   ```bash
   cd ios
   xtool dev
   ```

   If the link step fails with `libz.so: unhandled file type`, the host's
   `zlib1g-dev` or `libsqlite3-dev` is leaking in through pkg-config. Point
   SwiftPM at the overrides in `Support/pkgconfig` instead:

   ```bash
   PKG_CONFIG_PATH="$PWD/Support/pkgconfig" xtool dev
   ```

   On Windows, `.\dev.ps1` does all of this from PowerShell. The phone stays
   plugged into Windows, and `xtool dev` in WSL reaches it through the
   usbmuxd that comes with Apple Devices (Microsoft Store), relayed by
   `Support/usbmuxd-relay.py`. It needs Node on the Windows `PATH`. Don't pass
   the phone into WSL with usbipd: it connects, but the app upload stalls. If
   it is already shared that way, give it back to Windows first with
   `usbipd unbind --busid <id>` (as admin).

To change the icon, edit `Support/AppIcon.svg` and re-render it as a 1024×1024
PNG with no transparency, for example with headless Edge or Chrome:

```powershell
msedge --headless=new --hide-scrollbars --force-device-scale-factor=1 `
  --window-size=1024,1024 --screenshot="$PWD\Support\AppIcon.png" "$PWD\Support\AppIcon.svg"
```

## Linting

```bash
cd ios
./lint.sh          # check formatting and lint; every finding is an error
./lint.sh --fix    # reformat, and apply the fixes SwiftLint can make itself
```

`lint.sh` runs two tools (Linux or WSL), and CI runs the same script:

- `swift format`, which comes with the Swift toolchain, checks the layout
  against `.swift-format` (4 spaces, 150 columns). Run `./lint.sh --fix`
  before committing rather than laying code out by hand. Its output can
  change between Swift releases, so format with the toolchain CI uses (6.4).
- SwiftLint, a pinned and checksum-verified download. `.swiftlint.yml` holds
  the rules, including caps on size and complexity: cyclomatic complexity 10,
  50 lines per function, 60 per closure, 5 parameters, 250 lines per type and
  400 per file. Nothing is exempt: when code trips a cap, split it up rather
  than adding a `swiftlint:disable` comment.

[Periphery](https://github.com/peripheryapp/periphery) finds unused code. It
isn't part of `lint.sh` or CI: it has no Linux binary (build it from source
with `swift build -c release`), and its findings need judgement, since model
fields that are stored but not yet shown come up as assign-only. To run it over the
app and CoffeeCore together, build with xtool first and point it at that
build's index:

```bash
cd ios
xtool dev build
periphery scan --skip-build --index-store-path .build/out
```

The compiler is strict as well: `Package.swift` in both packages turns
warnings into errors (deprecations excepted) and enables the `ExistentialAny`
and `MemberImportVisibility` upcoming features.

## Tests

```bash
cd ios/CoffeeCore
swift test        # needs libsqlite3-dev on Linux
```

CI (`.github/workflows/ios.yml`) lints and runs these on Linux (Swift 6.4),
with CoffeeCore's line coverage per file on the run's summary page, and
type-checks the app against the iOS SDK on a macOS runner. On an iOS Simulator it also:

- runs the tests that need the iOS SDK (`Tests/CoffeeSchedulerTests`): the copies to and from iCloud Drive, with a temporary folder standing in for it;
- renders every screen over sample data and uploads the images as the `screenshots` artifact (`Tests/CoffeeSchedulerScreenshots`);
- runs end-to-end UI tests (`E2E/Tests`) that launch the app and tap through
  each feature. XCUITest needs an app target, which a Swift package can't
  declare, so CI generates a small Xcode project from `E2E/project.yml` with
  XcodeGen. It only wraps the same library xtool installs.

Both use the sample data in `Sources/CoffeeScheduler/SampleData.swift`. A
debug build launched with `-sample-data` opens it in memory with today pinned
to 2026-10-12, so every run starts from the same state.

## Logs

The app and the widget log what goes wrong where nothing is shown: a widget
snapshot that can't be written or read, a reminder iOS won't take, a folder
bookmark that no longer resolves, and each copy to or from iCloud Drive. The
subsystem is `net.mattmargolis.CoffeeScheduler`, with the categories `sync`,
`store`, `widget`, `reminders` and, from the widget itself,
`widget-extension`.

With the phone plugged in, read them in Linux or WSL (`libimobiledevice-utils`):

```bash
idevicesyslog | grep -E 'CoffeeScheduler|CoffeeWidget'
```

On a Mac, filter Console by the subsystem.

## Where the data lives

On first launch, pick a folder in iCloud Drive (Settings → Storage). The app
keeps `coffee.db` there:

- SQLite works on a local copy in the app's Application Support directory.
- After every change the local copy is written back to the iCloud folder, and
  when the app comes to the foreground it pulls the iCloud copy if it is newer.
  Both go through `NSFileCoordinator`, off the main thread: a pull waits for
  iCloud to download the file, and the app shows the local copy meanwhile.
- The database uses a rollback journal, not WAL, so the single file is always
  complete.
- The file carries its schema version (SQLite's `user_version`, `Schema.version`
  in CoffeeCore). A build that finds a higher one than it knows refuses the
  file rather than write to it, so update the app on every device after a
  schema change.

Why a picked folder rather than the app's own iCloud container: an iCloud
container needs the iCloud capability on the App ID, and xtool can't
provision it. It only knows a fixed list of capabilities, and on each install
it removes App ID capabilities it doesn't recognize, so even enabling iCloud
by hand in the developer portal wouldn't stick. A folder picked through the
document picker needs no entitlement and works with a free Apple ID too.

A `coffee.db` from the web app this one replaced still works: copy it into
the chosen iCloud Drive folder. The web app used WAL, and the iOS app
switches the file to a rollback journal the first time it opens it.

## Buying the next bag

Under the calendar the Schedule screen says how long the coffee lasts and
when to buy the next bag: "Coffee through Nov 23. Buy the next bag by Oct 25
so it's rested in time." The buy-by day is the first day with no coffee,
less the default rest in Settings, taking a bag to be roasted the day it's
bought. Once that day has gone it says when a bag bought today would be
rested instead. Skipped days don't count as running out, and the line isn't
shown while the schedule has coffee as far as it reaches (four months).

The schedule is only as current as the last import, since brews arrive with
one; the import row in Settings says how long ago that was.

## Reminders

Settings → Reminders has three switches, all off to begin with:

- **Thaw a bag**, on a frozen bag's planned thaw date. The app moves the bag
  back into the schedule on that day by itself; this is the nudge to take it
  out of the freezer.
- **New bag**, the day an unopened bag starts.
- **Buy coffee**, on the buy-by day above.

They are local notifications sent at 8 in the morning, which need no
entitlement, so they work with xtool and a free Apple ID. The first switch
turned on asks for permission. `ScheduleReminders` in CoffeeCore plans them
from the schedule, and the app hands them to iOS each time the schedule
changes (`ReminderScheduler`), so like the widget they are as current as the
last time the app was open. The switches are kept per device, not in the
database.

## Sharing

The share button beside the month's name sends a picture of that month: the
grid and its bags. The one in a day's options (tap the day's date) sends
that day. The picture is drawn when the share sheet asks for it
(`ScheduleSnapshot`), from the same views the screens use, and CI saves
examples with the screenshots.

## Asking AI about a bag

Add a bag reads a label on the phone, which goes wrong most often on a
roaster it hasn't seen. After a photo, **Not right? Ask AI** has an AI
app read it instead:

1. **Share the photos** to an AI app such as Claude or ChatGPT. All of the
   bag's photos go, with instructions for the reply. Nothing is sent until
   you do this.
2. Copy the AI's reply, or just the code block at the end of it, and paste it
   back in the same sheet. It replaces everything but what you typed. What it
   replaced is listed with a **Keep old** button, and **Undo** takes it all
   back.

The instructions and the reading of the reply are in `BagLabel+Reply.swift`,
in CoffeeCore.

## Asking AI for an order

**Ask AI**, above the queue on the Beans screen, gets advice on what
order to drink the bags in, and which to split or freeze, from a chat with
an AI assistant:

1. **Share the list** to an AI app such as Claude or ChatGPT, or copy it into
   a chat. The message holds each bag's origin, tasting notes, roast and ready
   dates and grams left, how much coffee you drink, the days you're skipping,
   and how the schedule uses the order. Rest comes from the app's own settings
   (the bag's, its roaster's or the default, plus days frozen), and the
   message tells the AI to go by it, so there's nothing about rest to explain
   in the chat. Talk it over from there as you like.
2. Copy the AI's reply, or just the code block at the end of it, and paste it
   back in the same sheet. It shows the new order with any splits and
   freezes, and each bag's age at its first and last cup in that order.
   Nothing changes until you tap **Use order**.

With more coffee than you'll get to while it's good, the message has the AI
consider splitting bags, so that more of them are started near their ready
dates, and freezing only what would go stale first. A split is a break: the
rest of the bag waits at its own place in the queue. A freeze is either the
last part of a bag, once you're down to it, or a whole bag from today until a
thaw date, which the app logs as frozen when you use the order. A bag that's
already split, frozen or set to freeze is left as it is.

Each bag goes by a short code, the start of its BeanConqueror ID, so bags
with the same name can't be mixed up and an order can be pasted days later.
Bags the reply leaves out go after the rest, and ones no longer in the queue
are ignored. A frozen bag takes part if it has a planned thaw date. The app
talks to no server and needs no API key: `QueueAdvice` in CoffeeCore writes
the message and reads the reply.

## Widget

**Coffee month** is a home screen widget (medium or large) that draws the
current month like the Schedule screen: a bar per bag, dashed bars for
skipped days and days with no coffee, and today marked. Tapping it opens the
app.

A widget runs in its own sandbox and can't open the database, so the app
writes a JSON snapshot (`WidgetSnapshot` in CoffeeCore) into an App Group
container each time the schedule changes, then asks the widget to reload. The
widget also redraws itself just after midnight.

The App Group needs a one-time setup in the Apple developer portal when xtool
is signed in with an App Store Connect API key: in that mode xtool turns the
capability on but can't create the group or assign it, and the install fails
with "A valid provisioning profile for this executable was not found".

1. Run `xtool dev` once (it fails, but registers both App IDs).
2. In [Identifiers](https://developer.apple.com/account/resources/identifiers/list/applicationGroup),
   add an App Group with the ID `group.net.mattmargolis.CoffeeScheduler`.
3. Under App IDs, open each of the two that xtool made (their names start with
   "XTool" and end in `CoffeeScheduler` and `CoffeeScheduler CoffeeWidget`),
   choose **Configure** beside App Groups, tick the group, and save.
4. Run `xtool dev` again.

App Groups need a paid membership; xtool drops the entitlement on a free
Apple ID, and the widget then only says to open the app.

The arrows beside the month name show the month before or after, and the
name goes back to the current month. They run an App Intent
(`ShiftMonthIntent`); see [App Intents](#app-intents) for what that needs.

The widget target asks the linker for `_main` (`Package.swift`). An
extension starts at `NSExtensionMain`, so without that nothing refers to the
widget's code, it is left out of the binary, and signing fails with "Can't
find free space of LoadCommands for CodeSignature".

## Siri

Ask "What's my coffee today in Coffee Scheduler" (or "tomorrow", or "What
coffee is today in Coffee Scheduler"). Siri says which bags are scheduled,
whether the day is skipped or has no coffee ready, and when a bag starts
before it has finished resting. iOS requires the app's name in the phrase.
The same action is in the Shortcuts app as "Coffee for the day".

The answer comes from the app's local copy of the database
(`CoffeeForDayIntent`), so it is as fresh as the last time the app was open.
The sentence is built by `SpokenSchedule` in CoffeeCore.

## App Intents

The Siri action and the widget's arrows are App Intents. Two things that
Xcode does without being asked have to be done by hand with xtool:

- **Metadata.** iOS finds an intent through a `Metadata.appintents` bundle
  that Xcode generates at build time. The CI job "App build and
  intents metadata" builds the app and the widget with Xcode
  (`Support/IntentsMetadata/project.yml`) and uploads both bundles; copies are committed in
  `Support/IntentsMetadata/<target>/Metadata.appintents`, and `xtool.yml`
  ships them as resources. After adding or changing an intent or a Siri
  phrase, replace the copies with the `intents-metadata` artifact from the CI
  run; the job fails until they match (`Support/IntentsMetadata/compare.py`,
  which lets through the parts Xcode writes differently on every build).
  Without the metadata a widget button does nothing and Siri doesn't know
  the phrases.
- **A reference from the code.** The app is linked from a static library, so
  code nothing refers to is left out. `CoffeeSchedulerApp.init` calls
  `CoffeeShortcuts.updateAppShortcutParameters()`, which keeps the intents
  in. Without it the shortcut fails with "an internal error occurred".

## Importing from BeanConqueror

Export from BeanConqueror, then pick **Coffee Scheduler** in the share sheet. The
app registers as a viewer for ZIP files (`CFBundleDocumentTypes` in
`Support/Info.plist`), and iOS hands the file to `onOpenURL`. If it doesn't
show in the share sheet, save the ZIP to Files and use **Settings → Import
BeanConqueror export**.

BeanConqueror owns bean details and brew history, and the app's own fields
(rest days, queue order, freeze plans, notes) are kept across imports. One
exception: when the export has no roast date for a bag, the import keeps the
one already stored (for example, one entered in the app).

An export with a brew file that can't be read is refused as a whole, since
importing the rest would leave bags looking fuller than they are. Before each
import the app saves the database as it was to `coffee.backup.db` in the
iCloud Drive folder, replacing the last backup. To go back to it, rename it
to `coffee.db` in Files while the app is closed.
