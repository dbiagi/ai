#!/usr/bin/env bash
# Envia ao webhook do Discord uma mensagem com a cidade, o período e o link da página da agenda.
#
#   send-link.sh --check                        verifica dependências e webhook, sem enviar
#   send-link.sh --preview <url> < agenda.json  mostra a mensagem, sem enviar
#   send-link.sh <url> < agenda.json            envia e mostra uma cópia
#
# Usa só city, from, to e filter do JSON. A agenda em si é validada pelo build-page.sh.
#
# Códigos de saída: 0 ok | 2 entrada ou uso inválido | 3 webhook ausente/inválido | 4 falha no envio
set -euo pipefail
set +x # a URL do webhook é um segredo: nunca deixar o trace imprimi-la

die() { echo "ERRO: $2" >&2; exit "$1"; }

require_webhook() {
  local re='^https://((ptb|canary)\.)?(discord|discordapp)\.com/api/(v[0-9]+/)?webhooks/[0-9]+/[A-Za-z0-9_-]+$'
  [[ -n "${DISCORD_EVENTS_WEBHOOK_URL:-}" ]] || die 3 "DISCORD_EVENTS_WEBHOOK_URL não está definida."
  [[ "$DISCORD_EVENTS_WEBHOOK_URL" =~ $re ]] || die 3 "DISCORD_EVENTS_WEBHOOK_URL não parece um webhook do Discord."
}

for bin in curl jq; do
  command -v "$bin" >/dev/null || die 2 "dependência ausente: $bin"
done

mode=send
case "${1:-}" in
  --check) require_webhook; echo "OK: webhook configurado."; exit 0 ;;
  --preview) mode=preview; shift ;;
esac
[[ $# -eq 1 ]] || die 2 "uso: send-link.sh [--preview] <url> < agenda.json"
url=$1
[[ "$url" =~ ^https://claude\.ai/[^[:space:]\<\>]+$ ]] || die 2 "a URL deve ser o link da página em https://claude.ai/."
[[ $mode == preview ]] || require_webhook

tmp=$(mktemp -d)
trap 'rm -rf "$tmp"' EXIT

jq --arg url "$url" '
  def line: gsub("\\s+"; " ") | .[:200] | gsub("(?<c>[\\\\*_~`|\\[\\]<>])"; "\\" + .c);
  def br: strptime("%Y-%m-%d") | strftime("%d/%m/%Y");
  {
    allowed_mentions: {parse: []},
    content: ("🎭 **Agenda cultural: \(.city | line)\(if .filter then ", " + (.filter | line) else "" end)**\n"
      + "📅 \(.from | br) a \(.to | br)\n"
      + "🔗 \($url)")
  }
' >"$tmp/body.json" 2>/dev/null && [[ -s "$tmp/body.json" ]] ||
  die 2 "o stdin deve ser o JSON da agenda, com city, from e to (AAAA-MM-DD)."

show() { jq -r .content "$tmp/body.json"; }

if [[ $mode == preview ]]; then
  show
  echo "PRÉVIA: nada foi enviado." >&2
  exit 0
fi

# A URL vai por stdin (--config -) para não aparecer na lista de processos.
post() {
  printf 'url = "%s?wait=true"\n' "$DISCORD_EVENTS_WEBHOOK_URL" |
    curl --silent --max-time 30 --config - \
      --header 'Content-Type: application/json' --data-binary "@$tmp/body.json" \
      --output "$tmp/response.json" --write-out '%{http_code}'
}

for attempt in 1 2; do
  : >"$tmp/response.json"
  # Erro de rede não é repetido: a mensagem pode ter chegado.
  status=$(post) || die 4 "falha de rede ao chamar o Discord; confira o canal antes de reenviar."
  [[ $status == 429 && $attempt == 1 ]] || break
  wait_s=$(jq -r '(.retry_after // 5) | ceil' "$tmp/response.json" 2>/dev/null) || wait_s=5
  [[ $wait_s =~ ^[0-9]+$ ]] || wait_s=5
  ((wait_s <= 60)) || break
  sleep "$wait_s"
done
if [[ $status != 2* ]]; then
  reason=$(jq -r '.message // empty' "$tmp/response.json" 2>/dev/null) || reason=
  die 4 "o Discord respondeu HTTP $status${reason:+ ($reason)}."
fi

show
echo "ENVIADO." >&2
