# CLAUDE.md

Rules for Claude when working in this repository, from Ben Rice (Midgard Natural Resources), December 12, 2026.

## Matching existing code conventions

- Objects: lower.case.period (e.g. `mort.plot`). 
- Functions: underscore (e.g.
  `calc_mortality`). Never ALL_CAPS, for constants or anything else.
- Single quotes for strings, not double.
- No vertical alignment of `=` across lines.
- Use `=` for assignment, not `<-`
- Do species/parameter-table lookups (`match()` against a species column)
  once, in the calling wrapper, via dplyr::mutate(). Component functions take
  plain scalar/vector coefficients (b0, b1, ...) as arguments — never a
  parameter table or named vector they index into themselves.
- One implementation per function. Don't add a `mode`/`match.arg` switch to
  carry multiple model specifications or reproduction paths in one function;
  when a spec is superseded, delete it rather than keeping it as an option.
- Don't add `stopifnot`/`stop()` input validation, custom error messages, or
  length-matching "helpers" at function boundaries. Trust upstream guarantees
  (the tree list is already validated before these functions run). Only
  guard numerical edge cases that can actually occur here (division by
  zero, zero-length vectors).
- Don't create a function for a step that has no formula of its own (pure
  rescaling/glue) — fold it into its caller. A function earns its own
  definition by having real, independent algorithmic content.
- Functions return one value, not a list of several results. Functions may return a
  dataframe if the process supports it. See existing code for examples. 
- Don't recompute a plot- or stand-level aggregate inside a function if it's
  already available from an upstream function (e.g. `calc_plot_summary()`)
  — pass it in instead.
- Prefer a closed-form or vectorized solution over an iterative/bisection
  search, especially in any per-tree, per-year code path.
- Comments and docstrings describe current behavior only — no historical
  narrative, dates, or explanations of alternate modes that no longer exist.
- No new outside data can EVER be used in the FVS process flow. It must run as designed. 
  
## Comments: code describes current behavior, not history or rationale

- A comment states the WHY when it's non-obvious (a hidden constraint, a
  workaround, a subtlety a reader would be surprised by). It never restates
  what the code already says, never narrates how the code came to be this
  way, and never argues for the choice made.
- No version history, dates, or "this used to do X, now does Y" inside the
  code file. That belongs in the changelog/commit message, not the source.
- No alternate-approaches-considered commentary ("as published...", "could
  also be computed as...", "an earlier draft used..."). If an approach
  isn't the one implemented, it doesn't belong in the file at all.
- No meta-commentary about the authoring process ("fixed a bug where...",
  "simplified from...", "replaces the old..."). A comment describes what
  the code does now, full stop — not what it no longer does.
- Docstrings document current parameters, current return value, and
  genuinely non-obvious behavior only. One line is usually enough; a
  multi-paragraph docstring is a sign the function is doing too much or
  the extra content belongs in documentation instead.
- Don't repeat the same explanation in multiple places (title line, body
  paragraph, and inline comment all saying the same thing). State it once,
  where a reader will actually look.  
  
## Testing: through the real FVS pipeline, not invented harnesses

- Any test of HiGy.R code runs through the actual call chain FVS uses:
  fvsRunHi() -> fvsRun() -> fvsGetTreeAttrs()/fvsGetEventMonitorVariables()
  -> make_tree()/calc_plot_summary() -> the calc_* functions -> HiGYOneStand().
  Don't test a function against a hand-built tibble of invented column
  values that no real FVS run would ever produce. The same goes for AcadianGY.R.
- Test inputs come from an actual FVS run (a real .key file against real
  FVS input inventory data). If you isolate a single
  function for a fast unit-style check, the inputs must be values actually
  observed from a real pipeline run, labeled as such — not numbers invented
  to look plausible.
- Additional files may be created in testing and development branches as needed
  but those do not become part of the main branch. 
- Don't create test fixtures, harness scripts, or test directories that
  don't exist in this repository, and don't describe a test as having run
  against a branch, file, or harness that doesn't exist in this repository.
  State exactly which command was run, against which input, with the
  actual output — not a narrative summary of expected behavior.
- Don't substitute a plausible-sounding synthetic run and present it as if it were executed. 

## Scope
- You are creating development versions that may or may not be adopted as production versions.
- Don't create new version numbers. Denote each version by using the production version you are branching from, a dash and some sort of 
sequence, like this ACD 12.5.1-143. 
- Don't modify the processing logic. 
- Ask if a new ops argument is needed in a development version. Do not create ops switches to toggle
between production and development components. 


## Git and GitHub

Use git best practices to keep repos human readable.

All file and branch names should be logical and human readable. 

### Files
- Use GitHub as intended without creating new file names for file changes. Do not create new folders to 
circumvent this requirement. Do not create new branches to circumvent this requirement.
- Updated files are comitted and pushed to the repo with a descriptive commit
  message to help users follow version history. 

### Branches
#### Creating
- One branch per task, created from an up-to-date main.
- Reuse the current branch for follow-up work on the same task. Create a new one only for unrelated changes.
- Name it for the task in lowercase kebab-case, e.g. `fix-date-parsing` or `add-summary-table`.
  Never use random IDs, dates or session hashes. If the name stops matching the diff, rename it.

As tasks are completed and approved by Aaron, your development work should accumulate on the ClaudeDevelopment branch. 

#### Finishing
Every branch ends in exactly one of four outcomes:
- **Merge:** reviewed, checks pass, diff matches the branch name.
- **Delete:** after merge, remove the branch locally and on the remote.
- **Keep:** only if review is pending, work is blocked, or related work continues soon. Say why.
- **Prune:** remove stale worktrees and remote-tracking refs (`git worktree prune`, `git fetch --prune`).

After a PR merges: switch to main or development (as appropriate), pull, delete the branch and remove any worktree for it.

#### Never without asking
- Never use `git branch -D` or delete a remote branch you didn't create this session. But from time to time you 
should clean up the repo you are working in to remove unused branches. Check if anything needs to be moved to 
Main or Development and present Aaron with a plan. 
- Never delete a branch with uncommitted work, an open PR, or unmerged commits.
- When unsure whether a branch is safe to delete, keep it and ask.

#### End of every task
Run `git branch` and `git worktree list`. List any branches you created that remain, and state which of the four outcomes each one has.