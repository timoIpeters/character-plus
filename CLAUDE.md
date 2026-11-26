# Character Plus

An HLX mod that improves the Farever character selection: local aliases, tags, sorting and filtering, quick connect by number keys, and an overview of each character's currencies, play time and stats saved while playing. Workspace layout, shared rules and tools: `../workbench/WORKSPACE.md`. How the character selection works: `../workbench/research/character-select.md`. `AUDITLOG.md` records decisions (D), findings (F), risks (R) and next steps (A).

- Build: `haxe compile.hxml` → `build/character-plus/character-plus.hl`. Test: `haxe test.hxml`. Once per clone: `git clone --depth 1 https://github.com/hlx-framework/hlx-core.git vendor/hlx-core` and `git config core.hooksPath .githooks`.
- Format: `../toolchain/hxformat.sh -s src -s tests -s tools` (style in `hxformat.json`). The pre-commit hook in `.githooks/` stops commits with unformatted `.hx` files.
- Code style: braces around every `if`/`else`/`for`/`while`/`try`/`catch` body. A blank line after a closed block when more code follows, before a block with more than one line (above its comment), and before a final `return` that follows two or more statements. No blank line after `{` or before `}`. The formatter keeps these blank lines but doesn't check them.
- `README.md` is the player-facing description (also used on Nexus Mods); build details stay here.
- Release: set the version in `src/characterplus/Version.hx`, run `./release.sh` (tests, build, `configFormats.json` via `formats.hxml`, zip) → `build/release/character-plus-<version>.zip` with `hlx/mods/character-plus/` inside. The zip carries the settings page, so Better Mod Settings shows it on the first start.
- All stored data is keyed by the character's `heroID`, never by name or list position. The real character name is never changed, only shown next to the alias.
- Coexists with More Settings (xWink), which hooks the same screen for deletion locks: don't replace a slot's `onClick`, keep the slot's top-right corner free; the sort button sits left of its header lock button when it is there.
- Logic that doesn't touch the game (sorting, storage, formatting) lives in its own classes and is tested in `tests/`.
- Features that can only be checked in the game get a section in `TESTABLE.md`. The user tests them on the PC.
- `AUDITLOG.md` and `TESTABLE.md` are internal dev logs: keep them up to date locally, but never commit them (they are not in the `.gitignore` whitelist).
