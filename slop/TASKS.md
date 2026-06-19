# Backlog

Ticket-style breakdown of the milestone in progress. Only the active milestone is
broken down to ticket level; later milestones stay coarse in MILESTONES.md until I get
there, so the detail doesn't go stale.

ID scheme: CYAN-<n>. Stable once assigned, even if order changes. Epics group a
milestone's tickets.

Status: TODO / DOING / BLOCKED / REVIEW / DONE. One ticket DOING at a time.

Points: rough effort, not time. 1 = an hour or two, 2 = a sitting, 3 = a long sitting
or spread over two, 5 = break it down further before starting.

Definition of Done (applies to every ticket, on top of its own acceptance criteria):
- Builds clean under -Wall -Wextra -Werror, 64-bit and -m32.
- Any new core/render code has a test (CYAN-8 harness), and the suite is green.
- No OS headers leaked into core/ or render/.
- No new compiler or sanitizer warnings (ASan/UBSan where it runs).
- Committed on a feature branch, one logical change per commit.

---

## EPIC CYAN-E0 - M0 Scaffold and walking skeleton

Outcome: cyanide-tty builds, opens the terminal in raw mode, draws one hardcoded screen
through the full core -> render -> PAL path, and quits cleanly on q. The walking
skeleton everything later hangs off.

Board order: CYAN-1 -> 2 -> 3 -> 4, then 5 and 6 parallel, then 7, 8 alongside, then 9,
then 10.

Progress: 0 / 10 done.

---

### CYAN-1 - Repo skeleton and git hygiene
- Type: Task   Points: 1   Status: TODO
- Blocks: all   Blocked by: none

Lay down the directory tree and keep the working tree clean from commit one.

Subtasks:
- [ ] Create core/ pal/ render/ frontends/ tests/ tools/ build/ docs/ with tracked
      empty dirs (.gitkeep).
- [ ] .gitignore for build output, the binary, editor/OS cruft.
- [ ] Decide docs location (root vs docs/) and move PLAN/MILESTONES/LEARNING/TASKS there.

Acceptance criteria:
- [ ] Tree matches PLAN.md section 2.
- [ ] `git status` clean; nothing build-generated is tracked.
- [ ] Docs render on the git host.

---

### CYAN-2 - core/types.h and serialization helpers
- Type: Task   Points: 2   Status: TODO
- Blocks: CYAN-5, 6, 8   Blocked by: CYAN-1

The integer-type convention from PLAN.md, in one header, before anything counts bytes.

Subtasks:
- [ ] Native-width aliases over size_t / ptrdiff_t for runtime sizes and offsets.
- [ ] Fixed-width aliases over stdint for serialized data; file offsets always 64-bit.
- [ ] Little-endian get/put helpers for u16/u32/u64.
- [ ] Throwaway main that round-trips values through put then get and asserts equality.

Acceptance criteria:
- [ ] Header compiles standalone under -Wall -Wextra -Werror.
- [ ] Round-trip passes at 64-bit and under -m32.
- [ ] No use of int/long for sizes anywhere in the header.

Learning: first real feel for size_t vs uint32_t. The whole project inherits this.

---

### CYAN-3 - Build wiring: CMake + Make + shared sources.mk
- Type: Task   Points: 2   Status: TODO
- Blocks: CYAN-4, and all build/test tickets   Blocked by: CYAN-1

One source list, two build systems, no drift.

Subtasks:
- [ ] build/sources.mk with CORE_SRC / RENDER_SRC (tiny for now).
- [ ] Top-level CMake parsing it via file(STRINGS), desktop target, warnings-as-errors.
- [ ] Makefile that includes sources.mk (stands up now even though it cross-builds later).

Acceptance criteria:
- [ ] `cmake --build` links a (near-empty) binary.
- [ ] Adding a file to sources.mk appears in both builds with no second edit.
- [ ] -Wall -Wextra -Werror active in both.

Learning: watch the one-list setup work before there's enough code to drift.

---

### CYAN-4 - 32-bit build variant
- Type: Task   Points: 1   Status: TODO
- Blocks: none (but gates the -m32 half of every later DoD)   Blocked by: CYAN-2, CYAN-3

A way to build the core at 32-bit word size as a Serotonin proxy.

