# ZipReaderClass Documentation

`ZipReaderClass` is responsible for reading and extracting files from ZIP archives. It handles the low-level operations of opening ZIP files, reading their contents, and extracting files to the file system. It implements efficient extraction with password support and customizable overwrite behavior.

## Overview

The `ZipReaderClass` provides the core functionality for working with existing ZIP archives. It:

- Opens and reads ZIP files
- Lists the contents of ZIP archives
- Extracts all files from ZIP archives, or only chosen ones
- Tests ZIP archives without extracting them
- Handles password-protected ZIP files
- Provides information about ZIP contents

## Class Methods

### `Construct`

Initializes the ZIP reader with default values.

```clarion
Construct()
```

### `Destruct`

Cleans up resources used by the ZIP reader.

```clarion
Destruct()
```

### `ExtractZipFile`

Extracts all files from a ZIP file to a folder.

```clarion
ExtractZipFile(*UnzipOptionsType Options)
```

**Parameters:**
- `Options`: Unzip options structure containing settings like:
  - `ZipName`: Name of the ZIP file to extract
  - `OutputFolder`: Folder to extract files to
  - `Threads`: Not used; extraction uses one thread
  - `Password`: Optional password for encrypted ZIPs
  - `Overwrite`: Overwrite behavior (0=Ask, 1=Fail, 2=Overwrite)
  - `ShowProgress`: Whether to show progress window

**Returns:** 0 on success, error code on failure

