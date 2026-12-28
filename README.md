# Cherry Graphics for Dirt Town

A graphics mod for Dirt Town (the main game, not Playtest). New ground textures, sky, water, lighting, depth of field and motion blur. You don't need ReShade.

## Download

### [Download Cherry Graphics.zip](https://github.com/CherrysMods/Cherry-graphics-/raw/main/Cherry%20Graphics.zip)

Then right click it and pick **Extract All**.

## Put it in

1. Close the game.
2. In Steam, right click Dirt Town > Manage > Browse local files.
3. Drag the whole `Cherry Graphics` folder in there, next to `dirttown.exe`.
4. Open it and double click `Graphics ON.bat`.
5. Start the game.

## Change it or turn it off

| File | What it does |
|---|---|
| `Graphics ON.bat` | Backs up your shader files, then copies the new ones in |
| `Graphics OFF.bat` | Puts your own files back |
| `Depth of Field ON.bat` / `OFF.bat` | Background blur on or off |
| `Motion Blur ON.bat` / `OFF.bat` | Motion blur on or off |

Restart the game after running one.

## Is it safe?

Check it yourself:

- Every `.bat` is plain text with notes explaining each step. Click one here on GitHub to read it before you download anything.
- They only copy shader files inside your Dirt Town folder. No downloads, no admin, no `.exe` or `.dll`.
- You can scan the zip at [virustotal.com](https://www.virustotal.com). Some scanners are wary of any `.bat` file.
- `IS IT SAFE.txt` shows how to install it without running any `.bat`.
- `checksums.txt` lists the SHA-256 of every file.

## After a game update

An update can undo the graphics. Run `Graphics ON.bat` again. If it says your version is different, it changes nothing and you need a newer version from here.

## Credits

Made by Cherry. Ground photos are all CC0 (public domain):

- Dirt: Sandy_gravel_01, from the google/filament repository
- Grass: ambientCG Ground037
- Asphalt: Poly Haven Asphalt 02, Rob Tuytel
- Gravel: made for this mod

This is a fan-made mod, not made or endorsed by the makers of Dirt Town.
