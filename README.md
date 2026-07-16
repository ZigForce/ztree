# ztree

A minimal implementation of the tree command in Zig.

## Installation

### Building from source

##### Requeriments:

- zig 0.16.0

#### Clone

```bash
git clone https://codeberg.org/ZigForce/ztree
cd ztree
```

#### Compile

```bash
zig build
```

> the final binary will be in zig-out/bin/ztree

#### Tests

```bash
zig build test
```

> runs build for testing and shows failing tests if there is any. run with `--summary all` flag to see the test results.

## Usage

In ztree 0.0.1-dev:

```bash
Usage: ztree [commands|flags]

Flags:
  -a, --all        show hidden files.
  -h, --help       Show this help log.
  -V, --version    Show ztree version.
```