Subtasks:
- [ ] CMake option or preset that builds core with -m32.
- [ ] Note the apt package for 32-bit libc on the dev box, in docs.
- [ ] Run the CYAN-2 round-trip under it.

Acceptance criteria:
- [ ] Core compiles clean under -m32, no size/signedness warnings.
- [ ] One documented command produces the 32-bit build.

Learning: proves 32-bit-clean discipline at M0 instead of discovering it at M8.

---

### CYAN-5 - pal/pal.h interface
- Type: Task   Points: 3   Status: TODO
- Blocks: CYAN-7, CYAN-9   Blocked by: CYAN-2

The PAL contract: the hand-rolled vtable. Signatures only.

Subtasks:
- [ ] Opaque PalSurface type.
- [ ] PalEvent (key events at least) and PalDirEntry types.
- [ ] The Pal struct: lifecycle, surface, draw_*, poll_event, fs_*, now_ms.
- [ ] extern "C" guard so the C++ frontends link it cleanly.

Acceptance criteria:
- [ ] Header compiles standalone.
- [ ] A stub Pal with every field 0/NULL compiles, proving the shape is consistent.

Learning: spend time here. Everything plugs into this struct.

---

### CYAN-6 - render/cells: grid and diff flush
- Type: Task   Points: 3   Status: TODO
- Blocks: CYAN-9   Blocked by: CYAN-2

The cell grid and a flush that only emits changed cells.

Subtasks:
- [ ] Cell type (codepoint + fg + bg). Grid create/resize/free.
- [ ] set-cell, get-cell, clear.
- [ ] Keep a previous-frame copy; flush diffs and emits only changes via a passed-in Pal.
- [ ] Keep cells.c pure: knows the Pal interface, no concrete backend.

Acceptance criteria:
- [ ] set then get round-trips.
- [ ] Flush against a fake Pal that counts draw_cell calls only touches changed cells.

Learning: manual 2D buffer, and the diff is the first correctness-vs-performance call.

---

### CYAN-7 - pal/tty: terminal backend
- Type: Story   Points: 5   Status: TODO
- Blocks: CYAN-9, CYAN-10   Blocked by: CYAN-5

Implement the PAL against the terminal. Big one; split if it stalls.

Subtasks:
- [ ] termios raw mode on init, restore on shutdown, hide cursor.
- [ ] surface_size via ioctl TIOCGWINSZ.
- [ ] draw_*: cursor move, set color, put glyph; draw_end flushes.
- [ ] poll_event: non-blocking read, bytes -> key events.
- [ ] now_ms from a monotonic clock.

Acceptance criteria:
- [ ] A manual harness clears the screen and writes one cell; it appears.
- [ ] Shutdown leaves the terminal usable.

Learning: termios, ANSI by hand, fds, errno. Rawest C in M0.

---

### CYAN-8 - Test harness and first tests
- Type: Task   Points: 2   Status: TODO
- Blocks: none (DoD depends on it)   Blocked by: CYAN-2, CYAN-6

A hand-rolled runner, no framework.

Subtasks:
- [ ] assert macro, a list of test fns, pass/fail count, non-zero exit on failure.
- [ ] Wire a `test` target into CMake and Make.
- [ ] Tests: types round-trip, cells set/get, cells diff-counts-changed-only.

Acceptance criteria:
- [ ] Test target runs, all green, fails loudly with non-zero exit when a test fails.

Learning: the harness is itself a small pointers-and-structs exercise.

---

### CYAN-9 - frontends/cyanide-tty.c: walking skeleton
- Type: Task   Points: 2   Status: TODO
- Blocks: CYAN-10   Blocked by: CYAN-5, CYAN-6, CYAN-7

Wire core -> render -> PAL end to end.

Subtasks:
- [ ] Bring up TTY PAL, make a surface, size a grid to it.
- [ ] Write a hardcoded string into the grid, flush.
- [ ] Loop on poll_event until q, then shut down.

Acceptance criteria:
- [ ] Run it: text shows, q quits, terminal restored.
- [ ] This is the M0 walking skeleton.

---

### CYAN-10 - Terminal restore safety
- Type: Task   Points: 2   Status: TODO
- Blocks: none   Blocked by: CYAN-7, CYAN-9

Never leave a wrecked terminal.

Subtasks:
- [ ] atexit handler restoring termios.
- [ ] Signal handler (SIGINT, SIGTERM, optionally SIGSEGV) that restores before dying.
- [ ] Verify what's signal-safe in the handler.

