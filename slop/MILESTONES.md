# Milestones

Each milestone says what it covers, what it deliberately leaves out, and how I know
it's done. A milestone counts as done when its checks pass in the terminal build on
Linux. GUI and the other platforms are their own milestones later. The core never
picks up an OS dependency at any point.

M0 through M5 all run in the terminal on Linux, deliberately. The editor should be
useful headless before any time goes into X11. The snapshot/conformance harness gets
built in M0 and grows with each milestone; the later platform ports are checked against
it.

---

## M0 - Scaffold

Get the layers talking end to end before writing any real features. The terminal
build should open the TTY through the PAL and draw one static screen of text.

Covers:
- Set up the build: CMake for desktop, a Makefile reading build/sources.mk for the
  Serotonin cross-build later. One shared source list so they can't drift.
- core/types.h: the size_t / ptrdiff_t vs fixed-width typedefs and the little-endian
  get/put helpers for serialized data.
- A CI variant that builds the core on Linux with -m32, as a 32-bit proxy for Serotonin.
- Lay out the directory tree.
- Write pal.h: the full PAL struct, even where most backends are still stubs.
- A minimal TTY backend: init, shutdown, surface size, the draw calls, poll_event
  with raw-mode key reads, now_ms.
- render/cells.c: a w by h grid of cells, and a flush that only emits what changed.
- core/cyanide.h: the start of the public API, mostly types for now.
- The TTY frontend: bring up the PAL, drop a hardcoded string into the grid, flush,
  wait for q, shut down cleanly.
- Test harness with one passing test.

Leaves out: real text storage, editing, files, syntax, config.

Done when:
- The build produces cyanide-tty with no warnings under -Wall -Wextra.
- It shows the text, hides the cursor, and is in raw mode.
- q exits and the terminal is left in a sane state.
- The test runner works and the one test passes.
- The core compiles with no OS headers included.
- The core also builds clean under -m32, no size or signedness warnings.

Watch out for: restoring the terminal if it crashes. Needs a signal handler or atexit,
not just a clean-path restore.

---

## M1 - Editor core

A real single-file editor in the terminal. Type, move around, delete, undo, redo,
open, save.

Covers:
- The piece table: original and append buffers, the piece list, insert, delete,
  length, byte-at, iteration.
- Line index on top, kept in sync as the text changes.
- A cursor and a single selection, by offset. Movement by char, word, line, home/end,
  page, and document ends.
- Editing: insert, delete a range, backspace, forward-delete, newline, tab.
- Undo/redo over reversible ops, grouped per batch of typing, bounded.
- A buffer object: text store, path, dirty flag, cursor.
- fs_read and fs_write in the TTY/Linux PAL.
- Frontend wiring: keys to core ops, redraw what changed, open the file named on the
  command line, Ctrl-S to save, Ctrl-Q to quit with a warning if dirty.

Leaves out: multiple buffers in the UI, color, file tree, search, config, mouse.

Done when:
- Opening a file shows it and the cursor scrolls through it.
- Edits are correct across line boundaries.
- Undo and redo land exactly back on the previous bytes.
- Save writes the expected bytes and clears the dirty flag.
- Open, edit, save, reopen round-trips with no corruption, including the
  trailing-newline edge case and a clear rule for CRLF.
- A 10 MB-plus file opens and edits without lag.

Tests: fuzz the piece table against a dumb string oracle, undo/redo round-trips,
line index correctness after random edits, exact save bytes.

Watch out for: off-by-ones in the line index, undo grouping boundaries. For UTF-8,
M1 stays byte- and ASCII-safe; multibyte cursor movement waits.

---

## M2 - View layer and config

Scrolling, a status line, line numbers, theming from a config file, and switching
between open buffers.

Covers:
- Viewport: top line, left column, keeping the cursor on screen, scroll margins.
- Status line (path, dirty marker, row:col, language slot) and a line-number gutter.
- Multiple buffers: a list, an active one, next/prev/close with a dirty guard.
- The config parser: plaintext key = value with [sections], no code execution. Tab
  width, theme name, colors including the cyan accents, keybind map.
- Named actions, so config maps keys to action names rather than hardcoding.
- A theme table mapping token kinds and UI elements to colors, loaded from config.

