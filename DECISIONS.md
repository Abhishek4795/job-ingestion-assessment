# Assessment Decisions

## Primary source and ToS boundary

The assessment demo uses Jobicy as the single live source because it exposes a public JSON API for remote jobs and is a legitimate, low-risk public discovery source. We do not use LinkedIn, accounts, browser automation for the live path, CAPTCHA bypasses, or anti-detection tricks. The live design intentionally avoids hostile browser automation and does not claim undocumented anti-bot protections from Jobicy.

## Detection surface: what this design avoids

The live path is a normal HTTP client using a public API. The design accounts for the main detection surfaces:

- headless/browser fingerprinting: avoided by not using browser automation on the primary path
- request timing: rate-limited pacing and capped concurrency reduce bursty traffic
- headers: standard API headers and a User-Agent only; no spoofing or impersonation
- behavioral patterns: no scripted mouse movement, page-rendering flow, or login simulation
- source drift: parsing is isolated behind the source adapter so a contract change can be handled without rewriting the pipeline

This is intentionally low-risk and transparent compared with hostile browser automation.

## Implemented now vs production plan

Implemented now:
- `JobSource` / `PublicApiJobSource` / `JobicySource` adapter boundary
- public API fetch with timeout, retry, exponential backoff, and empty-list checks
- dedupe and health tracking persisted in JSON
- mock failure modes for `timeout`, `429`, `empty`, and `500` to exercise resilience locally

Production plan:
- if the primary source becomes unavailable, use another compliant public RSS/API source through the same adapter boundary
- keep source-specific parsing isolated and plug in the new source without altering the pipeline
- monitor source health and switch providers via the same contract, not by rewriting downstream logic

## Fallback plan when the primary source is shut down

The architecture is deliberately adapter-based: the pipeline only depends on the `JobSource` contract, not Jobicy internals. If Jobicy disappears or changes policy, another compliant public RSS/API source can be plugged into the same boundary with no downstream rewrite. The fallback is not another stealth source; it is a legitimate public source with the same contract.

## Resilience and operational constraints

- pacing/rate limiting: bounded request cadence and backoff values to reduce throttling risk
- retry/backoff: retries are attempted for transient errors and HTTP failures, with exponential delay
- session/identity: no session cookies or user identity is used in the live API path
- fallback: if the source is down or empty, the system reports degraded status instead of fabricating jobs
- source change handling: parsing is isolated and validation fails loudly when a payload shape changes

## Hard boundaries

No CAPTCHA bypass. No authentication bypass. No security-control bypass. No stealth or anti-detection evasion. Use only legitimate public API/RSS or controlled sources. If a provider becomes non-compliant, move to another compliant source through the adapter boundary instead of evading controls.
