# Journey to the Abyss

- Windows desktop game using Godot 4.7 and typed GDScript. Keep the configured Forward+, Windows D3D12 and Jolt baseline unless an approved change calls for a different setup.
- Read [the prototype plan](docs/PROTOTYPE_PLAN.md) for scope, scene contracts, tuning and milestone acceptance. Run and report checks using [the shared playtest procedure](docs/PLAYTEST.md). Prefer Godot MCP for inspection when exposed and use the local Godot console CLI otherwise. Report evidence and unverified checks separately.
- Codex owns integration, `project.godot`, input mappings, shared interfaces and resources, sub/cabin, sonar, battery, the playable route and release checks. Give Claude Code a bounded scene, design review or audio task when capacity allows. Agree on scene ownership and interfaces before editing. Keep the dive root, sub/cabin, trench, wreck and creature in separate text scenes.
- Inspect Git status and worktrees before editing. Preserve local changes and diagnose baseline or access errors before proceeding. Use separate Git worktrees and branches for concurrent edits once a safe baseline exists. Give every shared file one named owner. Avoid history rewrites, resets, reinitialization and project uploads during the planning pass.
- Prefer text scenes and editable sources. Keep `.godot/`, machine-specific executable paths and local MCP settings out of shared files. Record asset author, source, license, required attribution and edits. Use original or suitably licensed assets.
- Handoffs include branch and commit, changed paths, interface expectations, reproduction commands and routes, results with evidence, and unresolved issues.

## Code quality and performance

- Keep typed GDScript readable. Reuse controllers, scene contracts and tuning resources when they fit. Extract shared rules that would otherwise need edits in several places. Keep unrelated systems independent.
- Use physics ticks for vessel movement and collision, and signals or input events for actions and state changes. Schedule perception, route replanning and other periodic work at a measured cadence suited to the mechanic. Use per-frame updates for work that needs smooth presentation or a response every rendered frame.
- Bound recurring work. Cache stable references and reusable results, and avoid repeated scene-tree searches, large allocations and unbounded loops in frequently called code. Cap active sonar returns, wake samples, AI memories and similar collections. Preserve sonar timing and give players time to read each return when rescheduling work.
- Profile representative gameplay before optimizing a suspected bottleneck. For performance-sensitive changes, use the Godot profiler or comparable evidence to check frame time and spikes on the affected F5 route with representative terrain, sonar and creature activity. Keep changes that measurably help or prevent work from growing unchecked.
- Preserve gameplay behavior during refactors. Verify through the normal F5 route and relevant existing checks. Record performance results and any unverified checks in the playtest report.
