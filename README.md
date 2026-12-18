
# PropTech Mobile API

A Dart-based REST API for a Kenyan property rental marketplace and property management platform.

The API provides the backend foundation for the PropTech Flutter mobile application, enabling property discovery, searching, filtering, pagination, listing details, multimedia retrieval and geographical reference data.

## Development status

**Current stage:** Public marketplace API foundation.

**API version:** v1

**Environment:** Development

The public read-only API has completed functional regression testing, database permission verification, HTTP security hardening and physical Android connectivity testing.

Production deployment and authenticated functionality remain under development.

## Technology stack

| Technology | Purpose |
|---|---|
| Dart | Backend programming language |
| Shelf | HTTP server and middleware |
| Shelf Router | REST API routing |
| PostgreSQL | Relational database |
| Neon | Managed PostgreSQL infrastructure |
| postgres | PostgreSQL connectivity and connection pooling |
| dotenv | Environment configuration |
| Flutter | Mobile application |
| OpenAPI 3.0.3 | API contract documentation |
| Git and GitHub | Version control |

## Architecture

```mermaid
flowchart TD
    Mobile[Flutter Mobile Application]
    API[Dart Shelf REST API]
    Web[Next.js Web Application and Backend]
    DB[(Neon PostgreSQL)]

    Mobile -->|REST API| API
    API -->|Restricted database access| DB
    Web -->|Server-side database access| DB
```

The mobile and web applications are intended to operate independently while sharing the same PostgreSQL database.

The Next.js web application is planned and is not implemented in this repository.

Mobile clients communicate with the Dart REST API rather than connecting directly to PostgreSQL.

## Implemented functionality

- Application health and database readiness endpoints.
- Secure PostgreSQL connection pooling.
- Public property listing retrieval.
- Pagination and total record counts.
- Case-insensitive property searching.
- County and locality filtering.
- Property type filtering.
- Bedroom and bathroom filtering.
- Minimum and maximum rent filtering.
- Property availability filtering.
- Six listing sorting options.
- Detailed property representations.
- Property media and thumbnail retrieval.
- Property amenities and additional charges.
- County, locality, property type and amenity reference data.
- Centralized JSON error handling.
- Strict query parameter validation.
- Standardized HTTP security headers.
- Restricted read-only database access.

## Project structure

```text
proptech_mobile_api/
├── bin/
│   └── server.dart
├── lib/
│   ├── config/
│   ├── database/
│   ├── middleware/
│   ├── models/
│   ├── repositories/
│   ├── routes/
│   ├── server/
│   ├── services/
│   ├── utils/
│   └── app.dart
├── test/
├── docs/
│   ├── openapi.yaml
│   ├── api_reference.md
│   ├── security_audit.md
│   ├── performance_benchmark.md
│   ├── android_connectivity.md
│   └── regression_testing.md
├── pubspec.yaml
├── pubspec.lock
└── README.md
```

## Getting started

### Prerequisites

- Dart SDK compatible with pubspec.yaml.
- Git.
- Access to the configured Neon development database.
- An authorized restricted database login.
- PowerShell or another supported terminal.

The development verification was performed using Dart SDK 3.14.2 on Windows.

### Clone the repository

```powershell
git clone https://github.com/tmulei260dev/proptech_mobile_api.git
cd proptech_mobile_api
```

### Install dependencies

```powershell
dart pub get
```

### Configure the environment

Configure the local environment using the settings expected by lib/config/environment.dart.

Use the development database and the authorized restricted public database login. The DATABASE_PUBLIC_URL setting must reference the appropriate development database connection.

For local development, configure the HTTP listener to use IPv4 loopback and port 8080.

### Start the API

```powershell
dart run bin/server.dart
```

The development API base URL is:

```text
http://127.0.0.1:8080/api/v1
```

## Public API endpoints

All currently documented endpoints use HTTP GET and do not require client authentication.

| Endpoint | Description |
|---|---|
| /health | Application health |
| /ready | Database readiness |
| /listings | Paginated property discovery |
| /listings/{id} | Detailed property information |
| /listings/{id}/media | Property media |
| /listings/{id}/amenities | Property amenities |
| /listings/{id}/charges | Additional property charges |
| /counties | County reference data |
| /localities | Locality reference data |
| /property-types | Property type reference data |
| /amenities | Amenity reference data |

All paths above are relative to the API v1 base URL.

## Example requests

### Application health

```powershell
curl.exe "http://127.0.0.1:8080/api/v1/health"
```

### Database readiness

```powershell
curl.exe "http://127.0.0.1:8080/api/v1/ready"
```

### Paginated property listings

