<img src="assets/icon.svg" width="96" alt="Rhumb icon: four map tiles around a compass needle pointing north">

# Rhumb Tiler

A vector tile builder written in [Blood](https://blood-lang.org/). It will turn GeoJSON and CSV into vector tiles, saved as MBTiles, PMTiles, or a directory of tiles.

> **Status: pre-alpha.** So far it tiles points, thinning them out at low zooms, lines, simplifying them, and polygons when `-ps -pt` keeps them unsimplified, into MBTiles. It stops with a message at anything it cannot do yet.

## Goals

- **Fast:** build large tilesets quickly on one machine.
- **Compatible:** match the command-line options and output of [Tippecanoe](https://github.com/felt/tippecanoe) 2.79.0, checked against its test suite.
- **Its own design:** the methods inside can differ, as long as the output is right.

## Contributing

Bug reports and ideas are welcome in [issues](https://github.com/swork1/rhumb-tiler/issues). Pull requests are limited to the maintainer.

## License

[MIT](LICENSE). Rhumb Tiler is not affiliated with Tippecanoe, Felt, or Mapbox.
