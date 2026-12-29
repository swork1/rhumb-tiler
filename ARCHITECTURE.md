# Architecture

How the code is laid out, and where new code goes. If you move a boundary, update this file in the same pull request.

## Shape

Features flow one way: read, transform, encode, write.

```text
apps/      command-line tools: flags, messages, exit codes
  |
pkg/build  decides what goes in each tile and retries tiles that are too big, and pkg/overzoom makes tiles from tiles
  |
pkg/*      one job each: readers, geometry steps, encoders, writers
  |
pkg/geo    coordinates, tile math, and geometry types
```

- A package may use the ones below it, never the ones above it. Of the packages beside it, it may only use these:
  - Geometry steps use none. Others may use `pkg/mvt`, for the values and shapes in tiles.
  - Readers of other formats use `pkg/geojson` for the features that they all make.
  - The `read` and `write` packages of a format use the package of that format, and writers may use `pkg/spool`.
  - `pkg/tileset` uses every format that it opens or makes, with `pkg/command` and `pkg/summary`.
- Geometry and encoding packages declare `caps: []`, so the compiler stops them from touching files or the network. Only `apps/`, `pkg/command`, `pkg/spool`, readers, and writers do I/O, besides the tools in `bench/` and `tests/`. A reader of whole files keeps parsing in `pkg/<format>/` with `caps: []` and puts file reading in a child package such as `pkg/geojson/read/` with `caps: [.Fs, .Stdio]`, so `pkg/build` can use the parser without reaching the filesystem.
- Work that runs on several cores asks for `std.tasks.Tasks`. Only `apps/` provide one that has several cores. Workers read shared data and return what they made. One thread then puts it together in the old order, so the output is the same with any number of cores.
- Each geometry step is its own package. There is no general "tile" package for everything to pile into.
- A folder without its own `package.blood`, such as `pkg/build/thinning/`, is part of the package around it and shares its namespace. Use one when a package has too many files for one folder.

## Where does it go?

| Adding... | Put it in |
| --- | --- |
| A command-line flag | `apps/<tool>/`. `scripts/compat.sh` lists the tool names. The code that reads options and stops with a message is in `pkg/command/` |
| An input format | `pkg/<format>/`, such as `pkg/geojson/`, which also writes the GeoJSON of `rhumb-decode` and of commands. `pkg/csv/` only knows rows and columns; what they mean is up to each app. A reader that takes pieces of a file, such as `pkg/flatgeobuf/`, needs no package for reading files: `apps/rhumb-tiler/reading/pieces.blood` does that |
| An output format | `pkg/<format>/`, such as `pkg/mbtiles/`. `pkg/pmtiles/` only knows the format, and `pkg/pmtiles/read/` and `pkg/pmtiles/write/` read and make the files. `pkg/folder/` reads and writes folders of tiles. `pkg/rhumb/` turns vector tiles into those of a Rhumb Tile map and back, and `pkg/rhumb/read/` and `pkg/rhumb/write/` read and make the files; the format itself is in the packages of [rhumb-tile](https://github.com/swork1/rhumb-tile). A file that has to wait for another order goes through `pkg/spool/`. `pkg/tileset/` is what `rhumb-tiler`, `rhumb-join`, and `rhumb-decode` use: it opens and makes tilesets of every kind |
| A change to one geometry step | `pkg/clip/`, `pkg/repair/`, or `pkg/simplify/` |
| Filter expressions | `pkg/filter/` |
| Commands that change features before tiles are drawn (`-C`), or tiles after that (`-c`) | What they get and what comes of it is in `pkg/build/commands/`. `apps/rhumb-tiler/` starts the processes, through the service `build.Shell` |
| Tile encoding or decoding | `pkg/mvt/` |
| Zoom, tile size, or retry decisions, and which features a tile leaves out | `pkg/build/` |
| Projection, tile math, or cutting segments to boxes | `pkg/geo/` |
| Working out one value of an attribute from several features | `pkg/combine/`, for `pkg/build/` and `pkg/overzoom/`. Which features those are is up to each |
| Making tiles from other tiles, or gathering what is in them in bins | `pkg/overzoom/`. It uses the geometry steps like `pkg/build/` does, but knows nothing about files or the command line |
| What the metadata says about layers, attributes, and bounds | `pkg/summary/` |
| A test from Tippecanoe's suite | Nothing: `scripts/compat.sh --update` finds and runs them all. One that cannot match because of our compression goes in `tests/compat/blood-compression.txt` |
| A speed test | The table in `bench/compare/trials.blood`. New kinds of made-up data go in `bench/data/` |
| What may differ from Tippecanoe in a compatibility test | `tests/compat/close/` |
| A repository check | `scripts/guardrails.sh`, with a case in `scripts/guardrails_test.sh` |

## Adding a package

1. Give it one job you can state in a sentence. If the sentence needs "and", make two packages.
2. Create `package.blood` with the fewest capabilities that work, one file for its public functions, and a test file. A package inside another, such as `pkg/geojson/read/`, also needs its own entry in `workspace.blood`: `pkg/*` misses it, and `blood check` then skips it without a warning.
3. Add a row above if it introduces a new kind of thing.
