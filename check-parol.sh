#!/usr/bin/env bash
# Проверка parol.html по предикатам из zadanie-4.md (4.1-4.3),
# zadanie-5.md (5.1-5.3) и zadanie-7.md (7.1),
# и проверка деки сдачи sdacha.html по zadanie-8.md (8.1-8.3).
#
#     ./check-parol.sh
#
# Деку можно подменить копией, например сломанной:
#     DECK=/tmp/sdacha-slom.html ./check-parol.sh
#
# Перед первым запуском один раз: npm install (ставит jsdom для проверки 7.1).
#
# На каждый предикат - одна строка: ДА или НЕТ и причина.
# Последняя строка - ЗЕЛЁНОЕ или КРАСНОЕ. Код завершения 0 только при ЗЕЛЁНОМ.
#
# Проверки 4.x и 5.x читают parol.html как текст и ищут теги с нужными id.
# Проверка 7.1 открывает страницу в jsdom (браузер без экрана внутри node),
# запускает её JavaScript, нажимает «Сгенерировать» и смотрит, появился ли пароль.
#
# ЧЕГО ЭТА ПРОВЕРКА НЕ ВИДИТ:
#   - какой длины пароль и надёжный ли он;
#   - копирует ли кнопка «Копировать» на самом деле и пишется ли «Скопировано»;
#   - двигается ли ползунок, меняется ли число в id="length-value" и
#     становится ли пароль той длины, что выбрана на ползунке;
#   - видны ли элементы на экране: jsdom страницу не рисует, поэтому кнопку
#     или пароль, спрятанные через CSS или hidden, он не заметит;
#   - проверки 4.x и 5.x не видят, что тег стоит внутри HTML-комментария
#     <!-- ... --> - тогда в браузере его нет, а проверка скажет ДА;
#   - не повторяется ли один id дважды;
#   - тег, разорванный на несколько строк (<button\n id="generate">), проверки
#     4.x и 5.x не найдут и скажут НЕТ, хотя кнопка есть.
#   - проверки 8.x читают sdacha.html как текст: не видят, что ссылка ведёт
#     туда и открывается, что КРАСНОЕ - это настоящий вывод check-parol.sh,
#     и о чём пять строк в слайде id="pyat"; HTML-комментарии <!-- ... -->
#     они тоже не отличают от настоящего кода.
# Это смотрят глазами в браузере: нажать, увидеть пароль, нажать «Копировать»,
# вставить куда-нибудь.

set -uo pipefail

PAGE=parol.html
DECK="${DECK:-sdacha.html}"
SCRIPT_DIR="$(cd "$(dirname "$0")" && pwd)"
FAIL=0

ok()  { echo "ДА  - $1"; }
bad() { echo "НЕТ - $1"; FAIL=$((FAIL+1)); }

# Есть ли в файле тег $1 с id="$2" (кавычки двойные или одинарные).
has_tag() {
  grep -qiE "<$1[[:space:]][^>]*id=[\"']$2[\"']" "$PAGE"
}

# Есть ли в файле любой тег с id="$1".
has_id() {
  grep -qiE "<[a-z][a-z0-9]*[[:space:]][^>]*id=[\"']$1[\"']" "$PAGE"
}

# Весь первый тег $1 с id="$2" целиком, чтобы смотреть его атрибуты.
get_tag() {
  grep -oiE "<$1[[:space:]][^>]*id=[\"']$2[\"'][^>]*>" "$PAGE" | head -n 1
}

# Есть ли в теге $1 атрибут $2="$3".
tag_has_attr() {
  echo "$1" | grep -qiE "[[:space:]]$2=[\"']$3[\"']"
}

if [ ! -f "$PAGE" ]; then
  echo "Задание 4"
  bad "4.1 кнопка id=\"generate\": файла $PAGE нет"
  bad "4.2 элемент id=\"password\": файла $PAGE нет"
  bad "4.3 кнопка id=\"copy\" и элемент id=\"copied\": файла $PAGE нет"
  echo "Задание 5"
  bad "5.1 ползунок id=\"length\": файла $PAGE нет"
  bad "5.2 элемент id=\"length-value\": файла $PAGE нет"
  bad "5.3 у ползунка min=\"8\" и max=\"32\": файла $PAGE нет"
  echo "Задание 7"
  bad "7.1 кнопка «Сгенерировать» работает: файла $PAGE нет"
