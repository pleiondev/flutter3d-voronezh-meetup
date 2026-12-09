<a id="step-00"></a>

## 00 · Flutter-приложение

Что появится: стандартный счётчик Flutter.

Ветка `ember/step-00-flutter-app` — ровно то, что пишет `flutter create` (первый коммит ветки, который трогает папку `ember_keeper/`), и второй коммит с этим README, `snippets/`, `tool/` и `docs/`. Догнать готовое: `tool/goto.sh 00`.

Код вехи: <https://github.com/pleiondev/flutter3d-voronezh-meetup/tree/ember/step-00-flutter-app/ember_keeper>

![00 · Flutter-приложение](docs/steps/00-template.png)

Создать проект с нуля — так сделана ветка:

```sh
mise exec flutter@3.50.2 -- flutter create --platforms=macos,web ember_keeper
cd ember_keeper
```

Запуск:

```sh
mise exec flutter@3.50.2 -- flutter test
mise exec flutter@3.50.2 -- flutter run -d macos   # или -d chrome
```

Проверить глазами: «You have pushed the button this many times», «+» прибавляет единицу.
