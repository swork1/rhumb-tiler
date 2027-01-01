# Speed test results

Time and memory for each speed test, next to Tippecanoe 2.79.0. The data is made up. Both programs ran on the same GitHub machine for each test. Rhumb Tiler does some of its work on all processor cores, and Tippecanoe most of its own.

| Test | Our time | Tippecanoe's time | Times as fast | Our memory | Tippecanoe's memory |
| --- | ---: | ---: | ---: | ---: | ---: |
| 7.5 million points from a CSV file | 10.8 s | 156.8 s | 14.5× | 483 MB | 568 MB |
| 4 million points, one zoom level | 6.6 s | 95.4 s | 14.4× | 276 MB | 889 MB |
| 4 million points | 8.8 s | 115.2 s | 13.0× | 275 MB | 888 MB |
| 750,000 roads in one GeoJSON file | 13.0 s | 112.9 s | 8.7× | 317 MB | 546 MB |
| 1.25 million features, many attributes | 16.8 s | 130.3 s | 7.8× | 819 MB | 2,818 MB |
| 1.25 million roads, one on each line | 22.0 s | 163.6 s | 7.4× | 477 MB | 2,855 MB |
| 4 million buildings, tiles under 100 KB | 23.4 s | 147.1 s | 6.3× | 670 MB | 1,257 MB |
| 40,000 roads, down to zoom 17 | 16.8 s | 103.9 s | 6.2× | 119 MB | 143 MB |
| 3 million points, joined into clusters | 17.8 s | 109.6 s | 6.2× | 471 MB | 657 MB |
| 200,000 roads in 500 files | 13.3 s | 67.0 s | 5.0× | 206 MB | 240 MB |
| 600,000 buildings, down to zoom 14 | 9.2 s | 42.8 s | 4.7× | 127 MB | 233 MB |
| 9,000 long tracks | 19.0 s | 87.3 s | 4.6× | 221 MB | 1,031 MB |
| Tiles of 3 million roads, copied | 4.6 s | 18.3 s | 4.0× | 75 MB | 202 MB |
| 300,000 land parcels that share borders | 28.4 s | 110.7 s | 3.9× | 267 MB | 828 MB |
| 900 very large coastlines | 47.5 s | 140.8 s | 3.0× | 191 MB | 502 MB |
| Tiles of 600,000 roads back to GeoJSON | 11.7 s | 30.4 s | 2.6× | 44 MB | 23 MB |

Measured on 2026-12-31 at commit fafc145, in [this run](https://github.com/swork1/rhumb-tiler/actions/runs/53067579530), which also lists the options and checks the tiles from both programs against each other. Where it says "differs only as chosen", the tiles differ in ways we chose.

To repeat a test, use [compare.sh](compare.sh) on Linux or WSL2, because Tippecanoe does not run on Windows. When these numbers change, update the picture in [assets/speed.svg](../assets/speed.svg) and the table in the [README](../README.md) too.