Extracted files get the date and time stored in the ZIP. An entry that would be written outside the output folder is refused (-206). On a Japanese, Chinese, Korean or UTF-8 code page, so is a name with bytes that are not a character there. A name the PC cannot use gives -214. Files with AES are recognized: see [AES](ZipToolsClass.md#aes). Extracting a ZIP with a ZipCrypto password needs the `zlibwapi.dll` shipped with this library or another recent one: it does not work with the older (2010) DLL.

The progress window has a Cancel button. A cancelled extraction returns -215: extracted files stay, and the file in progress is not written. To cancel from code, or to leave the button out, use `ZipToolsClass`: see [Cancelling](ZipToolsClass.md#cancelling). If the program closes while extracting, the result is also -215.

### `ExtractFiles`

Extracts only the files that match a pattern, or that are in a queue.

```clarion
ExtractFiles(*UnzipOptionsType Options, STRING Pattern)
ExtractFiles(*UnzipOptionsType Options, *ZipQueueType Files)
```

### `TestZipFile`

Reads and checks every file in a ZIP without writing anything.

```clarion
TestZipFile(*UnzipOptionsType Options)
```

`ZipToolsClass` has the same methods and describes them: see [ExtractFiles](ZipToolsClass.md#extractfiles) and [TestZipFile](ZipToolsClass.md#testzipfile). Called on the reader, the file that the error is about is in `Reader.ErrorFile`.

### `GetZipContents`

Gets the contents of a ZIP file without extracting.

```clarion
GetZipContents(*STRING ZipFileName, *ZipQueueType ContentsQueue)
```

**Parameters:**
- `ZipFileName`: Name of the ZIP file to read
- `ContentsQueue`: Queue to populate with ZIP file contents (ZipQueueType type)

**Returns:** TRUE if successful, FALSE if failed

The queue is emptied first. For each entry:
- `ZipFileName` is the name in the ZIP, and `IsFolder` is 1 for a folder.
- `ZipFileDate` and `ZipFileTime` are Clarion date and time values, 0 if the ZIP holds no valid date.
- `crc` is 8 hex digits. For a file with AES it is usually 0, and the compression method is 99: that is how the ZIP format stores AES.
- `compressed_size` and `uncompressed_size` are 32-bit: they are not correct for files of 4 GB or more.

A damaged ZIP list is an error: the method returns FALSE and the queue may hold only part of the list. A name too long for the queue is left out, with error -214, and the method returns FALSE.

### `GetZipFileCount`

Gets the number of entries in a ZIP file. Folder entries are counted.

```clarion
GetZipFileCount(*STRING ZipFileName)
```

**Parameters:**
- `ZipFileName`: Name of the ZIP file to read

**Returns:** The file count, or -1 on error

### `GetZipTotalSize`

Gets the total uncompressed size of all files in a ZIP file.

```clarion
GetZipTotalSize(*STRING ZipFileName)
```

**Parameters:**
- `ZipFileName`: Name of the ZIP file to read

**Returns:** The total size in bytes, or -1 on error. A total of 2 GB or more does not fit: it returns -1 with error -212. Use `GetZipTotalBytes` for those.

### `GetZipTotalBytes`

Gets the total uncompressed size of all files in a ZIP file, of any size.

```clarion
GetZipTotalBytes(*STRING ZipFileName)
```

**Parameters:**
- `ZipFileName`: Name of the ZIP file to read

**Returns:** The total size in bytes as a REAL, or -1 on error

### Errors

The reader has its own error object. After calling a `Reader` method directly, read the error from `MyZip.Reader.Errors`. `MyZip.ExtractZipFile`, `MyZip.ExtractFiles` and `MyZip.TestZipFile` also copy it to `MyZip.Errors`.

### `Trace`

Outputs debug messages if debug mode is enabled.

```clarion
Trace(STRING Message)
```

**Parameters:**
- `Message`: Debug message to write

**Note:** Debug messages are only output when the CZ_TRACEON equate is set to 1 in ZipEquates.inc

## Extraction Options

### `UnzipOptionsType`

The `UnzipOptionsType` structure controls extraction behavior. Declare one and pass it to `ExtractZipFile`:

```clarion
UnzipOpts LIKE(UnzipOptionsType)

UnzipOpts.ZipName = 'archive.zip'        ! ZIP file to extract
UnzipOpts.OutputFolder = 'C:\Output'     ! Destination folder
UnzipOpts.Password = 'secret'            ! Optional password
UnzipOpts.Overwrite = UZ_OVERWRITE_ASK   ! Ask before overwriting
UnzipOpts.ShowProgress = TRUE            ! Show progress window
```

Overwrite options:
- `UZ_OVERWRITE_ASK` (0): Prompt user if file exists (Yes, Yes to all, No, Cancel). This is the default
- `UZ_OVERWRITE_FAIL` (1): Keep existing files, extract the rest and return -1002
- `UZ_OVERWRITE_SILENT` (2): Overwrite existing files without asking

## Usage Examples

### Extracting All Files from a ZIP

```clarion
MyZip ZipToolsClass
UnzipOpts UnzipOptionsType
Result LONG

! Set extraction options
UnzipOpts.ZipName = 'C:\Input\Archive.zip'
UnzipOpts.OutputFolder = 'C:\Output\ExtractedFiles'
UnzipOpts.Overwrite = UZ_OVERWRITE_ASK
UnzipOpts.ShowProgress = TRUE

! Extract all files (progress window displays automatically)
Result = MyZip.ExtractZipFile(UnzipOpts)
IF Result = 0
  MESSAGE('ZIP file extracted successfully')
ELSE
  MESSAGE('Error extracting ZIP file: ' & MyZip.Errors.GetErrorMessage())
END
```

### Extracting a Password-Protected ZIP

```clarion
MyZip ZipToolsClass
UnzipOpts UnzipOptionsType
Result LONG

! Set extraction options with password
UnzipOpts.ZipName = 'C:\Input\Protected.zip'
UnzipOpts.OutputFolder = 'C:\Output\ExtractedFiles'
UnzipOpts.Password = 'MySecretPassword'
UnzipOpts.Overwrite = UZ_OVERWRITE_ASK
UnzipOpts.ShowProgress = TRUE

! Extract all files (progress window displays automatically)
Result = MyZip.ExtractZipFile(UnzipOpts)
IF Result = 0
  MESSAGE('Password-protected ZIP file extracted successfully')
ELSE
  MESSAGE('Error extracting ZIP file: ' & MyZip.Errors.GetErrorMessage())
END
```

### Listing ZIP Contents

```clarion
MyZip ZipToolsClass
ZipFile STRING(260)
ContentsQ ZipQueueType

! Set ZIP file name
ZipFile = 'C:\Input\Archive.zip'

! Get ZIP contents
IF MyZip.Reader.GetZipContents(ZipFile, ContentsQ)
  ! Display file count
  MESSAGE('ZIP contains ' & MyZip.Reader.GetZipFileCount(ZipFile) & ' files')
  
  ! Process contents queue
  LOOP WHILE RECORDS(ContentsQ)
    GET(ContentsQ, 1)
    ! Process each file in the queue
    ! ...
    DELETE(ContentsQ)
  END
ELSE
  MESSAGE('Error reading ZIP contents: ' & MyZip.Reader.Errors.GetErrorMessage())
END
```

## Implementation Details

The `ZipReaderClass` is designed to work with the `ZipToolsClass` to provide ZIP file extraction functionality. Key features include:

1. **Password Support**: Handles encrypted ZIP files with password protection
2. **Configurable Overwrite Behavior**: Controls how existing files are handled during extraction
3. **Progress Reporting**: Shows extraction progress when enabled
4. **Error Handling**: Provides detailed error messages and codes

## Performance Optimizations

The `ZipReaderClass` includes several optimizations:

1. **Efficient Buffer Management**: Uses optimized buffer sizes for file I/O operations
   - Reduces the number of read/write operations
   - Improves throughput, especially for larger files

2. **Optimized Directory Creation**: Creates directories only when needed
   - Reduces file system operations during extraction
   - Improves performance when extracting many files

3. **Direct File Access**: Uses low-level file access APIs for better performance
   - Bypasses unnecessary abstraction layers
   - Provides more direct control over file operations