else
  echo "Задание 4"

  # 4.1 Есть кнопка с id="generate"
  if has_tag button generate; then
    ok "4.1 кнопка id=\"generate\": найден тег <button id=\"generate\">"
  elif has_id generate; then
    bad "4.1 кнопка id=\"generate\": id есть, но стоит не на <button>"
  else
    bad "4.1 кнопка id=\"generate\": в $PAGE нет тега с таким id"
  fi

  # 4.2 Есть элемент для пароля с id="password"
  if has_id password; then
    ok "4.2 элемент id=\"password\": найден тег с id=\"password\""
  else
    bad "4.2 элемент id=\"password\": в $PAGE нет тега с таким id"
  fi

  # 4.3 Есть кнопка с id="copy" и элемент подтверждения с id="copied"
  if has_tag button copy && has_id copied; then
    ok "4.3 кнопка id=\"copy\" и элемент id=\"copied\": оба найдены"
  elif ! has_tag button copy && ! has_id copied; then
    bad "4.3 кнопка id=\"copy\" и элемент id=\"copied\": нет ни кнопки, ни элемента"
  elif ! has_tag button copy; then
    bad "4.3 кнопка id=\"copy\" и элемент id=\"copied\": нет тега <button id=\"copy\">"
  else
    bad "4.3 кнопка id=\"copy\" и элемент id=\"copied\": нет тега с id=\"copied\""
  fi

  echo "Задание 5"

  # 5.1 Есть ползунок с id="length" (тег <input type="range">)
  SLIDER=$(get_tag input length)
  if [ -n "$SLIDER" ] && tag_has_attr "$SLIDER" type range; then
    ok "5.1 ползунок id=\"length\": найден тег <input type=\"range\" id=\"length\">"
  elif [ -n "$SLIDER" ]; then
    bad "5.1 ползунок id=\"length\": <input id=\"length\"> есть, но без type=\"range\""
  elif has_id length; then
    bad "5.1 ползунок id=\"length\": id есть, но стоит не на <input>"
  else
    bad "5.1 ползунок id=\"length\": в $PAGE нет тега с таким id"
  fi

  # 5.2 Есть элемент с id="length-value" для выбранной длины
  if has_id length-value; then
    ok "5.2 элемент id=\"length-value\": найден тег с id=\"length-value\""
  else
    bad "5.2 элемент id=\"length-value\": в $PAGE нет тега с таким id"
  fi

  # 5.3 У ползунка id="length" есть min="8" и max="32"
  if [ -z "$SLIDER" ]; then
    bad "5.3 у ползунка min=\"8\" и max=\"32\": нет тега <input id=\"length\">"
  elif tag_has_attr "$SLIDER" min 8 && tag_has_attr "$SLIDER" max 32; then
    ok "5.3 у ползунка min=\"8\" и max=\"32\": оба атрибута найдены"
  elif ! tag_has_attr "$SLIDER" min 8 && ! tag_has_attr "$SLIDER" max 32; then
    bad "5.3 у ползунка min=\"8\" и max=\"32\": нет ни min=\"8\", ни max=\"32\""
  elif ! tag_has_attr "$SLIDER" min 8; then
    bad "5.3 у ползунка min=\"8\" и max=\"32\": нет min=\"8\""
  else
    bad "5.3 у ползунка min=\"8\" и max=\"32\": нет max=\"32\""
  fi

  echo "Задание 7"

  # 7.1 После нажатия «Сгенерировать» в id="password" появляется пароль
  if ! command -v node >/dev/null; then
    bad "7.1 кнопка «Сгенерировать» работает: не найден node"
  elif WHY=$(node "$SCRIPT_DIR/check-generate.js" "$PAGE"); then
    ok "7.1 кнопка «Сгенерировать» работает: $WHY"
  else
    bad "7.1 кнопка «Сгенерировать» работает: $WHY"
  fi
