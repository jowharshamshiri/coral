# Working on coral

| Folder | Holds |
|---|---|
| `rack.toml.wstemplate` | The can's name, toolchain, description and needs. Each commit writes `rack.toml` from it, with the commit's version: change this file, not `rack.toml` |
| `rack.toml` | The can's manifest. `rack lock` writes `MODULE.bazel` and `BUILD.bazel` from it |
| `src/`, `specs/`, `proofs/` | The can's source, what its contracts say, and their proofs |
| `src/names.rt` | The named colors, which `tools/names.py` writes from the standard's page |
| `NOTICE` | The licence and the origin of what is from the standard |
| `conformance/` | What another program makes of 3,588 colors, pinned by hash, and the program that compares |
| `limits/` | A crate that proves that it only allocates, and calls every public function of coral |
| `tools/` | `bazel.sh`, which builds those two from this repository; `expected.py`, which writes `conformance/expected.txt`; `examples.py`; `mutants.sh`, which plants defects and checks that the tests find them |

You need rack, the project tool of RattleRack, and its toolchain 0.27.376. Before a change is done:

```sh
rack lock && rack test        # every proof, and the tests
conformance/run.sh            # the other program's colors
(cd limits && ../tools/bazel.sh build //:limits)   # callers can prove their limits
tools/mutants.sh FOLDER       # after a change of the tests: they still find 75 planted defects
```

The can holds `rack.toml`, `src/`, `specs/`, `proofs/`, `NOTICE`, `README.md` and `LICENSE`: `rack can list` shows what is in it.
