# PropTech Mobile API — API reference

Development snapshot: 18 December 2026 | API v1

## Overview

The Dart Shelf API provides read-only public marketplace discovery backed by Neon PostgreSQL. No authentication is required for the endpoints below. This is a development interface, not a production deployment.

Base URL: `http://127.0.0.1:8080/api/v1`

See [openapi.yaml](openapi.yaml) for the machine-readable contract. Legacy root and echo learning routes are outside this contract.

## Endpoints

| Method | Path | Purpose |
|---|---|---|
| GET | `/health` | Application health |
| GET | `/ready` | Database readiness |
| GET | `/listings` | Paginated property discovery |
| GET | `/listings/{id}` | Listing and associated details |
| GET | `/listings/{id}/media` | Public media |
| GET | `/listings/{id}/amenities` | Listing amenities |
| GET | `/listings/{id}/charges` | Additional charges |
| GET | `/counties` | County reference data |
| GET | `/localities` | Paginated locality reference data |
| GET | `/property-types` | Property type reference data |
| GET | `/amenities` | Amenity reference data |

## Listing discovery

All parameters are optional. Names are case-sensitive; unknown and repeated parameters are rejected.

| Parameter | Accepted values | Default |
|---|---|---|
| `page` | Integer 1–100000 | 1 |
| `limit` | Integer 1–100 | 20 |
| `search` | Trimmed text, maximum 100 characters | No search |
| `county_id` | Integer 1–2147483647 | All |
| `locality_id` | Integer 1–2147483647 | All |
| `type_id` | Integer 1–2147483647 | All |
| `bedrooms` | Integer 0–100 | All |
| `bathrooms` | Integer 0–100 | All |
| `min_rent` | Nonnegative decimal, up to 9 integer and 2 fractional digits | None |
| `max_rent` | Same as min_rent | None |
| `available_from` | Valid YYYY-MM-DD calendar date | None |
| `sort` | newest, oldest, rent_asc, rent_desc, bedrooms_asc, bedrooms_desc | newest |

Rent is in KES; minimum must not exceed maximum. Filters combine with AND. Search is case-insensitive substring matching; percent and underscore are literal characters. Blank trimmed search means no search. Availability filtering includes dates on or before the supplied date. Ordering uses an ID tie-breaker. Full-text, typo-tolerant and amenity-based listing search are not implemented.

Example (PowerShell):

```powershell
curl.exe "http://127.0.0.1:8080/api/v1/listings?county_id=47&bedrooms=2&min_rent=20000&max_rent=27000&sort=rent_asc"
```

Collection responses contain `data` and `pagination`. Pagination contains `page`, `limit`, `total_records`, `total_pages`, `has_next_page`, and `has_previous_page`. Out-of-range valid pages return an empty array; `has_previous_page` indicates page > 1. Counts and rows may be read in separate database snapshots.

## Listing representation

The public listing object has 19 fields:

| Fields | Representation |
|---|---|
| id, type_id, locality_id, county_id | Integer |
| title, slug, property_type, locality_name, county_name | String |
| description, thumbnail_url | Nullable string |
| monthly_rent, deposit | Decimal string |
| currency | KES |
| available_from | Nullable date string |
| last_confirmed_at, published_at | Nullable UTC timestamp string |
| bedrooms, bathrooms | Nullable integer |

Details return `data` containing the listing fields plus `media`, `amenities`, and `charges` arrays. Subresource endpoints return `data` containing the corresponding array. A visible listing with no child records returns an empty array, not 404.

- Media: `id`, `listing_id`, `media_type`, `url`, `alt_text` (nullable), `sort_order`. Ordered by sort order and ID. Thumbnail is the first ordered image URL, not necessarily a resized image.
- Amenities: `listing_id`, `amenity_id`, `amenity_name`.
- Charges: `id`, `listing_id`, `name`, `amount` (decimal string), `currency` (KES), `frequency`, `required` (Boolean). The field is **required**, not is_required.

Listing IDs must be positive decimal integers. ID validation precedes query validation. No query parameters are accepted on details or child routes. Missing or nonpublic listings return 404. Public responses exclude protected contact and exact-location fields.

## Reference data

Counties, property types and amenities return `data` (objects with `id` and `name`) and `total_records`. No query parameters are accepted.

Localities return `data` and `pagination`. Each locality contains `id`, `county_id`, `name`, `slug`, `county_name`. Parameters: `page` (1–100000, default 1), `limit` (1–100, default 50), `county_id` (existing county, 1–47), and `search` (trimmed, maximum 100 characters; locality or county name). Results are ordered by locality name, county name and ID. An existing county without localities returns an empty collection.

## Health and readiness

Neither endpoint accepts query parameters. Health returns HTTP 200 with `status: ok`, `service: proptech-mobile-api`, `api_version: v1`, and UTC `timestamp`. Readiness returns `status`, `service`, `database`, and UTC `timestamp`: HTTP 200 for ready/connected, HTTP 503 for unavailable/unavailable. Health alone does not establish database connectivity.

## Errors and validation

Application errors use JSON with `error` and `message` fields. Readiness 503 uses the readiness representation instead.

| HTTP | Error code | Meaning |
|---|---|---|
| 400 | invalid_parameters | Invalid, unknown or repeated query parameter |
| 400 | invalid_listing_id | Invalid listing identifier |
| 404 | listing_not_found | Listing absent or not public |
| 404 | route_not_found | Unmatched route (including tested unsupported methods) |
| 500 | internal_server_error | Unexpected application failure |
| 503 | — | Database unavailable |

Example:

```json
{"error":"invalid_listing_id","message":"Listing ID must be a positive integer."}
```

Unexpected application errors do not expose internal exception details. Transport failures may not return JSON. UTM parameters are not accepted by listing endpoints; acquisition tracking is a separate planned capability.

## HTTP headers

JSON responses use `Content-Type: application/json; charset=utf-8`. Application middleware sets:

| Header | Value |
|---|---|
| Cache-Control | no-store |
| X-Content-Type-Options | nosniff |
| X-Frame-Options | DENY |
| X-XSS-Protection | 0 |
| Referrer-Policy | no-referrer |

The Shelf server adapter is configured to omit X-Powered-By. HSTS is deferred until HTTPS deployment. No permissive CORS policy is enabled. These controls are not a substitute for authentication, authorization, rate limiting or production transport security.

## Development integration

Use IPv4 loopback for local testing. On a USB-connected Android development device, ADB reverse can forward device TCP port 8080 to the host port. See [android_connectivity.md](android_connectivity.md).

Example checks:

```powershell
curl.exe -i "http://127.0.0.1:8080/api/v1/health"
curl.exe -i "http://127.0.0.1:8080/api/v1/listings/129"
curl.exe -i "http://127.0.0.1:8080/api/v1/localities?county_id=47"
curl.exe -i "http://127.0.0.1:8080/api/v1/listings?page=0"
```

IDs and counts in demo examples are development fixtures, not permanent API guarantees. Authentication, protected actions, listing management, analytics, payments and production deployment are outside the current public API scope.
