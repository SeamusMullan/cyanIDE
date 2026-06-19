# cyanIDE

A small, deterministic code editor written in C, with C++ for the GUI parts. No AI and
no network. Same input gives the same output every time.

The other reason it exists is to get me good at low-level C and C++, so almost
everything is built by hand. The only things allowed are libc and the raw OS APIs. No
SDL, no stb, no tree-sitter, no PCRE. If I need a hash map or a regex engine or a font
rasterizer, I write it. LEARNING.md covers that side.

It also has to run on Serotonin (my OS) eventually. Serotonin has a window manager, a
userland graphics library called gooey, mouse and keyboard input, and a TTY. The editor
can't be tied to any one host OS, and that shapes the rest of the design.

## How it's put together

One core library, several thin frontends. The core knows nothing about any operating
system. Everything OS-specific lives behind one interface (the PAL, below) and gets
implemented once per platform. Adding a platform means writing one new PAL backend,
not forking the project.

So no per-OS branches. A bug fixed in the core is fixed everywhere at once.

```
core/        pure C, no OS headers. the actual editor.
  util/      vec, strings, arena/pool allocators, hash map (all hand-rolled)
  text/      piece table, line index, cursors, undo/redo
  edit/      editing ops, selections, multi-buffer
  syntax/    tokenizers (state machines, no tree-sitter)
  search/    in-buffer + project search, own regex engine
  files/     fuzzy finder, file-tree model (data only, no IO)
  config/    plaintext config parser
  cyanide.h  public API the frontends call (extern "C")

pal/         platform layer, one backend per target
  pal.h      the interface: a struct of function pointers
  tty/       C. raw termios + ANSI. works on any POSIX host and on Serotonin's TTY
  linux/     C++. raw Xlib/XCB. no SDL
  win/       C++. Win32 + GDI/Direct2D
  macos/     Objective-C++. Cocoa + CoreGraphics
  serotonin/ the port target. gooey + input + TTY

render/      turns the editor's view model into draw calls
  render.h
  cells.c    cell-grid renderer, shared by TTY and GUI
  glyph.c    font rasterizer for the GUI (later)

frontends/
  cyanide-tty.c    C. the terminal build (used for M0-M5)
  cyanide-gui.cpp  C++. the windowed build, PAL picked at build time

tests/   headless tests on the core, no PAL needed
tools/   fuzzers, snapshot/conformance harness
docs/    notes
```

C for the core, render, and TTY PAL, since that's where the manual-memory and pointer
work lives. C++ for the GUI PALs and frontends, where RAII and templates help. The seam
between them is the PAL, kept clean with `extern "C"`.

## Layering

Dependencies only point one way:

```
frontends  ->  core   (no deps, testable on its own)
           ->  render ->  pal  ->  the OS
```

The core depends on nothing. render turns the view model into PAL draw calls. pal is
the only code that touches an OS. A frontend just picks a PAL, wires it to the core,
and runs the loop.

## The PAL

The portability layer is one struct of function pointers. Fill it in for a new platform
and the editor runs there.

```c
typedef struct PalSurface PalSurface;   // a window, or the TTY

typedef struct {
    int   (*init)(void);
    void  (*shutdown)(void);

    PalSurface* (*surface_create)(int w, int h, const char* title);
    void  (*surface_destroy)(PalSurface*);
    void  (*surface_size)(PalSurface*, int* w, int* h);

    // cells now, pixels later
    void  (*draw_begin)(PalSurface*);
    void  (*draw_cell)(PalSurface*, int x, int y, uint32_t ch, uint32_t fg, uint32_t bg);
    void  (*draw_rect)(PalSurface*, int x, int y, int w, int h, uint32_t color);
    void  (*draw_end)(PalSurface*);

    int   (*poll_event)(PalEvent* out);   // 1 if there was an event, 0 if not

    int   (*fs_read)(const char* path, uint8_t** buf, size_t* len);
    int   (*fs_write)(const char* path, const uint8_t* buf, size_t len);
    int   (*fs_list)(const char* dir, PalDirEntry** out, size_t* count);

    uint64_t (*now_ms)(void);
} Pal;
```

A few decisions baked into that:

Input is polled, not callback-driven. The loop reads input, updates state, draws. No
async callbacks firing on their own, which is part of what keeps runs reproducible.

Everything renders to a cell grid first, TTY and GUI alike. The GUI later adds glyph
rasterization on top, but the model underneath is the same, so the two backends share
most of their code.

File IO goes through the PAL too, so the core never calls `open`/`read` itself.
Serotonin can plug in its own syscalls without the core noticing.

The clock is injectable, so tests run against a fake clock and stay deterministic.

## The core pieces

Text store is a piece table: an original buffer plus an append buffer, with a list of
pieces pointing into them. Edits splice the piece list instead of moving text around,
which keeps big files cheap and makes undo easy to record. A line index sits on top
for row/col lookups. Picked it over a gap buffer mostly because it's the more
interesting thing to build, and undo falls out of it naturally.

Undo/redo records reversible ops, grouped so one batch of typing is one undo step.
Bounded so it can't grow forever.

Multi-buffer is just a list of buffers with one active. A buffer is a text store plus
its path, dirty flag, and cursor.

Syntax highlighting is hand-written tokenizers, one per language, line-based and
incremental so editing a line only re-lexes from there down. Starting with C. No
tree-sitter: it keeps the port simple, and writing the state machines is part of what
I'm here to learn.

