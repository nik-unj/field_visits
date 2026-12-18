# Field Visits

A phone app for a field agent who logs shop visits all day. The network drops. The visit does not.

Two screens: today's visits, and a form to log one (shop name, outcome, note). Each visit is written on the phone before any sync, so it is still there after a restart. Each row shows whether it has synced. Upload goes to a local stub, and a failed upload can be retried.

## Run

From this directory:

```bash
flutter run
```

That is the one command. Flutter fetches packages itself. An emulator or simulator is enough. No store account.

There is no test suite in this pass, so `flutter test` will say it found no test files.

## Try a dropped network

1. Turn **Signal** off. The switch is the network. Off means the stub refuses the upload.
2. Log a visit. It shows up as **Not synced**. The shop, outcome, and note are already on the phone.
3. Stop the app and run `flutter run` again. The visit is still there, still not synced. The switch stays off across a restart.
4. Turn **Signal** on. The visit retries and changes to **Synced**.

Pull to refresh, or tap **Retry** on a row, does the same retry.

## How the code is split

| File | What it does |
| --- | --- |
| `lib/main.dart` | Builds the store, the stub, and the screens. Retries unsynced visits on launch when signal is on. |
| `lib/models/visit.dart` | A visit, its outcome, and whether it has synced. |
| `lib/data/visit_store.dart` | Reads and writes the list with `shared_preferences`. Also remembers the signal switch. |
| `lib/data/sync_client.dart` | `StubSyncClient`, the stand-in for the API. Upload throws "No signal" when the switch is off. |
| `lib/data/visit_repository.dart` | Saves first, then uploads. On failure the visit stays saved and records the error. `uploadPendingVisits` sends every visit that is not synced. |
| `lib/ui/visits_controller.dart` | The list for today, and the actions the screens call. |
| `lib/ui/today_screen.dart` | Today's visits, the signal switch, and the sync state on each row. |
| `lib/ui/log_visit_screen.dart` | Shop name, outcome, note. |

## What I would do next

- A photo of the shop front on the visit.
- A unit test for "saved on the phone, upload failed, retry succeeded".
- A short screen recording linked from this file.
- A real HTTP endpoint, with backoff, in place of the stub.

## One thing I would change

I would drop the saved Signal switch and listen to the phone's real connectivity instead. The switch is there so a reviewer can see a failed sync and a retry without waiting on a flaky network, and so "offline" survives a restart. In a real build the queue would stay, and the app would retry with backoff when the network actually came back.

## Where I stopped

The core above is done. I left out the optional stretches: photo, sync test, and screen recording.
