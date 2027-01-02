# Cherry Graphics for Dirt Town

> **The only official Cherry Graphics download is here:** https://github.com/CherrysMods/Cherry-graphics-
>
> Copies on other pages are not made or checked by me.

A graphics mod for Dirt Town, with a menu you open over the game. New ground textures, sky, water and lighting. Sliders for lighting, clouds, depth of field, motion blur, sharpness, brightness, colour, paint shine, view distance, grass distance and grass density, plus lower settings for slower PCs. You don't need ReShade. Works on the main game and the staging 5 beta.

## [Download Cherry Graphics.zip](https://github.com/CherrysMods/Cherry-graphics-/raw/main/Cherry%20Graphics.zip)

**What's new (31 December 2026)**

- **Runs faster.** The ground, grass and clouds take less work to draw, with the same look.
- **Easier to install.** One zip and one double click. No Steam Launch Options.
- **Live changes built in.** Move a slider and see it while you play. No separate download.
- **Fixed:** after a while the menu stopped changing anything until you restarted. It also used more and more memory. If you got the zip earlier today, get it again.

**Added 30 December 2026**

- **Grass density.** Turn down how much grass there is to help slower PCs. 0% is no grass.

**Added 29 December 2026**

- **See-through windows.** Cab glass is now clear with a light tint. Turn it off with **Clear glass**.
- **Better paint on machines.** No more blotchy or washed out paint. **Paint shine** sets how glossy it is.
- **View distance.** Clears the haze off far things, or adds more with Foggy. It doesn't make the game draw further than its own limit.
- **Grass distance.** Draws grass closer in, to help slower PCs.
- **Fixed:** gravel looked like dirt when it rained.

Already have Cherry Graphics? Close the game, download the zip and run the installer. Your menu settings are kept. You no longer need the separate Live Update download.

**Put it in**

1. Close the game.
2. Right click the zip and pick **Extract All**.
3. Double click `INSTALL CHERRY GRAPHICS.bat`. It finds your game, puts an icon on your desktop and starts the game when you click OK.

If Windows says it protected your PC, click **More info**, then **Run anyway**.

**Use it**

- Play with the **Dirt Town - Cherry Graphics** icon on your desktop. The menu opens with the game.
- **Ctrl + F10** shows and hides the menu.
- It starts on **High**. Pick **Ultra** for the full look, or **Medium** or **Low** if the game runs slow. Turn **Light quality** down first.
- Changes save by themselves and show while you play. If one asks for a restart, click **Restart game to see it**.
- Can't see the menu? Set the game to borderless or windowed.

**Take it out**

Run `Uninstall.bat` in the `Cherry Graphics` folder inside your Dirt Town folder. It puts the normal graphics back.

Pick **Off** in the menu before a game update, or before you change to or from staging.

### Live changes (the `.dll`)

The installer also copies one file, `WinPixEventRuntime.dll`, next to `dirttown.exe`. That is what shows your changes while you play.

It's a `.dll` that runs inside the game, so you can't read it like text and some virus scanners may complain. The [full source code](Cherry%20Live%20Update/source) is here.

Don't want it? Delete `WinPixEventRuntime.dll` from your Dirt Town folder. Everything else works without it, you just restart the game to see a change.

### Is it safe?

- There is one `.dll`, for live changes (see above), and no `.exe`. Every `.bat` and `.ps1` is plain text with notes, so you can [read them here](Cherry%20Graphics) before you download anything.
- It copies shader files inside your Dirt Town folder, keeps your originals in `backup`, and makes one desktop icon. No downloads and no admin.
- You can scan the zips at [virustotal.com](https://www.virustotal.com).
- `checksums.txt` lists the SHA-256 of every file.

### Why a virus scanner might go off

Scanners don't only look for known viruses. They also flag things that *look* like what a virus might do, and a few parts of this mod do. Here is each one and why it's there.

**Cherry Graphics**

| What a scanner sees | Why it's there |
|---|---|
| Scripts that run with `ExecutionPolicy Bypass` | Windows normally blocks scripts people download. This lets only these scripts run. It doesn't change your Windows settings. |
| A script that starts with its window hidden | So you see the menu, not a black box behind it. |
| It listens for a key | Only for **Ctrl + F10**, to show and hide the menu. It asks Windows for that one combo and can't see anything else you type. |
| It looks up where Steam is, and copies files into a game folder | That's how the installer finds Dirt Town for you. |
| It can close another program | It closes an older copy of its own menu, and asks the game to close if you click Restart. |
| Windows says "unknown publisher" or "protected your PC" | The files aren't signed. Signing costs money, and small free mods usually don't have it. |

**The live changes `.dll`**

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
- Read the scripts, and the [live changes source code](Cherry%20Live%20Update/source). You can build the `.dll` yourself with the `build.sh` in there.
- Compare the file with `checksums.txt`, or for the `.dll`, with the `live\WinPixEventRuntime.dll` line in there.
- Still not sure? Don't use it.

---

## Credits

Made by Cherry. Ground photos are all CC0 (public domain):

This is a fan-made mod, not made or endorsed by the makers of Dirt Town.
