# 002. First download stays under 10 MB gzipped

- Date recorded: 2026-12-26
- Decided by: Repository plan (Phase 0)
- Status: Accepted

**Decision.** CI reports the gzipped size against 10,000,000 bytes.

**Why.** Slow mobile connections.

**Alternatives.** Load extra assets separately, once needed.
