# app

The screens, the automation rules and the file storage of a Flutter app that manages several game accounts at once. It
runs on Windows, with an Android companion.

## This copy does not connect to a game

The protocol part (messages, login, battle simulation, the link between computer and phone) is **private** and not in
this folder. The app still opens, shows every page and saves settings; after pressing Khởi động (Start) an account stays
at "Đã dừng" (Stopped). Some texts on screen mention `record_game.cmd`, a login tool that belongs to the private part.

The two sides meet at three interfaces in `lib/core/di/`:

| Interface | What it stands for | In this folder |
|---|---|---|
| `GameLine` | one account's connection: session, translated news, named requests | `NoGameLine` |
| `WindowsGame` | everything the Windows app needs from the game | `NoGame` |
| `PhoneGame` | everything the Android app needs from the game and the computer | `NoPhoneGame` |

The app only receives translated news (`Stream<AccountChange>`, `Stream<FightReply>`) and never sees a byte.
`test/no_bytes_test.dart` keeps it that way.

## Where to start reading

Code is grouped by feature. Each `lib/features/<name>/` has up to three layers:

- `domain/`: entities, interfaces and pure rules; knows nothing about Flutter, files or the clock;
- `data/`: reads and writes files;
- `presentation/`: Cubits, pages, widgets.

`test/architecture_test.dart` catches imports that point the wrong way. A good order:

1. `lib/main.dart` → `lib/app.dart` → `lib/core/di/injection.dart`: how the parts are wired together;
2. `account_state/domain/entities/account_state.dart`: every number of one account, changed through
   `apply(AccountChange)`;
3. `autopilot/domain/auto_planner.dart`: state + settings in, list of things worth doing out (pure, easy to test);
4. `autopilot/presentation/autopilot.dart`: the clock that carries them out.

## Run

```powershell
flutter run -d windows
```

The app looks for its data in the current folder; both folders below are in `.gitignore`. With no data it says that an
account is missing. Create one to see the pages:

```powershell
mkdir local\accounts; '{"user_id": 1001}' | Set-Content local\accounts\1001.json
```

- `local/`: accounts, settings, logs, ledgers, pictures;
- `data/*.tsv`: names and figures; without them the app shows numbers instead of names.

The Android app (`lib/main_guard.dart`) shows the computer's log and takes over when the computer goes offline.

```powershell
flutter build apk --release -t lib/main_guard.dart --split-per-abi
```

## Check

```powershell
dart format --set-exit-if-changed lib test
flutter analyze
flutter test
```
