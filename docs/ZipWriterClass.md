# ZipWriterClass Documentation

`ZipWriterClass` is responsible for creating and writing ZIP files. It handles the low-level operations of adding files to a ZIP archive, managing compression settings, and ensuring proper ZIP file structure. It implements efficient compression algorithms with adaptive compression levels based on file types.

## Overview

The `ZipWriterClass` provides the core functionality for creating ZIP archives. It:

- Opens and initializes ZIP files
- Adds files to the archive with proper compression
- Handles password protection
- Manages file metadata and ZIP headers
- Ensures proper ZIP file closure

## Class Methods

### `Construct`

Initializes the ZIP writer with default values.

```clarion
Construct()
```

### `Destruct`

Cleans up resources used by the ZIP writer.

```clarion
Destruct()
```

### `AddFileToZip`

Adds one file or folder to an open ZIP. This is the method `CreateZipFile` uses.

A file of up to 4 MB that fits in `ReadBuf` is read and compressed before the ZIP is locked, unless it is stored, so several threads can do this at the same time. A larger file is read in pieces and compressed while the ZIP is locked.

```clarion
AddFileToZip(LONG ZipHandle, *CSTRING ZipEntryName, *zip_fileinfo_s zipfi, LONG hFile, REAL FileSize, *STRING ReadBuf, *IMutex ZipMutex, BYTE UseStoreMethod)
```

**Parameters:**
- `ZipHandle`: Handle to the open ZIP file
- `ZipEntryName`: Name of the entry; ends in a backslash for a folder
- `zipfi`: Date and attributes
- `hFile`: The file, open for reading; not used when `FileSize` is 0
- `FileSize`: Exact size of the file; over 4 GB is stored using Zip64
- `ReadBuf`: Work space; its size is the size of one piece
- `ZipMutex`: Mutex for thread synchronization; may be NULL
- `UseStoreMethod`: TRUE to store without compression

`CompressionLevel` sets the deflate level and `Options.Password` the password. A password of only spaces is refused (-209).

