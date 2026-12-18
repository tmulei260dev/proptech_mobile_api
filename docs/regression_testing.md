# PropTech Mobile API — Regression testing

Development snapshot: 18 December 2026 | Phase 4.3E.8

## Scope

This record consolidates the reported final regression results for the public read-only Dart Shelf API backed by Neon PostgreSQL. Tests used the development database and IPv4 loopback HTTP endpoint. Results are development evidence, not production certification.

## Final results

| Verification stage | Successful checks |
|---|---:|
| Permanent automated suite | 191 |
| Live environment verification | 111 |
| Response structure verification (corrected) | 52 |
| Listing discovery | 69 |
| Listing and reference integrity | 172 |
| Input validation and HTTP security | 107 |
| Live subtotal | 511 |
| Cumulative total | 702 |

These are overlapping successful checks, not 702 distinct test cases or HTTP requests. Earlier performance, Android and security audit exercises are not added to this total. No unresolved failures remained in the reported final regression.

## Permanent automated suite

| Test file | Tests |
|---|---:|
| app_test.dart | 5 |
| error_middleware_test.dart | 9 |
| http_integration_test.dart | 13 |
| listing_routes_test.dart | 38 |
| listing_test.dart | 26 |
| query_validation_test.dart | 42 |
| reference_test.dart | 48 |
| security_headers_middleware_test.dart | 10 |
| Total | 191 |

The suite covers model serialization, service behavior, repository substitutes, pagination, filters, routing, errors, security headers and real loopback HTTP integration. Synthetic repository failures verify that confidential exception details are not returned. The suite does not replace live database integration testing.

## Live environment verification — 111 checks

All 11 public endpoints returned HTTP 200. The server was bound to 127.0.0.1:8080. Checks included 55 core security-header assertions, 11 framework-header absence checks, seven error cases and development fixture counts. Readiness confirmed database connectivity, not branch identity by itself.

## Response structure — 52 checks

The initial 49-check run had 46 passes and three failures caused by an incorrect test expectation for the charge field `is_required`. The actual Dart model and OpenAPI contract correctly use `required`. A corrective run passed six checks, including the three corrected assertions and three additional checks. Thus 46 + 6 = 52 successful checks; the three initial failures are not concealed or counted as successes.

The correction did not require application or database changes. Checks covered the 19-field listing representation, 22-field details representation, six pagination fields, child collections and reference envelopes. A field-name screen of 260 records found no forbidden field names; this was not exhaustive content inspection.

## Listing discovery — 69 checks

| Category | Checks |
|---|---:|
| Baseline | 2 |
| Pagination | 11 |
| County | 3 |
| Locality | 4 |
| Property type | 6 |
| Bedrooms and bathrooms | 8 |
| Rent | 4 |
| Availability | 3 |
| Search | 13 |
| Sorting | 6 |
| Combined filters | 5 |
| Empty results | 3 |
| Stability | 1 |

All passed. The combined Nairobi two-bedroom KES 20,000–27,000 query returned nine demo records. All six sort options passed primary ordering checks; independent tie-break verification was not established by this run. Demo bathroom and rent diversity remain limited.

## Listing and reference integrity — 172 checks

The run issued 163 HTTP requests over approximately 93.72 seconds. All 120 public listing details were compared with collection records. Child identity, schema, media order, thumbnail selection, amenity references, charge representation and sampled standalone/embedded equality were verified.

| Development collection | Records |
|---|---:|
| Listings | 120 |
| Media | 560 |
| Listing amenities | 600 |
| Charges | 240 |
| Counties | 47 |
| Localities | 40 |
| Property types | 10 |
| Amenities | 30 |
| Total | 1647 |

Eight listings had no media and null thumbnails. The other 112 had five media records each. Each listing had five amenities and two charges. Standalone child collections were compared for the first ten listings. These counts describe the fixture snapshot, not API guarantees.

## Input validation and HTTP security — 107 checks

All 107 scenarios passed in approximately 6.99 seconds.

| Expected HTTP status | Scenarios |
|---|---:|
| 200 | 14 |
| 400 | 78 |
| 404 | 15 |

Expected rejection responses count as successful negative tests. The run verified 535 required-header assertions, 428 absent-header assertions and 107 JSON content-type assertions. All 93 rejected requests were checked for the structured error envelope and sampled internal-information leakage patterns.

Coverage included invalid pagination, filters, unsupported and duplicate parameters, invalid and absent IDs, reference validation, unimplemented routes, unsupported methods and requests for protected fields. These tests do not prove authorization of future protected endpoints.

## Reproduction

From the project root in PowerShell:

```powershell
dart pub get
dart analyze
dart test
```

Start the configured development server in a separate terminal:

```powershell
dart run bin/server.dart
```

Example smoke checks:

```powershell
curl.exe -i "http://127.0.0.1:8080/api/v1/health"
curl.exe -i "http://127.0.0.1:8080/api/v1/ready"
curl.exe -i "http://127.0.0.1:8080/api/v1/listings?limit=5"
curl.exe -i "http://127.0.0.1:8080/api/v1/listings?page=0"
curl.exe -i "http://127.0.0.1:8080/api/v1/unknown"
```

Expected statuses are 200, 200 (when the database is ready), 200, 400 and 404 respectively. These smoke checks do not reproduce the entire historical live regression. The historical PowerShell reports are separate evidence; this document is a summary, not an executable live test suite.

## Remaining work and limitations

- Full OpenAPI semantic validation remains pending at this snapshot.
- Separate database reads may observe different snapshots under concurrent changes.
- Performance measurements are local development baselines; sustained mixed load and production latency remain unverified.
- Authentication, cross-user authorization, analytics, payments and protected contact/location disclosure require their own tests when implemented.
- User-generated content and media require moderation and metadata checks.
- Production HTTPS, rate limiting, operational monitoring and independent security assessment remain outstanding.

See [API reference](api_reference.md), [OpenAPI](openapi.yaml), [security audit](security_audit.md), [performance benchmark](performance_benchmark.md) and [Android connectivity](android_connectivity.md).
