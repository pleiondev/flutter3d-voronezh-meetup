#!/usr/bin/env bash
# Проверка вех: анализ и тесты каждой ветки, README применяется к веткам.
#
#     tool/check.sh            # все шаги
#     tool/check.sh 03 04      # только эти
#     QUICK=1 tool/check.sh    # без анализа, тестов и сверки с flutter create
#
# Вехи этой игры — ветки platformer/step-NN-имя репозитория; на каждой есть все
# три игры, но меняется только папка platformer/. Для каждой ветки дерево этой
# папки распаковывается в ~/.cache/flutter3d-meetup-check/<ветка> (git archive,
# без worktree; .dart_tool и build переживают запуски), там flutter analyze и
# flutter test. Затем tool/apply_steps.dart применяет правки README шага N к
# ветке шага N-1, как это сделал бы человек, и сравнивает дерево с веткой шага N;
# после каждого подшага — flutter analyze (кроме QUICK). Первый коммит,
# который трогает platformer/, сверяется со свежим flutter create. README
# сверяется со snippets/.
set -euo pipefail

cd "$(dirname "$0")/.."
source tool/milestones.sh
flutter=(mise exec flutter@3.50.2 -- flutter)
dart=(mise exec flutter@3.50.2 -- dart)

track_milestones
steps=()
while IFS= read -r b; do steps+=("$b"); done < <(milestones)
only=("$@")
picked() {
  local b=${1#"$game"/} w
  [[ ${#only[@]} -eq 0 ]] && return 0
  for w in "${only[@]}"; do
    [[ $b == "$w" || $1 == "$w" || $b == step-"$w"-* || $b == *-"$w" ]] && return 0
  done
  return 1
}

failed=()
numbers=()
for ((i = 0; i < ${#steps[@]}; i++)); do
  b=${steps[i]}
  picked "$b" || continue
  echo "== $b"
  n=${b#"$game"/step-}
  ((i > 0)) && numbers+=("${n:0:2}")

  if ((i > 0)); then
    git merge-base --is-ancestor "${steps[i-1]}" "$b" || {
      echo "   ${steps[i-1]} не предок $b"
      failed+=("$b: линейность")
    }
  fi

  if [[ -z ${QUICK:-} ]]; then
    tree=${XDG_CACHE_HOME:-$HOME/.cache}/flutter3d-meetup-check/$b
    mkdir -p "$tree"
    find "$tree" -mindepth 1 -maxdepth 1 ! -name .dart_tool ! -name build -exec rm -rf {} +
    # Из корня: в подпапке git archive берёт из дерева только эту подпапку.
    git -C "$top" archive "$b:$dir" | tar -x -C "$tree"
    # Папку шейдеров пишет хук сборки; анализатору она нужна уже сейчас.
    mkdir -p "$tree/flutter3d_generated/shaders"
    if ! (cd "$tree" &&
      "${flutter[@]}" pub get --offline >/dev/null &&
      "${flutter[@]}" analyze --no-fatal-infos &&
      "${flutter[@]}" test); then
      failed+=("$b: анализ или тесты")
    fi
  fi
done

if [[ -z ${QUICK:-} ]] && picked "${steps[0]}"; then
  echo "== ${steps[0]}: первый коммит — это flutter create"
  tmp=$(mktemp -d "${TMPDIR:-/tmp}/$game-create.XXXXXX")
  (cd "$tmp" && "${flutter[@]}" "${create[@]}" "$dir" >/dev/null)
  GIT_INDEX_FILE=$tmp/index git --work-tree="$tmp/$dir" add -A .
  created=$(GIT_INDEX_FILE=$tmp/index git write-tree)
  first=$(git rev-list --reverse "${steps[0]}" -- . | head -n 1)
  if [[ $created == $(git rev-parse "$first:$dir") ]]; then
    echo "   совпадает"
  else
    git diff --stat "$first:$dir" "$created"
    failed+=("${steps[0]}: не то, что пишет flutter create")
  fi
  rm -rf "$tmp"
fi

if ((${#numbers[@]} > 0)); then
  echo "== правки README по шагам"
  APPLY_ANALYZE=${QUICK:+0}${QUICK:-1} "${dart[@]}" tool/apply_steps.dart "${numbers[@]}" || failed+=("README: правки не приводят к веткам")
fi

echo "== README"
"${dart[@]}" tool/readme.dart --check || failed+=("README: расходится со snippets/")

if ((${#failed[@]} > 0)); then
  printf 'НЕ ЗЕЛЁНЫЕ:\n' >&2
  printf '  %s\n' "${failed[@]}" >&2
  exit 1
fi
echo "все проверенные шаги зелёные"
