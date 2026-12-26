"""Builds this repository's mod (MOD names it) from src/relationship.luau: scripts/*.luau, mods.json, and the release files
in dist/: <Mod>-<version>.zip (the script, to copy by hand), <Mod>-<version>-EasySetup.zip (setup/: finds the runner,
installs VISE, puts the script in place), and SHA256SUMS.txt over them. src/relationship.luau is shared with the
other mod (No Relationship and Relationship Editor know of each other).

    python tools/build.py            the release build
    python tools/build.py --test     Relationship Editor with its test tools on (dist/*-test*.zip)
"""
import hashlib
import json
import pathlib
import re
import sys
import zipfile

ROOT = pathlib.Path(__file__).resolve().parent.parent
VERSION = (ROOT / 'VERSION').read_text(encoding='utf-8').strip()
TEST = '--test' in sys.argv
URL = 'https://github.com/' + (ROOT / 'REPO').read_text(encoding='utf-8').strip()

NO_RELATIONSHIP_HEADER = '''-- No Relationship {version}: Jason and Lucia stay Hot Together. Nothing the
-- game counts makes their relationship worse: the mod puts it back the next frame.
-- A VISE Luau script for GTA VI 1.0.2.1.
--
-- VISE Menu (Insert or F4) > Extensions & Custom Menus > No Relationship switches
-- it off and shows the relationship. vise.log lines start with "no relationship: ".
-- With Relationship Editor installed too, the editor decides and No Relationship waits.
--
-- By noburu (Fluxer: noburu#5904). {url}

local EDITION = "no_relationship"
local VERSION = "{version}"

-- Settings: what the mod starts with. The menu's switch, once used, wins (it
-- is remembered).
local SETTINGS = {{
	-- true: they stay Hot Together. false: the game's own relationship.
	enabled = true,
}}

'''

EDITOR_HEADER = '''-- Relationship Editor {version}: pick Jason and Lucia's relationship and the mod
-- holds it: Hot Together, Crazy in Love, Partners in Crime, Running on Empty, or
-- the game's own. A VISE Luau script for GTA VI 1.0.2.1.
--
-- VISE Menu (Insert or F4) > Extensions & Custom Menus > Relationship Editor:
-- click "Relationship" to pick the next one. vise.log lines start with
-- "relationship editor: ".
--
-- By noburu (Fluxer: noburu#5904). {url}

local EDITION = "editor"
local VERSION = "{version}"

-- Settings: what the mod starts with. The menu's choices, once used, win
-- (they are remembered).
local SETTINGS = {{
	-- true: the picked relationship is held. false: the game's own relationship.
	hold = true,
	-- "game", "hot_together", "crazy_in_love", "partners_in_crime" or
	-- "running_on_empty".
	choice = "game",
	-- true: a second menu page with test tools, to find which value shows which
	-- relationship.
	test_tools = {test_tools},
}}

'''

EASY_README = '''# {name} {version}: Easy Setup

{tagline}

1. Extract this ZIP (right-click it, then Extract All).
2. Double-click **Install {name}.cmd**.
3. Pick your runner when the setup asks. It finds the 60+ runners VISE supports (VODKA, VODKA-RDNA, LarpCity / CNF-Larp, Larp-AMD, VIctory-Bogdy, GIMZZY, ReVive, DarlingLucia, Clancy, JustCity, Kestrel-Next, CoinTosser, Hustler, ...), wherever your launcher keeps them, and VISE for Kelvaroq (Kelvaroq and Coroq). **B** picks another folder and **A** installs into every runner it found. You can also drop the runner's folder onto the .cmd.
4. Start the game. A notice says {name} is on. **VISE Menu** (Insert or F4) > **Extensions & Custom Menus** > **{name}** has its switches.

On Linux (VIctory-xmem, PengVIn): install VISE with its own `Install-VISE.sh`, then run `./install-linux.sh` from this folder.

## What the setup does

1. It finds your runner. Any launcher or build works, and the setup needs none of its own.
2. It installs or updates **VISE**, the mod loader. It downloads the newest Windows runner bundle from [VISE's releases](https://github.com/letilav0/VISE/releases), checks its SHA-256 against VISE's `SHA256SUMS.txt`, and runs VISE's own installer for your runner's folder.
3. It copies `scripts/{file}` into the runner's `scripts` folder.

The setup changes nothing else and needs no administrator rights. `setup.log` lists what it did.

## Hide the pop-ups

{what}

To hide it, open this in the game: **Settings > UI > HUD Notifications > {switch} > Off**. The setup shows this at the end too.

## Update or remove

Run the setup again to update VISE. **Uninstall {name}.cmd** removes the mod; VISE stays.

Windows may show "Windows protected your PC" because the file came from the internet. Click **More info**, then **Run anyway**. `setup.ps1` is plain text if you want to read it first.

Kelvaroq and Coroq load VISE as a script hook instead (VISE's `docs/kelvaroq.md`). The setup finds that hook's folder and puts the mod in its `scripts` folder; it does not install VISE there.

Without the setup: install VISE, then copy `scripts/{file}` into the `scripts` folder next to your runner's exe.

By **noburu** (Fluxer: noburu#5904): {url}
'''

