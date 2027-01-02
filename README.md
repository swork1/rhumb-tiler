<img src="assets/icon.svg" width="96" alt="Rhumb icon: four map tiles around a compass needle pointing north">

# Rhumb Tiler

A command-line program that turns map data into vector tiles: a map cut into small squares, so that a viewer only loads what it shows. It reads GeoJSON, FlatGeobuf, Geobuf, and CSV, and writes MBTiles, PMTiles, [Rhumb Tile](https://github.com/swork1/rhumb-tile) maps, or a folder of tiles.

It takes the same options as [Tippecanoe](https://github.com/felt/tippecanoe) 2.79.0 and makes the same tiles, apart from [a few chosen differences](tests/compat/). Tippecanoe's own tests check this.

> **Alpha.** It takes every Tippecanoe option, but refuses a few rare values, such as a gamma below 0, and `--check-polygons` does nothing. There are no downloads yet, it runs on Linux and Windows (x86-64) only, and the Rhumb Tile format may still change.

<table>
  <tr>
    <td align="center" valign="top" width="33%"><a href="https://github.com/swork1/rhumb-tile"><img src="https://raw.githubusercontent.com/swork1/rhumb-tile/main/assets/icon.svg" width="44" alt=""><br><b>Rhumb Tile</b></a><br>The map file format</td>
    <td align="center" valign="top" width="33%"><a href="https://github.com/swork1/rhumb-tiler"><img src="https://raw.githubusercontent.com/swork1/rhumb-tiler/main/assets/icon.svg" width="44" alt=""><br><b>Rhumb Tiler</b></a><br>Turns map data into tiles</td>
    <td align="center" valign="top" width="33%"><a href="https://github.com/swork1/rhumb-map"><img src="https://raw.githubusercontent.com/swork1/rhumb-map/main/assets/icon.svg" width="44" alt=""><br><b>Rhumb Map</b></a><br>Will serve and draw the map</td>
  </tr>
</table>

## Speed and memory

<img src="assets/speed.svg" width="1000" alt="Time and memory for 16 tests next to Tippecanoe 2.79.0. Rhumb Tiler is faster in all of them, from 3.0 to 16.2 times as fast. It uses less memory in 13, and more in 3: 200,000 roads in 500 files, 40,000 roads down to zoom 17, and tiles of 600,000 roads back to GeoJSON.">

<details>
<summary>Exact time and memory for each test</summary>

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

</details>

The data is made up, and both programs ran on the same GitHub machine for each test. [All results](bench/RESULTS.md) says how to repeat a test.

## Make a map file

There are no downloads yet, so build it first. This works on Linux and on Windows, on an x86-64 computer:

| System | What it needs | Where to run it |
| --- | --- | --- |
| Linux | Git, `curl`, glibc 2.27 or newer, `gcc` or `libc6-dev`, and Clang 16 or newer with `lld`. On Debian and Ubuntu, `setup-blood.sh` gets Clang and `lld` by itself. | Any terminal |
| Windows | [Git](https://git-scm.com/downloads/win), [LLVM](https://github.com/llvm/llvm-project/releases)'s Clang 16 or newer with `lld`, and the [Visual Studio C++ tools](https://visualstudio.microsoft.com/visual-cpp-build-tools/) with a Windows SDK. | Git Bash, which comes with Git |

The [Blood](https://blood-lang.org/) compiler calls its Windows version experimental. `setup-blood.sh` downloads that compiler, and the rest is the same on both:

```sh
git clone https://github.com/swork1/rhumb-tiler.git
cd rhumb-tiler
scripts/setup-blood.sh
.cache/bin/blood pkg fetch
.cache/bin/blood build rhumb_tiler.main -o .cache/bin/rhumb-tiler
```

This makes a small GeoJSON file with one café in it, and turns it into a map file:

```sh
echo '{"type":"Feature","properties":{"name":"Café"},"geometry":{"type":"Point","coordinates":[-122.42,37.77]}}' > places.geojson
.cache/bin/rhumb-tiler -o places.pmtiles places.geojson
```

For MBTiles, end the name of the map file in `.mbtiles` instead. For a folder of tiles, use `-e places`.

For a [Rhumb Tile](https://github.com/swork1/rhumb-tile) map, end it in `.rhumb`. That format is still a draft: [Rhumb Tile maps](docs/rhumb-tile-maps.md) says how to make one from a map you already have, and what to load later.

## In this repository

| Folder | What's inside |
| --- | --- |
| [apps/rhumb-tiler/](apps/rhumb-tiler/) | Turns GeoJSON, FlatGeobuf, Geobuf, and CSV into vector tiles. Stands in for `tippecanoe` |
| [apps/rhumb-decode/](apps/rhumb-decode/) | Turns vector tiles back into GeoJSON. Stands in for `tippecanoe-decode` |
| [apps/rhumb-enumerate/](apps/rhumb-enumerate/) | Lists the tiles in MBTiles files. Stands in for `tippecanoe-enumerate` |
| [apps/rhumb-join/](apps/rhumb-join/) | Puts tilesets together, and adds attributes from a CSV file or an SQLite database. Stands in for `tile-join` |
| [apps/rhumb-json/](apps/rhumb-json/) | Joins CSV columns to GeoJSON features, and gets features ready for sorting. Stands in for `tippecanoe-json-tool` |
| [apps/rhumb-overzoom/](apps/rhumb-overzoom/) | Makes one tile out of others, usually from lower zooms. Stands in for `tippecanoe-overzoom` |
| [pkg/](pkg/) | The parts that the programs are made of, such as reading GeoJSON, cutting shapes to tiles, and writing map files |
| [tests/compat/](tests/compat/) | Which of Tippecanoe's tests pass, and what may differ in the others |
| [bench/](bench/) | Speed tests on made-up data, and [their results](bench/RESULTS.md) |
| [docs/](docs/) | More about [Rhumb Tile maps](docs/rhumb-tile-maps.md) |
| [scripts/](scripts/) | Setup, checks and tests |

[ARCHITECTURE.md](ARCHITECTURE.md) shows how the parts fit together. This runs the checks that do not need Tippecanoe:

```sh
scripts/check.sh
```

The tests that compare it with Tippecanoe, `scripts/compat.sh` and `bench/compare.sh`, need Linux or WSL2, because Tippecanoe does.

## Contributing

Bug reports and ideas are welcome in [issues](https://github.com/swork1/rhumb-tiler/issues). Pull requests are limited to the maintainer.

## License

[MIT](LICENSE). Rhumb Tiler is not affiliated with Tippecanoe, Felt, or Mapbox.