With `Options.Encryption = CZ_ZIP_ENCRYPT_AES256` the file is encrypted with AES-256. Call [FinishAes](#finishaes) after `zipClose`. The contents of `ReadBuf` are then encrypted too.

**Returns:** 0 on success, error code on failure. After -1010 the ZIP has an entry that is not complete:

- If writing failed, the entry is normally damaged. Extraction stops there with an error
- If reading failed, the entry has only the first part of the file. Extraction gives no error

`CancelFlag` can refer to a `LONG`. When that is not 0, the method stops and returns -215. If `EntryCut` is then TRUE, the ZIP ends with an entry that is not complete: `RemoveLastEntry` takes it out. `WriteFailed` is TRUE if the ZIP itself could not be written.

### `FinishAes`

The last step for a ZIP with AES. Call it after `zipClose` if you call `AddFileToZip` or `WritePrecompressedToZip` yourself with AES. `CreateZipFile` does it for you. Without it, only this library can read those files. It is no problem to call it twice.

```clarion
FinishAes(*CSTRING ZipPath, REAL FirstPos),LONG
```

**Parameters:**
- `ZipPath`: The ZIP file. It must be closed
- `FirstPos`: 0 for a new ZIP. When files were added, the result of `FindDirectory` before that. Older files with a problem then give no error

**Returns:** 0 on success, otherwise -1005

### `FindDirectory`

Finds where the directory of a ZIP starts, which is where the next entry is written.

```clarion
FindDirectory(*CSTRING ZipPath),REAL
```

**Returns:** The position, or -1 if the file cannot be read or its end is not as expected

### `CheckDirectory`

Checks that a ZIP has as many files as it says. `TestZipFile` uses it, because the DLL gives no error when that number is too low.

```clarion
CheckDirectory(*CSTRING ZipPath),BYTE
```

**Returns:** FALSE if the number is not right or the list of files cannot be read. TRUE if it is right, and also if the end of the ZIP is in a form that this library does not know

### `RemoveLastEntry`

Takes the last entry out of a ZIP that this library has just closed. Everything is checked first: if anything is not as expected, the file is not changed. If writing fails halfway, the original data is put back, so the other entries can still be read.

```clarion
RemoveLastEntry(*CSTRING ZipPath, REAL FirstPos),BYTE
```

**Parameters:**
- `ZipPath`: The ZIP file. It must be closed
- `FirstPos`: The result of `FindDirectory` before files were added. Entries before it are never removed

**Returns:** TRUE if the entry is gone

### `CompressFileToBuffer`

Reads a file and compresses it to the internal buffer, `ZipCompBuf`. `WritePrecompressedToZip` can write the result.

```clarion
CompressFileToBuffer(*CSTRING FileName, *ULONG OutUncSize, *ULONG OutCrc, *ULONG OutCompSize)
```

**Parameters:**
- `FileName`: Name of the file to compress
- `OutUncSize`: Output parameter for uncompressed size
- `OutCrc`: Output parameter for CRC32 checksum
- `OutCompSize`: Output parameter for compressed size

**Returns:** 0 on success, error code on failure

### `ReadFileToBuffer`

Reads a file into a buffer and calculates CRC.

```clarion
ReadFileToBuffer(STRING FileName, *STRING BufRef, ULONG MaxSize, *ULONG OutSize, *ULONG OutCrc)
```

**Parameters:**
- `FileName`: Name of the file to read
- `BufRef`: Reference to the buffer to read into
- `MaxSize`: Maximum size to read
- `OutSize`: Output parameter for actual size read
- `OutCrc`: Output parameter for CRC32 checksum

**Returns:** 0 on success, error code on failure

### `WritePrecompressedToZip`

Writes data that is already compressed to the ZIP file, for example the result of `CompressFileToBuffer`. The data is stored unchanged, with the size and CRC you give, and encrypted if `Options.Password` is set. An empty file is only encrypted with AES. After writing with AES, call [FinishAes](#finishaes).

```clarion
WritePrecompressedToZip(LONG ZipHandle, *CSTRING ZipEntryName, zip_fileinfo_s zipfi, LONG pCompBuf, ULONG CompSize, ULONG UncSize, ULONG Crc, *IMutex ZipMutex, BYTE UseStoreMethod, <*CSTRING OriginalFilePath>)
```

**Parameters:**
- `ZipHandle`: Handle to the open ZIP file
- `ZipEntryName`: Name of the entry in the ZIP file
- `zipfi`: File information structure
- `pCompBuf`: Address of the data, such as `ADDRESS(MyZipWriter.ZipCompBuf)`
- `CompSize`: Size of the data
- `UncSize`: Size of the original file
- `Crc`: CRC32 checksum of the original file
- `ZipMutex`: Mutex for thread synchronization; may be NULL
- `UseStoreMethod`: FALSE for raw deflate data, as `CompressFileToBuffer` makes. TRUE for data that is not compressed, as `ReadFileToBuffer` reads: `CompSize` and `UncSize` must then be the same
- `OriginalFilePath` (optional): Not used

**Returns:** 0 on success, error code on failure. -209 if the two sizes differ with `UseStoreMethod`, or if the password has only spaces

### `DumpHex`

Utility method to dump buffer contents as hex for debugging.

```clarion
DumpHex(LONG pBuffer, LONG pLen),STRING
```

**Parameters:**
- `pBuffer`: Pointer to the buffer to dump
- `pLen`: Length of the buffer

**Returns:** String containing hex representation of buffer

### `Trace`

Outputs debug messages if debug mode is enabled.

```clarion
Trace(STRING Message)
```

**Parameters:**
- `Message`: Debug message to write

**Note:** Debug messages are only output when the CZ_TRACEON equate is set to 1 in ZipEquates.inc

## Configuration Properties

### `Options`

The `Options` structure controls compression behavior:

```clarion
MyZipWriter.Options.ZipName = 'archive.zip'        ! ZIP file to create
MyZipWriter.Options.Password = 'secret'            ! Optional password
MyZipWriter.CompressionLevel = CZ_Z_DEFAULT_LEVEL  ! Deflate level 1-9 for the next entry
```

`Options.Encryption` is `CZ_ZIP_ENCRYPT_ZIPCRYPTO` (0, the default), which is weak protection, or `CZ_ZIP_ENCRYPT_AES256` (1). See [AES](ZipToolsClass.md#aes).

### `ZipCompBuf` and `ZipCompCap`

The result of `CompressFileToBuffer`. `AddFileToZip` does not change it:

```clarion
ZipCompBuf &STRING  ! Compressed data, allocated and made larger when needed
ZipCompCap  ULONG   ! Capacity of ZipCompBuf
```

## Implementation Details

The `ZipWriterClass` is designed to work with the `ZipToolsClass` and `ZipWorkerClass` to enable efficient ZIP file creation. It implements:

1. **File Reading**: Reads files in pieces of up to 4 MB, so large files do not have to fit in memory
2. **CRC Calculation**: Calculates CRC32 checksums for data integrity
3. **Compression**: Compresses file data using zlib deflate algorithm
4. **ZIP Entry Creation**: Creates properly formatted ZIP entries, with UTF-8 names and Zip64 for files over 4 GB
5. **Thread Synchronization**: Ensures thread-safe writing to ZIP files

The class is used by the worker threads of `CreateZipFile`, where each thread:

1. Opens a file and reads the first piece
2. Compresses it in its own memory, if the file is not over 4 MB and is not stored
3. Locks the ZIP
4. Writes the entry; a file over 4 MB is compressed here
5. Unlocks the ZIP

So more threads speed up compressing files of up to 4 MB. Larger files are compressed one at a time. If a worker has no memory for the compressed data, the file is compressed in step 4 instead.

## Adaptive Compression

The class supports an adaptive compression strategy that automatically selects the optimal compression method and level based on file type and size:

1. If file extension is one of the already-compressed formats (see [ZipToolsClass](ZipToolsClass.md#adaptive-compression)) → use STORE method (no compression)
2. If file is under 1024 bytes → use STORE method
3. If file extension is TXT, XML, HTML, CSS, JS, CSV, LOG → use level 9 (maximum compression)
4. If file size is >50 MB and extension is EXE, DLL, BIN → use level 1 (fastest)
5. Otherwise → use level 6 (balanced default)

## Performance Optimizations

The `ZipWriterClass` includes several optimizations:

1. **Efficient Buffer Management**: Uses optimized buffer sizes for file I/O operations
   - Reduces the number of read/write operations
   - Improves throughput, especially for larger files

2. **Adaptive Compression Strategy**: Selects optimal compression method and level based on file type and size
   - Uses STORE method (no compression) for already-compressed formats
   - Uses maximum compression for highly compressible text formats
   - Uses fastest compression for large binary files
   - Balances compression ratio and speed for optimal performance

3. **Direct Memory Access**: Uses low-level memory operations for better performance
   - Bypasses unnecessary abstraction layers
   - Provides more direct control over memory operations