MODS = [
    {
        'dir': 'no-relationship',
        'file': 'no_relationship.luau',
        'header': NO_RELATIONSHIP_HEADER,
        'zip': 'NoRelationship',
        'tagline': 'Jason and Lucia stay Hot Together: nothing the game counts makes their relationship worse.',
        'notice': {
            'title': 'WANT TO HIDE THE RELATIONSHIP POP-UPS?',
            'text': [
                'The game can still show a small notice on the right when something',
                'hurts the relationship. It changes nothing: they stay Hot Together.',
                'To hide it, open this in the game (you only do it once):',
            ],
            'switch': 'Relationship',
        },
        'what': 'The game can still show a small notice on the right when something hurts the relationship. With No Relationship on, it changes nothing: Jason and Lucia stay Hot Together.',
        'together': 'Relationship Editor is installed here too. While it holds the picked relationship, No Relationship waits. '
                    'Remove one of them if you want only the other.',
        'manifest': {
            'id': 'no-relationship',
            'name': 'No Relationship',
            'description': "Jason and Lucia's relationship stays Hot Together (4/4). Nothing the game counts makes it "
                           'worse. Switch it off in VISE Menu (Insert or F4) > Extensions & Custom Menus > No Relationship.',
        },
    },
    {
        'dir': 'relationship-editor',
        'file': 'relationship_editor.luau',
        'header': EDITOR_HEADER,
        'zip': 'RelationshipEditor',
        'tagline': "Pick Jason and Lucia's relationship in the VISE menu: the mod holds it.",
        'notice': {
            'title': 'WANT TO HIDE THE RELATIONSHIP POP-UPS?',
            'text': [
                'The game can still show a small notice on the right when something',
                'hurts the relationship. The one you picked stays: the mod holds it.',
                'To hide it, open this in the game (you only do it once):',
            ],
            'switch': 'Relationship',
        },
        'what': 'The game can still show a small notice on the right when something hurts the relationship. The one you picked stays: Relationship Editor holds it.',
        'together': 'No Relationship is installed here too. While Relationship Editor holds the picked relationship, No Relationship waits.',
        'manifest': {
            'id': 'relationship-editor',
            'name': 'Relationship Editor',
            'description': "Pick Jason and Lucia's relationship: Hot Together, Crazy in Love, Partners in Crime, "
                           "Running on Empty or the game's own. The mod holds what you pick. "
                           'VISE Menu (Insert or F4) > Extensions & Custom Menus > Relationship Editor.',
        },
    },
]


ONLY = (ROOT / 'MOD').read_text(encoding='utf-8').strip()


def check_structure(path: pathlib.Path) -> None:
    """Block keywords and brackets balance (a rough parse; strings and comments skipped)."""
    src = path.read_text(encoding='utf-8')
    src = re.sub(r'--\[(=*)\[[\s\S]*?\]\1\]', '', src)
    src = re.sub(r'--[^\n]*', '', src)
    src = re.sub(r'"(?:[^"\\\n]|\\.)*"|\'(?:[^\'\\\n]|\\.)*\'', '""', src)
    tokens = re.findall(r'""|0x[0-9A-Fa-f]+|\d+(?:\.\d+)?|[A-Za-z_][A-Za-z0-9_]*|[(){}\[\]]|\+=|-=|==|~=|<=|>=|\.\.|[=,<>+\-*/%#:;.]', src)
    expr_before = {'=', '(', ',', 'return', '{', '[', 'and', 'or', 'not', '..', '+=', '==', '~=', '<', '>', '<=', '>=', '+', '-', '*', '/'}
    stack, thens, brackets, prev = [], [], [], None
    for t in tokens:
        if t == 'function':
            stack.append(t)
        elif t == 'if':
            thens.append('expr' if prev in expr_before else 'stmt')
        elif t == 'elseif':
            thens.append('elseif')
        elif t == 'then':
            if thens.pop() == 'stmt':
                stack.append('if')
        elif t in ('do', 'repeat'):
            stack.append(t)
        elif t == 'until':
            assert stack.pop() == 'repeat', path
        elif t == 'end':
            assert stack, f'{path}: end without a block'
            stack.pop()
        elif t in '([{':
            brackets.append(t)
        elif t in ')]}':
            assert {'(': ')', '[': ']', '{': '}'}[brackets.pop()] == t, path
        prev = t
    assert not stack and not brackets and not thens, f'{path}: unbalanced {stack} {brackets} {thens}'


def linux_info(path: str) -> zipfile.ZipInfo:
    """A ZIP entry that unzip and most Linux archive tools extract as executable (rwxr-xr-x)."""
    info = zipfile.ZipInfo(path, date_time=(2026, 1, 1, 0, 0, 0))
    info.external_attr = (0o100755 << 16)
    info.create_system = 3
    info.compress_type = zipfile.ZIP_DEFLATED
    return info