Leaves out: actual tokenizing (M3 fills in the colors), fuzzy find and tree (M4),
search (M5).

Done when:
- The cursor is always visible and scrolling is smooth both ways.
- Status line and line numbers stay correct while scrolling and editing.
- A config change to tab width, a color, and a keybind all take effect on launch and
  on reload.
- Two or more buffers open, switch, and close with a dirty warning.
- A missing or broken config falls back to defaults without crashing and logs the
  parse error.

Tests: the config parser (valid input, comments, sections, junk lines, unknown keys),
keybind resolution, the scroll math, and a cell-grid snapshot.

Watch out for: letting the config grammar grow. Keep it dumb. And keybind conflicts.

---

## M3 - Syntax highlighting

Live, deterministic coloring. C first, structured so adding a language is one file.

Covers:
- A tokenizer interface: given a line and the carry state from the previous line,
  return spans with kinds plus the next state. Line-based and incremental, so editing
  one line only re-lexes from there down.
- Token kinds: keyword, type, identifier, number, string, char, line and block
  comment, preprocessor, punctuation, operator.
- A C tokenizer that carries block-comment and string state across lines.
- Mapping token kinds to theme colors in the renderer.
- A registry from file extension to tokenizer; the status line shows the language.

Leaves out: tree-sitter, semantic/LSP coloring, embedded languages.

Done when:
- A C file colors keywords, strings, comments, and numbers correctly.
- A multi-line block comment and an unterminated string color right via carry state,
  and editing line N only re-tokenizes from N down (checked with a counter).
- The tokenizer is pure: same input, same spans, every run.
- An unknown extension falls back to plain text without crashing.

Tests: golden span snapshots for C samples (tricky comments, escapes, digraphs), a
check that incremental re-lexing touches the minimum lines, and a fuzz pass for
not-crashing and determinism.

Watch out for: carry-state bugs across lines, and slow paths on very long lines. Cap
the work per line.

---

## M4 - Navigation

Get around a project from the keyboard.

Covers:
- fs_list in the TTY/Linux PAL.
- A file-tree data model: lazy expansion, ignore rules (.git and an ignore list from
  config).
- A fuzzy finder: subsequence scoring with bonuses for matches at word boundaries and
  starts, a gap penalty, and a stable tie-break by path. Ctrl-P style.
- A tree panel and a fuzzy-open overlay.
- In-buffer search: literal, incremental, next/prev, wrap, match highlighting.

Leaves out: project-wide search and replace (M5), regex (M5), mouse.

Done when:
- The tree lists the project, expands and collapses, and respects the ignore list.
- Ctrl-P takes a subsequence, ranks results stably, and Enter opens one.
- In-buffer search highlights every match, n/N cycles, it wraps, and the case rule is
  honored.
- Ranking is deterministic: same query and same files, same order, every time.

Tests: golden rankings for the scorer, stable sort under equal scores, ignore-rule
matching, in-buffer match positions, the tree expand/collapse model.

Watch out for: big directories. Stay lazy and cap the work. And the scorer can just
feel wrong, so tune the weights while keeping it deterministic.

---

## M5 - Project search and replace, more languages

Grep the whole project, replace with a preview, and cover a few more languages.

Covers:
- Project search: walk files via fs_list, literal and regex. The regex engine is mine
  (decision between NFA simulation and a built-out DFA still open), and it has to be
  bounded.
- A results model: file to matches, deterministic order, jump to a match.
- Replace: one, all in a file, all in the project, always with a preview to confirm.
- Two or three more tokenizers, something like Python, JSON, Markdown, shell.
- A search-results panel.

Leaves out: GUI, mouse, multi-cursor editing.

Done when:
- Literal and regex search across the project list matches with file:line in a stable
  order.
- Jumping to a match opens the buffer at the right spot.
- Replace-all-in-project previews first, applies per file, and is undoable per buffer.
- The new tokenizers pass their golden snapshots.
- The regex engine is deterministic and bounded, with no catastrophic backtracking
  (or a documented timeout).

Tests: regex conformance plus determinism plus a worst-case bound, search ordering,
preview-versus-applied diffs, per-language golden tokens.

