# Open-file tabs, dashboard search, and key hints

Baseline: 9e957a2, tracked tree clean, `nix flake check -L` and cached smoke passed. The active system input still pins the old 0.11.5 revision. Do not activate, push, or commit without explicit permission.

Council: linux-generalist recommended preserving mini.starter and mini.clue and reusing fff without a startup load. Interpret top tabs as open buffers; existing mini.tabline supplies this without an extra package and can indicate actual tab pages, too. Verify hints in a file buffer; do not replace mini.clue or claim a separate which-key plugin is installed.

## One vertical slice

Parent: add smoke coverage before implementation to `tests/smoke.lua`: use tabline evaluation with two named listed buffers; render the Starter home screen and select Find Files and Live Grep with the public Starter query/action interface, intercepting the corresponding fff public entry points; verify named Space-prefix groups and both existing fff mapping descriptions. Run `nix build --no-link .#checks.x86_64-linux.smoke -L`, expect assertions for the missing features, not a Lua crash.

Worker: only edit `modules/keys.nix`. Enable `tabline` from existing mini.nvim, default tab-page indicator and icons off. Add Starter Search items “Find files” and “Live grep”; preserve native actions and recent files. Defer existing fff via `require('lz.n').trigger_load('fff.nvim')` then call `find_files()` or `live_grep()` in the action, never during rendering. Label only existing mini.clue groups: normal-mode `<Leader>c` Code, `d` Debug, `f` Find, `h` Git hunks, `r` Refactor, `u` UI toggles, `x` Diagnostics, `y` Copy, and visual-mode `<Leader>y` Copy. Preserve generated clues, existing triggers, and all leaf keymaps. No new plugins/dependencies. Parent reviews and runs builds.

Parent: rerun focused smoke to GREEN and `nix flake check -L`; verify actual picker screens and clue popup in an isolated candidate session where practical. Keep the new plan unstaged and leave source edits uncommitted. No changes in homeflakestable.

## Outcome

- Confirmed RED for the missing tabs, both Starter items and the Space labels. Starter `open()` does not return a buffer; use current buffer. MiniStarter requires `items` to be a table; individual elements may be deferred functions. Tabline rendering observes the editor width; widen only for the test.
- Final `nixfmt --check`, `git diff --check`, focused smoke and `nix flake check -L` passed. Built candidate `/nix/store/489bb3psfv7a364vcp9y98780qyzch55-nixvim/bin/nvim` reports `NVIM v0.12.6`.
- Isolated PTY verified the two named open buffers in the top strip, both Starter entries launching real fff searches yielding local fixtures, and Space / Space f rendering their labels in a normal file buffer. Starter does not display the clue popup separately; it shows the two search entries directly.
- No commit, push, or system activation. Kanban t_735714c6.

