# Speed test results

Time and memory for each speed test, next to Tippecanoe 2.79.0. The data is made up. Both programs ran on the same GitHub machine for each test. Rhumb Tiler does some of its work on all processor cores, and Tippecanoe most of its own.

| Test | Our time | Tippecanoe's time | Times as fast | Our memory | Tippecanoe's memory |
| --- | ---: | ---: | ---: | ---: | ---: |
| 4 million points, one zoom level | 8.0 s | 69.4 s | 8.7× | 296 MB | 887 MB |
| 7.5 million points from a CSV file | 22.3 s | 187.5 s | 8.4× | 583 MB | 568 MB |
| 4 million points | 10.1 s | 83.4 s | 8.3× | 294 MB | 887 MB |
| 1.25 million features, many attributes | 33.0 s | 167.1 s | 5.1× | 836 MB | 2,824 MB |
| 750,000 roads in one GeoJSON file | 32.8 s | 141.1 s | 4.3× | 292 MB | 546 MB |
| 600,000 buildings, down to zoom 14 | 14.9 s | 55.5 s | 3.7× | 228 MB | 233 MB |
| 40,000 roads, down to zoom 17 | 16.4 s | 60.2 s | 3.7× | 163 MB | 140 MB |
| 1.25 million roads, one on each line | 55.4 s | 201.2 s | 3.6× | 439 MB | 2,855 MB |
| 4 million buildings, tiles under 100 KB | 50.7 s | 183.9 s | 3.6× | 820 MB | 1,257 MB |
| 3 million points, joined into clusters | 23.4 s | 78.3 s | 3.3× | 488 MB | 657 MB |
| Tiles of 600,000 roads back to GeoJSON | 12.5 s | 38.8 s | 3.1× | 27 MB | 23 MB |
| 900 very large coastlines | 61.6 s | 171.8 s | 2.8× | 264 MB | 501 MB |
| 200,000 roads in 500 files | 30.9 s | 85.5 s | 2.8× | 243 MB | 229 MB |
| 9,000 long tracks | 42.2 s | 108.7 s | 2.6× | 194 MB | 1,030 MB |
| 300,000 land parcels that share borders | 67.1 s | 134.3 s | 2.0× | 529 MB | 828 MB |
| Tiles of 3 million roads, copied | 16.7 s | 27.8 s | 1.7× | 35 MB | 202 MB |

Measured on 2026-12-28 at commit 63c7cb4, in [this run](https://github.com/swork1/rhumb-tiler/actions/runs/52195343482), which also lists the options and checks the tiles from both programs against each other. Where it says "differs only as chosen", the tiles differ in ways we chose.

To repeat a test, use [compare.sh](compare.sh) on Linux or WSL2, because Tippecanoe does not run on Windows. When these numbers change, update the chart in [assets/speed.svg](../assets/speed.svg) too.
