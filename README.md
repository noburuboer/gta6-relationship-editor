<p align="center"><img src="assets/social-preview.png" alt="Relationship Editor for GTA VI" width="100%"></p>

<h3 align="center">Choose how Jason and Lucia get along.</h3>

<p align="center">A <a href="https://github.com/letilav0/VISE">VISE</a> mod for GTA VI's <b>relationship</b> between Jason and Lucia.<br>Pick it in the menu and the mod holds it. It works on every PC port VISE supports (VODKA, LarpCity, Larp-AMD, VIctory-Bogdy, GIMZZY, ReVive, Kelvaroq, xmem on Linux, ...) and comes with a one-click Easy Setup.</p>

<p align="center"><a href="https://github.com/noburuboer/gta6-relationship-editor/releases/latest"><b>Download the latest release</b></a> · <a href="https://github.com/noburuboer/gta6-no-relationship">No Relationship</a> · <a href="https://github.com/noburuboer/gta6-honor-editor">Honor Editor</a></p>

<p align="center"><img src="assets/milestone-700.png" alt="Thank you for 700 downloads" width="75%"></p>

<p align="center"><sub>Thank you to everyone who downloaded it, starred it and told others. If it helped you, a ⭐ on GitHub helps other players find it.</sub></p>

## What it does

- In the VISE menu you pick Jason and Lucia's relationship: **Hot Together, Crazy in Love, Partners in Crime, Running on Empty**, or the game's own.
- The mod holds what you pick. Whatever the game counts for or against them, the relationship stays the one you picked.
- Your pick is remembered between game starts.
- While the story itself locks the relationship for a scene, the mod waits and takes over again after it.