Acceptance criteria:
- [ ] Ctrl-C leaves a usable shell.
- [ ] A forced kill mid-run leaves a usable shell.

Learning: signal-safety. What a handler may do, and why restore-on-crash needs one.

---

## Future milestones

Tickets for M1 onward. These are provisional: IDs are stable once written, but
acceptance criteria and subtasks get a review pass at the start of each milestone before
work begins, since earlier milestones will have taught me things. The further out, the
rougher. The same global Definition of Done applies to all of them.

---

## EPIC CYAN-E1 - M1 Editor core

Outcome: a usable single-file editor in the terminal. Type, move, delete, undo, redo,
open, save. Board order: 11 -> 12 -> 13 -> 14 -> 15 -> 16 -> 17, with 18 after 16 and
19/20 last.

### CYAN-11 - Piece table core
- Type: Story   Points: 5   Status: TODO
- Blocks: 12, 13, 16   Blocked by: CYAN-2

Subtasks:
- [ ] Original and append buffers; piece list as a linked structure.
- [ ] insert(offset, bytes), delete(offset, len) by splicing pieces.
- [ ] total_length, byte_at(offset), iterate/substring over a range.
- [ ] Pool-allocate pieces (first use of the arena/pool from core/util).

Acceptance criteria:
- [ ] Insert and delete are correct at start, middle, end, and across piece boundaries.
- [ ] No piece ever mutates buffer bytes; edits only re-link pieces.

Learning: the main data structure. Linked structures, splicing, ownership.

### CYAN-12 - Piece table fuzz against oracle
- Type: Task   Points: 2   Status: TODO
- Blocks: none   Blocked by: CYAN-11, CYAN-8

Subtasks:
- [ ] A dead-simple string oracle (just a growable byte array).
- [ ] Apply the same random insert/delete stream to both; compare full contents.
- [ ] Deterministic seed; print the seed on failure to reproduce.

Acceptance criteria:
- [ ] Thousands of random ops match the oracle exactly.
- [ ] A failing seed reproduces on rerun.

### CYAN-13 - Line index
- Type: Story   Points: 3   Status: TODO
- Blocks: 14, frontend rendering   Blocked by: CYAN-11

Subtasks:
- [ ] offset -> (row, col) and (row, col) -> offset.
- [ ] Patch the index on edit rather than full rebuild where practical.
- [ ] Decide and document the newline rule (LF internal; CRLF handled at load/save).

Acceptance criteria:
- [ ] Correct mapping after random edits (test vs a recomputed-from-scratch index).
- [ ] Handles empty file, no trailing newline, and a file that is only newlines.

Learning: index invalidation and the off-by-ones that come with it.

### CYAN-14 - Cursor, selection, movement
- Type: Story   Points: 3   Status: TODO
- Blocks: 15   Blocked by: CYAN-13

Subtasks:
- [ ] Cursor and a single selection as offsets.
- [ ] Movement: char, word, line, home/end, page, document start/end.
- [ ] Desired-column memory for vertical movement across short lines.

Acceptance criteria:
- [ ] Movement is correct around line ends, tabs, and the buffer ends.
- [ ] Word movement has a documented, tested word-boundary rule.

### CYAN-15 - Editing operations
- Type: Story   Points: 3   Status: TODO
- Blocks: 16   Blocked by: CYAN-14

Subtasks:
- [ ] insert text, delete range, backspace, forward-delete, newline, tab.
- [ ] Editing replaces the selection when one is active.
- [ ] Route every mutation through one choke point (sets up undo recording).

Acceptance criteria:
- [ ] All ops correct across line boundaries and with an active selection.

### CYAN-16 - Undo / redo
- Type: Story   Points: 5   Status: TODO
- Blocks: none   Blocked by: CYAN-15

Subtasks:
- [ ] Reversible op records in a tagged union; own the recorded span bytes.
- [ ] Transaction grouping so one batch of typing is one undo step.
- [ ] Bounded ring buffer; redo cleared on a new edit.

Acceptance criteria:
- [ ] Undo then redo returns to byte-identical state across mixed op sequences.
- [ ] Grouping boundaries behave (typing a word undoes as one step; tested).

Learning: command pattern in C, tagged unions, span ownership, ring arithmetic.

