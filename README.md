# flutter3d at Flutter Voronezh

Three small games I built for my talk about [flutter3d](https://flutter3d.pleion.dev) at the Flutter Voronezh meetup on 9 December 2026. You can play all three in the browser at **[meetup.pleion.dev](https://meetup.pleion.dev)**, and this repository has their full source.

Each game sits in its own folder and is a separate Flutter project with nothing shared between them, so you can copy one out and it still builds:

| Folder | Game | What it shows |
|---|---|---|
| `platformer/` | Паркур (Parkour) | the platformer genre plugin, a level loaded from JSON, a follow camera that stays out of walls, post-processing, touch controls, and a multiplayer room through a relay |
| `flood/` | Потоп (Flood) | the same runner on a tower while water rises on a shared clock, elements physics from the C core (water, fire), dropping out under water, and a results table for the whole room |
| `ember_keeper/` | Хранитель огня (Ember Keeper) | a Flame game drawn by flutter3d: Flame keeps the components and input, the engine draws the island, the sea, fire and the day turning into night |

All three use the published `flutter3d` packages (`^1.0.0-rc.4`) from pub.dev and no local overrides.

## How the code is laid out

Every game starts from a plain `flutter create` project, and its README walks you from that empty counter app to the finished game in milestones. Each milestone is a branch (`platformer/step-NN-…`, `flood/step-NN-…`, `ember/step-NN-…`), and the README says exactly which file to change and where. A check script applies the README to each branch and compares the result with the next one, so the instructions and the code cannot drift apart.

Next to each README there is `docs/WALKTHROUGH.md`. It explains why the code looks the way it does: why everything that decides the game runs in fixed 60 Hz steps separately from frames, what the engine loop phases are, how the event bus connects a step to a frame, and what each function in the game does. I wrote it after the talk, mostly because I got tangled up explaining exactly this on stage.

The READMEs and walkthroughs are in Russian, since that is the language of the meetup. The code comments are in English.

## Following the milestones

`main` has the finished version of all three games. A milestone branch has all three folders too, but only its own game is at that milestone; the other two are the finished versions from `main`. So you can clone once and move between the milestones of one game without the others changing under you:

```sh
git clone https://github.com/pleiondev/flutter3d-voronezh-meetup
cd flutter3d-voronezh-meetup
git checkout platformer/step-03-juice
cd platformer
flutter pub get
flutter run -d chrome
```

To build a game yourself from the start, check out its first branch (`platformer/step-00-flutter-app`, `flood/step-00-flutter-app` or `ember/step-00-flutter-app`) and follow the README in its folder. Inside a game folder, `tool/goto.sh NN` jumps to milestone `NN` of that game; on the first run it also creates local branches for all of that game's milestones, which the README's `git checkout <milestone> -- <assets>` commands need. `git branch -r` lists every milestone.

## Running a game

```sh
cd platformer        # or flood, or ember_keeper
flutter pub get
flutter run -d chrome   # or -d macos
```

Flutter 3.50 or newer. On macOS the engine needs Impeller and Flutter GPU, which the project already enables in `Info.plist`.

For multiplayer in Parkour and Flood, start a relay and open two windows in the same room:

```sh
dart run flutter3d_net:relay 8199
flutter run -d macos --dart-define=party=TEST
```

## More about the engine

- Site and docs: [flutter3d.pleion.dev](https://flutter3d.pleion.dev)
- In-depth guide (PDF, Russian and English): [flutter3d.pleion.dev/guide](https://flutter3d.pleion.dev/guide/)
- Class cheat sheet: [flutter3d.pleion.dev/guide](https://flutter3d.pleion.dev/guide/#cheatsheet)
- Packages: [pub.dev/packages/flutter3d](https://pub.dev/packages/flutter3d)

If something here does not build or a step in a README is wrong, please open an issue. I would rather have a report than have someone give up halfway through a milestone.
