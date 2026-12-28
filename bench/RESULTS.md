# Speed test results

Time and memory for each speed test, next to Tippecanoe 2.79.0. The data is made up. Both programs ran on the same GitHub machine for each test. Rhumb Tiler still worked on one processor core then, while Tippecanoe usually uses about three.

| Test | Our time | Tippecanoe's time | Times as fast | Our memory | Tippecanoe's memory |
| --- | ---: | ---: | ---: | ---: | ---: |
| 7.5 million points from a CSV file | 25.2 s | 187.6 s | 7.4× | 542 MB | 568 MB |
| 4 million points, one zoom level | 10.5 s | 77.0 s | 7.3× | 293 MB | 896 MB |
| 4 million points | 14.0 s | 92.8 s | 6.6× | 293 MB | 887 MB |
| 750,000 roads in one GeoJSON file | 34.3 s | 140.6 s | 4.1× | 273 MB | 546 MB |
| Tiles of 600,000 roads back to GeoJSON | 8.8 s | 35.8 s | 4.1× | 27 MB | 23 MB |
| 1.25 million features, many attributes | 33.7 s | 129.3 s | 3.8× | 782 MB | 2,818 MB |
| 40,000 roads, down to zoom 17 | 22.0 s | 77.9 s | 3.5× | 108 MB | 141 MB |
| 4 million buildings, tiles under 100 KB | 41.9 s | 147.7 s | 3.5× | 666 MB | 1,257 MB |
| 1.25 million roads, one on each line | 57.4 s | 201.2 s | 3.5× | 433 MB | 2,855 MB |
| 3 million points, joined into clusters | 29.9 s | 88.0 s | 2.9× | 487 MB | 657 MB |
| 600,000 buildings, down to zoom 14 | 15.4 s | 43.8 s | 2.8× | 159 MB | 233 MB |
| 200,000 roads in 500 files | 33.4 s | 84.7 s | 2.5× | 178 MB | 238 MB |
| 9,000 long tracks | 38.0 s | 87.5 s | 2.3× | 171 MB | 1,030 MB |
| 300,000 land parcels that share borders | 64.0 s | 112.6 s | 1.8× | 529 MB | 828 MB |
| Tiles of 3 million roads, copied | 16.3 s | 26.5 s | 1.6× | 35 MB | 202 MB |
| 900 very large coastlines | 122.9 s | 141.4 s | 1.1× | 158 MB | 502 MB |

Measured on 2026-12-27 at commit 1e005d8, in [this run](https://github.com/swork1/rhumb-tiler/actions/runs/52151363606), which also lists the options and checks the tiles from both programs against each other. Where it says "differs only as chosen", the tiles differ in ways we chose.

To repeat a test, use [compare.sh](compare.sh) on Linux or WSL2, because Tippecanoe does not run on Windows. When these numbers change, update the chart in [assets/speed.svg](../assets/speed.svg) too.
