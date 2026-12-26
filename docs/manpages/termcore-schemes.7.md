# NAME

termcore-schemes - the colour schemes built into DKTermCore

# DESCRIPTION

A scheme is a background, a foreground and the 16 ANSI colours (0-7 normal, 8-15 bright), each 0xRRGGBB. `termcore.schemes.scheme(name)` finds one by name, ignoring case. **A name it does not know, or an empty one, gives `linux`**, the default. `termcore.schemes.names` lists the names, `linux` first.

A scheme sets colours 0-15 only. Colours 16-255 (the 6x6x6 colour cube and the 24 greys) are not part of a scheme: the terminal keeps its standard xterm values for them, so 256-colour programs look the same under every scheme.

A frontend may replace single colours (DKConsole's `foreground`, `background`, `cursor-color` and `palette` settings do). Colours that a program sets with OSC 4, 10, 11 and 12 are the frontend's to keep or reset. A scheme is presentation only: `NO_COLOR` does not change it (see `ai/SPECS.md` 5.4).

# SCHEMES

| Name | Background | Foreground | Notes |
|---|---|---|---|
| `linux` | 000000 | AAAAAA | The Linux kernel console's VGA palette. **Default since 0.4.0.** |
| `campbell` | 0C0C0C | CCCCCC | Windows Terminal's palette. The default up to 0.3.0. Softer: black reads as grey, red as pink, white as cream next to a plain console. |
| `one-half-dark` | 282C34 | DCDFE4 | |
| `solarized-dark` | 002B36 | 839496 | |
| `solarized-light` | FDF6E3 | 657B83 | Same 16 colours as `solarized-dark`. |
| `tango-dark` | 2E3436 | D3D7CF | GNOME Terminal's Tango palette. |
| `tango-light` | FFFFFF | 2E3436 | Same 16 colours as `tango-dark`. |
| `breeze` | 232627 | FCFCFC | Konsole's Breeze. |
| `xterm` | 000000 | E5E5E5 | xterm's default colours. |
| `one-half-light` | FAFAFA | 383A42 | |
| `dracula` | 282A36 | F8F8F2 | |
| `gruvbox-dark` | 282828 | EBDBB2 | |
| `nord` | 2E3440 | D8DEE9 | |
| `monokai` | 272822 | F8F8F2 | |
| `tomorrow-night` | 1D1F21 | C5C8C6 | |
| `catppuccin-mocha` | 1E1E2E | CDD6F4 | |

## linux

```text
 0 black    000000    8 bright black    555555
 1 red      AA0000    9 bright red      FF5555
 2 green    00AA00   10 bright green    55FF55
 3 yellow   AA5500   11 bright yellow   FFFF55   (colour 3 is brown, as on VGA)
 4 blue     0000AA   12 bright blue     5555FF
 5 magenta  AA00AA   13 bright magenta  FF55FF
 6 cyan     00AAAA   14 bright cyan     55FFFF
 7 white    AAAAAA   15 bright white    FFFFFF
```

## campbell

```text
 0 0C0C0C   1 C50F1F   2 13A10E   3 C19C00   4 0037DA   5 881798   6 3A96DD   7 CCCCCC
 8 767676   9 E74856  10 16C60C  11 F9F1A5  12 3B78FF  13 B4009E  14 61D6D6  15 F2F2F2
```

The colours of the others are in `termcore/schemes.zig`, which the tests check for background, foreground and colours 1, 8 and 15.

# COMPATIBILITY

Before 0.4.0 the default, and the scheme an unknown name gave, was `campbell`. A frontend that relied on the default now gets `linux`; `color-scheme = "campbell"` restores the old look.

# SEE ALSO

termcore(3), termcore-options(5)
