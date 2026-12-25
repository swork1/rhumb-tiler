<img src="assets/icon.svg" width="96" alt="Rhumb icon: four map tiles around a compass needle pointing north">

# Rhumb Tiler

A vector tile builder. It will turn GeoJSON and CSV into vector tiles, saved as MBTiles, PMTiles, or a directory of tiles.

> **Status: pre-alpha.** So far it tiles points, thinning them out at low zooms, lines, and polygons, simplifying lines and polygons and reducing tiny polygons to squares, into MBTiles or PMTiles. It stops with a message at anything it cannot do yet.

<table>
  <tr>
    <td align="center" valign="top" width="33%"><a href="https://github.com/swork1/rhumb-tile"><img src="https://raw.githubusercontent.com/swork1/rhumb-tile/main/assets/icon.svg" width="44" alt=""><br><b>Rhumb Tile</b></a><br>The map file format</td>
    <td align="center" valign="top" width="33%"><a href="https://github.com/swork1/rhumb-tiler"><img src="https://raw.githubusercontent.com/swork1/rhumb-tiler/main/assets/icon.svg" width="44" alt=""><br><b>Rhumb Tiler</b></a><br>Turns map data into tiles</td>
    <td align="center" valign="top" width="33%"><a href="https://github.com/swork1/rhumb-map"><img src="https://raw.githubusercontent.com/swork1/rhumb-map/main/assets/icon.svg" width="44" alt=""><br><b>Rhumb Map</b></a><br>Serves and draws the map</td>
  </tr>
</table>

## Goals

- **Fast:** build large tilesets quickly on one machine.
- **Compatible:** match the command-line options and output of [Tippecanoe](https://github.com/felt/tippecanoe) 2.79.0, checked against its test suite.
- **Its own design:** the methods inside can differ, as long as the output is right.

## Contributing

Bug reports and ideas are welcome in [issues](https://github.com/swork1/rhumb-tiler/issues). Pull requests are limited to the maintainer.

## License

[MIT](LICENSE). Rhumb Tiler is not affiliated with Tippecanoe, Felt, or Mapbox.
