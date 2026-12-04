# RandomImages

**RANDIMG**, a PFile for the [Ultimate64 BBS](https://github.com/chrpai/Ultimate64BBS) that shows a random ANSI
picture and never the same one twice until all of them have been seen (C-Net's `RandomImage`), and the 139 pictures
it ships with. Y or Return shows another, N leaves. Callers on ASCII or PETSCII are not shown anything.

| Folder | Contents |
| --- | --- |
| `pictures/ansi/` | the `.ANS` pictures (the source of truth; names up to 12 characters, at most 9216 bytes each) |
| `pictures/petscii/` | the `.P40` PETSCII pictures (40 columns) and their centered `.P80` versions (`python3 tools/p40to80.py` makes the missing ones; `PETS.LST` is made by the build) |
| `src/` | `RANDIMG.ASM` and `u64bbs.inc` (the PFile SDK header, ABI 1; keep it in step with the board) |
| `tools/` | `build.py` (makes `build/RANDIMG/`), `mkindex.py` (writes `PICS.LST`), `deploy.py` (FTP upload) |
| `.github/workflows/build.yml` | the pipeline |

## Build

Needs Python 3 and [64tass](https://sourceforge.net/projects/tass64/) (`apt install 64tass`, or the Windows build).

```
python3 tools/build.py          # -> build/RANDIMG/  (RANDIMG.PF, PFILE.INF, PICS.LST and the pictures)
```

`--strict` makes a picture that had to be left out (too big, name too long) an error, as the pipeline does.

## Deploy

`build/RANDIMG/` goes to `LOCAL/MODULES/PFILES/RANDIMG/` on the board (`/flash/U64BBS/LOCAL/MODULES/PFILES/RANDIMG/`
on a C64 Ultimate): the PFile and `PICS.LST` there, the pictures in its `IMAGES` subfolder. Names are upper case on the device.

1. **FTP** (the Ultimate's FTP server on): `python3 tools/deploy.py --host c64u [--password SECRET]`
2. **c64bridge** (MCP): `c64_deploy` with `localPath` = `build/RANDIMG`, `remotePath` =
   `/flash/U64BBS/LOCAL/MODULES/PFILES/RANDIMG`, `uppercase` true.
3. **By hand**: copy the folder with the Ultimate's file browser, a USB stick or a PC.

Or take `RANDIMG.zip` from the Actions run (or from a release: tag `v1`, `v2`, ...) and unzip it into
`LOCAL/MODULES/PFILES/`.

Then tell the board about the PFile and restart it (or press F5 on its console). A PFile is known by a line in a menu:

```
RI 1 pfile RANDIMG
```

(in `LOCAL/MODULES/MAIN/MAIN.MEN`, or with the PFADM area editor: `A`, folder `RANDIMG`).

### Show it after logon

In `LOCAL/MODULES/LOGON/WELCOME.ASC`, the C-Net `sys.welcome` question works as it is, with the name of this PFile:

```
^Yc6Check out some ^Qk1}ANSI ^Qk0}^YceArt^Yc6 (^Ycay^Yc6/^YcbN^Yc6)? ^Ycf^Yg0^Yn1
^Qt70 #Y}^Qje 1}
^Qja 2}
^Q1}^Q#0 RANDIMG}^Q2}
```

(`^Y` is byte 25 and `^Q` byte 17.) The Golden Temple BBS repo has a complete `WELCOME.ASC`.

## Add a picture

Copy `NAME.ANS` into `pictures/ansi/` (capitals, up to 12 characters, a DOS Ctrl-Z at the end is dropped), build, deploy.
`PICS.LST` is made by the build; the PFile does not change. Each list (`PICS.LST`, `PETS.LST`) holds 176 pictures at most.

## How it works

`RANDIMG.PF` reads `PICS.LST` from its own folder (`api_read_own`), picks a random name that is not in a 176-bit
"seen" map kept in its state block, clears the screen and shows `NAME.ANS` from the `IMAGES` folder (`api_show`, which also looks in the PFile's own folder when there is no `IMAGES`). When every picture was
shown the map is cleared. It needs board services 21 to 23 (`api_files`, `api_read_own`, `api_show`), so use an
Ultimate64BBS of build 416 or newer (`IMAGES` needs it; the services alone, 411).
