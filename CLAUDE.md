@../verox-ai/CLAUDE.md

# verox-l10n

Translation JSON files for Verox's web UI (`verox-webui`) — copied from `RoPieee/ropieee-l10n`. `en-US.json` is the master file: both the default language and the fallback when a specific translation is missing a key. Keys/subkeys are used by the software and must not be renamed.

Shared Verox/RoPieee ecosystem context (naming, branding, migration status, which repos are live) is imported above from `../verox-ai/CLAUDE.md`.

This repo is **public** (like its upstream `ropieee-l10n`) — community translators submit PRs directly against it.

**New keys: add them to `en-US.json` only** (Harry, 2026-10-12). Don't fill in the other languages yourself, even when you could: each translator picks up the new key for their own language later, and until then the web UI falls back to English. `TODO.md` (regenerated with `./check.sh todo`) lists the missing keys per language for them.

**Changed English text: remove the translations** (Harry, 2026-12-30; before, only when the meaning changed). When an existing key gets a different text in `en-US.json`, remove that key from every other language file and run `./check.sh todo`: `TODO.md` then lists it as missing, and the web UI shows the new English until translators catch up. `check.sh` can't detect an outdated translation on its own, only a missing or empty one, so this is the only signal translators get. Only a corrected typo or punctuation in the English leaves the other languages alone.

**Keep the forum post up to date** (Harry, 2027-01-01). The pinned topic "Help translate Verox" (https://community.verox.audio/t/46) shows where each language stands. After every merged translation PR, and after adding or changing about 10 texts or more, run `../verox-ai/scripts/translation-status --post`. It only replaces the table and its date in the first post, which doesn't need Harry's approval. Any other change to that post, and every reply, does. Editing doesn't notify anyone, so when there's a lot of new work, also propose a short reply in the topic.