```powershell
curl.exe "http://127.0.0.1:8080/api/v1/listings?page=1&limit=20"
```

### Filtered property discovery

Retrieve two-bedroom properties in Nairobi with monthly rent between KES 20,000 and KES 27,000, sorted by ascending rent.

```powershell
curl.exe "http://127.0.0.1:8080/api/v1/listings?county_id=47&bedrooms=2&min_rent=20000&max_rent=27000&sort=rent_asc"
```

### Property details

```powershell
curl.exe "http://127.0.0.1:8080/api/v1/listings/129"
```

Example identifiers depend on the development database fixtures.

See the API reference and OpenAPI specification for complete request and response definitions.

## Database security

The public API connects to PostgreSQL using a restricted login that inherits read-only marketplace view permissions.

The final development database audit verified:

| Application database objects | Total | Accessible to public login |
|---|---:|---:|
| Tables | 43 | 0 |
| Views | 30 | 13 |
| Routines | 60 | 0 |
| Sequences | 28 | 0 |

The public login has no application write permissions.

Public marketplace views exclude dedicated protected contact and exact-location fields.

The development database also contains seven row-level-security-enabled tables and twelve RLS policies. Authenticated-user authorization requires further testing when protected endpoints are implemented.

See the security audit for the complete scope, findings and limitations.

## HTTP security

Application responses use the following security headers:

| Header | Value |
|---|---|
| Cache-Control | no-store |
| X-Content-Type-Options | nosniff |
| X-Frame-Options | DENY |
| X-XSS-Protection | 0 |
| Referrer-Policy | no-referrer |

The Shelf HTTP adapter is configured to omit the X-Powered-By header.

The API rejects unsupported and repeated query parameters, validates listing identifiers and returns structured JSON application errors.

Production HTTPS, rate limiting, abuse prevention and authenticated authorization remain outstanding.

## Testing

Run static analysis:

```powershell
dart analyze
```

Run the automated test suite:

```powershell
dart test
```

### Development regression results

Recorded on 18 December 2026:

| Verification category | Successful checks |
|---|---:|
| Automated tests | 191 |
| Live environment verification | 111 |
| Response structure verification | 52 |
| Listing discovery verification | 69 |
| Listing and reference integrity | 172 |
| Input validation and HTTP security | 107 |
| Total | 702 |

The total represents cumulative successful verification checks with overlapping coverage, not 702 independent test cases.

No unresolved failures remained in the reported final regression.

### Performance verification

Historical development benchmarking recorded 460 successful HTTP requests across sequential, connection diagnosis and concurrency exercises.

These results provide a development baseline rather than a production capacity guarantee.

### Android connectivity

Physical device connectivity was verified using a Redmi 15 5G smartphone and a temporary Flutter diagnostic application.

The verification included:

- USB ADB reverse connectivity.
- Successful native API requests.
- Property retrieval and rendering.
- Light and dark theme switching.
- Simulated backend unavailability.
- Observed connectivity and property retrieval recovery.

The permanent Flutter application remains a separate development milestone.

## Documentation

| Document | Description |
|---|---|
| [OpenAPI specification](docs/openapi.yaml) | Machine-readable REST API contract |
| [API reference](docs/api_reference.md) | Endpoint and integration documentation |
| [Security audit](docs/security_audit.md) | Database and HTTP security verification |
| [Performance benchmark](docs/performance_benchmark.md) | Historical performance measurements |
| [Android connectivity](docs/android_connectivity.md) | Physical Android integration and recovery verification |
| [Regression testing](docs/regression_testing.md) | Automated and live regression results |

## Development roadmap

### Completed development foundations

- PostgreSQL database foundation.
- Public marketplace database permissions.
- Dart REST API foundation.
- Public property discovery.
- Property details and reference data.
- API security hardening.
- Functional regression testing.
- Physical Android connectivity verification.

### Planned development

- Analytics and visitor acquisition attribution.
- Permanent Flutter mobile application.
- Branding and reusable UI design system.
- Multiple light and dark themes.
- Animated and responsive user interfaces.
- Firebase Authentication.
- User profiles and protected functionality.
- Favorites and saved searches.
- Landlord and property management functionality.
- Multimedia storage integration.
- Maps and protected property location disclosure.
- Full-text and typo-tolerant property searching.
- Paystack payment integration.
- Subscription and entitlement enforcement.
- Independent Next.js web application.
- Production deployment and operational monitoring.

## Limitations

This repository currently provides a development-stage public read-only marketplace API.

Authentication, analytics ingestion, protected contact disclosure, listing management and payment processing are not yet implemented in the mobile API.

Development verification does not constitute production security certification, comprehensive penetration testing or production capacity validation.