fi

echo "Задание 8"

SITE_URL='https://urazovagulnar9-create\.github\.io/danial/'
REPO_URL='https://github\.com/urazovagulnar9-create/danial'

# Есть ли в деке ссылка <a href="$1"> (адрес - регулярное выражение).
has_link() {
  grep -qiE "<a[[:space:]][^>]*href=[\"']$1[\"']" "$DECK"
}

# Текст слайда с id="$1": от его открывающего тега до первого </section>.
slide_text() {
  awk -v id="$1" '
    !on && tolower($0) ~ ("<[a-z][a-z0-9]*[[:space:]][^>]*id=[\"\x27]" id "[\"\x27]") { on = 1 }
    on { print }
    on && tolower($0) ~ /<\/section>/ { exit }
  ' "$DECK"
}

if [ ! -f "$DECK" ]; then
  bad "8.1 ссылки на сайт и репозиторий: файла $DECK нет"
  bad "8.2 слайд id=\"proverka\" со словом КРАСНОЕ: файла $DECK нет"
  bad "8.3 последний слайд id=\"pyat\" с пятью <li>: файла $DECK нет"
else
  # 8.1 Есть ссылка на сайт и ссылка на репозиторий
  if has_link "$SITE_URL" && has_link "$REPO_URL"; then
    ok "8.1 ссылки на сайт и репозиторий: обе найдены"
  elif ! has_link "$SITE_URL" && ! has_link "$REPO_URL"; then
    bad "8.1 ссылки на сайт и репозиторий: нет ни одной"
  elif ! has_link "$SITE_URL"; then
    bad "8.1 ссылки на сайт и репозиторий: нет <a href=\"https://urazovagulnar9-create.github.io/danial/\">"
  else
    bad "8.1 ссылки на сайт и репозиторий: нет <a href=\"https://github.com/urazovagulnar9-create/danial\">"
  fi

  # 8.2 Есть слайд id="proverka", и в нём слово КРАСНОЕ
  PROVERKA=$(slide_text proverka)
  if [ -z "$PROVERKA" ]; then
    bad "8.2 слайд id=\"proverka\" со словом КРАСНОЕ: в $DECK нет тега с таким id"
  elif echo "$PROVERKA" | grep -q "КРАСНОЕ"; then
    ok "8.2 слайд id=\"proverka\" со словом КРАСНОЕ: слово найдено в слайде"
  else
    bad "8.2 слайд id=\"proverka\" со словом КРАСНОЕ: слайд есть, но слова КРАСНОЕ в нём нет"
  fi

  # 8.3 Последний слайд - id="pyat", в нём ровно пять тегов <li>
  LAST_SLIDE=$(grep -iE "<section[[:space:]>]" "$DECK" | tail -n 1)
  PYAT=$(slide_text pyat)
  LI_COUNT=$(echo "$PYAT" | grep -oiE "<li[[:space:]>]" | wc -l)
  if [ -z "$PYAT" ]; then
    bad "8.3 последний слайд id=\"pyat\" с пятью <li>: в $DECK нет тега с таким id"
  elif ! echo "$LAST_SLIDE" | grep -qiE "id=[\"']pyat[\"']"; then
    bad "8.3 последний слайд id=\"pyat\" с пятью <li>: слайд id=\"pyat\" есть, но он не последний"
  elif [ "$LI_COUNT" -ne 5 ]; then
    bad "8.3 последний слайд id=\"pyat\" с пятью <li>: тегов <li> в нём $LI_COUNT, а не 5"
  else
    ok "8.3 последний слайд id=\"pyat\" с пятью <li>: слайд последний, тегов <li> ровно 5"
  fi
fi

if [ "$FAIL" -eq 0 ]; then
  echo "ЗЕЛЁНОЕ"
else
  echo "КРАСНОЕ"
fi

[ "$FAIL" -eq 0 ]
