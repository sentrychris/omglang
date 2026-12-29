# Testing presentations

`tests/run.sh slides` needs nothing installed. `files_test.omg` reads `files/trees.pptx` and `trees.odp`
(made by `make_files.py`), writes them again in several ways, moves a shape, deletes and copies slides, and changes a colour.

For any other files there is `compare.py`, which needs LibreOffice:

```sh
export COMPARE_IN=/tmp/slides
python3 tests/slides/compare.py drawn *.pptx           # beside LibreOffice; look into $COMPARE_IN/pictures
python3 tests/slides/compare.py again touch *.pptx     # every shape written anew: 0 is what it has to be
python3 tests/slides/compare.py open touch *.pptx      # what LibreOffice makes of those
python3 tests/slides/compare.py whole touch            # parts, relations, types, python-pptx
```

The files of the large comparison are in LibreOffice's sources (`sd/qa/unit/data`, `oox/qa/unit/data`). They must not come into this
repository. LibreOffice is not always right: compare before and after a change, and look at what got worse.
