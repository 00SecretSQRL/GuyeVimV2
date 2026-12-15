# Handoff: nvim_rust 0.12 adoptions

Plan: `/home/guye/Documents/nvim_rust/.hermes/plans/2026-12-14_210317-nvim-012-adoptions.md`.
Read its "Execution log" section first.

## Final resume outcome (supersedes the checkpoint below)

- `main` is at `11cb6de`, nine commits ahead of origin, not pushed. Only the two `.hermes/plans/` documents are untracked; do not stage them.
- Tasks 3–6 landed separately as `3b10522`, `9bdec6a`, `20ab237`, `cc0937c`. Task 7 (`5ece6b6`) passed headless smoke, but Task 8 reverted ui2 (`11cb6de`) after it exceeded the startup budget. Final tracked content matches `cc0937c`.
- Final `nix flake check -L` exited 0 and the smoke log printed `SMOKE OK`. Candidate: `/nix/store/lkz98l62k9q400zzpzz0cz305kll1bvy-nixvim/bin/nvim` (0.12.6). The active editor was not changed.
- Same-session Hyperfine, 60 launches each: upgrade baseline 52.9 ms, retained build 54.3 ms, ui2 candidate 61.4 ms. Raw timing: `/home/guye/.hermes/cache/scratch/nvim-perf.2oiFJv`.
- Standards and Spec reviews are closed in the plan; all execution cards in tenant `nvim_rust` are done. The clipboard uses a stub in smoke. Real-terminal ui2 acceptance was not run. Push/deploy and `CLAUDE.md` changes still require explicit permission; mini.ai mappings were left alone.

## Original checkpoint (2026-12-14)

- Repo `/home/guye/Documents/nvim_rust` is on branch `main`, not pushed. The tree is
  clean except the untracked `.hermes/`, which must never be staged.
- Commits made:
  - `91646ce`: Task 0, nixos-26.11 / Neovim 0.12.6.
  - `cf4025e`: Task 1, options and folds (folds skipped above 10k lines).
  - `85d6a39`: Task 2, highlight on yank.
- Last gate: `nix flake check -L` exit 0, `SMOKE OK`, after 85d6a39.

## Remaining

- Tasks 3–6 (format toggle, blink docs, yank helpers, undotree). Each gets RED first,
  then GREEN, then one commit per task. The user authorized one commit per task.
  Before running RED, wrap any test lines that can raise in `pcall` (see the execution log).
- Task 7 (ui2): parent only, separate commit. Revert it if the headless smoke run
  misbehaves. Needs the user to check it interactively.
- Task 8: perf gate against the 37.7 ms hyperfine baseline.
- Task 9 (push, then `nix flake update nixvim` in homeflakestable): only on explicit request.
- After implementation: run the `code-review` skill on `91646ce^..HEAD`.
- Open decision for the user: the mini.ai `an`/`in` vs built-in incremental selection
  conflict. The default is to leave it as is.
- Suggested update to `CLAUDE.md`; it's a protected file, so get the user's consent first:
  - Remove the stale "25.11 Neovim" fff note and the "blink.pairs needs 0.12+" note.
  - Add the note about nvim-treesitter main's runtime queries.

## Verification command

```sh
cd /home/guye/Documents/nvim_rust
nix flake check -L > /home/guye/.hermes/cache/scratch/check.log 2>&1; echo exit $?
rg -A8 'SMOKE (OK|FAIL)|E5113' /home/guye/.hermes/cache/scratch/check.log
```
