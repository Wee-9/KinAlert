# KinAlert V1 — implementation record

User authorized Tasks2–8 and one final batch of iPhone acceptance. Groq Free is authorized only for synthetic evaluation. No real incident cloud inference is enabled.

## Implementation decisions

- API mediates every private read and write; existing client Firestore deny-all rules stay in place. Active detail refreshes every5seconds, home every30seconds while visible, plus immediate refresh on foreground Push. This replaces client listeners, costs polling reads/latency and avoids requiring new Console/rules-admin permissions.
- Bounded members(max5), devices(max2) and acknowledgements(max4) are maps on parent documents. Incidents and durable outbox remain separate documents, atomically committed using Firestore transactions. Existing pilot collections are separate.
- SOS controller runs in the browser bridge with injected clock, next to speech/GPS and visibility APIs. Node fake-clock tests cover timing; Flutter only renders snapshots and issues commands. This replaces the plan's Dart controller file location without changing user behavior.
- Separate V1 API Worker configuration preserves the existing pilot API for rollback. The public app URL stays the same once V1 passes checks.
- No Git commit/branch bootstrap: root repository has no HEAD and inherited nested repository is preserved. Source backup+SHA256 and manual execution ledger retain progress.

## Verification in progress

Latest verified candidate: API42/42, browser22/22, Flutter8/8, analyzer/tsc/releasebuild passed. New API and frontend are deployed at the existing stable app URL;8publishedassets hash-match. Live integration reran after review fixes including real synthetic Groq response and scoped fixtures were cleaned. Local key was found saved and validated with a successful authorized synthetic request, then stored only in Worker secret. Actual80-case run completed; see [AI evaluation](evaluation.md) and [review/fix evidence and rulings](v1-review.md). Batch iPhone V1 acceptance remains pending.

Domain/codec/HTTP tests cover membership, invite race/expiry/capacity, devices, idempotent incident creation, outbox lease/retry, current membership and recipient snapshots, ack and status. Browser tests cover session cleanup, self/witness, countdown races, hidden disarm, frozen retry and generic notification links. Flutter tests exercise role buttons, configuration boundary, countdown and receiver detail. These are automated checks; physical iPhone V1 acceptance is still pending.

## AI evaluation

Install no model locally. Save a Groq Free API key only to ignored `.tools/secrets/groq-api-key.txt`; never put it in the frontend or Git. Run from `evaluation/` using the pinned Node24 environment:

```powershell
npm run evaluate -- --provider rules --split all --output results/rules.json
npm run evaluate -- --provider groq --split all --output results/groq.json
```

Provider requests use only server-owned synthetic case IDs, strict JSON schema and a3.8second abort; responses are validated again. Free quota can still return429. No paid upgrade/retry loop is enabled. Keep dev50/test30 split fixed before prompt changes. Semantic fabrication requires human review; metrics leave it null until reviewed. Rules are labelled rules, not AI.

Official references checked26October2026: [Groq quickstart](https://console.groq.com/docs/quickstart), [structured output support](https://console.groq.com/docs/structured-outputs), [Firestore transactions](https://firebase.google.com/docs/firestore/reference/rest/v1/projects.databases.documents/commit).
