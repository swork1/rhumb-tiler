<img src="assets/icon.svg" width="96" alt="Rhumb icon: four map tiles around a compass needle pointing north">

# Rhumb Tiler

A command-line program that turns map data into vector tiles: a map cut into small squares, so that a viewer only loads what it shows. It reads GeoJSON and CSV, and writes MBTiles, PMTiles, or a folder of tiles.

> **Pre-alpha.** Points, lines and polygons work, with most of Tippecanoe's options. `rhumb-join` does not have `--overzoom` or joins with SQLite yet, `rhumb-overzoom` cannot combine attributes, cut to polygons or gather features in bins yet, and `rhumb-enumerate` reads only MBTiles. The programs stop with a message at an option they do not support.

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

## Goals

- **Fast:** build large maps quickly on one machine.
- **Compatible:** take the same options as [Tippecanoe](https://github.com/felt/tippecanoe) 2.79.0 and make the same tiles, checked with its own tests. The table below says which program stands in for which.
- **Its own design:** the methods inside can differ, as long as the output is right.

## In this repository

| Folder | What's inside |
| --- | --- |
| [apps/rhumb-tiler/](apps/rhumb-tiler/) | Turns GeoJSON and CSV into vector tiles. Stands in for `tippecanoe` |
| [apps/rhumb-decode/](apps/rhumb-decode/) | Turns vector tiles back into GeoJSON. Stands in for `tippecanoe-decode` |
| [apps/rhumb-enumerate/](apps/rhumb-enumerate/) | Lists the tiles in MBTiles files. Stands in for `tippecanoe-enumerate` |
| [apps/rhumb-join/](apps/rhumb-join/) | Puts tilesets together, and adds attributes from a CSV file. Stands in for `tile-join` |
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

## Contributing

Bug reports and ideas are welcome in [issues](https://github.com/swork1/rhumb-tiler/issues). Pull requests are limited to the maintainer.

## License

[MIT](LICENSE). Rhumb Tiler is not affiliated with Tippecanoe, Felt, or Mapbox.
