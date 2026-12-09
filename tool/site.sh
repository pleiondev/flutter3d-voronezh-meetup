#!/usr/bin/env bash
# Static site of the step-by-step instructions: build/site/.
#
#     tool/site.sh
#
# index.html lists the games; <folder>/index.html is the game's README and
# <folder>/walkthrough.html its docs/WALKTHROUGH.md, with docs/steps/ next to
# them. Markdown goes through pandoc (gfm -> html5) with code highlighting,
# <details> kept as they are and ```mermaid blocks drawn by a local copy of
# mermaid. Needs pandoc 3.8 or newer; nothing is fetched from the network.
set -euo pipefail

cd "$(dirname "$0")/.."
site=build/site
repo=https://github.com/pleiondev/flutter3d-voronezh-meetup

# folder | title | one line about it | where to play
games=(
  "platformer|Паркур|Платформер на жанровом плагине: трасса из JSON, камера, которая не уходит в стены, эффекты, тач и комната на несколько игроков.|https://meetup.pleion.dev/play/"
  "flood|Потоп|Тот же бегун на башне, вода поднимается по общим часам комнаты: кто ушёл под воду, тот выбыл.|https://meetup.pleion.dev/flood/"
  "ember_keeper|Хранитель огня|Игра на Flame, которую рисует flutter3d: остров, море, жаровни и день, который становится ночью.|https://meetup.pleion.dev/flame/"
)

rm -rf "$site"
mkdir -p "$site/assets"
cp tool/site/github-markdown-light.css tool/site/site.css tool/site/mermaid.min.js "$site/assets/"

# page <markdown> <html> <title> <folder of the markdown, relative to the game>
page() {
  local args=()
  grep -q '^```mermaid' "$1" && args+=(-M mermaid=true)
  pandoc "$1" -f gfm -t html5 -s \
    --template tool/site/template.html \
    --syntax-highlighting=pygments \
    --lua-filter tool/site/mermaid.lua \
    --lua-filter tool/site/links.lua \
    -M pagetitle="$3" -M prefix="$4" "${args[@]}" \
    -o "$2"
}

cards=""
for g in "${games[@]}"; do
  IFS="|" read -r dir title about play <<<"$g"
  if [[ ! -f $dir/README.md ]]; then
    echo "нет $dir/README.md, пропускаю" >&2
    continue
  fi
  mkdir -p "$site/$dir/docs"
  cp -R "$dir/docs/steps" "$site/$dir/docs/"
  page "$dir/README.md" "$site/$dir/index.html" "$title: инструкция" ""
  page "$dir/docs/WALKTHROUGH.md" "$site/$dir/walkthrough.html" "$title: разбор кода" "docs/"
  final=$(cd "$dir" && ls docs/steps/*.png | sort | tail -n 1)
  cards+="<section class=\"game\">
<a href=\"$dir/index.html\"><img src=\"$dir/$final\" alt=\"$title\"></a>
<h2>$title</h2>
<p>$about</p>
<p class=\"links\"><a href=\"$dir/index.html\">Инструкция</a> · <a href=\"$dir/walkthrough.html\">Разбор кода</a> · <a href=\"$play\">Играть</a> · <a href=\"$repo/tree/main/$dir\">Репозиторий</a></p>
</section>
"
done

cat >"$site/index.html" <<EOF
<!doctype html>
<html lang="ru">
<head>
<meta charset="utf-8">
<meta name="viewport" content="width=device-width, initial-scale=1">
<title>flutter3d на Flutter Voronezh: игры по шагам</title>
<link rel="stylesheet" href="assets/github-markdown-light.css">
<link rel="stylesheet" href="assets/site.css">
</head>
<body>
<main class="markdown-body">
<h1>flutter3d на Flutter Voronezh: игры по шагам</h1>
<p>Три игры с доклада о <a href="https://flutter3d.pleion.dev">flutter3d</a>. Каждая собирается из пустого <code>flutter create</code> по вехам: инструкция говорит, какой файл и куда править, а разбор объясняет, почему код устроен именно так. Весь код — в <a href="$repo">репозитории</a>.</p>
<div class="games">
$cards</div>
</main>
</body>
</html>
EOF
echo "$site готов: $(du -sh "$site" | cut -f1)"
