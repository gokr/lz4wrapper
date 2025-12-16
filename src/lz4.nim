## High-level, idiomatic Nim wrapper for LZ4 compression
##
## This module provides a clean, Nim-friendly API on top of the low-level
## lz4wrapper C bindings.
##
## Example:
##   import lz4
##
##   let original = "Hello, LZ4!"
##   let compressed = compress(original)  # Returns seq[byte]
##   let decompressed = decompress(compressed, original.len)  # Returns string

import lz4wrapper

## Exceptions for error handling
type
  LZ4Error* = object of CatchableError
  LZ4CompressError* = object of LZ4Error
  LZ4DecompressError* = object of LZ4Error
  LZ4SizeError* = object of LZ4Error

## High-level compression API
proc compress*(data: openArray[byte]): seq[byte] =
  ## Compress data using LZ4 fast algorithm
  ##
  ## Example:
  ##   let data: seq[byte] = @[1'u8, 2, 3, 4, 5]
  ##   let compressed = compress(data)
  if data.len == 0:
    # Empty input produces empty output
    result = newSeq[byte](0)
    return

  let maxSize = compressBound(data.len)
  result = newSeq[byte](maxSize)

  let compressedSize = compress(data, result)
  if compressedSize < 0:
    raise newException(LZ4CompressError,
                      "Compression failed: " & getErrorName(compressedSize))

  result.setLen(compressedSize)

proc compress*(str: string): seq[byte] =
  ## Compress a string using LZ4 fast algorithm
  ##
  ## Example:
  ##   let compressed = compress("Hello, world!")
  result = compress(str.toOpenArrayByte(0, str.high))

proc compressHC*(data: openArray[byte]; compressionLevel: int = 9): seq[byte] =
  ## Compress data using LZ4 high-compression algorithm
  ## compressionLevel: 3-12 (higher = slower but better compression)
  ##
  ## Example:
  ##   let data = "Highly compressible text..."
  ##   let compressed = compressHC(data, compressionLevel = 12)
  if data.len == 0:
    # Empty input produces empty output
    result = newSeq[byte](0)
    return

  let maxSize = compressBound(data.len)
  result = newSeq[byte](maxSize)

  let compressedSize = compressHC(data, result, compressionLevel)
  if compressedSize < 0:
    raise newException(LZ4CompressError,
                      "High-compression failed: " & getErrorName(compressedSize))

  result.setLen(compressedSize)

proc compressHC*(str: string; compressionLevel: int = 9): seq[byte] =
  ## Compress a string using LZ4 high-compression algorithm
  ##
  ## Example:
  ##   let compressed = compressHC("Hello, world!", compressionLevel = 12)
  result = compressHC(str.toOpenArrayByte(0, str.high), compressionLevel)

## High-level decompression API
proc decompress*(compressed: openArray[byte]; originalSize: int): seq[byte] =
  ## Decompress data to original size
  ##
  ## Example:
  ##   let decompressed = decompress(compressedData, originalLen)
  result = newSeq[byte](originalSize)

  let decompressedSize = decompress(compressed, result)
  if decompressedSize < 0:
    raise newException(LZ4DecompressError,
                      "Decompression failed: " & getErrorName(decompressedSize))

  if decompressedSize != originalSize:
    raise newException(LZ4SizeError,
                      "Decompressed size mismatch: expected " & $originalSize &
                      ", got " & $decompressedSize)

proc decompress*(compressed: openArray[byte], originalStr: string): string =
  ## Decompress data back to original string
  ##
  ## Example:
  ##   let original = decompress(compressed, originalString)
  let decompressed = decompress(compressed, originalStr.len)
  result = cast[string](decompressed)

## Convenience string compression/decompression
proc compressString*(str: string): tuple[compressed: seq[byte], originalSize: int] =
  ## Compress a string and return both compressed data and original size
  ## Useful when you need to store the original size for decompression
  ##
  ## Example:
  ##   let (compressed, size) = compressString("Hello!")
  ##   let decompressed = decompress(compressed, size)
  result.compressed = compress(str)
  result.originalSize = str.len

proc compressStringHC*(str: string; compressionLevel: int = 9):
                      tuple[compressed: seq[byte], originalSize: int] =
  ## Compress a string with high compression and return both compressed data
  ## and original size
  ##
  ## Example:
  ##   let (compressed, size) = compressStringHC("Hello!", compressionLevel = 12)
  result.compressed = compressHC(str, compressionLevel)
  result.originalSize = str.len

proc decompressString*(compressed: openArray[byte], originalSize: int): string =
  ## Decompress data back to a string
  ##
  ## Example:
  ##   let original = decompressString(compressed, originalSize)
  let decompressed = decompress(compressed, originalSize)
  result = cast[string](decompressed)

# Example usage
when isMainModule:
  import strformat

  echo "=== LZ4 High-Level API Example ==="
  echo ""

  # Test data
  let original = "Hello, LZ4 compression! This is a test string that should compress well. " &
                "LZ4 is a fast compression algorithm that provides good compression ratios."

  echo "Original: \"", original, "\""
  echo format("Original size: {0} bytes", original.len)
  echo ""

  # Fast compression
  let compressed = compress(original)
  echo format("Compressed size: {0} bytes ({1:.1f}% of original)",
              compressed.len,
              (compressed.len.float / original.len.float) * 100)
  echo ""

  # Decompress
  let decompressed = decompress(compressed, original.len)
  let decompressedStr = cast[string](decompressed)
  echo "Decompressed: \"", decompressedStr, "\""
  echo format("Match: {0}", decompressedStr == original)
  echo ""

  # High-compression variant
  let compressedHC = compressHC(original, compressionLevel = 12)
  echo format("High-compression size: {0} bytes ({1:.1f}% of original)",
              compressedHC.len,
              (compressedHC.len.float / original.len.float) * 100)
  echo ""

  # Binary data compression
  var binaryData = newSeq[byte](1000)
  for i in 0..<binaryData.len:
    binaryData[i] = byte(i mod 256)

  let binaryCompressed = compress(binaryData)
  echo format("Binary data: {0} bytes -> {1} bytes compressed",
              binaryData.len, binaryCompressed.len)

  let binaryDecompressed = decompress(binaryCompressed, binaryData.len)
  echo format("Binary round-trip: {0}", binaryDecompressed == binaryData)
