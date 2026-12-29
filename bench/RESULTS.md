# Speed test results

Time and memory for each speed test, next to Tippecanoe 2.79.0. The data is made up. Both programs ran on the same GitHub machine for each test. Rhumb Tiler does some of its work on all processor cores, and Tippecanoe most of its own.

| Test | Our time | Tippecanoe's time | Times as fast | Our memory | Tippecanoe's memory |
| --- | ---: | ---: | ---: | ---: | ---: |
| 4 million points, one zoom level | 5.3 s | 69.6 s | 13.1× | 300 MB | 888 MB |
| 7.5 million points from a CSV file | 11.2 s | 139.9 s | 12.5× | 636 MB | 568 MB |
| 4 million points | 7.2 s | 84.3 s | 11.8× | 305 MB | 887 MB |
| 750,000 roads in one GeoJSON file | 11.9 s | 108.4 s | 9.1× | 398 MB | 546 MB |
| 1.25 million roads, one on each line | 19.9 s | 153.5 s | 7.7× | 556 MB | 2,855 MB |
| 1.25 million features, many attributes | 21.3 s | 122.2 s | 5.7× | 1,006 MB | 2,825 MB |
| 3 million points, joined into clusters | 14.5 s | 81.1 s | 5.6× | 501 MB | 657 MB |
| 200,000 roads in 500 files | 11.9 s | 60.9 s | 5.1× | 228 MB | 233 MB |
| 40,000 roads, down to zoom 17 | 12.4 s | 62.2 s | 5.0× | 157 MB | 141 MB |
| Tiles of 3 million roads, copied | 3.8 s | 18.8 s | 4.9× | 83 MB | 202 MB |
| 9,000 long tracks | 18.3 s | 87.4 s | 4.8× | 211 MB | 1,030 MB |
| 4 million buildings, tiles under 100 KB | 30.3 s | 132.5 s | 4.4× | 658 MB | 1,257 MB |
| 600,000 buildings, down to zoom 14 | 10.7 s | 43.4 s | 4.1× | 177 MB | 233 MB |
| 300,000 land parcels that share borders | 30.3 s | 111.1 s | 3.7× | 394 MB | 828 MB |
| Tiles of 600,000 roads back to GeoJSON | 9.6 s | 30.4 s | 3.2× | 78 MB | 23 MB |
| 900 very large coastlines | 49.9 s | 141.2 s | 2.8× | 196 MB | 501 MB |

Measured on 2026-12-28 at commit 0ed46b4, in [this run](https://github.com/swork1/rhumb-tiler/actions/runs/52440444879), which also lists the options and checks the tiles from both programs against each other. Where it says "differs only as chosen", the tiles differ in ways we chose.

To repeat a test, use [compare.sh](compare.sh) on Linux or WSL2, because Tippecanoe does not run on Windows. When these numbers change, update the picture in [assets/speed.svg](../assets/speed.svg) and the table in the [README](../README.md) too.
