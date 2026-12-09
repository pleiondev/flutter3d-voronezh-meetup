<a id="step-00"></a>

## 00 · Flutter-приложение

Что появится: стандартный счётчик Flutter.

Ветка `flood/step-00-flutter-app` — ровно то, что пишет `flutter create` (первый коммит ветки, который трогает папку `flood/`), и второй коммит с этим README, `snippets/`, `tool/` и `docs/`. Догнать готовое: `tool/goto.sh 00`.

Код вехи: <https://github.com/pleiondev/flutter3d-voronezh-meetup/tree/flood/step-00-flutter-app/flood>

![00 · Flutter-приложение](docs/steps/00-flutter-app.png)

Создать проект с нуля — так сделана ветка:

```sh
mise exec flutter@3.50.2 -- flutter create --platforms=macos,web --org dev.pleion flood
cd flood
```

Запуск:

```sh
mise exec flutter@3.50.2 -- flutter test
mise exec flutter@3.50.2 -- flutter run -d macos   # или -d chrome
```

Проверить глазами: «You have pushed the button this many times», «+» прибавляет единицу.
