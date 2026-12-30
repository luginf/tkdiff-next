# tkdiff-next

*[Version française](README.fr.md)*

A modified version of [TkDiff 6.0](https://sourceforge.net/projects/tkdiff/),
under GPL v2 or later (see `LICENSE.txt`). The original README is in
`README.txt`. It needs Tcl/Tk 8.6.5 or later and the `diff` command.

```
./tkdiff file1 file2
```

## What changes

- word wrap, with both sides staying aligned (View > Wrap Lines);
- typing in both panes, undo (Ctrl+Z), redo (Ctrl+Y), save (Ctrl+S), and a
  confirmation when quitting with unsaved changes;
- the files are compared again as soon as typing pauses;
- a neutral column between the panes, with arrows to copy a block from one side
  to the other;
- default colours close to Meld's;
- fixes: file names containing spaces, braces or brackets, and the first line
  being split when the other side adds text before it.

In the panes, TkDiff's single-letter shortcuts (`n`, `p`, `e`, etc.) now type
text. Use Alt+Up / Alt+Down (previous / next difference) and Alt+Right /
Alt+Left (copy the current difference) instead.

Files which are not valid UTF-8 are read and written back as Latin-1. CRLF line
ends are kept, and so is a missing final newline.

## Known limitations

- The overview map on the right can drift with long paragraphs.
- A mouse selection pasted with the middle button may carry the blank alignment
  lines; Ctrl+C and Ctrl+V do not.
- The arrows cannot reconcile two files which differ only by line ends or
  encoding.
- Merging into a third file forgets the choices at each new comparison.
  Three-way comparison has not been tested.

## Performance

Measured in December 2026 on a 4-core Linux machine with 16 GB: Meld 3.22.2,
kdiff3 1.10.7, tkdiff-next, and a modified (unpublished) version of WinXMerge
0.59.

### Time until the display is stable, median of 5 runs

```
200 lines (21 KB)
  WinXMerge   ██                                               0.39 s
  tkdiff-next ██                                               0.52 s
  kdiff3      ██                                               0.51 s
  Meld        ██████                                           1.52 s

5,000 lines (850 KB)
  WinXMerge   ███                                              0.64 s
  tkdiff-next ██████                                           1.56 s
  kdiff3      █████████████                                    3.21 s
  Meld        ████████████████                                 4.03 s

50,000 lines (2.2 MB)
  WinXMerge   █████                                            1.18 s
  tkdiff-next █████████████████████                            5.19 s
  kdiff3      █████████████████████████████████                8.38 s
  Meld        ██████████████████████████████████████████████  11.54 s
```

| Files | WinXMerge | tkdiff-next | kdiff3 | Meld |
|---|---|---|---|---|
| 200 lines (21 KB) | **0.39 s** | 0.52 s | 0.51 s | 1.52 s |
| 5,000 lines (850 KB) | **0.64 s** | 1.56 s | 3.21 s | 4.03 s |
| 50,000 lines (2.2 MB) | **1.18 s** | 5.19 s | 8.38 s | 11.54 s |

### Memory (PSS, in MB)

| Files | WinXMerge | tkdiff-next | kdiff3 | Meld |
|---|---|---|---|---|
| 200 lines (21 KB) | 46 | **20** | 79 | 91 |
| 5,000 lines (850 KB) | 54 | **30** | 88 | 101 |
| 50,000 lines (2.2 MB) | 131 | **69** | 123 | 157 |

### Disk space, shared libraries apart

| Program | Own size | Relies on |
|---|---|---|
| tkdiff-next | **0.95 MB** | Tcl/Tk (about 6.5 MB) |
| Meld | 3.5 MB | Python and GTK |
| kdiff3 | 6 MB | Qt5 and KDE libraries |
| WinXMerge | 58 to 77 MB (with or without symbols) | Qt5, and about 7 GB to build it |

### Conditions and caveats

- Virtual screen, word wrap on, window of about 1200 x 800, randomly generated
  text.
- "Stable" means the processor went quiet again. All four programs were checked
  on screen to show the differences.
- Machine left idle; the load average, mostly due to the benchmark itself,
  peaked at 7.8.
- Meld and kdiff3 ran with a fresh profile and a private D-Bus session, which
  may differ from a usual desktop.
- Only opening is measured, not smoothness while typing or scrolling.

The benchmark script is in `bench/`. It now uses a different word list from the
one behind these figures, with similar word lengths.

## Tests

```
xvfb-run -a wish tests/run.tcl
VARIANT=args xvfb-run -a wish tests/dialog.tcl
```
