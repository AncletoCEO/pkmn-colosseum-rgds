## ADDED Requirements

### Requirement: New Game on a new save slot without crashes
The Pokémon Colosseum port SHALL allow starting a new game from the title by choosing a new save slot (including when other slots are occupied) without closing or crashing, reaching the field with audio and a clean exit.

#### Scenario: New Game with a new slot and another occupied slot
- **WHEN** the player has at least one existing save in another slot and chooses New Game → the new save row in the slot picker
- **THEN** the port selects that slot, starts the new game, and reaches the field (`OUTSKIRT STAND`, floor 1) without SIGSEGV or unexpected close

#### Scenario: New Game with no previous saves
- **WHEN** there are no existing saves on the card
- **THEN** New Game starts the new game in the active slot without going through a crash and preserves normal save/load

#### Scenario: Coexistence with existing saves and XD
- **WHEN** the player installs the updated package with Colosseum saves and the XD package already present
- **THEN** the port preserves Colosseum saves/slots and XD data, and allows playing New Game, Continue, and saving without corruption
