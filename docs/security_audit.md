# PropTech Mobile API — Security audit

Development snapshot: 18 December 2026 | Phase 4.3E.8

## Scope and assessment

The public read-only Dart Shelf API is suitable for continued application development within the tested scope. This is not production security certification or a penetration test.

The database audit targeted Neon project `proptech-3`, development branch `br-jolly-wave-bhvdttkh`, database `proptech_db`, schema `rental`. All audit operations were read-only; the main database branch was not accessed or modified.

## Database identity and permissions

The API uses `proptech_mobile_public_login`, which inherits permissions from the non-login group `proptech_public`. The login and group have no superuser, create-database, create-role, replication or bypass-RLS privileges. The login has no other role memberships reported by the audit.

| Application objects | Total | Accessible | Restricted |
|---|---:|---:|---:|
| Tables | 43 | 0 | 43 |
| Views | 30 | 13 | 17 |
| Routines | 60 | 0 | 60 |
| Sequences | 28 | 0 | 28 |

These counts apply to the rental schema, not every PostgreSQL system or extension object. Effective privilege checks found no direct table-level or column-level read access to underlying rental tables, no application write privileges, no executable rental routines and no accessible rental sequences.

### Authorized views

The exact read-only allowlist is:

- `rental.marketplace_listings`
- `rental.marketplace_listing_media`
- `rental.marketplace_listing_amenities`
- `rental.marketplace_listing_charges`
- `rental.marketplace_counties`
- `rental.marketplace_localities`
- `rental.marketplace_property_types`
- `rental.marketplace_amenities`
- `rental.marketplace_plans`
- `rental.marketplace_plan_features`
- `rental.marketplace_advertisements`
- `rental.marketplace_promotions`
- `rental.marketplace_reviews`

The last five views do not imply that corresponding HTTP endpoints have been implemented.

### Database and schema privileges

CONNECT is permitted. USAGE on rental and public schemas is permitted. Permanent schema creation and object creation in these schemas are denied. Temporary object creation remains permitted and should be reviewed before deployment. Three public PostGIS metadata objects are readable: geography_columns, geometry_columns and spatial_ref_sys. These are not private property records; extension permissions require a separate review.

### Restricted login connectivity

The final audit reported successful retrieval using the restricted identity, with current_user and session_user both equal to proptech_mobile_public_login.

| Collection | Observed rows |
|---|---:|
| Listings | 120 |
| Media | 560 |
| Listing amenities | 600 |
| Charges | 240 |
| Counties | 47 |

These are development fixture counts, not production guarantees.

## Row-level security and visibility

Seven tables have RLS enabled: contact_unlocks, favorites, listings, notifications, properties, saved_searches and units. There are 12 policies. Forced RLS is not enabled on these tables; owners can ordinarily bypass RLS. Future authenticated roles and policies require independent positive and negative authorization tests. Public view access must not be treated as proof that authenticated-user RLS is correct.

The public listing view requires published status, vacant or upcoming occupancy, confirmation within the preceding 14 days, and confirmation and publication timestamps not in the future. Public child views are constrained by public parent visibility.

## Sensitive information

The authorized view column review found no direct protected contact, exact coordinate, authentication credential, Firebase identifier, private profile, payment transaction, individual subscription or contact-unlock fields. A limited phone/email pattern scan of 120 listing titles and descriptions returned zero possible matches. This does not establish absence of sensitive content in all text, URLs, images, video, metadata or encoded values.

Future content moderation must prevent protected contact and exact-location disclosure in user-generated content, including media and EXIF metadata. Contact and location entitlement checks must be enforced server-side when implemented.

## HTTP security and validation

The middleware applies the following headers to application responses:

| Header | Value |
|---|---|
| Cache-Control | no-store |
| X-Content-Type-Options | nosniff |
| X-Frame-Options | DENY |
| X-XSS-Protection | 0 |
| Referrer-Policy | no-referrer |

JSON responses use application/json; charset=utf-8. The Shelf adapter omits X-Powered-By. Server, HSTS and Access-Control-Allow-Origin were absent in the tested local responses. HSTS is deferred until HTTPS deployment; no permissive CORS policy is enabled. Header behavior at a future reverse proxy must be verified separately.

All 11 public endpoints reject unknown and repeated query parameters. Only listings and localities accept documented query parameters. Listing identifiers are validated before query parameters on detail and child routes. SQL filters use parameterized values and allowlisted sort choices. Application errors return a structured error/message object; readiness 503 uses its readiness representation. Unknown routes and tested unsupported methods return JSON 404. Internal exception details are not returned to clients. Transport-level failures may not follow this contract.

## Verification evidence

The final regression recorded 191 passing automated tests and 511 successful live verification checks (702 cumulative successful checks, including overlapping coverage). The final HTTP validation/security run passed 107/107 scenarios: 14 HTTP 200, 78 HTTP 400 and 15 HTTP 404. It verified 535 required security-header assertions, 428 absent-header assertions and 107 JSON content-type assertions. Expected 400 and 404 responses are successful negative tests. Server health, readiness and property retrieval remained operational after the run.

The physical Android connectivity and recovery exercise was completed using USB ADB reverse and a temporary diagnostic Flutter application. Local API binding remained IPv4 loopback. See [android_connectivity.md](android_connectivity.md), [api_reference.md](api_reference.md) and [openapi.yaml](openapi.yaml).

## Outstanding security work

| Item | Required before or during |
|---|---|
| Temporary object and extension permission review | Production deployment |
| Dedicated least-privilege analytics writer | Analytics integration |
| Firebase token verification and authenticated authorization | Protected API implementation |
| RLS and cross-user isolation testing | Authenticated functionality |
| Contact and exact-location entitlement enforcement | Protected disclosure |
| Payment signature verification, idempotency and reconciliation | Paystack integration |
| Content moderation and media metadata controls | User-generated listing publication |
| HTTPS, HSTS and reverse-proxy verification | Production deployment |
| Rate limiting, abuse controls and operational monitoring | Public launch |
| Sustained load testing and independent security assessment | Public launch |
| Privacy, retention and data protection review | Analytics and public launch |

## Limitations and change record

This assessment combines reported database catalog checks, authorized retrieval, automated tests and local HTTP verification. It does not establish exhaustive resistance to attacks, verify every PostgreSQL extension routine, test destructive operations, or certify production infrastructure. No database objects, data, roles or grants were changed during the final audit. No production credentials are included in this document.