def main() -> None:
    body = (ROOT / 'src' / 'relationship.luau').read_text(encoding='utf-8')
    dist = ROOT / 'dist'
    dist.mkdir(exist_ok=True)
    for mod in MODS:
        if mod['dir'] != ONLY:
            continue
        header = mod['header'].format(version=VERSION, test_tools='true' if TEST else 'false', url=URL)
        out_dir = ROOT
        script = out_dir / 'scripts' / mod['file']
        script.parent.mkdir(parents=True, exist_ok=True)
        script.write_text(header + body, encoding='utf-8', newline='\n')
        check_structure(script)
        assert script.stat().st_size <= 262144, f'{script} is over VISE\'s 256 KiB limit'
        manifest = {
            'schema': 'vise.mod_package.v1',
            **mod['manifest'],
            'version': VERSION,
            'author': (ROOT / 'AUTHOR').read_text(encoding='utf-8').strip(),
            'type': 'luau',
            'target_build': '1.0.2.1',
            'vise_abi': '1.1',
            'files': [f"scripts/{mod['file']}"],
            'requires_libs': ['menu_bridge'],
            'hotkeys': {},
        }
        (out_dir / 'mods.json').write_text(json.dumps(manifest, indent=2) + '\n', encoding='utf-8', newline='\n')
        other = next(m for m in MODS if m is not mod)
        name = mod['manifest']['name']
        linux = (ROOT / 'setup' / 'install-linux.sh.in').read_text(encoding='utf-8')
        notice = mod.get('notice') or {'title': '', 'text': [], 'switch': ''}
        assert not set('"$`\\') & set(notice['title'] + ''.join(notice['text']) + notice['switch']), 'the notice goes into double quotes in install-linux.sh'
        for key, value in (('{notice_title}', notice['title']), ('{notice_switch}', notice['switch']),
                           ('{notice_text}', '\n'.join(f'    echo "   {line}"' for line in notice['text'])),
                           ('{name}', name), ('{file}', mod['file']), ('{other}', other['file']), ('{together}', mod['together'])):
            linux = linux.replace(key, value)
        assert '{' + 'name}' not in linux and chr(13) not in linux
        suffix = '-test' if TEST else ''
        zip_path = dist / f"{mod['zip']}-{VERSION}{suffix}.zip"
        with zipfile.ZipFile(zip_path, 'w', zipfile.ZIP_DEFLATED) as z:
            z.write(ROOT / 'mods.json', 'mods.json')
            z.write(ROOT / 'package' / 'README.md', 'README.md')
            z.write(script, f"scripts/{mod['file']}")
            z.write(ROOT / 'LICENSE', 'LICENSE')
            z.writestr(linux_info('install-linux.sh'), linux)
        print(f'{zip_path.relative_to(ROOT)}  ({script.stat().st_size} bytes of script)')

        # Easy Setup: one folder with the two launchers, the PowerShell setup, its settings and the script.
        setup_json = {
            'name': name,
            'version': VERSION,
            'file': mod['file'],
            'zip': mod['zip'],
            'tagline': mod['tagline'],
            'other': other['file'],
            'together': mod['together'],
            'notice': notice,
            'repo': (ROOT / 'REPO').read_text(encoding='utf-8').strip(),
        }
        top = f"{mod['zip']}-{VERSION}{suffix}-EasySetup/"
        cmd = (ROOT / 'setup' / 'Install.cmd.in').read_text(encoding='ascii')
        setup_ps1 = (ROOT / 'setup' / 'setup.ps1').read_bytes()
        assert all(b < 128 for b in setup_ps1), 'setup.ps1 must stay ASCII (Windows PowerShell 5.1 reads it as ANSI)'
        easy_path = dist / f"{mod['zip']}-{VERSION}{suffix}-EasySetup.zip"
        with zipfile.ZipFile(easy_path, 'w', zipfile.ZIP_DEFLATED) as z:
            z.writestr(top + f'Install {name}.cmd', cmd.replace('{name}', name).replace('{args}', ''))
            z.writestr(top + f'Uninstall {name}.cmd', cmd.replace('{name}', name).replace('{args}', '-Uninstall '))
            z.writestr(top + 'setup.ps1', setup_ps1.replace(b'\r\n', b'\n').replace(b'\n', b'\r\n'))
            z.writestr(top + 'setup.json', json.dumps(setup_json, indent=2) + '\n')
            z.write(script, top + f"scripts/{mod['file']}")
            z.writestr(top + 'README.md', EASY_README.format(name=name, version=VERSION, tagline=mod['tagline'], file=mod['file'], url=URL, what=mod['what'], switch=notice['switch']))
            z.write(ROOT / 'LICENSE', top + 'LICENSE')
            z.writestr(linux_info(top + 'install-linux.sh'), linux)
        print(f'{easy_path.relative_to(ROOT)}')

    # The release's checksums: the Easy Setup reads them to find a newer release of the mod.
    if not TEST:
        lines = []
        for f in sorted(dist.glob(f'*-{VERSION}*.zip')):
            if '-test' not in f.name:
                lines.append(f'{hashlib.sha256(f.read_bytes()).hexdigest()}  {f.name}')
        (dist / 'SHA256SUMS.txt').write_text('\n'.join(lines) + '\n', encoding='ascii', newline='\n')
        print('dist/SHA256SUMS.txt')


if __name__ == '__main__':
    main()
