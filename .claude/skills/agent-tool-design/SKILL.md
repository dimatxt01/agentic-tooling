---
name: agent-tool-design
description: Our rules for building tools that AI agents call (MCP servers, tool registries, function calling). Use when adding or changing an agent-facing tool.
---
# Designing tools for agents

- **Never throw across the boundary.** Every outcome is a normal result; errors are `isError` results
  with a stable `code` and a message the model can act on ("limit: must be <= 100").
- **Validate at the edge** with a schema; field-level messages; no stack traces to the model.
- **Scope every read and write** to the caller's tenant. For other tenants return NOT_FOUND, not
  FORBIDDEN (don't confirm existence).
- **Least privilege:** each tool declares the scope it needs; destructive tools are marked and gated
  (dry-run + confirmation token, or human approval).
- **Idempotent writes:** accept an idempotency key or an expected version (optimistic concurrency).
- **Bounded:** limits on page size, query length, time; no user-controlled regex without escaping.
- **Paginate with opaque cursors**; test that paging returns every item exactly once.
- **Audit every call:** who, tool, args minus secrets, outcome, duration.
- **Describe tools for the model:** what it does, when to use it, what the args mean.
