# Works Without Signal: Offline iOS Visit Logger

**Visit Log** saves shop visits on the phone. Close the app during a failed sync and the visit is still there when you return.

## 1. Run the app

Use a Mac with Xcode 16 or later and an iPhone Simulator running iOS 17 or later. Open Xcode once to finish setup. If needed, install an iOS runtime in **Xcode → Settings → Components**.

Open Terminal and run these commands.

```sh
git clone https://github.com/anupamthackar/works-without-signal.git
cd works-without-signal
make run
```

The first build can take a few minutes. Look for **Today’s Visits** on the Simulator. If DeviceHub opens to a list, select the iPhone identified in Terminal. No account, API key, server or third-party packages are required.

Already in the project folder? Just run `make run`. Alternatively, open `WorksWithoutSignal.xcodeproj`, choose the **WorksWithoutSignal** scheme and an iPhone Simulator, then press **⌘R**.

## 2. Try a failed sync

[Watch the 21-second Simulator demo](Docs/visit-log.mp4) · A photo survives a failed sync and relaunch. The app retries automatically. Idle time is trimmed.

You can leave Wi-Fi on. The local stub deliberately fails each visit’s first attempt. **Failed** refers to sync. The visit is already on disk.

1. Tap **Log Visit**. Enter “Sample Florist” and select **Follow-up Needed**. Only the shop name and outcome are required.
2. Optionally add a note or use **Add Photo** to select an image stored on the device. Tap **Save**. The visit appears at the top of the list with **Failed** and **Retry Now**.
3. Swipe Visit Log away in the app switcher, then reopen it from the Home Screen. The same visit and any attachments should still be there.
4. If **Failed** is still visible, tap **Retry Now** to sync immediately. If 15 seconds have passed, the app retries on launch and the badge changes to **Synced** on its own.
5. Save another visit without a photo or note. Leave the app open for 20 seconds. This time it should reach **Synced** without a tap.

## 3. Run the tests

```sh
make test
```

Look for **TEST SUCCEEDED**. UI tests use separate stores. Run `make run` again to return to your visits.

- **8 unit tests** cover form validation, optional fields, reopening a disk store with a photo, retry timing, overlapping requests and interrupted work from yesterday.
- **3 UI tests** check automatic retry, manual retry and recovery after relaunch separately. Xcode saves screenshots in the test result.

**Verified locally** on an iPhone 18 Pro Simulator with iOS 27.3 and Xcode 27.3. Both `make run` and `make test` passed with the device selected via `DEVICE`. All 11 tests passed. The deployment target is iOS 17, which was not tested.

<details>
<summary>Choose a Simulator or start with an empty list</summary>

Both commands default to the last available iPhone listed by `xcrun simctl list devices available`. Copy a device identifier and replace `YOUR_UDID` below to choose another.

```sh
make run DEVICE=YOUR_UDID
make test DEVICE=YOUR_UDID
```

For a clean demo, use an unused Simulator. To reset an existing one, delete **Visit Log** from that Simulator’s Home Screen and rerun the app on the same device. **Deleting the app permanently removes its local visits and photo copies.**

</details>

## How it works

[VisitViewModel](WorksWithoutSignal/ViewModels/VisitViewModel.swift) saves the form to SwiftData before dismissing it. A failed save keeps the form intact. Optional photos are local JPEGs up to 1,200 pixels on the longest side.

Each [Visit](WorksWithoutSignal/Models/Visit.swift) doubles as a queue entry. [SyncService](WorksWithoutSignal/Sync/SyncService.swift) saves the attempt count and state before sending. It tracks active UUIDs to prevent overlapping requests and recovers interrupted work on launch.

The list shows today’s visits, newest first. The queue spans all days. Retries wait 15, 30 and then at most 60 seconds while active. The app checks overdue work on foregrounding. Retries pause while the app is terminated.

**Synced** means the stub accepted the attempt. Nothing is uploaded. A real endpoint should use the visit UUID as an idempotency key so a lost response can’t cause a duplicate.

## What I’d improve next

During manual testing, I tapped **Retry Now** because I couldn’t tell the app would retry automatically. I’d show **Saved on this device · Retrying in 15s** with a countdown beside the button. That way, an agent knows it’s safe to move on to the next shop.
