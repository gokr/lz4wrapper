## LZ4 Compression Library wrapper using Futhark
##
## This provides a complete wrapper around the LZ4 compression library,
## including core compression and high-compression variants.
##
## Installation:
## 1. Install liblz4-dev: apt-get install liblz4-dev (Ubuntu/Debian)
## 2. Install Futhark: nimble install futhark
## 3. Install libclang for your platform
##
## Usage:
##   import lz4wrapper
##
##   let src = "Hello, LZ4!"
##   var dest = newSeq[byte](LZ4_compressBound(src.len))
##   let compressedSize = LZ4_compress_default(cast[ptr char](src.cstring),
##                                            cast[ptr char](dest[0].addr),
##                                            src.len.cint, dest.len.cint)

import futhark

# Configure Futhark to find lz4 headers
when defined(linux):
  importc:
    sysPath "/usr/include"
    sysPath "/usr/local/include"
    "lz4.h"
    "lz4hc.h"
    "lz4frame.h"

when defined(macosx):
  importc:
    sysPath "/usr/local/include"
    sysPath "/opt/homebrew/include"
    "lz4.h"
    "lz4hc.h"
    "lz4frame.h"

when defined(windows):
  importc:
    sysPath "C:/Program Files/lz4/include"
    path "C:/Program Files/lz4/include"
    "lz4.h"
    "lz4hc.h"
    "lz4frame.h"

# Link against the lz4 library
when defined(linux) or defined(macosx):
  {.passL: "-llz4".}
when defined(windows):
  {.passL: "lz4.lib".}

# Helper procs for more idiomatic Nim usage
proc compressBound*(inputSize: int): int {.inline.} =
  ## Get the maximum compressed size for given input size
  result = LZ4_compressBound(inputSize.cint).int

proc compress*(src: openArray[byte]; dst: var openArray[byte];
               acceleration: int = 1): int =
  ## Compress data using LZ4 fast algorithm
  ## Returns compressed size, or negative on error
  if src.len == 0:
    # Handle empty input
    result = 0
  else:
    result = LZ4_compress_default(cast[ptr char](unsafeAddr src[0]),
                                 cast[ptr char](unsafeAddr dst[0]),
                                 src.len.cint,
                                 dst.len.cint).int

proc compressHC*(src: openArray[byte]; dst: var openArray[byte];
                 compressionLevel: int = 9): int =
  ## Compress data using LZ4 high-compression algorithm
  ## compressionLevel: 3-12 (higher = slower but better compression)
  ## Returns compressed size, or negative on error
  if src.len == 0:
    # Handle empty input
    result = 0
  else:
    result = LZ4_compress_HC(cast[ptr char](unsafeAddr src[0]),
                            cast[ptr char](unsafeAddr dst[0]),
                            src.len.cint,
                            dst.len.cint,
                            compressionLevel.cint).int

proc decompress*(src: openArray[byte]; dst: var openArray[byte]): int =
  ## Decompress data
  ## Returns decompressed size, or negative on error
  if src.len == 0:
    # Handle empty input
    result = 0
  else:
    result = LZ4_decompress_safe(cast[ptr char](unsafeAddr src[0]),
                                cast[ptr char](unsafeAddr dst[0]),
                                src.len.cint,
                                dst.len.cint).int

proc isError*(code: int): bool {.inline.} =
  ## Check if return code indicates an error
  result = code < 0

proc getErrorName*(code: int): string =
  ## Get error name for error code
  let cstr = LZ4F_getErrorName(code.csize_t)
  if cstr != nil:
    result = $cstr
  else:
    result = "Unknown error"

# Example usage (commented out)
when isMainModule:
  # Basic compression example
  let original = "Hello, LZ4 compression! This is a test string."
  echo "Original size: ", original.len

  # Allocate destination buffer (max compressed size)
  let maxCompressedSize = compressBound(original.len)
  var compressed = newSeq[byte](maxCompressedSize)

  # Compress
  let compressedSize = compress(original.toOpenArrayByte(0, original.high),
                               compressed)

  if compressedSize > 0:
    echo "Compressed size: ", compressedSize
    compressed.setLen(compressedSize)

    # Decompress
    var decompressed = newSeq[byte](original.len)
    let decompressedSize = decompress(compressed, decompressed)

    if decompressedSize == original.len:
      echo "Decompression successful!"
      let decompressedStr = cast[string](decompressed)
      echo "Match: ", decompressedStr == original
    else:
      echo "Decompression failed: ", decompressedSize
  else:
    echo "Compression failed: ", compressedSize
