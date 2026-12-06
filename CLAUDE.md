# command-bot

Composite GitHub Action that replies to slash commands in issue and pull request comments (`issue_comment` events).

## Layout

- `action.yml`: composite action, one bash step that runs `entrypoint.sh`.
- `entrypoint.sh`: the logic. Reads the event file with `jq` and calls the GitHub API with `gh api`.
- `tests/run.sh`: runs `entrypoint.sh` against `tests/events/*.json` with the fake `gh` in `tests/bin/`.
- `.github/workflows/example.yml`: the workflow this repo runs on itself. `test.md` is the target of its `/link` reply.

## Test

CI (`.github/workflows/ci.yml`) runs:

```sh
shellcheck entrypoint.sh tests/run.sh tests/bin/gh
bash tests/run.sh
```

plus actionlint through `raven-actions/actionlint@v2.3.0`.

## Release

Tags `v1.0.0` and `v1` point to the same commit, with a GitHub release for `v1.0.0`. Users pin `@v1`. For a new v1.x.y release, tag it and move `v1` to it.

## Rules

- Inputs and the comment body reach the script through `env:` and the event file only. Never put `${{ }}` inside a `run:` script. The `injection` tests check this.
- Call the GitHub API with `gh api`.
- Only commenters whose `author_association` is in `allowed-associations` can run commands. Comments from bots are ignored.
- Replies are static text. Never run code taken from a comment.
- Workflows use `actions/checkout@v7` with `persist-credentials: false`.
