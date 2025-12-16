# lz4wrapper - LZ4 Compression Library for Nim

A complete Nim wrapper for the LZ4 compression library using Futhark for automatic binding generation.

## Features

- **Fast Compression**: Standard LZ4 algorithm for speed
- **High Compression**: LZ4_HC variant for better compression ratios
- **Simple API**: Clean, idiomatic Nim interface
- **Binary Support**: Compress both strings and binary data
- **Full API**: All LZ4 functionality available via Futhark bindings
- **Tests**: Comprehensive test coverage

## Installation

### 1. Install LZ4 C library

**Ubuntu/Debian:**
```bash
sudo apt-get install liblz4-dev
```

**macOS:**
```bash
brew install lz4
```

**Windows:**
Download prebuilt binaries from https://github.com/lz4/lz4/releases

### 2. Install this package

```bash
nimble install
```

## Quick Start

This package provides **two APIs**:

1. **High-Level API** (`import lz4`) - Idiomatic Nim, no manual buffer management
2. **Low-Level API** (`import lz4wrapper`) - Thin C wrapper, full control

### High-Level API (Recommended)

Clean, idiomatic Nim - no manual buffer allocation:

```nim
import lz4

# Compress strings
let compressed = compress("Hello, world!")
let decompressed = decompress(compressed, 13)

# Or use convenience functions
let (data, size) = compressString("Hello!")
let original = decompressString(data, size)
```

### Low-Level API (Full Control)

Direct access to the C library for advanced use cases:

```nim
import lz4wrapper

let src = "Hello, LZ4!"
var dest = newSeq[byte](compressBound(src.len))

let compressedSize = compress(src.toOpenArrayByte(0, src.high), dest)
# Use compressed data...
```

## Usage Examples

### Basic Compression and Decompression

```nim
import lz4

let original = "LZ4 is a fast compression algorithm."

# Compress
let compressed = compress(original)
echo "Compressed from ", original.len, " to ", compressed.len, " bytes"

# Decompress
let decompressed = decompress(compressed, original.len)
echo "Original: ", decompressed
```

### High-Compression Mode

```nim
import lz4

let data = "Text with lots of repeated patterns that compress well..."

# Use high compression (level 3-12, higher=slower but better)
let compressed = compressHC(data, compressionLevel = 12)
echo "Compressed size: ", compressed.len
```

### Binary Data Compression

```nim
import lz4

var binaryData = newSeq[byte](1000)
# ... fill binaryData ...

# Compress binary data
let compressed = compress(binaryData)
let decompressed = decompress(compressed, binaryData.len)

echo "Match: ", decompressed == binaryData
```

### API Comparison

#### High-Level API (`import lz4`)
- Automatic buffer management
- Exception-based error handling
- Clean function signatures
- String and binary data support

```nim
# Simple and clean
let compressed = compress("Hello!")
let original = decompress(compressed, 6)
```

#### Low-Level API (`import lz4wrapper`)
- Full control over buffers
- Return code error handling
- Direct C function access
- Zero-copy when needed

```nim
# More control, more responsibility
var buffer = newSeq[byte](compressBound(data.len))
let size = compress(data, buffer)
if size > 0:
  buffer.setLen(size)
  # Use buffer...
```

## API Reference

### High-Level API

```nim
# Basic compression
proc compress(data: openArray[byte]): seq[byte]
proc compress(str: string): seq[byte]
proc compressHC(data: openArray[byte]; compressionLevel: int = 9): seq[byte]

# Decompression
proc decompress(compressed: openArray[byte]; originalSize: int): seq[byte]
proc decompressString(compressed: openArray[byte]; originalSize: int): string

# Convenience functions
proc compressString(str: string): tuple[compressed: seq[byte], originalSize: int]
proc compressStringHC(str: string; compressionLevel: int = 9):
                      tuple[compressed: seq[byte], originalSize: int]
```

### Low-Level API

```nim
# Helper functions
proc compressBound(inputSize: int): int
proc isError(code: int): bool
proc getErrorName(code: int): string

# Compression
proc compress(src: openArray[byte]; dst: var openArray[byte];
              acceleration: int = 1): int
proc compressHC(src: openArray[byte]; dst: var openArray[byte];
                compressionLevel: int = 9): int

# Decompression
proc decompress(src: openArray[byte]; dst: var openArray[byte]): int
```

## Running Examples

```bash
# Install dependencies
nimble install

# Run all examples
nimble examples

# Run specific example
nim c -r examples/highlevel_compress.nim
nim c -r examples/simple_compress.nim
```

## Running Tests

```bash
# Run all tests
nimble test

# Or directly
nim c -r tests/test_basic.nim
```

## Performance Notes

- LZ4 is optimized for speed, with compression speeds > 500 MB/s per core
- High-compression mode (LZ4_HC) trades speed for better compression ratios
- Typical compression ratios depend on data type:
  - Text: Often 40-60% of original size
  - Binary data: Varies greatly (0-90% depending on patterns)
- Use `compressBound()` to allocate destination buffers
- Reuse buffers when compressing many small chunks

## How Futhark Works

This wrapper uses **Futhark** to automatically generate Nim bindings from the LZ4 C headers **at compile time**. Here's what happens when you compile:

1. **Header Discovery**: Futhark locates the LZ4 headers installed on your system
2. **Parse with libclang**: Uses libclang to parse the C headers and understand the full API
3. **Generate Nim Code**: Creates complete Nim bindings (types, functions, constants)
4. **Cache Results**: Caches the generated bindings for faster subsequent builds

**Key Point**: The bindings match **your installed version** of liblz4. If you have liblz4 1.9.0 installed, you get bindings for 1.9.0. Upgrade to 1.9.4, and Futhark automatically adapts.

### Force Regeneration

If you update your LZ4 library, force Futhark to regenerate bindings:

```bash
# Clear Futhark cache and rebuild
nim c -r -d:futharkRebuild src/lz4wrapper.nim
```

Or manually clear the cache:

```bash
rm -rf ~/.cache/nim/*/futhark_*.nim
```

## Requirements

- Nim >= 2.0.0
- Futhark >= 0.13.0
- liblz4 (LZ4 C library)
- libclang (for Futhark)

## Package Structure

```
lz4wrapper/
├── src/
│   ├── lz4.nim           # High-level, idiomatic Nim API
│   └── lz4wrapper.nim    # Low-level C wrapper (Futhark-generated)
├── examples/
│   ├── highlevel_compress.nim    # High-level API example
│   └── simple_compress.nim       # Low-level API example
├── tests/
│   └── test_basic.nim          # Core functionality tests
├── lz4wrapper.nimble
└── README.md
```

## Which API Should I Use?

**Use High-Level API (`import lz4`)** if you want:
- Clean, idiomatic Nim code
- No manual buffer management
- Exception-based error handling
- Simple compress/decompress operations

**Use Low-Level API (`import lz4wrapper`)** if you need:
- Zero-copy operations
- Custom buffer management
- Fine-grained error handling
- Performance-critical code
- Streaming compression (advanced)

## Documentation

- [LZ4 Official Documentation](https://lz4.org)
- [LZ4 GitHub Repository](https://github.com/lz4/lz4)
- [Futhark Documentation](https://github.com/PMunch/futhark)
- [Nim Forum](https://forum.nim-lang.org)

## License

MIT License - see source files for details

## Contributing

Contributions welcome! Please ensure all tests pass and add tests for new functionality.
