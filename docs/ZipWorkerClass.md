# ZipWorkerClass Documentation

`ZipWorkerClass` is responsible for handling threading and worker operations in the ZIP library. It enables parallel processing of files during ZIP operations, significantly improving performance on multi-core systems. Each worker thread processes a subset of files to be added to the ZIP archive.

## Overview

The `ZipWorkerClass` manages worker threads that process files in parallel during ZIP operations. It handles:

- Thread creation and management
- Work distribution among threads
- Progress tracking and reporting
- Thread synchronization
- Error handling across threads

## Class Methods

### `Construct`

Initializes the worker class with default values.

```clarion
Construct()
```

### `Destruct`

Cleans up resources used by the worker class.

```clarion
Destruct()
```

### `Kill`

Cleans up remaining resources (but not buffers which are already disposed).

```clarion
Kill()
```

### `InitThreadData`

Initializes thread data for parallel processing.

```clarion
InitThreadData(LONG ZipHandle, *IMutex ZipMutex, *ZipQueueType FileQueue, LONG ThreadNum, LONG FilesPerThread, LONG ThreadCount, *ZipToolsClass zipBase, <ULONG TotalFileSize>)
```

**Parameters:**
- `ZipHandle`: Handle to the open ZIP file
- `ZipMutex`: Mutex for thread synchronization
- `FileQueue`: Queue containing all files to be processed
- `ThreadNum`: Thread number (1-based)
- `FilesPerThread`: Number of files per thread (for count-based distribution)
- `ThreadCount`: Total number of threads
- `zipBase`: Reference to the parent ZipToolsClass
- `TotalFileSize` (optional): Total size of all files (for size-based distribution)

**Note:** This method distributes files to be processed either by count (equal number of files per thread) or by size (equal amount of data per thread) depending on whether TotalFileSize is provided.

### `BuildQueue`

Builds the file queue for this thread based on the source queue and assigned indices.

```clarion
BuildQueue()
```

**Returns:** Number of files added to the thread's queue

### `WritePrecompressedToZip`

Writes data that is already compressed to the ZIP file. See [ZipWriterClass](ZipWriterClass.md#writeprecompressedtozip) for what the data must be.

```clarion
WritePrecompressedToZip(LONG ZipHandle, *CSTRING ZipEntryName, *zip_fileinfo_s zipfi, LONG pCompBuf, ULONG CompSize, ULONG UncSize, ULONG Crc, *IMutex ZipMutex, BYTE UseStoreMethod, *CSTRING ZipPath)
```

**Parameters:**
- `ZipHandle`: Handle to the open ZIP file
- `ZipEntryName`: Name of the entry in the ZIP file
- `zipfi`: File information structure
- `pCompBuf`: Pointer to the compressed data buffer
- `CompSize`: Size of the compressed data
- `UncSize`: Uncompressed size of the data
- `Crc`: CRC32 checksum of the uncompressed data
- `ZipMutex`: Mutex for thread synchronization
- `UseStoreMethod`: TRUE to use STORE method, FALSE to use DEFLATE
- `ZipPath`: Not used

**Returns:** 0 on success, error code on failure

### `CompressFileToBuffer`

Reads a file and compresses it to the internal buffer.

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

### `Trace`

Outputs debug messages if debug mode is enabled.

```clarion
Trace(STRING Message)
```

**Parameters:**
- `Message`: Debug message to write

**Note:** Debug messages are only output when the CZ_TRACEON equate is set to 1 in ZipEquates.inc

## Progress and Errors

The workers send no events. The calling thread reads each worker's `FilesDone` and `Finished` fields for the progress bar, and `ErrorCount` and `ErrorFile` for errors. A worker stops when `CancelFlag` is not 0: `Stopped` is then TRUE if work was left, and `CutFile` is the file whose entry is not complete. `Ran` stays FALSE if the thread could not start or had no memory. The `CZ_ZIP_NOTIFY` equates are still in `ZipEquates.inc` but are not used.

`CreateZipFile` does not use `WritePrecompressedToZip`, `CompressFileToBuffer` or `ReadFileToBuffer`.

## Implementation Details

The `ZipWorkerClass` is designed to work with the `ZipToolsClass` to enable multi-threaded ZIP file creation. Each worker thread:

1. Receives a subset of files to process
2. Opens each file and reads it in pieces of up to 4 MB
3. Compresses a file of up to 4 MB in its own memory, unless it is stored without compression
4. Locks the ZIP and writes the entry; a file over 4 MB is compressed as it is written
5. Records progress and errors for the main thread

The class implements an adaptive compression strategy that automatically selects the optimal compression method and level based on file type and size:

1. If file extension is one of the already-compressed formats (see [ZipToolsClass](ZipToolsClass.md#adaptive-compression)) → use STORE method (no compression)
2. If file is under 1024 bytes → use STORE method
3. If file extension is TXT, XML, HTML, CSS, JS, CSV, LOG → use level 9 (maximum compression)
4. If file size is >50 MB and extension is EXE, DLL, BIN → use level 1 (fastest)
5. Otherwise → use level 6 (balanced default)

## Performance Considerations

- There are at most 8 worker threads
- More threads speed up compressing files of up to 4 MB. Larger files are compressed one at a time, because that happens while the ZIP is locked
- Each worker uses up to about 8.5 MB for its buffers
- For very small files, the overhead of threading may outweigh the benefits
- The class supports two distribution strategies:
  - Count-based: Distributes an equal number of files to each thread
  - Size-based: Distributes files to balance the total data size across threads
- Size-based distribution typically provides better performance with mixed file sizes