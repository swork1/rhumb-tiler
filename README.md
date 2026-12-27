<img src="assets/icon.svg" width="96" alt="Rhumb icon: four map tiles around a compass needle pointing north">

# Rhumb Tiler

A command-line program that turns map data into vector tiles: a map cut into small squares, so that a viewer only loads what it shows. It reads GeoJSON, FlatGeobuf, Geobuf, and CSV, and writes MBTiles, PMTiles, [Rhumb Tile](https://github.com/swork1/rhumb-tile) maps, or a folder of tiles.

> **Pre-alpha.** Points, lines and polygons work, with Tippecanoe's options.

<table>
  <tr>
    <td align="center" valign="top" width="33%"><a href="https://github.com/swork1/rhumb-tile"><img src="https://raw.githubusercontent.com/swork1/rhumb-tile/main/assets/icon.svg" width="44" alt=""><br><b>Rhumb Tile</b></a><br>The map file format</td>
    <td align="center" valign="top" width="33%"><a href="https://github.com/swork1/rhumb-tiler"><img src="https://raw.githubusercontent.com/swork1/rhumb-tiler/main/assets/icon.svg" width="44" alt=""><br><b>Rhumb Tiler</b></a><br>Turns map data into tiles</td>
    <td align="center" valign="top" width="33%"><a href="https://github.com/swork1/rhumb-map"><img src="https://raw.githubusercontent.com/swork1/rhumb-map/main/assets/icon.svg" width="44" alt=""><br><b>Rhumb Map</b></a><br>Will serve and draw the map</td>
  </tr>
</table>

## Make a map file

There are no downloads yet, so build it first. This needs Linux or WSL2 on an x86-64 computer. It also needs Clang 16 or newer with `lld`, or `apt`, so that `setup-blood.sh` can download them for you. That script downloads the compiler too:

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

### Rhumb Tile maps

End the name in `.rhumb` for a [Rhumb Tile](https://github.com/swork1/rhumb-tile) map. `rhumb-join` also turns a map that you already have into one, such as an OpenStreetMap map in PMTiles from [Planetiler](https://github.com/onthegomap/planetiler):

```sh
.cache/bin/blood build rhumb_join.main -o .cache/bin/rhumb-join
.cache/bin/rhumb-join --no-tile-size-limit -o places.rhumb places.pmtiles
```

- **The format is a draft.** Files made now may stop working when it changes.
- The map has the same tiles as the other formats. If a tile has something that the format can't hold, the program says what and stops.
- Of the metadata, only the zooms, the name and the attribution are kept.
- A feature with the id 0 comes back without an id, because the format uses 0 for features that have none.
- **Some attributes can wait.** A viewer can draw the map first and load the rest when someone needs it. Repeat `--rhumb-later=NAME` for each attribute that can wait, or `--rhumb-first=NAME` for each one that can't, so that all others wait. Name everything that the map's style uses, or the map can't be drawn right at first.
- **So can languages.** With `--rhumb-languages=de,fr`, attributes such as `name:de` and `name_fr` are stored by language, and a viewer loads only the languages it shows. The file itself can get larger.
- `rhumb-decode` turns a map back into GeoJSON, and `rhumb-join` can read one and store it in another format.

## Goals

- **Fast:** build large maps quickly on one machine.
- **Compatible:** take the same options as [Tippecanoe](https://github.com/felt/tippecanoe) 2.79.0 and make the same tiles, checked with its own tests. The table below says which program stands in for which.
- **Its own design:** the methods inside can differ, as long as the output is right.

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
| [bench/](bench/) | Speed tests on made-up data |
| [scripts/](scripts/) | Setup, checks and tests |

[ARCHITECTURE.md](ARCHITECTURE.md) shows how the parts fit together. This runs every check:

```sh
scripts/check.sh
```

## Speed

Time and memory for each speed test, next to Tippecanoe 2.79.0. The data is made up. Both programs ran on the same GitHub machine for each test. Rhumb Tiler works on one processor core, while Tippecanoe usually uses about three.

| Test | Our time | Tippecanoe's time | Times as fast | Our memory | Tippecanoe's memory |
| --- | ---: | ---: | ---: | ---: | ---: |
| 7.5 million points from a CSV file | 18 s | 143 s | 7.8× | 565 MB | 568 MB |
| 4 million points, one zoom level | 14 s | 94 s | 7.0× | 300 MB | 878 MB |
| 4 million points | 17 s | 115 s | 6.6× | 305 MB | 884 MB |
| 750,000 roads in one GeoJSON file | 28 s | 108 s | 3.9× | 287 MB | 546 MB |
| 40,000 roads, down to zoom 17 | 29 s | 102 s | 3.6× | 153 MB | 142 MB |
| 1.25 million roads, one on each line of the file | 46 s | 157 s | 3.4× | 449 MB | 2,855 MB |
| 1.25 million features with many attributes | 44 s | 140 s | 3.2× | 1,241 MB | 2,818 MB |
| 3 million points, joined into clusters | 35 s | 108 s | 3.1× | 489 MB | 657 MB |
| Turning tiles of 600,000 roads back into GeoJSON | 11 s | 31 s | 2.9× | 28 MB | 23 MB |
| 4 million buildings, each tile kept under 100 KB | 55 s | 155 s | 2.9× | 1,239 MB | 1,257 MB |
| 600,000 buildings, down to zoom 14 | 15 s | 38 s | 2.6× | 305 MB | 233 MB |
| 200,000 roads in 500 files | 27 s | 62 s | 2.3× | 217 MB | 231 MB |
| 9,000 long tracks | 35 s | 81 s | 2.3× | 231 MB | 1,031 MB |
| Copying tiles of 3 million roads from MBTiles to PMTiles | 12 s | 19 s | 1.6× | 35 MB | 202 MB |
| 300,000 land parcels that share borders | 74 s | 110 s | 1.5× | 532 MB | 828 MB |
| 900 very large coastlines | 117 s | 137 s | 1.2× | 197 MB | 502 MB |

Measured on 2026-12-26 at commit 51cc2c8, in [this run](https://github.com/swork1/rhumb-tiler/actions/runs/52023341995), which also lists the options and checks the tiles from both programs against each other. Where it says "differs only as chosen", the tiles differ in ways we chose. To repeat a test, use [bench/compare.sh](bench/compare.sh).

## Contributing

Bug reports and ideas are welcome in [issues](https://github.com/swork1/rhumb-tiler/issues). Pull requests are limited to the maintainer.

## License

[MIT](LICENSE). Rhumb Tiler is not affiliated with Tippecanoe, Felt, or Mapbox.
