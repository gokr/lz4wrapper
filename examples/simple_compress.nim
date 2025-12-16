## Simple LZ4 Compression/Decompression Example
##
## This demonstrates basic LZ4 compression and decompression using the
## low-level C API. Compare this to highlevel_compress.nim to see the difference!

import ../src/lz4wrapper

proc main() =
  echo "=== Low-Level LZ4 API Example ==="
  echo ""

  # Test data
  let original = "Hello, LZ4 compression! This is a test string that should compress well. " &
                "LZ4 is a very fast compression algorithm that provides good compression ratios."
  echo "Original data:"
  echo "  Text: \"", original, "\""
  echo "  Size: ", original.len, " bytes"
  echo ""

  # Allocate compressed buffer (maximum size)
  let maxCompressedSize = compressBound(original.len)
  var compressed = newSeq[byte](maxCompressedSize)

  # Compress using low-level API
  echo "Compressing (fast algorithm)..."
  let compressedSize = compress(original.toOpenArrayByte(0, original.high),
                               compressed)

  if compressedSize <= 0:
    echo "  Error: Compression failed with code ", compressedSize
    return

  # Resize to actual compressed size
  compressed.setLen(compressedSize)
  echo "  Compressed size: ", compressedSize, " bytes "
  echo "  Compression ratio: ", (compressedSize.float / original.len.float) * 100, "%"
  echo ""

  # Decompress
  var decompressed = newSeq[byte](original.len)
  echo "Decompressing..."
  let decompressedSize = decompress(compressed, decompressed)

  if decompressedSize < 0:
    echo "  Error: Decompression failed with code ", decompressedSize, " (", getErrorName(decompressedSize), ")"
    return

  if decompressedSize != original.len:
    echo "  Error: Size mismatch! Expected ", original.len, ", got ", decompressedSize
    return

  let decompressedStr = cast[string](decompressed)
  echo "  Decompressed size: ", decompressedSize, " bytes"
  echo "  Match: ", decompressedStr == original
  echo ""

  # High-compression variant example
  echo "Compressing with high-compression variant..."
  var compressedHC = newSeq[byte](maxCompressedSize)
  let compressedHCSize = compressHC(original.toOpenArrayByte(0, original.high),
                                   compressedHC,
                                   compressionLevel = 12)

  if compressedHCSize <= 0:
    echo "  Error: High-compression failed with code ", compressedHCSize
    return

  compressedHC.setLen(compressedHCSize)
  echo "  Compressed size: ", compressedHCSize, " bytes"
  echo "  Compression ratio: ", (compressedHCSize.float / original.len.float) * 100, "%"
  echo ""

  # Verify it decompresses correctly
  var decompressedHC = newSeq[byte](original.len)
  let decompressedHCSize = decompress(compressedHC, decompressedHC)

  if decompressedHCSize < 0 or decompressedHCSize != original.len:
    echo "  Error: High-compression decompression failed"
  else:
    let decompressedHCStr = cast[string](decompressedHC)
    echo "  Decompression successful: ", decompressedHCStr == original
    echo ""

  # Binary data example
  echo "Binary data compression example:"
  var binaryData = newSeq[byte](1000)
  for i in 0..<binaryData.len:
    # Create some pattern that should compress well
    binaryData[i] = byte(i mod 16)

  var binaryCompressed = newSeq[byte](compressBound(binaryData.len))
  let binaryCompressedSize = compress(binaryData, binaryCompressed)

  if binaryCompressedSize > 0:
    binaryCompressed.setLen(binaryCompressedSize)
    echo "  Original size: ", binaryData.len, " bytes"
    echo "  Compressed size: ", binaryCompressedSize, " bytes"

    var binaryDecompressed = newSeq[byte](binaryData.len)
    let binaryDecompressedSize = decompress(binaryCompressed, binaryDecompressed)

    echo "  Decompressed size: ", binaryDecompressedSize, " bytes"
    echo "  Match: ", binaryDecompressedSize == binaryData.len and binaryDecompressed == binaryData
  else:
    echo "  Error: Binary compression failed"

when isMainModule:
  main()