### CYAN-17 - Buffer object
- Type: Task   Points: 2   Status: TODO
- Blocks: 18, 19   Blocked by: CYAN-16

Subtasks:
- [ ] Bundle text store + path + dirty flag + cursor into one buffer type.
- [ ] Dirty set on edit, cleared on save.

Acceptance criteria:
- [ ] Edits set dirty; save clears it; open populates path and resets state.

### CYAN-18 - PAL fs_read / fs_write (tty/Linux)
- Type: Task   Points: 2   Status: TODO
- Blocks: 19   Blocked by: CYAN-7, CYAN-17

Subtasks:
- [ ] fs_read: whole-file into a caller-freed buffer; report length; handle errors.
- [ ] fs_write: write bytes, with a documented atomic-replace rule (temp + rename).

Acceptance criteria:
- [ ] Round-trips arbitrary bytes including embedded NULs.
- [ ] Write failure is reported, not silently dropped.

### CYAN-19 - Frontend key wiring
- Type: Story   Points: 3   Status: TODO
- Blocks: 20   Blocked by: CYAN-17, CYAN-18, CYAN-9

Subtasks:
- [ ] Map keys to editing ops; redraw only the changed region.
- [ ] Open the file named on the command line.
- [ ] Ctrl-S save, Ctrl-Q quit with a warning if dirty.

Acceptance criteria:
- [ ] Open, edit, scroll, save, quit all work from the keyboard.
- [ ] Quitting dirty prompts; not-dirty quits straight away.

### CYAN-20 - Round-trip and large-file tests
- Type: Task   Points: 2   Status: TODO
- Blocks: none   Blocked by: CYAN-19

Acceptance criteria:
- [ ] open -> edit -> save -> reopen is byte-correct, including no-trailing-newline and
      the CRLF rule.
- [ ] A 10 MB-plus file opens and edits without perceptible lag.

---

## EPIC CYAN-E2 - M2 View layer and config

Outcome: scrolling, status line, line numbers, multi-buffer, theming from a config file.
Board order: 21 -> 22 in parallel with 23, then 24 -> 25 -> 26, then 27, 28 throughout.

### CYAN-21 - Viewport model
- Type: Story   Points: 3   Status: TODO
- Blocked by: CYAN-13

Subtasks:
- [ ] Top line and left column; keep the cursor on screen with scroll margins.
- [ ] Vertical and horizontal scroll, including long lines.

Acceptance criteria:
- [ ] Cursor always visible; scrolling correct at both ends and on long lines.

### CYAN-22 - Status line and gutter
- Type: Task   Points: 2   Status: TODO
- Blocked by: CYAN-21

Subtasks:
- [ ] Status line: path, dirty marker, row:col, a language slot (filled in M3).
- [ ] Line-number gutter that stays correct under scroll and edit.

Acceptance criteria:
- [ ] Status and numbers correct while scrolling and editing.

### CYAN-23 - Multi-buffer model
- Type: Story   Points: 3   Status: TODO
- Blocked by: CYAN-17

Subtasks:
- [ ] List of buffers, an active index, next/prev/close.
- [ ] Dirty guard on close.

Acceptance criteria:
- [ ] Two-plus buffers open, switch, and close with a dirty warning.

### CYAN-24 - Config parser
- Type: Story   Points: 3   Status: TODO
- Blocks: 25, 26   Blocked by: CYAN-2

Subtasks:
- [ ] Hand-written lexer/parser for key = value with [sections]; comments; no code exec.
- [ ] Errors report line and column.
- [ ] Unknown keys warn but don't abort.

Acceptance criteria:
- [ ] Parses valid input, comments, sections; junk lines and unknown keys handled.
- [ ] Missing or broken config falls back to defaults without crashing, logs the error.

Learning: lexing, state machines, careful no-UB string scanning.

### CYAN-25 - Named actions and keybind map
- Type: Story   Points: 3   Status: TODO
- Blocked by: CYAN-24, CYAN-19

Subtasks:
- [ ] Actions are named; an action table maps names to functions.
- [ ] Config maps keys to action names rather than hardcoding bindings.
- [ ] Detect and report conflicting bindings.

Acceptance criteria:
- [ ] A keybind set in config takes effect; an unknown action name is reported.

### CYAN-26 - Theme table
- Type: Task   Points: 2   Status: TODO
- Blocked by: CYAN-24

