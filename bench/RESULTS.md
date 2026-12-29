# Speed test results

Time and memory for each speed test, next to Tippecanoe 2.79.0. The data is made up. Both programs ran on the same GitHub machine for each test. Rhumb Tiler does some of its work on all processor cores, and Tippecanoe most of its own.

| Test | Our time | Tippecanoe's time | Times as fast | Our memory | Tippecanoe's memory |
| --- | ---: | ---: | ---: | ---: | ---: |
| 4 million points, one zoom level | 5.2 s | 69.8 s | 13.3× | 289 MB | 885 MB |
| 7.5 million points from a CSV file | 11.3 s | 145.1 s | 12.9× | 541 MB | 568 MB |
| 4 million points | 7.0 s | 84.4 s | 12.0× | 287 MB | 888 MB |
| 750,000 roads in one GeoJSON file | 11.8 s | 107.7 s | 9.1× | 390 MB | 526 MB |
| 1.25 million roads, one on each line | 20.1 s | 155.4 s | 7.7× | 524 MB | 2,855 MB |
| 1.25 million features, many attributes | 21.1 s | 121.9 s | 5.8× | 1,022 MB | 2,817 MB |
| 3 million points, joined into clusters | 14.5 s | 80.3 s | 5.5× | 498 MB | 657 MB |
| 200,000 roads in 500 files | 11.8 s | 61.4 s | 5.2× | 233 MB | 238 MB |
| 9,000 long tracks | 21.2 s | 109.4 s | 5.2× | 220 MB | 1,030 MB |
| 4 million buildings, tiles under 100 KB | 26.9 s | 136.1 s | 5.1× | 729 MB | 1,290 MB |
| 40,000 roads, down to zoom 17 | 12.2 s | 61.2 s | 5.0× | 121 MB | 143 MB |
| Tiles of 3 million roads, copied | 3.8 s | 18.9 s | 5.0× | 82 MB | 202 MB |
| 600,000 buildings, down to zoom 14 | 12.6 s | 55.9 s | 4.5× | 155 MB | 233 MB |
| 300,000 land parcels that share borders | 37.9 s | 135.1 s | 3.6× | 399 MB | 828 MB |
| Tiles of 600,000 roads back to GeoJSON | 9.8 s | 30.4 s | 3.1× | 58 MB | 23 MB |
| 900 very large coastlines | 61.1 s | 171.3 s | 2.8× | 190 MB | 501 MB |

Measured on 2026-12-29 at commit 58cceef, in [this run](https://github.com/swork1/rhumb-tiler/actions/runs/52559119423), which also lists the options and checks the tiles from both programs against each other. Where it says "differs only as chosen", the tiles differ in ways we chose.

To repeat a test, use [compare.sh](compare.sh) on Linux or WSL2, because Tippecanoe does not run on Windows. When these numbers change, update the picture in [assets/speed.svg](../assets/speed.svg) and the table in the [README](../README.md) too.
