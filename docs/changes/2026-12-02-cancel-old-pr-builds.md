# Cancel old pull request builds

## Summary

A new commit on a pull request now cancels that PR's build that is still running or waiting. Pushes to `main` still never cancel.

## Why

`release.yml` had `cancel-in-progress: false` for every event, so a new PR commit waited for the old build to finish ("This workflow is waiting for Build & Release #66 to complete"). That old build no longer matters once a newer commit is pushed. `tests.yml` already cancels old runs.

## Design

- `cancel-in-progress: ${{ github.event_name == 'pull_request' }}`. PR runs are grouped by `refs/pull/N/merge`, so each PR only cancels its own older runs.
- `main` keeps `false`: the release job creates the tag and uploads `install.sh`, the zip and the checksum. Cancelling it partway could leave a release with missing files, and `install.sh` downloads `releases/latest`. GitHub keeps only one waiting run per group, so a burst of pushes to `main` still ends with a release of the newest commit.
- `workflow_dispatch` runs also don't cancel, the same as before.
- Not picked: `cancel-in-progress: true` for everything (risks half-made releases).

## Files

`.github/workflows/release.yml`, `docs/README.md`.

## Verified / not verified

- Verified: the YAML parses.
- Not verified: seen on GitHub. Push two commits to a PR in quick succession; the first Build & Release run should show as cancelled.

## Follow-ups

None.
