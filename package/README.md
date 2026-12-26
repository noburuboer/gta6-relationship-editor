# Relationship Editor

Pick Jason and Lucia's relationship and the mod holds it: **Hot Together, Crazy in Love, Partners in Crime, Running on Empty**, or the game's own.

This is a [VISE](https://github.com/letilav0/VISE) Luau script for GTA VI **1.0.2.1**.

## Install

1. Install VISE: run `Install-VISE.cmd` from its runner bundle. It goes next to your runner's exe.
   Kelvaroq: add VISE for Kelvaroq as a script hook instead, and use the `scripts` folder beside the hook. Linux (VIctory-xmem, PengVIn): VISE's `Install-VISE.sh`, then `./install-linux.sh` from this archive copies the script.
2. Copy `scripts/relationship_editor.luau` into the `scripts` folder next to that exe.
3. Start the game.

## Step by step

1. Start the game and load your save. The relationship starts at **Game's own**, so the mod changes nothing yet.
2. Open **VISE Menu** with **Insert** (**F4** on older VISE installs), then go to **Extensions & Custom Menus › Relationship Editor**.
3. Click **Relationship: Game's own**. Each click moves to the next one: Game's own → Hot Together → Crazy in Love → Partners in Crime → Running on Empty → Game's own. Stop on the one you want.
4. Close the menu with the same key. The relationship changes at once: look at the pause menu's **JASON & LUCIA** page (**View**, or **V** on a keyboard).
5. Save the game. The mod also remembers your pick for the next start.

**Game's own** means the mod leaves the relationship alone. **Hold the picked relationship** switches the mod off.

## Hide the pop-ups

The game can still show a small notice on the right when something hurts the relationship. The one you picked stays: Relationship Editor holds it.

To hide it, open this in the game: **Settings › UI › HUD Notifications › Relationship › Off**.

## Uninstall

To uninstall, delete the file. Your saves keep the relationship the mod last held.

By **noburu** (Fluxer: noburu#5904): https://github.com/noburuboer/gta6-relationship-editor
