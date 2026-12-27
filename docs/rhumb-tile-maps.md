# Rhumb Tile maps

End the name in `.rhumb` for a [Rhumb Tile](https://github.com/swork1/rhumb-tile) map. `rhumb-join` also turns a map that you already have into one, such as an OpenStreetMap map in PMTiles from [Planetiler](https://github.com/onthegomap/planetiler):

```sh
.cache/bin/blood build rhumb_join.main -o .cache/bin/rhumb-join
.cache/bin/rhumb-join --no-tile-size-limit -o places.rhumb places.pmtiles
```

- **The format is a draft.** Files made now may stop working when it changes.
- The map has the same tiles as the other formats. If a tile has something that the format can't hold, the program says what and stops.
- Of the metadata, only the zooms, the bounds, the center, the name and the attribution are kept.
- **Some attributes can wait.** A viewer can draw the map first and load the rest when someone needs it. Repeat `--rhumb-later=NAME` for each attribute that can wait, or `--rhumb-first=NAME` for each one that can't, so that all others wait. Name everything that the map's style uses, or the map can't be drawn right at first.
- **So can languages.** With `--rhumb-languages=de,fr`, attributes such as `name:de` and `name_fr` are stored by language, and a viewer loads only the languages it shows. The file itself can get larger.
- `rhumb-decode` turns a map back into GeoJSON, and `rhumb-join` can read one and store it in another format.
