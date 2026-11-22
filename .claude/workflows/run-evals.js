export const meta = {
  name: 'run-evals',
  description: 'Run every plugin eval case in parallel subagents and write evals/snapshot.md',
  whenToUse: 'Run the paid evals for all plugins in this repo, or for the cases named in args.cases',
  phases: [
    { title: 'Discover', detail: 'list the eval cases of every plugin' },
    { title: 'Run', detail: 'one agent per case runs claude plugin eval' },
    { title: 'Snapshot', detail: 'write evals/snapshot.md from the results' },
  ],
}

// args (all optional): { runs: 5, workers: 6, cases: ['ai-tells'], snapshot: true }
const RUNS = (args && args.runs) || 5
const WORKERS = (args && args.workers) || 6
const ONLY = (args && args.cases) || null
const WRITE_SNAPSHOT = !(args && args.snapshot === false)
const MODEL = 'claude-opus-5-5'
const JUDGE = 'claude-haiku-5-5'

const CASES = {
  type: 'object',
  properties: {
    cases: {
      type: 'array',
      items: {
        type: 'object',
        properties: { plugin: { type: 'string' }, name: { type: 'string' } },
        required: ['plugin', 'name'],
      },
    },
  },
  required: ['cases'],
}

const RESULT = {
  type: 'object',
  properties: {
    plugin: { type: 'string' },
    name: { type: 'string' },
    ok: { type: 'boolean', description: 'false if the eval command failed or wrote no result' },
    error: { type: 'string' },
    score: { type: 'number', description: 'aggregates.score, 0..1' },
    scoreWithout: { type: 'number', description: 'aggregates.scoreWithout, 0..1' },
    delta: { type: 'number', description: 'aggregates.delta, -1..1' },
    passed: { type: 'boolean', description: 'true if the case met its threshold' },
    runsPerArm: { type: 'number', description: 'length of cases[0].arms.with' },
    startedAt: { type: 'string' },
    claudeVersion: { type: 'string' },
    costUsd: { type: 'number' },
  },
  required: ['plugin', 'name', 'ok'],
}

phase('Discover')
const found = await agent(
  `In the repository in the current directory, list every eval case. A case is a directory
plugins/<plugin>/evals/<case>/ that contains prompt.md or case.yaml. Skip directories named
"results". Return the plugin directory name and the case directory name for each.`,
  { label: 'discover cases', schema: CASES, effort: 'low' },
)
let cases = (found && found.cases) || []
if (ONLY) cases = cases.filter(c => ONLY.includes(c.name))
log(`${cases.length} cases, ${RUNS} runs per arm, ${WORKERS} at a time`)

phase('Run')
const runCase = c => agent(
  `Run one paid eval case from the repository root (the current directory), then report the scores.

1. Run exactly this command with the Bash tool, with a timeout of 30 minutes:

   claude plugin eval plugins/${c.plugin} --case ${c.name} --runs ${RUNS} -j 2 --threshold 0 \\
     --scaffold --allow-tools Write Edit Bash --trust-plugin --no-publish \\
     --model ${MODEL} --judge-model ${JUDGE} \\
     --output-dir plugins/${c.plugin}/evals/results/swarm/${c.name}

2. Read plugins/${c.plugin}/evals/results/swarm/${c.name}/aggregate-result.json with jq.
   Report from it: cases[0].aggregates.score, .scoreWithout and .delta; whether the case met the
   threshold (aggregates.casesPassed > 0); the length of cases[0].arms.with; startedAt;
   claudeVersion; and the total cost that the command printed, if it printed one.

Do not edit any file. Do not retry the command. If it fails or writes no result, return ok=false
and the last lines of its output in "error".`,
  { label: `${c.plugin}/${c.name}`, phase: 'Run', schema: RESULT },
)

// A small worker pool: each eval already runs 2 Claude sessions at once, so a full fan-out of
// every case would hit the rate limit.
const queue = cases.slice()
const results = []
await parallel(Array.from({ length: Math.min(WORKERS, queue.length) }, () => async () => {
  while (queue.length) {
    const c = queue.shift()
    const r = await runCase(c)
    results.push(r || { plugin: c.plugin, name: c.name, ok: false, error: 'agent died' })
  }
}))

const failed = results.filter(r => !r.ok)
if (failed.length) log(`${failed.length} case(s) failed: ${failed.map(r => r.name).join(', ')}`)

if (WRITE_SNAPSHOT && !ONLY && results.some(r => r.ok)) {
  phase('Snapshot')
  await agent(
    `Run this command from the repository root and return its output. Do not edit any file yourself.

bash scripts/snapshot.sh plugins/*/evals/results/swarm/*/aggregate-result.json`,
    { label: 'write snapshot', phase: 'Snapshot', effort: 'low' },
  )
}

return {
  cases: results.length,
  failed: failed.map(r => `${r.plugin}/${r.name}: ${r.error || ''}`),
  costUsd: results.reduce((s, r) => s + (r.costUsd || 0), 0),
  results,
}
