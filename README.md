# Pickup Interaction Toggle

Pickup Interaction Toggle is a The Binding of Isaac: Repentance mod that lets you toggle pickup interaction on demand. Press the configured key (default: N) to switch between normal pickup behavior and a blocking mode that pushes pickups away.

## Project Info

- Game: The Binding of Isaac: Repentance
- Mod type: Gameplay tweak (pickup interaction)

## Features

- Toggle pickup blocking on/off with a configurable hotkey.
- Push mode blocks pickup collection by pushing pickups away.
- Per-pickup whitelist via Mod Config Menu (MCM) for coins, keys, bombs, poop, and trinkets.
- On-screen status text with configurable display mode and duration.
- Settings and state persist via mod data.

## Behavior

- When enabled, pickups are pushed away and cannot be collected.
- By default, all pickups are blocked unless whitelisted.
- Only pickup collision is modified; item caps and items remain unchanged.

## Configuration

- Works without Mod Config Menu.
- With MCM installed, you can:
  - Change the toggle key.
  - Set per-subtype whitelist for supported pickup types.
  - Configure status text visibility and duration.

## Controls

- Default toggle key: N
- Optional alternate mode key (keyboard) defaults to Left Ctrl.
- Optional alternate mode trigger (controller) defaults to Right Trigger.

## Installation

1. Subscribe to the mod on the Steam Workshop or install it into your local mods folder.
2. Launch the game and enable the mod in the Mods menu.

## Notes

- Blocking uses push behavior (not phasing).
- The mod supports a set of modes (off, push unneeded, push all, phase unneeded, phase all) when configured through MCM.

## License

MIT. See [LICENSE](LICENSE).
