# What I'm trying to learn

cyanIDE is also how I'm getting better at low-level C and C++, and the constraints are
set up for that. Core, render, and the TTY backend are C: manual memory, raw pointers,
polymorphism built out of function-pointer structs. The GUI backends and frontends are
C++: RAII, templates, move semantics.

Nothing third-party, just libc and the raw OS APIs. When I hit something a library would
normally hand me, I write it. By the time Serotonin runs cyanIDE I'll have hand-written
the containers, an allocator, a regex engine, a font rasterizer, UTF-8 handling, and raw
windowing on a few platforms.

The order below follows the milestones, each thing leaning on the one before it. When I
get stuck the plan is the same every time: write the naive version, make it correct
against a simple oracle, then make it fast.

## C foundations (M0-M1)

The container library comes before anything that needs it. A dynamic array generic over
element size. An owned-string type that tracks capacity separately from length so I stop
tripping over strcpy. An arena allocator (bump a pointer, free it all at once), then a
pool allocator for fixed-size nodes. A hash map with open addressing, FNV-1a, and a
rehash when it fills up. This is where void* generics, alignment, the way realloc can
invalidate every pointer into a buffer, and plain ownership discipline get drilled in.

The PAL struct is polymorphism by hand. A struct of function pointers is a vtable I'm
writing myself, and the opaque PalSurface* is encapsulation without a class. A good way
to see what C++ virtual is doing underneath.

The TTY backend is raw terminal work: termios raw mode with no curses, ANSI escapes
written out by hand, non-blocking reads, and signal handling for resize and for putting
the terminal back the way I found it. POSIX syscalls, file descriptors, errno,
signal-safety, atexit.

The piece table is the main data structure. Original and append buffers, a piece list
as a linked structure, edits done by splicing pieces instead of moving text, a line
index on top. Linked structures, index invalidation, amortized cost, cache behavior,
and testing by fuzzing against a dumb oracle. Worth writing down why I picked it over a
gap buffer or a rope.

Undo/redo is the command pattern in C: reversible op records in a tagged union, grouped
into transactions, in a bounded ring buffer. Tagged unions, who owns the recorded spans,
ring-buffer arithmetic.

## Systems and algorithms (M2-M5)

The config parser is a small hand-written lexer and parser for key = value with
sections, with errors that report a line and column. State machines and careful string
scanning with no UB.

The syntax tokenizers are state machines that carry state across lines for block
comments and strings, and that re-lex incrementally from the first dirty line down.
Writing a DFA by hand, incremental computation, keeping it a pure function so it's easy
to test, and capping the work per line.

The fuzzy finder is subsequence scoring with bonuses and penalties, a stable sort, and a
heap for the top results. Comparator design, stable sorting, a binary heap.

The regex engine is the big one. No PCRE. Parse the pattern into an AST, build a Thompson
NFA, and simulate it (or build out a DFA). Literals, character classes, anchors,
quantifiers, groups, alternation. An NFA simulation avoids catastrophic backtracking.
This is recursive-descent parsing, automata theory, set-of-states simulation, and
worst-case bounds, and it's the deepest part of the project.

UTF-8 gets handled by hand: decode and encode, the difference between a byte, a
codepoint, and a grapheme, and moving the cursor correctly over multibyte text. Bit
manipulation and the fact that a char is not a character.

## C++ and raw graphics (M6-M7)

The C++ frontend is where RAII meets the C core. Wrap PAL resources (windows, surfaces,
file descriptors) in classes whose destructors free them. unique_ptr with custom
deleters over C handles. Templates for the cell grid, span-style views. Move semantics
done carefully enough that I can explain exactly when a move happens and show there's no
double-free. Plus the rule of 0/3/5, a deliberate choice about exceptions versus error
codes, and clean extern "C" interop back to the core.

The font rasterizer means parsing a font file (an embedded bitmap font first, then
TrueType glyf outlines), rasterizing glyphs into a coverage bitmap, and caching the
atlas. Binary format parsing, curve rasterization, anti-aliasing, fixed-point math, and
the memory layout of the atlas.

The Linux GUI backend is raw X11, no SDL. Create a window through Xlib or XCB, blit my
framebuffer into it, handle keyboard and mouse events, deal with clipboard selections and
resizes. Event loops, the raw windowing protocol, pixel buffers, and all the unglamorous
stuff SDL normally hides.

Windows and macOS are the same contract against two more native APIs: Win32 with GDI or
Direct2D, and Cocoa with CoreGraphics (the macOS side is Objective-C++). Three different
OS APIs behind one interface, message pumps versus run loops, and keeping the
abstraction from leaking.

## The port (M8)

Serotonin is the cross-compile. A toolchain file for the target, and bringing the PAL up
on gooey, input, the TTY, and the OS's syscalls. Cross-compilation, freestanding versus
hosted, linking, ABI, the syscall interface, and finding out what libc gives me and what
I have to stub.

## C checklist

Tick these once I understand them, not just once the code compiles.

- When to use malloc vs an arena vs the stack, and who owns each pointer.
- Why realloc can invalidate every pointer into a buffer, and how I avoid that.
- Strict aliasing, alignment, memcpy versus punning through a cast.
- Building polymorphism by hand with function-pointer tables.
- const correctness, restrict, static linkage, header hygiene.
- Integer promotion, signedness bugs, size_t vs int.
- A list of actual UB I've hit and fixed.
- Tagged unions for variant data.

## C++ checklist

- RAII and the rule of 0/3/5 applied to real C resources.
- Move semantics: I can say when a move happens and prove there's no double-free.
- A generic container with no STL.
- extern "C" interop, C++ frontend calling the C core cleanly.
- unique_ptr with a custom deleter over a C handle.
- A deliberate exception strategy, either using them or -fno-exceptions with error codes.

## Tooling

Build everything under ASan and UBSan, run the core under valgrind. Warnings as errors,
-Wall -Wextra -Werror, with -Wconversion on now and then. Get fluent in gdb or lldb:
breakpoints, watchpoints, inspecting the piece table live, reading a backtrace out of a
core dump. Profile the piece table and the tokenizers with perf or cachegrind to see the
cache effects. When I hit a wall on the regex engine or the rasterizer, the rule is to
push through it rather than vendor around it.
