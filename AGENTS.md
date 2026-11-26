# Godot project workflow

- Keep this game's source, assets, and project documents under this directory on the shared drive.
- Before Godot work, load the relevant installed Godot skill for GDScript, scenes, signals, resources, UI, or export. Load `sql-game-data` when relational storage is in scope.
- Use `user-spec-planning` to clarify a new feature, `tech-spec-planning` for an agreed feature's implementation design, and `planning-workshop` for a substantial cross-cutting decision. Apply `modular-development-standard` when project code changes.
- Work in the smallest playable prototype slice that can answer the current design question. Record what was tried and the result.
- Keep `docs/concept.md` current when the game vision, audience, or core loop changes. Keep `docs/design.md` current when rules, data, architecture, interfaces, or visual direction changes. Keep `docs/implementation.md` current with the active slice, verification, and next decision. Update affected documents in the same change as code or assets; avoid rewriting unaffected documents.
- For a feature, define its expected behavior before implementation and document each changed module's responsibility and interface. Verify the slice in Godot before calling it complete.
- Use `tools/codex-routine` for a separate Codex CLI session on a bounded routine task when Luna `xhigh` is suitable. `.codex/config.toml` sets Luna `xhigh` as the default for subagents when subagents are otherwise authorized. Escalate to Sol or Astra for work that needs broader judgment or repeated correction. Neither this file nor a skill changes an already running session's model.
- For visual work, use the installed `imagegen` skill for concept images and `spritecook` skills for reusable game sprites, animation, tilesets, or UI kits when their output fits the chosen art direction. Save final project assets in this directory.
