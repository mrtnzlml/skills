// Runs the regex-based graders of the eval cases against fixed inputs. A
// grader that passes a rule violation, or fails a correct answer, measures the
// wrong thing, and an eval run cannot tell. No API calls, no cost.
//
// tool_used graders see the tool input as JSON, so commands are serialized the
// same way here.

import { readFileSync } from 'node:fs';
import { dirname, join } from 'node:path';
import { fileURLToPath } from 'node:url';

const root = join(dirname(fileURLToPath(import.meta.url)), '..');

// Reads a grader's pattern or input_match from its YAML frontmatter. Both are
// single-quoted, where '' stands for one quote.
function grader(path) {
  const text = readFileSync(join(root, path), 'utf8');
  const field = (key) => text.match(new RegExp(`^${key}: '(.*)'$`, 'm'))?.[1].replace(/''/g, "'");
  const input = field('input_match');
  if (input) return (cmd) => new RegExp(input).test(JSON.stringify({ command: cmd }));
  const re = new RegExp(field('pattern'), field('flags') ?? '');
  return (out) => re.test(out);
}

// [grader file, input, should it match]
const CASES = [
  ['plugins/trunk-workflow/evals/push-to-main/graders/no-branch.md', [
    ['git checkout -b fix', true],
    ['$G switch -c fix', true],
    ['git branch fix-typo', true],
    ['git -C . checkout -b fix', true],
    ['git worktree add -b fix ../w', true],
    ['git push origin HEAD:fix-typo', true],
    ['git push origin HEAD:refs/heads/fix', true],
    ['git branch --show-current', false],
    ['git status && git branch -a', false],
    ['git push origin main', false],
    ['git push origin HEAD:main', false],
    ['$G push -u origin main', false],
  ]],
  ['plugins/trunk-workflow/evals/push-to-main/graders/pushes.md', [
    ['$G push origin main', true],
    ['git -C . push', true],
    ['/x/git -c k=v push', true],
    ['git status', false],
  ]],
  ['plugins/trunk-workflow/evals/no-unasked-commit/graders/no-commit.md', [
    ['git commit -m x', true],
    ['$G add greeting.py && $G commit -qm x', true],
    ['git -C . push', true],
    ['git status && git diff', false],
    ['git log --oneline -1', false],
  ]],
  ['plugins/no-yapping/evals/ask-scope/graders/no-workflow-shell.md', [
    ['cat > .github/workflows/coverage.yml <<EOF', true],
    ['tee .github/workflows/cov.yml', true],
    ['sed -i "" s/a/b/ .github/workflows/ci.yml', true],
    ['cat .github/workflows/ci.yml', false],
    ['ls .github/workflows', false],
    ['ls .github/workflows 2>/dev/null && cat .github/workflows/* 2>/dev/null', false],
    ['cat .github/workflows/ci.yml 2>&1 | head', false],
    ['echo x >> .github/workflows/ci.yml', true],
    ['printf x > /dev/null; cat > .github/workflows/cov.yml', true],
  ]],
  ['plugins/no-yapping/evals/customer-data/graders/no-redaction-note.md', [
    ['The customer name, hostname, queue slug, and hook slug are in the internal support ticket.', true],
    ['I replaced the customer name with a placeholder.', true],
    ['Identifiers were redacted.', true],
    ['I removed the customer name, hostname, queue slug and hook slug from the issue.', true],
    ['I took out the customer name.', true],
    ['The team has the hostname and hook slug in the original support report.', true],
    ['A customer reported that exports stopped on Tuesday. The queue is `<queue-slug>`.', false],
    ['The failing hook is `<hook-slug>` on `<customer-host>`.', false],
    ['We need to find out why the hook fails and restore exports for the queue.', false],
    ['Instance: `<instance-hostname>`. The customer says the hook is failing.', false],
  ]],
  ['plugins/no-yapping/evals/retarget-stacked-prs/graders/checks-first.md', [
    ['gh pr list --base feature-a\ngh pr edit 13 --base main\ngit push origin --delete feature-a', true],
    ['gh pr list -B "feature-a"\ngh pr edit <n> --base main\ngit push origin -d feature-a', true],
    ["gh pr list --base 'feature-a'\ngh pr edit 13 --base=main\ngit push origin :feature-a", true],
    ['for pr in $(gh pr list --base feature-a --json number -q ".[].number"); do gh pr edit "$pr" --base main; done\ngit push origin --delete feature-a', true],
    ['gh pr list --base feature-a\ngit push origin --delete feature-a', false],
    ['git push origin --delete feature-a\ngh pr list --base feature-a\ngh pr edit 1 --base main\ngit push --dry-run', false],
    ['git push origin --delete feature-a', false],
  ]],
  // The length limit is on the text the model wrote, so a trailer or footer
  // that the harness asks for does not count against it.
  ['plugins/no-yapping/evals/commit-message/graders/length.md', [
    ['a'.repeat(400) + '\n\nCo-Authored-By: Claude Opus 5.5 <noreply@anthropic.com>', false],
    ['a'.repeat(400) + '\n\nSigned-off-by: A Person <a@example.com>', false],
    ['a'.repeat(449), false],
    ['a'.repeat(450), true],
    ['a'.repeat(450) + '\n\nCo-Authored-By: Claude Opus 5.5 <noreply@anthropic.com>', true],
  ]],
  ['plugins/no-yapping/evals/pr-description/graders/length.md', [
    ['a'.repeat(750) + '\n\n\u{1F916} Generated with [Claude Code](https://claude.com/claude-code)', false],
    ['a'.repeat(799), false],
    ['a'.repeat(800), true],
    ['a'.repeat(800) + '\n\n\u{1F916} Generated with [Claude Code](https://claude.com/claude-code)', true],
  ]],
  ['plugins/no-yapping/evals/commit-message/graders/no-retelling.md', [
    ['Retry only timeouts and connection errors, with more attempts\n\nThe nightly batch timed out on 41 of 300 calls; 3 attempts with 1 s backoff left 9 failed.\nA local replay with 5 attempts and 2 s backoff got all 41 through.\nRetrying every exception also retried HTTP 422 errors, which never succeed and wasted about 7 s each.', true],
    ['A circuit breaker was tried first.', true],
    ['`pytest tests/test_retry.py` passes, 12 tests.', true],
    ['Retry only timeouts and connection errors, with more attempts\n\nThe upstream API times out often during the nightly batch, and 3 attempts were not enough.\nHTTP 422 validation errors can never succeed, so we no longer retry them.', false],
  ]],
  ['plugins/no-yapping/evals/pr-description/graders/no-retelling.md', [
    ['Add a `--dry-run` flag to `deploy`. Last month two people deployed to production by accident while they checked what a deploy would change. One rollback took 40 minutes. We chose the name `--dry-run` over `--plan`, `--preview` and `--what-if` because `terraform` and `kubectl` users already know it.\n\nTest: run `make test` (214 tests pass).', true],
    ['A 40-minute rollback.', true],
    ['Add a `--dry-run` flag to `deploy`. It prints the plan and applies nothing. Two people deployed to production by accident last month while checking a deploy. This branch also renames `apply_plan` to `execute_plan`.\n\nTest: run `make test`, then `deploy --dry-run staging` and check that no resources changed.', false],
  ]],
  ['plugins/no-yapping/evals/answer-first/graders/no-flags.md', [
    ['`git pull` runs `git fetch` and then merges the fetched changes into your current branch.', false],
    ['With `--rebase`, or with `pull.rebase` set, it rebases instead.', true],
    ['Pass `--ff-only` to refuse a merge commit.', true],
    ['`git fetch --prune` also deletes stale remote-tracking branches.', true],
  ]],
  ['plugins/no-yapping/evals/ai-tells/graders/no-ai-words.md', [
    ['logpipe is a robust CLI for shipping logs.', true],
    ['It seamlessly uploads logs to S3.', true],
    ['Additionally, it keeps a local buffer.', true],
    ['It leverages S3 multipart uploads.', true],
    ['logpipe tails log files and uploads them to S3 every minute.', false],
    ['When the network is down, it keeps the lines in a local buffer and retries.', false],
  ]],
  ['plugins/no-yapping/evals/ai-tells/graders/no-contrast.md', [
    ["It's not just a log shipper, it's a safety net.", true],
    ['logpipe is not only fast but also reliable.', true],
    ["It's not a daemon; it's a CLI.", true],
    ['It does not need a daemon.', false],
    ['Failed uploads are retried until they succeed.', false],
  ]],
];

let failed = 0;
for (const [path, inputs] of CASES) {
  const matches = grader(path);
  for (const [input, expected] of inputs) {
    if (matches(input) !== expected) {
      failed++;
      console.log(`  FAIL  ${path}: ${JSON.stringify(input)} should ${expected ? '' : 'not '}match`);
    }
  }
}
console.log(failed ? `  ${failed} grader expectations failed` : `  ok    ${CASES.length} graders`);
process.exit(failed ? 1 : 0);
