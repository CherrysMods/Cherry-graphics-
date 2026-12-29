# Cherry Graphics for Dirt Town

## Cherry Graphics 2 (new)

The same look as the first version, now with a menu you open over the game. Sliders for lighting, clouds, depth of field, motion blur, sharpness, brightness, colour, paint shine, view distance and grass distance, plus lower settings for slower PCs. You don't need ReShade. Works on the main game and the staging 5 beta.

### [Download Cherry Graphics 2.zip](https://github.com/CherrysMods/Cherry-graphics-/raw/main/Cherry%20Graphics%202.zip)

**What's new (29 December 2026)**

- **See-through windows.** Cab glass is now clear with a light tint. Turn it off with **Clear glass**.
- **Better paint on machines.** No more blotchy or washed out paint. **Paint shine** sets how glossy it is.
- **View distance.** Clears the haze off far things, or adds more with Foggy. It doesn't make the game draw further than its own limit.
- **Grass distance.** Draws grass closer in, to help slower PCs.
- **Fixed:** gravel looked like dirt when it rained.

Already have Cherry Graphics 2? Close the game, download the zip again and run the installer again. Your settings are kept. Using live update? Get the new one below too.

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
- You can scan the zips at [virustotal.com](https://www.virustotal.com).
- `checksums.txt` lists the SHA-256 of every file.

### Why a virus scanner might go off

Scanners don't only look for known viruses. They also flag things that *look* like what a virus might do, and a few parts of this mod do. Here is each one and why it's there.

**Cherry Graphics 2**

| What a scanner sees | Why it's there |
|---|---|
| Scripts that run with `ExecutionPolicy Bypass` | Windows normally blocks scripts people download. This lets only these scripts run. It doesn't change your Windows settings. |
| A script that starts with its window hidden | So you see the menu, not a black box behind it. |
| It listens for a key | Only for **Ctrl + F10**, to show and hide the menu. It asks Windows for that one combo and can't see anything else you type. |
| It looks up where Steam is, and copies files into a game folder | That's how the installer finds Dirt Town for you. |
| It can close another program | It closes an older copy of its own menu, and asks the game to close if you click Restart. |
| Windows says "unknown publisher" or "protected your PC" | The files aren't signed. Signing costs money, and small free mods usually don't have it. |

**Cherry Live Update (the optional `.dll`)**

This one is more likely to be flagged:

| What a scanner sees | Why it's there |
|---|---|
| A `.dll` that loads into the game | It has to be inside the game to change the graphics while you play. |
| It changes how the game's drawing calls work ("hooking") | That's how it swaps an old shader for a new one. Overlays and some cheats use the same method, so scanners are wary of it. |
| It has the name of a Microsoft file, `WinPixEventRuntime.dll` | The game already looks for an optional file with that name. This isn't Microsoft's file, and it doesn't replace anything. |
| Not many people have it | Scanners trust new files less. |

**If yours goes off**

- Don't turn your scanner off. Check first.
- Make sure you got it from this page. If the zip came from somewhere else, delete it.
- Read the scripts, and the [live update source code](Cherry%20Graphics%202/Cherry%20Live%20Update/source). You can build the `.dll` yourself with the `build.sh` in there.
- Compare the file with `checksums.txt`, or for the `.dll`, with the SHA-256 in its `READ ME.txt`.
- Still not sure? Don't use it. Skipping the live update avoids the `.dll` completely, and the first version below has only plain `.bat` files.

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
