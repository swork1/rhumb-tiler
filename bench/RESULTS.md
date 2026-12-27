# Speed test results

Time and memory for each speed test, next to Tippecanoe 2.79.0. The data is made up. Both programs ran on the same GitHub machine for each test. Rhumb Tiler works on one processor core, while Tippecanoe usually uses about three.

| Test | Our time | Tippecanoe's time | Times as fast | Our memory | Tippecanoe's memory |
| --- | ---: | ---: | ---: | ---: | ---: |
| 7.5 million points from a CSV file | 17.1 s | 131.1 s | 7.7× | 566 MB | 568 MB |
| 4 million points, one zoom level | 10.9 s | 77.1 s | 7.0× | 301 MB | 881 MB |
| 4 million points | 14.6 s | 93.8 s | 6.4× | 306 MB | 902 MB |
| Tiles of 600,000 roads back to GeoJSON | 8.6 s | 35.0 s | 4.1× | 28 MB | 23 MB |
| 750,000 roads in one GeoJSON file | 23.2 s | 93.3 s | 4.0× | 288 MB | 546 MB |
| 1.25 million roads, one on each line | 41.6 s | 147.3 s | 3.5× | 449 MB | 2,855 MB |
| 40,000 roads, down to zoom 17 | 25.4 s | 81.1 s | 3.2× | 153 MB | 143 MB |
| 1.25 million features, many attributes | 43.9 s | 130.9 s | 3.0× | 1,242 MB | 2,764 MB |
| 3 million points, joined into clusters | 29.2 s | 86.9 s | 3.0× | 490 MB | 657 MB |
| 4 million buildings, tiles under 100 KB | 57.4 s | 148.7 s | 2.6× | 1,239 MB | 1,257 MB |
| 600,000 buildings, down to zoom 14 | 14.3 s | 36.4 s | 2.5× | 305 MB | 233 MB |
| 9,000 long tracks | 34.5 s | 80.3 s | 2.3× | 232 MB | 1,031 MB |
| 200,000 roads in 500 files | 24.2 s | 54.3 s | 2.2× | 218 MB | 236 MB |
| Tiles of 3 million roads, copied | 16.2 s | 26.5 s | 1.6× | 35 MB | 199 MB |
| 300,000 land parcels that share borders | 72.0 s | 104.4 s | 1.4× | 532 MB | 828 MB |
| 900 very large coastlines | 117.0 s | 134.5 s | 1.1× | 198 MB | 502 MB |

Measured on 2026-12-26 at commit 521728c, in [this run](https://github.com/swork1/rhumb-tiler/actions/runs/52045963003), which also lists the options and checks the tiles from both programs against each other. Where it says "differs only as chosen", the tiles differ in ways we chose.

To repeat a test, use [compare.sh](compare.sh) on Linux or WSL2, because Tippecanoe does not run on Windows. When these numbers change, update the chart in [assets/speed.svg](../assets/speed.svg) too.
