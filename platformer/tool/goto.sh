#!/usr/bin/env bash
# Переход на веху с любого состояния рабочего дерева.
#
#     tool/goto.sh 03            # или platformer/step-03-…, или step-03-…, или имя вехи
#
# Незакоммиченные правки (и новые файлы) сохраняются коммитом в ветку
# live/platformer-<время>, рабочее дерево становится чистым и встаёт на ветку
# вехи, затем flutter pub get. После git clone сначала заводит местные ветки
# для всех вех этой игры.
set -euo pipefail

if [[ $# -ne 1 ]]; then
  echo "usage: tool/goto.sh <веха: 03 | step-03-… | имя>" >&2
  exit 64
fi

cd "$(dirname "$0")/.."
source tool/milestones.sh
track_milestones

want=${1#"$game"/}
branch=$(milestones |
  awk -v g="$game/" -v w="$want" '$0 == g w || index($0, g "step-" w "-") == 1 || $0 ~ ("-" w "$")' |
  head -n 1)
if [[ -z $branch ]]; then
  echo "нет вехи \"$want\"; есть:" >&2
  milestones | sed 's/^/  /' >&2
  exit 1
fi

if [[ -n $(git status --porcelain) ]]; then
  saved="live/$game-$(date +%Y%m%d-%H%M%S)"
  git switch --quiet -c "$saved"
  git add -A
  git commit --quiet --no-verify -m "Work in progress before switching to $branch"
  echo "правки сохранены в $saved"
fi

git switch --quiet "$branch"
mise exec flutter@3.50.2 -- flutter pub get >/dev/null
echo "на $branch: $(git log -1 --format=%s)"
