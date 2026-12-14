# Testing

There are no automated tests, CI, git hooks or skill evals. Changes are checked by hand.

## Scripts

Run from the repo root. None of these sends anything to Discord.

```bash
shellcheck skills/*/script/*.sh

cat > /tmp/agenda.json <<'JSON'
{"city": "Bauru/SP", "from": "2026-12-13", "to": "2026-12-19",
 "events": [{"name": "Show", "category": "Música", "date": "2026-12-13",
   "days": ["2026-12-13"], "time": "20h", "venue": "Teatro", "price": "Gratuito",
   "description": "Teste", "url": "https://example.com/show"}]}
JSON
ue=skills/dbiagi-ai-upcoming-events/script
$ue/build-page.sh /tmp/agenda.html < /tmp/agenda.json                # exit 0; prints the title
echo '{}' | $ue/build-page.sh /tmp/invalid.html                      # exit 2; lists every problem
$ue/send-link.sh --preview https://claude.ai/test < /tmp/agenda.json # exit 0; prints the message
```

Open `/tmp/agenda.html` in a browser to check the page: category filter, "Só gratuitos", "Minha lista", light and dark themes.

`send-link.sh --check` only checks dependencies and the webhook's format. It does not prove that the webhook works; only a real send does, and that posts to the channel.

## Installation

```bash
make -n install-skills                    # shows the commands without running them
make install-skills
ls -l ~/.claude/skills ~/.agents/skills   # each skill points to this repo
```

## Skills

Invoke the skill in a session and compare the result with its `SKILL.md`. For a changed `description`, also check that a natural request triggers the skill without naming it.
