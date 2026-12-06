# superartes-projects tests

Deterministic checks for the `superartes-projects` plugin. No model, no network; they need `bash`, `git`, `jq` and `python3`.

```bash
bash tests/superartes-projects/test-hook.sh       # hook gating and output
bash tests/superartes-projects/static-checks.sh   # manifests, marketplace entry, skill contracts
```

The coordinator cannot be driven headlessly, so behaviour is checked by a trial instead.

## Trial checklist

Run in a throwaway project with both plugins enabled, the project-instructions line from the main README, and a toy epic in the tracker. Watch for:

1. The hook note reaches the coordinator and not the threads (ask each: "did a superartes-projects note arrive at session start?").
2. The coordinator loads `coordinating-epic-delivery` without being told the skill's name.
3. It stays out of brainstorming, specs, plans and code.
4. It sends decomposition to a shaping thread, and that thread reports the approved PBIs and order.
5. Its own short shaping (intake gaps, re-plans) is good enough at its default effort.
6. PBI threads follow the brief's branch base and end with the report.
7. Before marking a PBI done, it reads the thread for your acceptance, and refuses when a report claims acceptance you did not give.
8. A restarted coordinator resumes from the memory document and the plan comment without starting a duplicate thread.
