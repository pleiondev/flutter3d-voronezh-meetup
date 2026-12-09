# Место этой игры в репозитории; tool/check.sh и tool/goto.sh читают его.
#
# Вехи — ветки platformer/step-NN-имя. На каждой ветке лежат все три игры, но
# меняется только папка platformer/; main — готовые версии всех трёх.

game=platformer
dir=platformer
# Чем создан первый коммит: flutter <create…> <dir>.
create=(create --platforms=macos,web --org dev.pleion)
top=$(git rev-parse --show-toplevel)

# Ветки вех по порядку.
milestones() {
  git for-each-ref --format='%(refname:short)' "refs/heads/$game/step-*" | sort
}

# После git clone вехи есть только как origin/platformer/step-…: заводит для
# каждой местную ветку, чтобы README и инструменты называли их коротко.
track_milestones() {
  local b
  git for-each-ref --format='%(refname:lstrip=3)' "refs/remotes/origin/$game/" |
    while IFS= read -r b; do
      [[ $b == "$game"/step-* ]] || continue
      git show-ref --quiet --verify "refs/heads/$b" ||
        git branch --quiet --track "$b" "origin/$b"
    done
}
