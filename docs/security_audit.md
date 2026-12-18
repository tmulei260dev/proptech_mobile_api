# Public API security review

18 December 2026 — development only; not a production certification.

## Evidence

Source export: 18 models/routes/services/utility files, all successfully exported. Earlier development-branch catalog review: restricted public login could SELECT 13 marketplace views, no write privileges on those relations, no base-table or base-column SELECT, no executable rental routines, no schema CREATE, no elevated role attributes. Public listing view filters published, vacant/upcoming, recently confirmed listings (14 days), and excludes future publication/confirmation. Child views join the public listing view. Earlier scan of 120 public listing titles/descriptions found zero matches for tested phone/email patterns. These are prior audit observations, not fresh checks in this documentation step.

## Source findings

- Public routes expose listing and reference fields, not dedicated contact or exact-coordinate fields. Health/readiness disclose service status only.
- Strict collection query allowlists, duplicate rejection, bounded pagination, validated dates/rents/sorts and positive listing IDs. Earlier repository review reported parameterized SQL and escaped search wildcards; repository files are not in this export.
- Generic retrieval errors; server logs error runtime type. JSON responses are no-store.
- No authentication middleware is needed for the current public read-only contract. Do not infer protection for future private routes.

## Outstanding work

Before public deployment: verify privileges using the actual restricted login, review repository and deployment configuration, enforce HTTPS, rate limits and request size limits, redact sensitive query/log data, review legacy echo route, normalize framework errors if desired, validate media URLs and strip EXIF/GPS metadata, moderate free-text contact/address leakage. Pattern scans cannot prove absence of sensitive data. Verify private endpoint authorization, payment webhooks and entitlements when implemented. Physical device connectivity and final regression remain pending. No production load/security test or penetration test has been performed here.
