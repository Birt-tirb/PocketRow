# Pocket Row

Keep three favorite items at the top of the default Combined Backpack in **World of Warcraft: Forever**. Your Hearthstone starts in the first slot. Pin food, potions, or other items beside it so they're always in the same place, even after sorting your bags.

![Combined Backpack with a pinned Hearthstone, two empty shortcuts, and the full-width search field](media/01-combined-backpack.png)

## Using Pocket Row

- Drag an item from your bags onto a **+** to pin it, or drop it on an occupied shortcut to replace it. The original stack stays in your bags.
- Left-click a shortcut to use it. Right-click to unpin it. Use and edit shortcuts outside combat.
- When you run out, the shortcut turns grey and shows **0**. It lights up again when you get more. Each character has their own pins.
- The search field stretches to the sort button. Type `/pocketrow searchscale 125` to enlarge it. Choose a whole percentage from 75 to 150, or use `/pocketrow searchscale default` to go back to 100%.

![Hovering an empty Pocket Row slot shows where to drag an item](media/02-pin-a-shortcut.png)

## Installation

Download the Pocket Row ZIP from [GitHub Releases](https://github.com/Birt-tirb/PocketRow/releases/latest) and extract the enclosed `PocketRow` folder into `World of Warcraft/_forever_/Interface/AddOns/`. Enable Pocket Row in the character selection screen's AddOns menu. Open the **Combined Backpack** using the keyboard and mouse bag layout.

## Development

The addon targets Forever 1.60.1 (interface 16001). Run `python package.py` to build the install ZIP in `dist/`. For the offline Lua 5.1 interaction tests, install Lupa with `python -m pip install lupa` and run `python tests/test_pocketrow.py`.

## License

Pocket Row is released under the [MIT License](LICENSE).
