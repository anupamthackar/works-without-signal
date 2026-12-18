# Works Without Signal: Offline iOS Visit Logger

## Run and test

Use a Mac with full Xcode 16 or newer selected in Command Line Tools and an available iPhone Simulator running iOS 17 or later. From the repository root, run each command separately.

```sh
make run
```

This builds, boots an iPhone, installs **Visit Log** and launches it. If DeviceHub opens to its device list, select the booted iPhone. No account, network connection, or server is needed once Xcode and the runtime are installed.

```sh
make test
```

This runs the unit and Simulator UI tests. The UI tests use separate disk stores with fictional visits. Run `make run` again to return to your normal store.

Both commands choose the last available iPhone in `xcrun simctl list devices available`. To choose another device, pass its identifier as `DEVICE`, for example `make run DEVICE=YOUR_UDID`. You can also open `WorksWithoutSignal.xcodeproj` and select the shared WorksWithoutSignal scheme.

## Try the failure and recovery

[Watch the 17-second Simulator recording](Docs/visit-log.mp4) of a save, failed sync, relaunch and manual retry.

1. Tap **Log Visit**, enter “Example Market”, select **Shop Closed**, add an optional note and tap **Save**.
2. The visit appears in **Today’s Visits**. The local stub fails each visit’s first attempt, so **Syncing** changes to **Failed** even with Wi-Fi on.
3. Close the app from the app switcher and reopen **Visit Log** from the Home Screen within 15 seconds. The same visit is still there. Tap **Retry Now** to see **Synced**. If the delay has already elapsed, the app retries on launch.
4. Log a second visit and leave the app open. Without tapping anything, watch **Failed** change to **Synced** after about 16 seconds.

## How it works

The SwiftUI form’s view model validates the shop and outcome and explicitly saves a pending visit to disk with SwiftData. After a successful save, the form closes and the app checks the queue. If saving fails, the form retains the entries. The list shows the current local calendar day, newest first.

The visit doubles as its own queue entry. `SyncService` saves the attempt count and **Syncing** state before awaiting the injected endpoint. A set of in-flight UUIDs prevents duplicate requests. A **Syncing** visit without a live request can be retried after an interruption.

Failures keep the visit and store the next retry time. Delays start at 15 seconds, double to 30 and cap at 60. The active app schedules the earliest retry across all days and checks for due work on launch and foregrounding. **Retry Now** skips the wait. There is no background delivery guarantee and no retry while terminated.

## Tests

- A controlled clock checks automatic retry, the delay cap and immediate manual retry without sleeping. Additional cases cover overlapping triggers and recovery of an interrupted visit from yesterday.
- Form validation rejects blank shop names and missing outcomes. A temporary disk store is reopened to verify identity, contents, state, attempt count and deadline.
- XCUITest drives the form, terminates and relaunches the app, taps **Retry Now**, and independently checks automatic recovery using the real timer. Screenshots are kept in the local Xcode test result.

## Local verification

Tested with Xcode 27.3 (27C47) on an iPhone 17 Simulator running iOS 27.3.

| Command | Observed result |
| --- | --- |
| `make run` | Passed. Built, installed and launched Visit Log. |
| `make test` | Passed. Seven unit tests and two UI tests, zero failures or skips. |

“Example Market” was **Failed** both before termination and after relaunch. **Retry Now** changed it to **Synced**. In a separate run, “Sample Corner” reached **Synced** automatically. The deployment target is iOS 17.0. Earlier runtimes were not tested.

## Limits and next change

This demo keeps all data on the device. **Synced** means the in-process stub accepted the attempt. The list and queue scan the local visits, which suits a small demo.

I’d replace the stub with a real endpoint that uses the visit UUID as an idempotency key. If the server saves a visit but its reply is lost, the next attempt can return the existing record without creating a duplicate.
