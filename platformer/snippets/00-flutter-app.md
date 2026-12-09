<a id="step-00"></a>

## 00 · Flutter-приложение

Что появится: стандартный счётчик Flutter.

Ветка `platformer/step-00-flutter-app` — ровно то, что пишет `flutter create` (первый коммит ветки, который трогает папку `platformer/`), и второй коммит с этим README, `snippets/`, `tool/` и `docs/`. Догнать готовое: `tool/goto.sh 00`.

Код вехи: <https://github.com/pleiondev/flutter3d-voronezh-meetup/tree/platformer/step-00-flutter-app/platformer>

![00 · Flutter-приложение](docs/steps/00-flutter-app.png)

Создать проект с нуля — так сделана ветка:

```sh
mise exec flutter@3.50.2 -- flutter create --platforms=macos,web --org dev.pleion platformer
cd platformer
```

Запуск:

```sh
mise exec flutter@3.50.2 -- flutter test
mise exec flutter@3.50.2 -- flutter run -d macos   # или -d chrome
```

Проверить глазами: «You have pushed the button this many times», «+» прибавляет единицу.