Watch out for: regex scope creep. Fix the feature set (literals, classes, anchors,
quantifiers, groups; no backreferences if it's an NFA). And replace correctness across
encodings.

---

## M6 - GUI on Linux

Same core, in a real window, with a mouse. First C++ in the project.

Covers:
- pal/linux as a GUI backend. Decide Xlib vs XCB. Window, a surface to blit the
  framebuffer into, keyboard and mouse events, clipboard, resize. No SDL.
- render/glyph: rasterize monospace glyphs (start with an embedded bitmap font, then
  TrueType outlines), at fixed cell metrics, with an atlas cache. Same cell model as
  the TTY, so layout is reused.
- Mouse handling in the core: click to place the cursor, drag to select, wheel to
  scroll, clicks on the tree and tabs.
- frontends/cyanide-gui.cpp: the shared GUI loop, PAL chosen at build time, RAII over
  the PAL handles.

Leaves out: Windows and macOS (M7), Serotonin (M8).

Done when:
- The window renders the same content as the terminal build.
- Keyboard matches the TTY, and the mouse can place the cursor, select, scroll, and
  click UI.
- Copy and paste work with the host clipboard.
- Resizing reflows the cell grid correctly.
- The core is untouched by any of this. The diff only touches pal, render, and the
  frontend.

Tests: glyph metrics and layout, mapping mouse coordinates to cells, resize reflow,
and the conformance suite (same input script produces the same cell grid as the TTY
backend).

Watch out for: fonts and DPI, the weight of the X11 dependency, and mapping input
events cleanly.

---

## M7 - Windows and macOS

GUI parity on the other two desktops. Same frontend, different PAL.

Covers:
- pal/win: Win32 window, GDI or Direct2D drawing, input, clipboard.
- pal/macos: Cocoa window, CoreGraphics drawing, input, clipboard. Objective-C++.
- Per-OS build config and a CI matrix across Linux, Windows, macOS.
- The GUI frontend is reused unchanged; only the PAL differs.

Leaves out: Serotonin (M8), platform-specific features beyond parity.

Done when:
- cyanIDE builds and runs on Windows and macOS from the same tree.
- Each passes the conformance suite (same cell grid for the input script).
- Keyboard, mouse, clipboard, and resize match the Linux GUI.
- No OS #ifdefs have leaked into the core. A grep check in CI enforces it.

Tests: the conformance suite per OS in CI, plus a smoke test of open/edit/save/search
on each.

Watch out for: the macOS event loop (the Cocoa run loop has to fit the poll model),
Win32 Unicode and clipboard quirks, and getting CI runners for all three.

---

## M8 - Serotonin

cyanIDE runs natively on Serotonin, on top of gooey and the OS's input and TTY. This is
what the rest of the design was for.

Covers:
- pal/serotonin: implement the PAL struct against Serotonin. Window and surface via the
  window manager and gooey, or text via the TTY (the cell renderer makes that nearly
  free). Input from the OS. fs_read/write/list and now_ms via Serotonin's syscalls and
  clock.
- A cross-compile toolchain file for the Serotonin target.
- Decide whether to bring up the gooey GUI or the TTY frontend first. TTY is probably
  the fastest path to something running.

Leaves out: new editor features. This is a port, nothing else.

Done when:
- cyanIDE builds for Serotonin from the same tree, with only pal/serotonin and the
  build config new.
- It launches on Serotonin and can open, edit, and save a file.
- The conformance suite passes.
- The core needed zero changes to get there.

Tests: the conformance suite on the device or an emulator, and a filesystem
round-trip.

Watch out for: places where gooey doesn't line up with the PAL contract. If the PAL
has to grow, keep the addition small and shared across all platforms, not special-cased
for Serotonin. Also toolchain and libc availability, and finding a monotonic clock.

---

## Things that have to stay true the whole way

- The core includes no OS headers. All OS contact goes through the PAL.
- Same input, same output. The snapshot and conformance tests stay green.
- No network, no AI, no telemetry.
- Builds clean under -Wall -Wextra, tests pass on Linux.
- Supporting a new OS means a new pal/ backend and nothing else. Never a new branch,
  never a core edit.
