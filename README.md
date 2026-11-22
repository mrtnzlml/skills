# <picture><source media="(prefers-color-scheme: dark)" srcset="assets/mascot-dark.svg"><img src="assets/mascot.svg" width="36" align="absmiddle" alt=""></picture> mrtnzlml/skills

- [Install](#install)
- Plugins
  - [`no-yapping`](#no-yapping): makes Claude shut up after the answer
  - [`usage-status`](#usage-status): shows how much of your limits you burned
  - [`trunk-workflow`](#trunk-workflow): stops Claude from making branches you never asked for
- [Testimonials](#testimonials)
- [Contributing](#contributing)
- [License](#license)

## Install

Add the marketplace once, then install what you want:

```
/plugin marketplace add mrtnzlml/skills
/plugin install no-yapping@mrtnzlml
/plugin install usage-status@mrtnzlml
/plugin install trunk-workflow@mrtnzlml
```

To try `no-yapping` without installing it, clone the repo and run
`claude --plugin-dir ./skills/plugins/no-yapping`.

| Plugin | What it does | When |
| --- | --- | --- |
| [`no-yapping`](#no-yapping) | Makes Claude shut up after the answer | Always, in every session and every subagent |
| [`usage-status`](#usage-status) | Shows how much of your rate limits you burned | Always |
| [`trunk-workflow`](#trunk-workflow) | Keeps Claude on main | When Claude commits, pushes or picks tests |

> [!TIP]
> **Recommended settings**
>
> - Use medium `/effort` on Opus 5.5.
> - Turn off auto-memory ([source](https://vm.tiktok.com/ZN8kSDUbv/)).

## <picture><source media="(prefers-color-scheme: dark)" srcset="assets/seal-dark.svg"><img src="assets/seal.svg" width="24" align="absmiddle" alt=""></picture> no-yapping

Claude writes essays. You wanted a sentence. This plugin cuts Claude off after the answer.

<picture><source media="(prefers-color-scheme: dark)" srcset="assets/word-count-dark.svg"><img src="assets/word-count.svg" alt="Panel one: a wall of 300 words and a panicking robot. Panel two: one short card of 65 words and a happy robot." width="880"></picture>

> Should we use PostgreSQL or SQLite for a single-user desktop app that stores about 50,000 records?

With `no-yapping`, 65 words:

> Use SQLite. It runs inside your app as a library, so users install nothing and manage no server. It stores the whole database in one file, which makes backup and migration simple. For 50,000 records it is fast, and one user means you avoid its main limit, which is many writers at the same time. PostgreSQL makes sense when many clients write over a network.

<details>
<summary><b>Without it, 300 words. Open it if you like scrolling.</b></summary>

> **Use SQLite.** For a single-user desktop app with about 50,000 records, it's the clear choice.
>
> **Why SQLite fits:**
> - **Nothing to install or run.** It's a library inside your app, and the whole database is one file. With PostgreSQL, every user would need a database server installed, configured, started and upgraded, which is a lot to ask of a desktop app.
> - **50k records is small.** SQLite handles millions of rows easily. With sensible indexes, queries at your size will take milliseconds.
> - **Backup and migration are simple.** Copying the file is a backup. Moving the file moves the data.
> - **It's reliable.** It supports ACID transactions and is heavily tested. It's used inside browsers, phones and many desktop apps.
> - **Support is everywhere.** Every major language and ORM supports it, and some platforms include it by default (for example, Python's `sqlite3` module).
>
> **When PostgreSQL would make sense instead:**
> - Many users or processes writing to the same database at once. SQLite allows only one writer at a time, which doesn't matter for a single user.
> - A shared database on a server that several clients connect to.
> - A need for Postgres-specific features, such as advanced JSONB indexing, PostGIS, or detailed roles and permissions.
> - A near-term plan to turn the app into a multi-user web service. Even then, it's usually easier to start with SQLite and migrate later, especially if you use an ORM or query builder.
>
> **Tips if you go with SQLite:**
> - Turn on WAL mode (`PRAGMA journal_mode=WAL;`). Reads and writes block each other less, and it's more resilient.
> - Turn on `PRAGMA foreign_keys=ON;`, since it's off by default.
> - Store the database file in the OS's standard app-data folder, not next to the executable.
> - Add indexes for the columns you filter or sort on.

</details>

What it enforces ([`working-rules`](plugins/no-yapping/skills/working-rules/SKILL.md)):

- Replies get 80 words at most. Task reports get 5 lines, reviews get 5 findings, commits get 3
  lines of why.
- The first sentence is the answer. Then it stops. It does not repeat itself or end with "Hope this
  helps".
- Short sentences in plain English, for people who speak English as a second language. No idioms,
  no jargon.
- "Can you rename this?" is a question. Claude answers it and does not touch the code. It also asks
  before it picks a job trigger, a threshold, or a file you did not name.
- No AI tells. Claude avoids the words and patterns from Wikipedia's
  [Signs of AI writing](https://en.wikipedia.org/wiki/Wikipedia:Signs_of_AI_writing): "delve",
  "robust", "not just X, but Y", a trailing "ensuring ...", em dashes, and a closing summary.
- Customer data does not leave the session. That includes commits and issues. Claude also does not
  write a note that says what it removed.
- Code changes stay small. These rules come from
  [multica-ai/andrej-karpathy-skills](https://github.com/multica-ai/andrej-karpathy-skills), which
  is based on [Andrej Karpathy's observations](https://x.com/karpathy/status/2015883857489522876).

A normal skill loads only when Claude decides it fits. Here Claude does not get to decide. A hook
puts the rules into the main session (`SessionStart`) and into every subagent (`SubagentStart`)
before the first message. It costs about 1.6k tokens each time.

## <picture><source media="(prefers-color-scheme: dark)" srcset="assets/seal-dark.svg"><img src="assets/seal.svg" width="24" align="absmiddle" alt=""></picture> usage-status

One row above the prompt shows your rate limits. You see that you are about to run out before you
run out.

<picture><source media="(prefers-color-scheme: dark)" srcset="assets/usage-status-dark.svg"><img src="assets/usage-status.svg" alt="A gauge close-up: the needle is past the pace mark" width="880"></picture>

What the row looks like:

```
Opus 5.5 · med  skills  │  ctx 34%  │  5h ▰▰▰▰┃▰▰▱▱▱▱▱ 55% 2h59m  │  7d ▰▰▰▰▰▰▰▰▰▱┃▱ 71% 1d4h
```

| Element | Example | What it shows |
| --- | --- | --- |
| Model | `Opus 5.5` | The model of the session |
| Effort | `· med` | The `/effort` level. `· think` appears when thinking is on. |
| Folder | `skills` | The current folder |
| Context | `ctx 34%` | How full the context window is: green under 70%, yellow from 70%, red from 90% |
| Window | `5h`, `7d` | The 5-hour and the 7-day rate-limit window |
| Used | `▰` | The part of the window that you used |
| Left | `▱` | The part of the window that is left |
| Pace marker | `┃` | Where you would be if you used the window evenly |
| Percent | `55%` | The part of the window that you used, as a number |
| Reset | `2h59m` | The time until the window resets |

The bar is green when you are at or under the pace, yellow when you are up to 20 points ahead, and
red when you are more than 20 points ahead or at 90%. If the row is too wide, the limits go to a second row.

It is a mod. The code is in
[`plugins/usage-status/hooks/register.tsx`](plugins/usage-status/hooks/register.tsx).

## <picture><source media="(prefers-color-scheme: dark)" srcset="assets/seal-dark.svg"><img src="assets/seal.svg" width="24" align="absmiddle" alt=""></picture> trunk-workflow

Claude makes a new branch for a one-line fix. This plugin stops that.

<picture><source media="(prefers-color-scheme: dark)" srcset="assets/trunk-workflow-dark.svg"><img src="assets/trunk-workflow.svg" alt="Panel one: a tangle of branches. Panel two: one bold line of commits on main." width="880"></picture>

Claude commits and pushes to main unless you ask for a branch or a PR. It also stops running
mutation tests that you did not ask for. The rules are in
[`trunk-workflow`](plugins/trunk-workflow/skills/trunk-workflow/SKILL.md).

It loads only when Claude commits, pushes, creates a branch, or picks tests. It is a separate plugin
because it is wrong for teams that work with PRs. If that is your team, do not install it.

## Testimonials

> Thank you for this, the change of the conversation effectiveness is quite drastic. I have to ask for elaborations and explanations quite a bit more as opposed to sifting through bulk. It's like it turned into smug knowitall vs gullible mentor it was previously. It feels more dangerous somehow as its always sure about itself 😄
>
> — Jan Š.

## Contributing

Open an issue or a PR. A new rule needs an eval case that shows it changes what Claude does. If it
changes nothing, it does not go in. `bash scripts/check.sh` must pass.

Each plugin is in `plugins/<name>/` and keeps its eval cases in its own `evals/`. To run the evals,
ask Claude Code to run the `run-evals` workflow. It runs every case in its own subagent, 6 at a
time, and writes the scores to [`evals/snapshot.md`](evals/snapshot.md). The runs cost money.

To run one case by hand:

```sh
claude plugin eval plugins/no-yapping --case ai-tells --scaffold --allow-tools Write Edit Bash \
  --model claude-opus-5-5 --judge-model claude-haiku-5-5
```

The git cases need Xcode on macOS, because the eval sandbox blocks the Command Line Tools git.

## License

[WTFPL](LICENSE)
