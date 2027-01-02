# Speed test results

Time and memory for each speed test, next to Tippecanoe 2.79.0. The data is made up. Both programs ran on the same GitHub machine for each test. Rhumb Tiler does some of its work on all processor cores, and Tippecanoe most of its own.

| Test | Our time | Tippecanoe's time | Times as fast | Our memory | Tippecanoe's memory |
| --- | ---: | ---: | ---: | ---: | ---: |
| 7.5 million points from a CSV file | 9.0 s | 145.6 s | 16.2× | 483 MB | 568 MB |
| 4 million points, one zoom level | 6.6 s | 94.5 s | 14.4× | 277 MB | 877 MB |
| 4 million points | 8.6 s | 114.7 s | 13.4× | 275 MB | 877 MB |
| 750,000 roads in one GeoJSON file | 12.1 s | 108.0 s | 9.0× | 370 MB | 528 MB |
| 1.25 million features, many attributes | 15.0 s | 121.6 s | 8.1× | 822 MB | 2,802 MB |
| 1.25 million roads, one on each line | 20.5 s | 160.1 s | 7.8× | 524 MB | 2,855 MB |
| 40,000 roads, down to zoom 17 | 15.4 s | 101.8 s | 6.6× | 153 MB | 143 MB |
| 4 million buildings, tiles under 100 KB | 20.8 s | 134.8 s | 6.5× | 661 MB | 1,257 MB |
| 3 million points, joined into clusters | 17.1 s | 108.3 s | 6.3× | 467 MB | 657 MB |
| 600,000 buildings, down to zoom 14 | 10.0 s | 56.1 s | 5.6× | 127 MB | 233 MB |
| 200,000 roads in 500 files | 11.1 s | 62.3 s | 5.6× | 256 MB | 230 MB |
| Tiles of 3 million roads, copied | 3.5 s | 19.1 s | 5.5× | 75 MB | 202 MB |
| 9,000 long tracks | 21.0 s | 109.4 s | 5.2× | 239 MB | 1,030 MB |
| 300,000 land parcels that share borders | 33.1 s | 134.7 s | 4.1× | 267 MB | 828 MB |
| Tiles of 600,000 roads back to GeoJSON | 9.8 s | 30.4 s | 3.1× | 53 MB | 23 MB |
| 900 very large coastlines | 57.2 s | 172.6 s | 3.0× | 227 MB | 502 MB |

Measured on 2027-01-01 at commit f022aa9, in [this run](https://github.com/swork1/rhumb-tiler/actions/runs/53216986019), which also lists the options and checks the tiles from both programs against each other. Where it says "differs only as chosen", the tiles differ in ways we chose.

To repeat a test, use [compare.sh](compare.sh) on Linux or WSL2, because Tippecanoe does not run on Windows. When these numbers change, update the picture in [assets/speed.svg](../assets/speed.svg) and the table in the [README](../README.md) too.