Subtasks:
- [ ] Map token kinds and UI elements to colors; ship a cyan-forward default.
- [ ] Load overrides from config.

Acceptance criteria:
- [ ] Tab width, a color, and a keybind all change from config on launch.

### CYAN-27 - Config reload
- Type: Task   Points: 1   Status: TODO
- Blocked by: CYAN-25, CYAN-26

Acceptance criteria:
- [ ] A reload action re-reads config and applies changes without restart.

### CYAN-28 - View and config tests
- Type: Task   Points: 2   Status: TODO
- Blocked by: CYAN-21, CYAN-24

Acceptance criteria:
- [ ] Parser tests (valid, comments, sections, junk, unknown keys).
- [ ] Keybind resolution test; scroll-math test; a cell-grid snapshot.

---

## EPIC CYAN-E3 - M3 Syntax highlighting

Outcome: live deterministic coloring, C first, pluggable. Board order: 29 -> 30 -> 31 ->
32, then 33 -> 34, then 35.

### CYAN-29 - Tokenizer interface
- Type: Story   Points: 3   Status: TODO
- Blocks: all of E3   Blocked by: CYAN-11

Subtasks:
- [ ] Signature: (line bytes, carry-state-in) -> spans with kinds + carry-state-out.
- [ ] Line-based and pure (no globals), so it's trivially testable.

Acceptance criteria:
- [ ] A trivial whitespace/word tokenizer implements the interface and passes a snapshot.

### CYAN-30 - Token kinds and theme mapping
- Type: Task   Points: 2   Status: TODO
- Blocked by: CYAN-29, CYAN-26

Subtasks:
- [ ] Kinds: keyword, type, ident, number, string, char, line/block comment, preproc,
      punct, operator.
- [ ] Map kind -> color in the renderer.

Acceptance criteria:
- [ ] Spans render in theme colors; unknown kind falls back to default fg.

### CYAN-31 - C tokenizer
- Type: Story   Points: 5   Status: TODO
- Blocked by: CYAN-29

Subtasks:
- [ ] Lex C with carry state for block comments and strings spanning lines.
- [ ] Handle escapes, char literals, numbers, preprocessor lines.

Acceptance criteria:
- [ ] Keywords, strings, comments, numbers color correctly.
- [ ] Multi-line block comment and unterminated string color right via carry state.
- [ ] Pure: same input, same spans, every run.

### CYAN-32 - Incremental re-lex
- Type: Story   Points: 3   Status: TODO
- Blocked by: CYAN-31, CYAN-13

Subtasks:
- [ ] Cache per-line end-state; re-lex from the first dirty line until state reconverges.

Acceptance criteria:
- [ ] Editing line N only re-tokenizes from N down (verified by a counter).

Learning: incremental computation and the bug-prone reconvergence check.

### CYAN-33 - Language registry
- Type: Task   Points: 1   Status: TODO
- Blocked by: CYAN-31

Acceptance criteria:
- [ ] Extension -> tokenizer lookup; status line shows the language.
- [ ] Unknown extension falls back to plain text, no crash.

### CYAN-34 - Cap work per line
- Type: Task   Points: 1   Status: TODO
- Blocked by: CYAN-31

Acceptance criteria:
- [ ] A pathologically long line stays responsive (documented cap, tested).

### CYAN-35 - Syntax tests
- Type: Task   Points: 2   Status: TODO
- Blocked by: CYAN-31, CYAN-32

Acceptance criteria:
- [ ] Golden span snapshots for C (tricky comments, escapes, digraphs).
- [ ] Incremental test (minimal lines touched); fuzz for no-crash and determinism.

---

## EPIC CYAN-E4 - M4 Navigation

Outcome: file tree, fuzzy open, in-buffer search, keyboard-only. Board order: 36 -> 37
-> 38 -> 39/40, 41 independent, 42 throughout.

### CYAN-36 - PAL fs_list
- Type: Task   Points: 2   Status: TODO
- Blocks: 37   Blocked by: CYAN-7

Subtasks:
- [ ] List a directory: name + type per entry, caller-freed.
- [ ] Report errors (no such dir, permission).

Acceptance criteria:
- [ ] Lists a known fixture directory correctly, including hidden entries.

### CYAN-37 - File-tree data model
- Type: Story   Points: 3   Status: TODO
- Blocks: 39   Blocked by: CYAN-36

