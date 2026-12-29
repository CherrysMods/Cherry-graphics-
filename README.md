# Cherry Graphics for Dirt Town

## Cherry Graphics 2 (new)

The same look as the first version, now with a menu you open over the game. Sliders for lighting, clouds, depth of field, motion blur, sharpness, brightness and colour, plus lower settings for slower PCs. You don't need ReShade. Works on the main game and the staging 5 beta.

### [Download Cherry Graphics 2.zip](https://github.com/CherrysMods/Cherry-graphics-/raw/main/Cherry%20Graphics%202.zip)

**Put it in**

1. Close the game.
2. Right click the zip and pick **Extract All**.
3. Double click `INSTALL CHERRY GRAPHICS.bat`. It finds your game, puts an icon on your desktop and starts the game.

If Windows says it protected your PC, click **More info**, then **Run anyway**.

**Use it**

- Play with the **Dirt Town - Cherry Graphics** icon on your desktop. The menu opens with the game.
- **Ctrl + F10** shows and hides the menu.
- It starts on **High**. Pick **Ultra** for the full look of the first version, or **Medium** or **Low** if the game runs slow. Turn **Light quality** down first.
- Changes save by themselves. Click **Restart game to see it** after a change.
- Can't see the menu? Set the game to borderless or windowed.

**Take it out**

Run `Uninstall.bat` in the `Cherry Graphics` folder inside your Dirt Town folder. It puts the normal graphics back.

Pick **Off** in the menu before a game update, or before you change to or from staging.

### Live update (optional extra, test version)

Changes show while you play, with no restart.

**[Download Cherry Live Update.zip](https://github.com/CherrysMods/Cherry-graphics-/raw/main/Cherry%20Live%20Update.zip)** - install Cherry Graphics 2 first, then copy `WinPixEventRuntime.dll` into your Dirt Town folder, next to `dirttown.exe`. To take it out, delete that file.

This one is a `.dll` that runs inside the game, so you can't read it like text and some virus scanners may complain. The [full source code](Cherry%20Graphics%202/Cherry%20Live%20Update/source) is here. If you don't want a `.dll`, skip it. Everything else works without it.

### Is it safe?

- Apart from the optional live update, there is no `.exe` or `.dll`. Every `.bat` and `.ps1` is plain text with notes, so you can [read them here](Cherry%20Graphics%202) before you download anything.
- It copies shader files inside your Dirt Town folder, keeps your originals in `backup`, and makes one desktop icon. No downloads and no admin.
- You can scan the zips at [virustotal.com](https://www.virustotal.com). Some scanners are wary of any script.
- `checksums.txt` lists the SHA-256 of every file.

---

## The first version

A graphics mod for Dirt Town (the main game, not Playtest). New ground textures, sky, water, lighting, depth of field and motion blur. You don't need ReShade.

### Download

#### [Download Cherry Graphics.zip](https://github.com/CherrysMods/Cherry-graphics-/raw/main/Cherry%20Graphics.zip)

Then right click it and pick **Extract All**.

### Put it in

1. Close the game.
2. In Steam, right click Dirt Town > Manage > Browse local files.
3. Drag the whole `Cherry Graphics` folder in there, next to `dirttown.exe`.
4. Open it and double click `Graphics ON.bat`.
5. Start the game.

### Change it or turn it off

| File | What it does |
|---|---|
| `Graphics ON.bat` | Backs up your shader files, then copies the new ones in |
| `Graphics OFF.bat` | Puts your own files back |
| `Depth of Field ON.bat` / `OFF.bat` | Background blur on or off |
| `Motion Blur ON.bat` / `OFF.bat` | Motion blur on or off |

Restart the game after running one.

### Is it safe?

Check it yourself:

- Every `.bat` is plain text with notes explaining each step. Click one here on GitHub to read it before you download anything.
- They only copy shader files inside your Dirt Town folder. No downloads, no admin, no `.exe` or `.dll`.
- You can scan the zip at [virustotal.com](https://www.virustotal.com). Some scanners are wary of any `.bat` file.
- `IS IT SAFE.txt` shows how to install it without running any `.bat`.
- `checksums.txt` lists the SHA-256 of every file.

### After a game update

An update can undo the graphics. Run `Graphics ON.bat` again. If it says your version is different, it changes nothing and you need a newer version from here.

---

## Credits

Made by Cherry. Ground photos are all CC0 (public domain):

This is a fan-made mod, not made or endorsed by the makers of Dirt Town.
