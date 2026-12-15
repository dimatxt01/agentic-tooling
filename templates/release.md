<!-- agentic-tooling: release config for the releaser subagent. Fill in real commands. -->
# Release config

verify:     npm run typecheck && npm test
staging:    <command to deploy to staging>
smoke:      <command that checks staging works, e.g. curl -fsS https://staging.example.com/health>
deploy:     <command to deploy a specific SHA to production>
health:     <command that checks production, exits non-zero on failure>
wait:       5m
rollback:   <command to redeploy the previous SHA>
tag:        git tag release-$(date +%Y%m%d-%H%M) && git push origin --tags

## Handoff to release bot
The coordinator passes merged, green work to the releaser with:
- PRs: links, each merged with checks green
- Tickets: ids for each change
- Risks: what could break, critical paths touched
- Rollback: how to undo each change
The owner gives an explicit go per change. No go, no deploy.