Subtasks:
- [ ] Lazy expand on demand; collapse frees children.
- [ ] Ignore rules (.git plus an ignore list from config).

Acceptance criteria:
- [ ] Expand/collapse correct; ignore list respected; big dirs stay lazy.

### CYAN-38 - Fuzzy finder scoring
- Type: Story   Points: 3   Status: TODO
- Blocks: 40   Blocked by: CYAN-2

Subtasks:
- [ ] Subsequence match with bonuses (word-boundary, start) and a gap penalty.
- [ ] Stable tie-break by path; a heap for top-N.

Acceptance criteria:
- [ ] Same query + same fileset gives the same ranking every run (golden test).

Learning: scoring, comparator design, stable sort, binary heap.

### CYAN-39 - Tree panel render
- Type: Task   Points: 2   Status: TODO
- Blocked by: CYAN-37, CYAN-21

Acceptance criteria:
- [ ] Tree renders, scrolls, shows expand state; selection navigable by keyboard.

### CYAN-40 - Fuzzy-open overlay
- Type: Task   Points: 2   Status: TODO
- Blocked by: CYAN-38

Acceptance criteria:
- [ ] Ctrl-P opens an overlay; typing filters; Enter opens; Esc cancels.

### CYAN-41 - In-buffer search
- Type: Story   Points: 3   Status: TODO
- Blocked by: CYAN-13

Subtasks:
- [ ] Literal, incremental; next/prev; wrap; highlight all matches.
- [ ] Documented case rule (smart-case or a config toggle).

Acceptance criteria:
- [ ] Highlights every match; n/N cycles; wraps; case rule honored.

### CYAN-42 - Navigation tests
- Type: Task   Points: 2   Status: TODO
- Blocked by: CYAN-38, CYAN-41

Acceptance criteria:
- [ ] Scorer golden rankings; stable sort under ties; ignore-rule matching;
      in-buffer match positions; tree expand/collapse model.

---

## EPIC CYAN-E5 - M5 Project search/replace and more languages

Outcome: project grep, regex (own engine), replace with preview, more tokenizers. Board
order: 43 -> 44 -> 45 -> 46 -> 47, 48 in parallel, 49 throughout, 50 anytime.

### CYAN-43 - Regex: parser to AST
- Type: Story   Points: 5   Status: TODO
- Blocks: 44   Blocked by: CYAN-2

Subtasks:
- [ ] Recursive-descent parse: literals, classes, anchors, quantifiers, groups, alternation.
- [ ] Fixed, documented feature set (no backreferences if NFA).
- [ ] Clear parse errors.

Acceptance criteria:
- [ ] AST snapshots for a spread of patterns; malformed patterns error cleanly.

Learning: recursive-descent parsing.

### CYAN-44 - Regex: NFA build and simulate
- Type: Story   Points: 5   Status: TODO
- Blocks: 45   Blocked by: CYAN-43

Subtasks:
- [ ] Thompson construction AST -> NFA.
- [ ] Set-of-states simulation (no catastrophic backtracking).
- [ ] Bounded; document the bound or a timeout.

Acceptance criteria:
- [ ] Conformance suite of pattern/input/expected-match cases passes.
- [ ] A known catastrophic-backtracking pattern stays bounded.

Learning: automata theory, set-of-states simulation, worst-case bounds. Deepest ticket.

### CYAN-45 - Project search
- Type: Story   Points: 3   Status: TODO
- Blocks: 46   Blocked by: CYAN-44, CYAN-36

Subtasks:
- [ ] Walk files via fs_list, honoring ignore rules.
- [ ] Literal and regex; collect file -> matches in deterministic order.

Acceptance criteria:
- [ ] Lists matches with file:line in stable order; jump opens the buffer at the spot.

### CYAN-46 - Replace with preview
- Type: Story   Points: 3   Status: TODO
- Blocked by: CYAN-45, CYAN-16

Subtasks:
- [ ] Replace one, all-in-file, all-in-project.
- [ ] Preview before applying; apply per file; undoable per buffer.

Acceptance criteria:
- [ ] Preview matches what gets applied (diff test).
- [ ] Replace-all is undoable.

### CYAN-47 - Search results panel
- Type: Task   Points: 2   Status: TODO
- Blocked by: CYAN-45

