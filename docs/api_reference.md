# PropTech Mobile API — reference

Development snapshot: 18 December 2026. Base URL: `http://127.0.0.1:8080/api/v1`. All 11 routes are GET and require no authentication. JSON responses use UTF-8 and `Cache-Control: no-store`. See `openapi.yaml` for complete field schemas.

| Route | Successful body |
|---|---|
| /health | status, service, api_version, timestamp |
| /ready | status, service, database, timestamp |
| /listings | data array, pagination |
| /listings/{id} | data object with listing, media, amenities, charges |
| /listings/{id}/media | data array |
| /listings/{id}/amenities | data array |
| /listings/{id}/charges | data array |
| /counties | data array, total_records |
| /localities | data array, pagination |
| /property-types | data array, total_records |
| /amenities | data array, total_records |

## Filters

Listings: page 1–100000 (default 1), limit 1–100 (default 20), search (trimmed, max 100), county_id/locality_id/type_id (1–2147483647), bedrooms/bathrooms (0–100), min_rent/max_rent (1–9 digits, optional 1–2 decimal digits; nonnegative and ordered), available_from (valid YYYY-MM-DD), sort (newest default, oldest, rent_asc, rent_desc, bedrooms_asc, bedrooms_desc).

Localities: same page bounds, limit default 50, county_id 1–47 and must exist, search max 100 after trimming. Unknown or repeated query parameters rejected for both collections. Counties, property types and amenities reject all query parameters. Health, readiness and listing detail/subresources do not enforce this rule.

```powershell
curl.exe -s "http://127.0.0.1:8080/api/v1/listings?county_id=47&bedrooms=2&min_rent=20000&max_rent=27000&sort=rent_asc"
```

Pagination includes page, limit, total_records, total_pages, has_next_page, has_previous_page. Empty results are 200; total_pages is zero for zero matches. Previous-page flag means page > 1 even beyond the last page. Counts and data are separate database reads, not an atomic snapshot.

Money is serialized as strings in KES; dates as YYYY-MM-DD, timestamps UTC ISO 8601. Nullable fields are explicit nulls. Listing details flatten listing fields and add three arrays. Media URLs are not image binaries; demo URLs may be placeholders.

## Errors

400: invalid_parameters or invalid_listing_id. 404: listing_not_found for absent/nonpublic listing. 500: internal_server_error with generic resource message. These errors contain error and message strings. Readiness 503 uses its normal status/service/database/timestamp structure, not the error envelope. Unknown routes may return framework plain text; clients must handle non-JSON failures. Legacy `/` and `/echo/{message}` are learning routes outside the versioned contract.

## Flutter integration

Use configurable API base URL, typed models, URI query encoding, timeouts, loading/empty/error states and pagination. Use the detail endpoint instead of four redundant calls. Do not embed database credentials. Contact/location unlock, authentication, payments, subscriptions and analytics are not implemented in this API snapshot.
