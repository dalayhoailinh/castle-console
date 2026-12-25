# Castle Console

A Flutter desktop app that watches several accounts of a mobile strategy game at once: live numbers, a log, alerts and
separate settings for each account. An Android companion shows the same accounts on a phone.

I built it to learn how to keep a large Flutter codebase readable: feature-first folders, clean architecture, Cubit, and
rules that a test enforces instead of a document. Much of the code was typed by an AI assistant; I decided what to
build, set the rules and reviewed the result.

![Three accounts, two of them with an alert](app/docs/accounts.png)

> **This repository cannot connect to any game.** The part that talks to a game server is private and is not here. The app
> opens and every page and setting works, but accounts stay "stopped". Every name, id and number in the pictures is
> invented.

## What it does

- **Accounts at a glance.** One card per account with its state, key numbers and active alerts.
- **Alerts.** Something on its way to the castle, or protection about to run out, turns into a red line, a log entry and a
  sound.
- **Rules as pure functions.** The planner takes the account state and the settings and returns the list of things worth
  doing. It never touches the network, a file or the clock, so it is easy to test.
- **Dry run by default.** Planned actions are only written to the log until the user turns sending on for that account.
- **Reconnecting.** Network loss, maintenance and a login from another device each have their own waiting rule.

The interface is in Vietnamese.

| Log: planned actions are marked "[Thử, chưa gửi]" (dry run, not sent) | Buildings, next level, cost, what is missing |
| --- | --- |
| ![Log page](app/docs/log.png) | ![Buildings page](app/docs/castle.png) |

![Protection settings of one account](app/docs/settings.png)

## How it is built

```
lib/features/<feature>/
  domain/         entities, interfaces, pure rules: no Flutter, no files, no clock
  data/           reading and writing files
  presentation/   Cubits, pages, widgets
lib/core/di/      the only place where the parts are wired together
```

- The game side sits behind three interfaces in `lib/core/di/`. This repository ships implementations that do nothing, so
  the app builds and runs without the private part.
- Some features (`account_state`, `autopilot`, `session`, `role`) have no `data/` folder here, on purpose. Their `domain/`
  declares what it needs, and the private package implements it, because that code holds the protocol. The app does not
  depend on that package: it is plugged in at build time.
- `test/architecture_test.dart` fails when an import points the wrong way, when domain code reads the clock, or
  when a file grows past 500 lines.
- `test/no_bytes_test.dart` keeps protocol details out of this repository.

[`app/README.md`](app/README.md) has a reading order for the code.

## Run it

You need Flutter with Windows desktop support.

```powershell
cd app
flutter pub get
flutter run -d windows
```

```powershell
cd app
flutter analyze
flutter test
```

## Notes

- Personal learning project. Not affiliated with, endorsed by or connected to any game or game publisher.
- It contains no game artwork, game files, server addresses or account data.
- No licence is granted. The source is here to be read.