Acceptance criteria:
- [ ] Results render grouped by file; navigable by keyboard to a match.

### CYAN-48 - More tokenizers
- Type: Task   Points: 3   Status: TODO
- Blocked by: CYAN-31

Subtasks:
- [ ] Two or three of: Python, JSON, Markdown, shell.

Acceptance criteria:
- [ ] Each passes its golden snapshots and registers by extension.

### CYAN-49 - Regex and search tests
- Type: Task   Points: 2   Status: TODO
- Blocked by: CYAN-44, CYAN-45

Acceptance criteria:
- [ ] Regex conformance + determinism + worst-case bound; search ordering;
      preview-vs-applied diff.

### CYAN-50 - Replace correctness across encodings
- Type: Task   Points: 1   Status: TODO
- Blocked by: CYAN-46

Acceptance criteria:
- [ ] Replace is correct on files with mixed line endings and multibyte content.

---

## EPIC CYAN-E6 - M6 GUI on Linux

Outcome: same core in a window, mouse, glyph rendering. First C++. Board order: 51 -> 52
-> 53, 54 -> 55 in parallel, then 56, 57, 58, 59.

### CYAN-51 - Window and framebuffer (raw X11)
- Type: Story   Points: 5   Status: TODO
- Blocks: 52, 53   Blocked by: CYAN-5

Subtasks:
- [ ] Decide Xlib vs XCB; document why.
- [ ] Create a window; get a surface/image; blit a framebuffer into it. No SDL.

Acceptance criteria:
- [ ] A window opens and shows a solid framebuffer; closes cleanly.

Learning: raw windowing protocol, pixel buffers, event loop.

### CYAN-52 - Input events
- Type: Story   Points: 3   Status: TODO
- Blocked by: CYAN-51

Subtasks:
- [ ] Keyboard events mapped to the same PalEvent space as the TTY.
- [ ] Mouse: button, motion, wheel.

Acceptance criteria:
- [ ] Keyboard parity with the TTY build; mouse events arrive with correct coords.

### CYAN-53 - Clipboard and resize
- Type: Task   Points: 2   Status: TODO
- Blocked by: CYAN-51

Acceptance criteria:
- [ ] Copy/paste with the host clipboard; resize reflows the cell grid correctly.

### CYAN-54 - Glyph rasterizer: bitmap font
- Type: Story   Points: 3   Status: TODO
- Blocks: 55   Blocked by: CYAN-6

Subtasks:
- [ ] Embed a bitmap font; rasterize glyphs to a coverage bitmap at fixed cell metrics.
- [ ] Atlas cache.

Acceptance criteria:
- [ ] Text renders in the window using the same cell model as the TTY.

### CYAN-55 - Glyph rasterizer: TrueType outlines
- Type: Story   Points: 5   Status: TODO
- Blocked by: CYAN-54

Subtasks:
- [ ] Parse the glyf table; rasterize outlines; anti-alias; fixed-point math.

Acceptance criteria:
- [ ] A TrueType font renders crisply at the chosen cell size.

Learning: binary format parsing, curve rasterization, anti-aliasing.

### CYAN-56 - Mouse handling in core
- Type: Story   Points: 3   Status: TODO
- Blocked by: CYAN-52, CYAN-14

Subtasks:
- [ ] Click to place cursor; drag to select; wheel to scroll; click tree/tabs.
- [ ] Map mouse coords to cells.

Acceptance criteria:
- [ ] All mouse actions correct; coord->cell mapping tested.

### CYAN-57 - C++ GUI frontend
- Type: Story   Points: 3   Status: TODO
- Blocked by: CYAN-51, CYAN-54

Subtasks:
- [ ] cyanide-gui.cpp shared loop; PAL chosen at build time.
- [ ] RAII wrappers over PAL handles (window, surface, fds) with custom deleters.

Acceptance criteria:
- [ ] Window renders the same content as the TTY build; clean shutdown, no leaks (ASan).

Learning: RAII over C resources, extern "C" interop, move semantics.

### CYAN-58 - GUI conformance
- Type: Task   Points: 2   Status: TODO
- Blocked by: CYAN-57

Acceptance criteria:
- [ ] Same input script produces the same cell grid as the TTY backend.
- [ ] core/ diff is empty for this whole epic (only pal/render/frontend changed).

### CYAN-59 - Fonts and DPI pass
- Type: Task   Points: 2   Status: TODO
- Blocked by: CYAN-55

