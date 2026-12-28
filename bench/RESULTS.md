# Speed test results

Time and memory for each speed test, next to Tippecanoe 2.79.0. The data is made up. Both programs ran on the same GitHub machine for each test. Rhumb Tiler does some of its work on all processor cores, and Tippecanoe most of its own.

| Test | Our time | Tippecanoe's time | Times as fast | Our memory | Tippecanoe's memory |
| --- | ---: | ---: | ---: | ---: | ---: |
| 7.5 million points from a CSV file | 14.7 s | 157.5 s | 10.7× | 605 MB | 568 MB |
| 4 million points, one zoom level | 8.8 s | 90.3 s | 10.3× | 307 MB | 906 MB |
| 4 million points | 11.6 s | 108.1 s | 9.3× | 306 MB | 877 MB |
| 750,000 roads in one GeoJSON file | 16.0 s | 115.6 s | 7.2× | 366 MB | 546 MB |
| 1.25 million roads, one on each line | 26.3 s | 164.8 s | 6.3× | 518 MB | 2,855 MB |
| 40,000 roads, down to zoom 17 | 17.7 s | 91.4 s | 5.2× | 150 MB | 143 MB |
| 1.25 million features, many attributes | 22.4 s | 105.4 s | 4.7× | 847 MB | 2,795 MB |
| 9,000 long tracks | 14.5 s | 66.5 s | 4.6× | 216 MB | 1,031 MB |
| 200,000 roads in 500 files | 16.2 s | 67.8 s | 4.2× | 219 MB | 240 MB |
| 4 million buildings, tiles under 100 KB | 29.5 s | 110.5 s | 3.7× | 707 MB | 1,257 MB |
| 300,000 land parcels that share borders | 24.2 s | 88.1 s | 3.6× | 499 MB | 828 MB |
| 3 million points, joined into clusters | 29.5 s | 103.3 s | 3.5× | 511 MB | 657 MB |
| 600,000 buildings, down to zoom 14 | 9.2 s | 31.4 s | 3.4× | 161 MB | 233 MB |
| Tiles of 3 million roads, copied | 7.3 s | 22.1 s | 3.0× | 97 MB | 202 MB |
| 900 very large coastlines | 38.2 s | 107.5 s | 2.8× | 235 MB | 503 MB |
| Tiles of 600,000 roads back to GeoJSON | 12.6 s | 35.2 s | 2.8× | 27 MB | 23 MB |

Measured on 2026-12-28 at commit 78978a8, in [this run](https://github.com/swork1/rhumb-tiler/actions/runs/52379494996), which also lists the options and checks the tiles from both programs against each other. Where it says "differs only as chosen", the tiles differ in ways we chose.

To repeat a test, use [compare.sh](compare.sh) on Linux or WSL2, because Tippecanoe does not run on Windows. When these numbers change, update the chart in [assets/speed.svg](../assets/speed.svg) too.
