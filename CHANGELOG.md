# Changelog

All notable changes to Character Plus are documented in this file.

The format follows [Keep a Changelog](https://keepachangelog.com/en/1.1.0/),
and this project adheres to [Semantic Versioning](https://semver.org/spec/v2.0.0.html).

## [2.1.0] - 2026-12-04

### Added

- **Account** tab: mounts and gliders of the collection, each with its full list. Hovering a mount or glider shows the game's item tooltip, hovering a pet its portrait, name and description.
- **Character** tab: recipes learnt of all crafting jobs. The full list is grouped by job; a missing recipe taught by a recipe item shows that item's icon. Hovering a recipe shows the game's tooltip of the item it makes, with how the recipe is learnt and its level.
- **Character** tab: the masteries list shows the game's skill tooltip on each skill and the mastery tooltip on each mastery.
- **Character** tab: infusions learnt of all 18 infusion patterns. The full list is grouped by faction; hovering an infusion shows the game's skill tooltip. The Blackbird infusions, which the game can't give out yet, are marked "Soon".
- **Character** tab: reputation level of each faction, "Undiscovered" until the character meets it. Hovering a faction shows the next level's reward and the experience in the current level. Characters show it after their next save.
- Search field in every full list, next to All/Missing: shows only the entries whose name contains every word typed, or whole groups whose heading matches.

### Changed

- No game version limit: the mod stays enabled after game updates.
- Tags can be up to 10 characters long instead of 6.
- The stats card is centered in the screen's height.
- Full lists are as high as the character card, also when opened from the Account tab.
- Long names in full lists wrap onto a second line instead of running into the dot.
- In Missing mode the counts read missing/all, e.g. "74/291".

### Fixed

- Pets count the ones from the shop collection too, like the game's collection window.
- Pressing Enter to confirm an alias or tag no longer logs into the selected character.

## [2.0.1] - 2026-12-03

### Changed

- Supports Farever up to 0.3.1.32082. Newer game versions disable the mod until a tested release follows.

## [2.0.0] - 2026-11-28

### Added

- Hotkey **Home** returns to the character selection, like Esc → Main menu. Rebindable in the mod settings.
- The hotkey asks for confirmation first. Setting "Ask before leaving" (on by default) turns this off.
- Stats card on the right of the character selection, saved each time you log out, switch characters, change servers or quit:
  - **Account** tab: play time, currencies, rifts and jobs over all characters, the best rift, achievements and pets.
  - **Character** tab: play time, time on the current level, last played, currencies with earned and spent, progress bars for zones, masteries and achievements, rifts, and crafting job levels.
- Clicking a progress bar opens its full list. An All / Missing switch filters it, and clicking an entry copies its name.
- Setting "Show stats panel" (on by default) hides the card.

## [1.0.0] - 2026-11-26

### Added

- Aliases, colored tags with badge themes, sorting and filtering, manual order, and number keys to select or log in with a character.

[2.1.0]: https://github.com/timoIpeters/character-plus/releases/tag/v2.1.0
[2.0.1]: https://github.com/timoIpeters/character-plus/releases/tag/v2.0.1
[2.0.0]: https://github.com/timoIpeters/character-plus/releases/tag/v2.0.0
[1.0.0]: https://github.com/timoIpeters/character-plus/releases/tag/v1.0.0
