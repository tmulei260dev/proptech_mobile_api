# Android connectivity verification

**Project:** PropTech mobile API / temporary Flutter Connectivity Lab
**Date:** 18 December 2026
**Scope:** Development environment, Phase 4.3E.7

## Environment and architecture

- Android device: Redmi 15 5G, ADB serial `7279157b`.
- Windows development laptop: Dell Inspiron 3521.
- Flutter diagnostic project: `C:\Projects\proptech\proptech_connectivity_test`.
- Dart Shelf backend: `C:\Projects\proptech\proptech_mobile_api`.
- Local API: `http://127.0.0.1:8080/api/v1`.
- Database: Neon PostgreSQL development branch, `proptech_db`.
- Transport: USB ADB reverse TCP 8080; backend bound to IPv4 loopback. Debug-only Android network security configuration permits loopback HTTP. Production HTTPS is not verified.

## Reproduction

Start the backend in its own PowerShell terminal:

```powershell
Set-Location C:\Projects\proptech\proptech_mobile_api
dart run bin/server.dart
```

In another terminal, with the authorized Android device attached:

```powershell
Set-Location C:\Projects\proptech\proptech_connectivity_test
$adb = Join-Path $env:LOCALAPPDATA 'Android\Sdk\platform-tools\adb.exe'
& $adb devices -l
& $adb -s 7279157b reverse tcp:8080 tcp:8080
flutter analyze
flutter test
flutter run -d 7279157b
```

Tap Run connectivity tests, then Properties > Fetch property listings. Verify theme switching and data retention. Stop only the backend with Ctrl+C, repeat API and property requests, restart the backend, retry property retrieval and rerun API checks. Remove the reverse mapping when no longer needed using `adb -s 7279157b reverse --remove tcp:8080` (or the full executable path above).

## Evidence and outcomes

Corrective verification report `phase_4.3E.7.4_corrective_verification_2026-12-18_12-11-05.txt`: zero analyzer issues, four automated tests passed, health and readiness successful, ADB mapping present. Physical device launch confirmed by screenshot.

| Evidence | Outcome |
|---|---|
| proptech_1.zip | Initial 12/12 API checks, 20 demo properties, light/dark themes and data retention |
| proptech_2.zip (4 screenshots) | 0 passed, 12 expected failures; average 2053 ms; property error and retry control |
| proptech_3.zip (5 screenshots) | Recovery run 12/12, zero failures |
| proptech_4.zip (4 screenshots) | Property retrieval restored, 20 records, remote and fallback images |
| proptech_5.zip (7 screenshots) | Second recovery run 12/12, zero failures |

Observed property error: `ClientException: Connection closed before full header was received` for the local listings endpoint. Screenshots establish the error and recovered state, but do not independently record the exact retry tap, backend process lifecycle, or absence of an app restart.

## Native device timing baseline

Durations in milliseconds include HTTP request and JSON validation. These are individual sequential runs, not sustained load tests.

| Endpoint | Initial | Recovery 1 | Recovery 2 |
|---|---:|---:|---:|
| /health | 312 | 13 | 34 |
| /ready | 3283 | 390 | 689 |
| /listings?limit=5 | 1103 | 1449 | 649 |
| /listings/129 | 3510 | 3467 | 544 |
| /listings/129/media | 543 | 523 | 515 |
| /listings/129/amenities | 538 | 519 | 488 |
| /listings/129/charges | 513 | 548 | 527 |
| /counties | 301 | 304 | 316 |
| /localities | 310 | 338 | 323 |
| /property-types | 296 | 299 | 284 |
| /amenities | 297 | 314 | 283 |
| Filtered listings | 550 | 567 | 563 |
| Total | 11556 | 8731 | 5215 |
| Mean (rounded) | 963 | 728 | 435 |

Filtered search: Nairobi county 47, two bedrooms, KES 20,000–27,000, ascending rent. All successful checks returned HTTP 200 and passed fixture-specific validation. The 120 listing count and listing 129 checks depend on current demo fixtures and listing freshness.

## Limitations and follow-up

- Development connectivity and manual recovery demonstrated; no production readiness certification.
- Timing variation is observed, not proof of an optimization or a particular cold-start cause.
- No sustained mobile load, cellular-only production API, automatic retry, offline cache, authentication or payment verification.
- Improve user-facing errors, retain cached listings during refresh, use bounded retries, lazy image loading, accessible status colours and singular/plural formatting in the permanent app.
- No database or backend source changes were required for this verification.

**Assessment:** Physical Android connectivity and observed failure/recovery checks passed. Subsequent API regression and database permission verification have been completed. Final development readiness review and repository commit remain pending. This is not production certification.

## Subsequent API verification

The final backend regression recorded 191 passing automated
tests and 511 successful live verification checks. These
are separate from the Android diagnostic application's
four automated tests and physical device exercises.

See [regression testing](regression_testing.md) and
[security audit](security_audit.md).

The timing totals and rounded means above were recalculated
during documentation review. Individual endpoint timings
were preserved. No new Android benchmark was executed.
