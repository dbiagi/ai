#!/usr/bin/env bash
# Valida a agenda (JSON no stdin), gera a página e mostra no stdout o título do artifact.
#
#   build-page.sh saida.html < agenda.json
#
# Códigos de saída: 0 ok | 2 entrada ou uso inválido
set -euo pipefail

die() { echo "ERRO: $1" >&2; exit 2; }

[[ $# -eq 1 ]] || die "uso: build-page.sh saida.html < agenda.json"
command -v jq >/dev/null || die "dependência ausente: jq"
here=$(cd -- "$(dirname -- "${BASH_SOURCE[0]}")" && pwd -P)
tmp=$(mktemp -d)
trap 'rm -rf "$tmp"' EXIT
cat >"$tmp/input.json"
jq -e 'type == "object"' "$tmp/input.json" >/dev/null 2>&1 || die "o stdin não é um objeto JSON válido."

errors=$(jq -r '
  def text: type == "string" and test("\\S");
  def link: type == "string" and test("^https?://[^\\s<>]+$");
  def day: type == "string" and test("^\\d{4}-\\d{2}-\\d{2}$")
    and (. as $d | try (($d | strptime("%Y-%m-%d") | mktime | strftime("%Y-%m-%d")) == $d) catch false);
  def secs: strptime("%Y-%m-%d") | mktime;
  . as $in
  | ((.from | day) and (.to | day)) as $window
  | (if .city | text then empty else "city ausente" end),
    (("title", "filter") | select($in[.] != null and ($in[.] | text | not)) | "\(.) deve ser um texto, ou ficar de fora"),
    (if $window then
       ((.to | secs) - (.from | secs)) / 86400
       | if . < 0 then "to é anterior a from" elif . > 30 then "a janela passa de 31 dias" else empty end
     else "from/to devem ser datas AAAA-MM-DD" end),
    (if (.notes // []) | type == "array" and all(.[]; text) then empty else "notes deve ser uma lista de textos" end),
    (if (.sources // []) | type == "array" and all(.[]; type == "object" and (.name | text) and (.url | link))
     then empty else "sources deve ser uma lista de {name, url}" end),
    (if .events | type != "array" then "events deve ser uma lista"
     elif .events == [] then "events está vazio: sem eventos não há página"
     else
       (.events | map(select(type == "object")) | group_by(.category)[] | select(length > 5)
        | "mais de 5 eventos na categoria \(.[0].category)"),
       (.events | to_entries[] | .key as $i | .value
        | if type != "object" then "events[\($i)] deve ser um objeto"
          else
            (. as $e | ("name", "category", "time", "venue", "price", "description")
             | select($e[.] | text | not) | "events[\($i)].\(.) ausente"),
            (if .date | day | not then "events[\($i)].date deve ser AAAA-MM-DD"
             elif $window and (.date < $in.from or .date > $in.to)
             then "events[\($i)].date fora da janela" else empty end),
            (if (.days | type) == "array" and all(.days[]; day and (($window | not) or (. >= $in.from and . <= $in.to)))
             then empty else "events[\($i)].days deve listar datas AAAA-MM-DD dentro da janela, ou [] para o período todo" end),
            (if .url | link then empty else "events[\($i)].url deve ser um link http(s)" end)
          end)
     end)
' "$tmp/input.json") || die "não foi possível validar o JSON."
[[ -z "$errors" ]] || die "agenda inválida:"$'\n'"$errors"

# O título do artifact identifica a página: cidade + filtro + período.
title=$(jq -r '
  def br: strptime("%Y-%m-%d") | strftime("%d/%m/%Y");
  [(.title // "Agenda cultural de \(.city | split("/")[0])"), (.filter // empty), "\(.from | br) a \(.to | br)"]
  | join(", ") | gsub("\\s+"; " ")
' "$tmp/input.json")

# "<" vira < para que nenhum texto vindo da web feche a tag <script>.
jq -r --arg title "$title" --rawfile tpl "$here/../template/agenda.html" '
  ([(.title // "Agenda cultural de \(.city | split("/")[0])"), (.filter // empty)] | join(", ")) as $heading
  | (tojson | gsub("<"; "\\u003c")) as $data
  | $tpl | split("__TITLE__") | join($title | @html)
  | split("__HEADING__") | join($heading | @html)
  | split("__AGENDA__") | join($data)
' "$tmp/input.json" >"$tmp/page.html" || die "não foi possível gerar a página."
mv "$tmp/page.html" "$1"
echo "$title"
echo "OK: $1" >&2