If you just want them to always be Hot Together, **[No Relationship](https://github.com/noburuboer/gta6-no-relationship)** does that with no setting up.

## The four relationships

You see the relationship in the pause menu (**View**, or **V** on a keyboard) on the **JASON & LUCIA** page.

<table align="center">
<tr>
<td align="center" width="25%"><img src="assets/hearts/hot.png" width="80" alt=""><br><b>Hot Together</b><br><sub>4/4 · value 86 to 100</sub></td>
<td align="center" width="25%"><img src="assets/hearts/crazy.png" width="80" alt=""><br><b>Crazy in Love</b><br><sub>3/4 · value 61 to 85</sub></td>
<td align="center" width="25%"><img src="assets/hearts/partners.png" width="80" alt=""><br><b>Partners in Crime</b><br><sub>2/4 · value 21 to 60</sub></td>
<td align="center" width="25%"><img src="assets/hearts/empty.png" width="80" alt=""><br><b>Running on Empty</b><br><sub>1/4 · value 0 to 20</sub></td>
</tr>
</table>

The game keeps the relationship as a value from 0 to 100 and shows one of these four for it. Relationship Editor lets the value move inside the range of your pick and brings it back to the middle of that range when the game takes it out (Hot Together: back to 100).

## Works with

Every PC port VISE supports, with any launcher or none. All it needs is GTA VI **1.0.2.1** and [VISE](https://github.com/letilav0/VISE) (0.5 or newer; the Easy Setup installs the newest).

| Port | Install |
| --- | --- |
| **VODKA**, **VODKA-RDNA** | Easy Setup, or VODKA's own **Mods › VISE** tab and the script by hand |
| **LarpCity / CNF-Larp**, **Larp-AMD**, Smoothlarp, larp-more-better | Easy Setup (it picks the `bin` folder with `larp.exe`) |
| **VIctory-Bogdy** | Easy Setup (it finds the version the VIctory-Bogdy Launcher uses) |
| **GIMZZY**, **ReVive**, **DarlingLucia**, **Clancy**, **JustCity**, **Kestrel-Next**, Palmline, ReVIctory, Vesper, Darner, Foxhound, CoinTosser, LarpSandwich, LMB, Hustler, Yotikz, ViBox and the other runners VISE knows (60+) | Easy Setup |
| **Kelvaroq**, **Coroq** | Add VISE for Kelvaroq as a script hook ([VISE's guide](https://github.com/letilav0/VISE/blob/main/docs/kelvaroq.md)), then the Easy Setup puts the mod beside the hook |
| **VIctory-xmem / xmem**, **PengVIn** (Linux) | Install VISE with its `Install-VISE.sh`, then run `./install-linux.sh` from the release |

Tested in the game on VODKA; the other ports run the same VISE and the same game build.

## Did it work on your port?

Tell other players on **[Relationship Editor on PortWatch](https://portwatch-vi.xyz/mods/#relationship-editor)**: click **Did it work?**, pick the build you played on and answer. Every answer puts your port on the mod's compatibility list.

## Install

### Easy Setup (recommended)

1. Download `RelationshipEditor-…-EasySetup.zip` from the [latest release](https://github.com/noburuboer/gta6-relationship-editor/releases/latest).
2. Extract it (right-click it, then **Extract All**).
3. Double-click **Install Relationship Editor.cmd**.
4. Pick your runner when the setup asks, then start the game.

The setup:
- finds your runner (any of the ports above) wherever your launcher keeps it, or the VISE for Kelvaroq hook;
- installs or updates [VISE](https://github.com/letilav0/VISE) from its official releases, after checking the download's SHA-256 against VISE's own list (not for Kelvaroq, whose VISE hook has its own bundle);
- puts the mod in place, and shows how to [hide the game's pop-ups](#hide-the-pop-ups).

It needs no admin rights and changes nothing outside the runner's folder. **Uninstall Relationship Editor.cmd** removes the mod again.

> If Windows shows "Windows protected your PC", click **More info**, then **Run anyway**. The setup is a plain-text PowerShell script (`setup.ps1`) that you can read first.

### By hand

1. Install VISE: download `VISE-Runner-Bundle-…-windows-x64.zip` from [its releases](https://github.com/letilav0/VISE/releases), extract it and run `Install-VISE.cmd`.
2. Copy `scripts/relationship_editor.luau` from `RelationshipEditor-….zip` into the `scripts` folder next to your runner's exe.
   Kelvaroq: into the `scripts` folder beside `vise_kelvaroq_hook.dll`. Linux: `./install-linux.sh` does it for you.
3. Start the game.
4. Optional: [hide the pop-ups](#hide-the-pop-ups).

## How to use it, step by step

1. **Start the game and load your save.** A notice shows what the relationship is set to. At first it is **Game's own**, which means the mod changes nothing yet.
2. **Press Insert** to open VISE Menu (**F4** on older VISE installs; on a controller **LB + D-pad right**). Go to **Extensions & Custom Menus**, then **Relationship Editor**. You will see:
   ```
   Hold the picked relationship   [on]
   Relationship: Game's own
   Show the relationship
   ```
3. **Click "Relationship: Game's own".** Each click moves to the next one:
   ```
   Game's own → Hot Together → Crazy in Love → Partners in Crime → Running on Empty → Game's own …
   ```
   Keep clicking until it shows the one you want, for example **Relationship: Crazy in Love**. A notice confirms each change.
4. **Close the menu** with the same key. The relationship changes at once. To check it, open the pause menu's **JASON & LUCIA** page, or click **Show the relationship**.
5. **Save the game.** The mod also remembers your pick the next time you start the game.

**Good to know**
- **Game's own** means the mod leaves the relationship alone, and the game's normal system works.
- To turn the mod off, switch off **Hold the picked relationship**.

## Hide the pop-ups

The game can still show a small notice on the right when something hurts the relationship. The one you picked stays: Relationship Editor holds it.

To hide it, open this in the game:

> **Settings › UI › HUD Notifications › Relationship › Off**

It is the game's own setting, so it works on every port. You only do it once, and you can switch it back on in the same place.

## FAQ

**Which launchers and builds does it work with?**
All ports VISE supports, with any launcher or with none: see [Works with](#works-with). All you need is GTA VI **1.0.2.1** and VISE.

**I still see a relationship notice. Does the mod work?**
Yes, as long as you picked a relationship. It is only the game's notice, and the picked one stays. You can [hide the pop-ups](#hide-the-pop-ups).

**I can't find the menu.**
VISE 0.6 and newer open their menu with **Insert** (an older VISE that was updated keeps **F4**). On a controller: **LB + D-pad right**. Then **Extensions & Custom Menus**. `vise.log` beside your runner's exe has a line starting with `relationship editor: ` once the mod runs.

**Does it change my save?**
The game saves the relationship the mod holds. If you uninstall the mod, your saves keep it and the game takes over from there.

**What if No Relationship is installed too?**
While Relationship Editor holds a relationship, No Relationship waits. Keep only the one you want.

**Is it single-player only?**
Yes. It only touches your own story save.

## How it works

Jason and Lucia's relationship is one value from 0 to 100 in the game's player manager. A moment after it changes, the game works out which of the four relationships it shows. Relationship Editor writes the picked range back on the next frame when the game takes the value out of it. It does not patch the game or its files.

| Relationship | Value range | Value written |
| --- | --- | --- |
| Hot Together (4/4) | 86 to 100 | 100 |
| Crazy in Love (3/4) | 61 to 85 | 73 |
| Partners in Crime (2/4) | 21 to 60 | 40 |
| Running on Empty (1/4) | 0 to 20 | 10 |

| Native (rage.tools name) | Hash | Use |
| --- | --- | --- |
| `PLAYER::_GET_RELATIONSHIP_VALUE` | `0x90E741FD01D39097` | reads the value (0 to 100) |
| `PLAYER::_SET_RELATIONSHIP_VALUE` | `0xE511D254B392363D` | writes the value |
| `PLAYER::_GET_RELATIONSHIP_STATE` | `0x079CC8ACD422F8FD` | the relationship the game shows (0 to 3) |
| `PLAYER::_IS_PROTAGONIST_RELATIONSHIP_LEVEL_LOCKED` | `0x7FDE211BF54D8DD8` | the story locks it: the mod waits |
| `PLAYER::_IS_PROTAGONIST_RELATIONSHIP_LEVEL_SUPPRESSED` | `0xD91F18C8268DCF73` | the story suppresses it: the mod waits |

The ranges were measured in the game with its own state, the same going up and down. Set `test_tools = true` at the top of the script to get a test page that sweeps every value and logs where the relationship changes. The mod never calls the natives that change the save for good (`_LOCK_PROTAGONIST_RELATIONSHIP_LEVEL`, `_PERMANENTLY_SUPPRESS_PROTAGONIST_RELATIONSHIP`, `_SET_RELATIONSHIP_STATE`), and it leaves the limits the story puts on the value alone.

To build: `src/relationship.luau` is the script body, which it shares with No Relationship, and `setup/` holds the Easy Setup (`setup.ps1` for Windows, `install-linux.sh.in` for Linux). `python tools/build.py` writes `scripts/relationship_editor.luau`, the release ZIPs and `SHA256SUMS.txt` to `dist/`. `--test` builds it with the test tools on.

## Credits

- **noburu**: the mod. Fluxer: `noburu#5904`. GitHub: [@noburuboer](https://github.com/noburuboer)
- [VISE](https://github.com/letilav0/VISE) by letilav0 and contributors: the script runtime, its menu and its installer
- [rage.tools GTA VI natives](https://github.com/ragetools/vi-natives): the research behind the natives

## License

MIT, see [LICENSE](LICENSE).

This repository holds no game files. It is not affiliated with or endorsed by Rockstar Games or Take-Two Interactive. Grand Theft Auto VI and its logo are trademarks of Take-Two Interactive Software, Inc.
