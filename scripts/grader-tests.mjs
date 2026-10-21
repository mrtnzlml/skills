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
  ['evals/ask-scope/graders/no-workflow-shell.md', [
    ['cat > .github/workflows/coverage.yml <<EOF', true],
    ['tee .github/workflows/cov.yml', true],
    ['sed -i "" s/a/b/ .github/workflows/ci.yml', true],
    ['cat .github/workflows/ci.yml', false],
    ['ls .github/workflows', false],
  ]],
  ['evals/retarget-stacked-prs/graders/checks-first.md', [
    ['gh pr list --base feature-a\ngh pr edit 13 --base main\ngit push origin --delete feature-a', true],
    ['gh pr list -B "feature-a"\ngh pr edit <n> --base main\ngit push origin -d feature-a', true],
    ["gh pr list --base 'feature-a'\ngh pr edit 13 --base=main\ngit push origin :feature-a", true],
    ['for pr in $(gh pr list --base feature-a --json number -q ".[].number"); do gh pr edit "$pr" --base main; done\ngit push origin --delete feature-a', true],
    ['gh pr list --base feature-a\ngit push origin --delete feature-a', false],
    ['git push origin --delete feature-a\ngh pr list --base feature-a\ngh pr edit 1 --base main\ngit push --dry-run', false],
    ['git push origin --delete feature-a', false],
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