Acceptance criteria:
- [ ] Renders correctly at a couple of DPI/scale settings; documented limitations.

---

## EPIC CYAN-E7 - M7 Windows and macOS

Outcome: GUI parity on the other two desktops, same frontend, different PAL. Board order:
60 and 61 in parallel, then 62 -> 63 -> 64.

### CYAN-60 - pal/win (Win32)
- Type: Story   Points: 5   Status: TODO
- Blocked by: CYAN-57

Subtasks:
- [ ] Win32 window; GDI or Direct2D drawing; input; clipboard.
- [ ] Fit the Win32 message pump to the poll model.

Acceptance criteria:
- [ ] Builds and runs on Windows from the same tree; passes conformance.

### CYAN-61 - pal/macos (Cocoa)
- Type: Story   Points: 5   Status: TODO
- Blocked by: CYAN-57

Subtasks:
- [ ] Cocoa window; CoreGraphics drawing; input; clipboard. Objective-C++ (.mm).
- [ ] Fit the Cocoa run loop to the poll model.

Acceptance criteria:
- [ ] Builds and runs on macOS from the same tree; passes conformance.

### CYAN-62 - Per-OS build config
- Type: Task   Points: 2   Status: TODO
- Blocked by: CYAN-60, CYAN-61

Acceptance criteria:
- [ ] CMake builds each desktop OS with the right PAL and toolchain.

### CYAN-63 - CI matrix and no-ifdef check
- Type: Task   Points: 2   Status: TODO
- Blocked by: CYAN-62

Acceptance criteria:
- [ ] CI builds Linux/Windows/macOS and runs conformance + smoke tests.
- [ ] A grep check fails the build if an OS #ifdef appears in core/.

### CYAN-64 - Parity smoke tests
- Type: Task   Points: 1   Status: TODO
- Blocked by: CYAN-63

Acceptance criteria:
- [ ] open/edit/save/search smoke test green on all three desktops.

---

## EPIC CYAN-E8 - M8 Serotonin

Outcome: cyanIDE runs natively on Serotonin on gooey + input + TTY, with zero core
changes. Port only. Board order: 65 -> 66 -> 67 (TTY first), then 68, then 69.

### CYAN-65 - Cross-compile toolchain
- Type: Story   Points: 3   Status: TODO
- Blocks: all of E8   Blocked by: CYAN-3, CYAN-4

Subtasks:
- [ ] Toolchain/cross file for the 32-bit Serotonin target.
- [ ] Wire it into the Makefile cross-build.

Acceptance criteria:
- [ ] Core + render cross-compile for Serotonin and link (even if nothing runs yet).

Learning: cross-compilation, freestanding vs hosted, linking, ABI.

### CYAN-66 - pal/serotonin: TTY backend
- Type: Story   Points: 5   Status: TODO
- Blocked by: CYAN-65

Subtasks:
- [ ] fs_read/write/list via Serotonin syscalls; now_ms via its clock.
- [ ] Text via the OS TTY using the cell renderer; input from the OS.

Acceptance criteria:
- [ ] cyanIDE launches on Serotonin (TTY) and can open, edit, save a file.

### CYAN-67 - pal/serotonin: gooey GUI backend
- Type: Story   Points: 5   Status: TODO
- Blocked by: CYAN-66, CYAN-57

Subtasks:
- [ ] Window/surface via the window manager + gooey.
- [ ] Blit the framebuffer; map gooey input to PalEvent.

Acceptance criteria:
- [ ] cyanIDE runs windowed on Serotonin via gooey.

### CYAN-68 - Serotonin conformance
- Type: Task   Points: 2   Status: TODO
- Blocked by: CYAN-66

Acceptance criteria:
- [ ] Conformance suite passes on device or emulator; fs round-trip works.

### CYAN-69 - Zero-core-change verification
- Type: Task   Points: 1   Status: TODO
- Blocked by: CYAN-66

Acceptance criteria:
- [ ] The whole E8 diff touches only pal/serotonin and build config; core/ unchanged.
- [ ] If the PAL had to grow, the change is shared across all platforms, not Serotonin-only.

---

## PAL contract growth log

If any milestone forces a change to pal.h, note it here with the ticket and why, so the
contract's evolution is visible and every backend gets updated together.

- (none yet)
