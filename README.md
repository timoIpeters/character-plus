# Character Plus

A better character selection for Farever: aliases, colored tags, sorting and filtering, number keys to pick a character, a hotkey to get back to it, and each character's play time, currencies and stats.

## Features

- **Aliases.** A name only you see, in brackets after the real name: `Senix [Main tank]`.
- **Tags.** A short colored badge per character, e.g. `TANK` or `HEAL`, in one of seven colors.
- **Sorting.** By manual order, name, alias, class, level or tag.
- **Filtering.** Show only the characters with one tag.
- **Your own order.** Move characters up, down or to a place of your choice.
- **Number keys.** Keys 1-8 select the character at that place; optionally they log in right away. Each character shows its number.
- **Back to character selection.** Press Home in the game to return to the character selection, like Esc → Main menu. It asks for confirmation first, unless you turn that off.
- **Stats card.** A card on the right of the character selection with two tabs, saved each time you log out, switch characters, change servers or quit.
  - **Account:** play time, currencies, rifts and jobs over all characters, the best rift, achievements, pets, mounts and gliders.
  - **Character:** play time, time on the current level, last played, currencies with earned and spent, progress bars for zones, masteries, achievements, recipes and infusions, rifts, crafting job levels and reputation.
  - A character shows stats, and counts for the account, once you have logged out with it with the mod installed.

All data stays on your PC. Nothing is sent to the game's server, and the real character names don't change.

## How to use

- **Right-click a character:** Alias…, Tag…, Tag color, Move up, Move down, Move to.
- **Select a character:** its saved stats appear in the panel on the right. Click a progress bar to see its list, switch to Missing to see only what's left, type in the search field to find an entry by name, click an entry to copy its name (handy for looking it up). Hover a pet, mount, glider, recipe, skill, mastery or infusion to see the game's own tooltip, and a reputation to see its next reward.
- **In the game:** press Home to return to the character selection. Rebind it in the settings.
- **Sort button** (top right of the character list): Sort by, Filter by tag, Reset sort and filter, Reset manual order.

## Settings

Esc → Mod Settings → Character Plus.

| Setting                                                            | Default |
|--------------------------------------------------------------------|---------|
| Select with number keys                                            | on      |
| Log in right away                                                  | off     |
| Reset sorting and filter (each time the character selection opens) | on      |
| Badge theme: Game, Outline or Soft                                 | Game    |
| Show stats panel                                                   | on      |
| Back to character selection (hotkey)                               | Home    |
| Ask before leaving                                                 | on      |

## Requirements

- HLX Core ([Nexus Mods](https://www.nexusmods.com/site/mods/2118) | [GitHub](https://github.com/hlx-framework/hlx-core))
- [Better Mod Settings](https://www.nexusmods.com/farever/mods/10) by xWink, for the settings page

## Installation

Install with Vortex, or extract the archive into the Farever game folder, so that the mod ends up in `<Farever folder>\hlx\mods\character-plus\`.

Your aliases, tags and order are stored in `hlx\config\character-plus\characters.json`, the saved stats in `snapshots.json` and the settings in `config.json` in the same folder.

## License

MIT, see `LICENSE`.
