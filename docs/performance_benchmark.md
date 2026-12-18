# API performance baseline

18 December 2026 — Dell local Dart API, remote Neon development database. User-provided PowerShell curl results; no new benchmark executed during documentation.

## Sequential baseline (localhost)

15 scenarios × 10 measured requests: 150/150 HTTP 200, zero failures. Average and nearest-rank P95 in ms; size in KiB.

| Scenario | Mean | P95 | KiB |
|---|---:|---:|---:|
| Health | 224.30 | 284.58 | 0.11 |
| Readiness | 449.39 | 462.59 | 0.11 |
| Listings 20 | 708.95 | 774.85 | 11.16 |
| Listings 100 | 872.37 | 931.41 | 55.03 |
| Details | 701.10 | 742.19 | 1.95 |
| Media | 699.64 | 761.26 | 0.83 |
| Listing amenities | 670.08 | 690.71 | 0.30 |
| Charges | 674.90 | 727.41 | 0.25 |
| Search | 681.49 | 767.16 | 2.31 |
| Combined filters | 680.22 | 730.06 | 5.11 |
| Counties | 451.22 | 486.07 | 1.26 |
| Localities | 467.96 | 501.96 | 3.43 |
| Filtered localities | 687.65 | 717.11 | 2.19 |
| Property types | 439.05 | 459.85 | 0.31 |
| Amenities | 446.70 | 476.06 | 0.94 |

## Connection diagnosis

70/70 successful. Listener 127.0.0.1:8080 only. Mean total ms: health localhost 211.90, forced IPv4 12.00, literal IPv4 12.83; readiness localhost 422.06 vs IPv4 225.01; listings localhost 661.99 vs IPv4 472.95. Connection time on localhost ~204–208 ms vs IPv4 ~3–7 ms; consistent with address-family fallback, not proven by packet capture. Use literal IPv4 for local benchmarks.

## Concurrency (IPv4)

20 requests per scenario, 240/240 successful, zero failures. RPS includes curl process/batch overhead.

| Endpoint | Concurrency | Mean ms | P95 ms | Max ms | RPS |
|---|---:|---:|---:|---:|---:|
| Health | 1 | 2.37 | 3.12 | 4.11 | 140.85 |
| Health | 2 | 7.01 | 12.54 | 14.45 | 113.73 |
| Health | 5 | 16.82 | 28.71 | 33.09 | 100.25 |
| Health | 10 | 55.59 | 81.99 | 84.83 | 79.04 |
| Listings | 1 | 465.26 | 497.78 | 502.28 | 2.13 |
| Listings | 2 | 558.63 | 535.57 | 1942.64 | 3.38 |
| Listings | 5 | 930.00 | 3361.54 | 4999.44 | 3.94 |
| Listings | 10 | 968.96 | 1089.86 | 1092.60 | 8.99 |
| Details | 1 | 482.98 | 535.50 | 545.50 | 2.05 |
| Details | 2 | 489.46 | 535.89 | 680.03 | 3.75 |
| Details | 5 | 939.25 | 1144.29 | 1256.69 | 4.61 |
| Details | 10 | 1748.98 | 2127.83 | 2196.42 | 4.74 |

## Interpretation and next steps

460 measured requests across all three exercises, all successful. This is a small development baseline, not capacity or SLA evidence. P95 for ten samples equals maximum; twenty samples remain noisy. Listing concurrency five had a nearly five-second outlier. Detail throughput flattened at higher concurrency. Remote database round trips, pool contention and connection establishment are plausible contributors, not isolated measurements. Source confirms sequential listing data/count queries; details fetch parent then three children concurrently. Benchmark parallel or consolidated SQL before adopting, inspect query plans, consider reference caching and deployment proximity to database. Repeat with realistic data, sustained workloads, warm/cold connections and device network; profile Flutter rendering separately. No image download or rendering was measured.

## Subsequent development verification

This historical benchmark preceded the final Phase 4.3E.8
HTTP security and query-validation changes. Its measurements
have been retained without modification.

The subsequent regression recorded 191 passing automated
tests and 511 successful live verification checks. These
checks are separate from the 460 benchmark requests and
must not be interpreted as a new performance benchmark.

Repeat the performance exercises after substantial API,
database, infrastructure or caching changes. Production
capacity, sustained mixed workloads and service-level
objectives remain unverified.

See [regression testing](regression_testing.md) and
[security audit](security_audit.md).
