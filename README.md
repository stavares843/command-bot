# command-bot

A GitHub Action that replies to slash commands in issue and pull request comments.

When someone comments `/link` (or any command you configure) on an issue or PR, the action:

1. reacts with :eyes: so the commenter knows it was seen
2. checks the commenter is allowed to run commands
3. posts the configured reply as a new comment
4. reacts with :+1: on success, or :-1: and a clear `::error::` in the job log on failure

<img width="602" alt="Example reply from the bot" src="https://user-images.githubusercontent.com/29093946/207185075-1a2f80e4-51ed-48e1-8dcd-3feaaa2e7a20.png">

## Usage

Add `.github/workflows/command-bot.yml` to your repo:

```yaml
name: Command bot

on:
  issue_comment:
    types: [created]

permissions: {}

jobs:
  command:
    if: startsWith(github.event.comment.body, '/')
    runs-on: ubuntu-latest
    permissions:
      issues: write
      pull-requests: write
    steps:
      - uses: stavares843/command-bot@main
        with:
          commands: |
            /link [docs](https://example.com/docs)
            /help Available commands: `/link`, `/help`
```

The job-level `if:` skips normal comments without starting a runner. To react only on PRs, add `&& github.event.issue.pull_request`; for issues only, use `&& !github.event.issue.pull_request`.

See [.github/workflows/example.yml](.github/workflows/example.yml) for the workflow this repo runs on itself.

## Commands

Commands are defined by you, one per line in the `commands` input: the command, a space, then the reply (markdown).

| Command (example) | Reply |
| --- | --- |
| `/link` | `[test](https://github.com/stavares843/command-bot/blob/main/test.md)` |
| `/help` | ``Available commands: `/link`, `/help` `` |

A command only matches when it is the first word of the comment. `thanks, see /link above` is ignored.

## Inputs

| Name | Required | Default | Description |
| --- | --- | --- | --- |
| `commands` | yes | | One command per line: `/name reply body` |
| `allowed-associations` | no | `OWNER,MEMBER,COLLABORATOR` | Comma separated `author_association` values allowed to run commands |
| `github-token` | no | `${{ github.token }}` | Token used to add reactions and post replies |

## Outputs

| Name | Description |
| --- | --- |
| `command` | The command that ran, empty if none |

## Permissions and security

- Anyone can comment on a public repo, so only commenters whose `author_association` is in `allowed-associations` can run commands. Others get a :-1: reaction and the job fails with an error.
- The workflow needs `issues: write` (reactions and replies on issues) and `pull-requests: write` (the same on PRs). Nothing else.
- The comment body is never put into a script with `${{ }}`. All inputs reach the script through environment variables and the event file, so a comment like `/link $(rm -rf ~)` is just text. The tests in `tests/` check this.
- Comments from bots are ignored, so the bot cannot trigger itself.

## Limitations

- Replies are static text. There is no templating or running of arbitrary scripts.
- Command arguments after the first word are ignored.
- Only `issue_comment` events are supported (not PR review comments).
- Edited comments are not handled unless you add `edited` to the trigger types.

## Development

```sh
shellcheck entrypoint.sh tests/run.sh tests/bin/gh
bash tests/run.sh
```

The tests run `entrypoint.sh` against sample events in `tests/events/` with a fake `gh` on `PATH`.

## License

[MIT](LICENSE)