File tree is a data model in the core; the actual directory listing comes from the
PAL. Fuzzy finder scores subsequence matches with a stable tie-break, so the same
query over the same files always ranks the same way.

Search does literal and regex, in-buffer and project-wide. Regex is my own engine, no
PCRE. Replace shows a preview before it touches anything.

Config is a plaintext `key = value` file with sections. Keybinds, theme, colors
(including the cyan), tab width. No code execution in it, so it stays safe and
predictable. Parsed at startup, reloadable.

## Rendering

For now, one cell-grid renderer shared by both the terminal and the window. The TTY
backend writes ANSI; the GUI backend draws monospace glyphs into a framebuffer at a
fixed cell size. Later there's room for a real pixel layer for UI chrome, but the
editor itself stays cell-based. Redraw only happens on a state change, not in a busy
loop.

## Platforms

| Target    | Frontend        | PAL       | Draws via       |
|-----------|-----------------|-----------|-----------------|
| Linux     | tty / gui       | tty,linux | ANSI / Xlib     |
| Windows   | gui             | win       | Direct2D        |
| macOS     | gui             | macos     | CoreGraphics    |
| Serotonin | tty / gui       | serotonin | gooey / TTY     |

Dev happens on Linux (WSL2 right now), terminal build first. The whole editor gets
built and useful in the TTY before any GUI work starts. GUI comes next, then Windows
and macOS, then Serotonin last.

## Testing

The core runs headless, so tests feed it keystrokes and ops and check the buffer and
the resulting cell grid. Snapshot tests record the cell grid after a scripted run and
diff against it. A fake clock and fake filesystem keep everything reproducible. The
piece table and the tokenizers get fuzzed against simple oracles.

The same snapshots act as the platform contract. A new PAL is done when it reproduces
the reference cell grid for a given input script. That's how I'll check Windows, macOS,
and Serotonin against the known-good Linux output.

## Build system

Two build systems, by target.

CMake for the desktop platforms (Linux, Windows, macOS). It detects the toolchain,
drives MSVC and Xcode and Ninja, and integrates with the IDEs, which is worth having on
three native OSes.

Plain Make for Serotonin. Serotonin is 32-bit only and can't build anything itself yet
(no compiler or make ported to it), so every Serotonin build is a cross-compile that
runs on the host. Make on the host invokes the Serotonin cross-compiler and emits a
32-bit binary. The toolchain is fully mine there, so there's nothing for CMake to detect
and a hand-written Makefile is simpler.

Both build systems compile the same core and render code. Only the PAL backend and the
toolchain differ. To stop the two source lists from drifting, both read one shared list:

```
build/sources.mk    CORE_SRC = core/text/piece.c core/util/vec.c ...
                    RENDER_SRC = render/cells.c ...
```

The Makefile does `include build/sources.mk`. CMake parses the same file with
file(STRINGS ...). One list, no "works in CMake, missing in Make".

Serotonin is 32-bit. The core has to be clean at 32-bit word size, so from M0 there's a
CI variant that builds the core on Linux with -m32. It's a native proxy for Serotonin's
word size and shakes out size and signedness bugs long before the real cross-toolchain
exists. It doesn't touch the shipped 64-bit build.

## Integer types

The rule, so 32-bit and 64-bit builds both behave and neither pays a penalty:

- Runtime sizes, counts, indices, and offsets use native-width types from <stddef.h>:
  size_t for sizes and counts, ptrdiff_t for signed offsets. The compiler picks the
  width per target (4 bytes on 32-bit Serotonin, 8 on 64-bit desktop) and emits the
  matching instructions. No cap on 64-bit, no bloat on 32-bit.
- Fixed-width types from <stdint.h> (uint32_t, uint64_t, uintptr_t) are only for data
  that crosses a boundary: serialized to disk, snapshot goldens, anything on the wire.
  These have to be byte-identical between a 64-bit and a 32-bit build, so save/load goes
  through little-endian get/put helpers, never fwrite of a struct. File offsets are
  always uint64_t so the on-disk format doesn't change width with the build.
- Bytes are char for text and unsigned char or uint8_t for raw buffers.

What not to use: int or long for sizes (int stays 32-bit and doesn't scale; long is
64-bit on Linux/macOS but 32-bit on 64-bit Windows). uint64_t for runtime sizes (that's
8 bytes on 32-bit Serotonin too, which is the self-inflicted version of the perf
regression). No third-party int library is needed; stddef.h and stdint.h already do the
per-target width selection at compile time.

These aliases live in core/types.h as thin typedefs over the standard types, so intent
is visible at the call site (a persisted offset reads differently from a runtime one).

## Milestones

Full breakdown with exit criteria is in MILESTONES.md. Short version:

- M0: scaffold. Repo layout, pick a build system, PAL header, TTY backend, render
  one buffer of text to the terminal.
- M1: the editor core. Piece table, cursors, editing, undo/redo, open and save.
- M2: view layer and config. Scrolling, status line, line numbers, multi-buffer.
- M3: syntax highlighting, C first.
- M4: navigation. File tree, fuzzy open, in-buffer search.
- M5: project search and replace, more languages.
- M6: GUI on Linux. Raw Xlib, hand-written glyph rasterizer, mouse. First C++.
- M7: Windows and macOS.
- M8: Serotonin.

## Still undecided

- Regex: Thompson NFA simulation vs building out a DFA. Either way it's mine and it
  has to be bounded (no catastrophic backtracking).
- Unicode: start ASCII-safe, then UTF-8 editing, then proper grapheme handling.
  Staged, not all at once.
