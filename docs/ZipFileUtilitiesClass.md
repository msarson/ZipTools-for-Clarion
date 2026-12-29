# ZipFileUtilitiesClass Documentation

`ZipFileUtilitiesClass` provides utility functions for file system operations in the ZIP library. It handles common file and directory operations needed for ZIP file creation and extraction, including file selection, path manipulation, and directory scanning.

## Overview

The `ZipFileUtilitiesClass` provides:

- File path manipulation and normalization
- Directory creation and verification
- File existence checking
- File attribute handling
- File and directory scanning

## Class Methods

### `CONSTRUCT`

Initializes the file utilities class.

```clarion
CONSTRUCT()
```

### `DESTRUCT`

Cleans up resources used by the file utilities class.

```clarion
DESTRUCT()
```

### Path Manipulation Methods

#### `PathOnly`

Extracts the directory path from a file path.

```clarion
PathOnly(<STRING fPath>)
```

**Parameters:**
- `fPath`: File path to extract directory from (optional)

**Returns:** Directory path without the filename and without a trailing backslash

#### `FileNameOnly`

Extracts just the file name from a file path.

```clarion
FileNameOnly(<STRING fPath>)
```

**Parameters:**
- `fPath`: File path to extract file name from (optional)

**Returns:** File name without the directory path

#### `GetFileExtension`

Gets the file extension from a file name.

```clarion
GetFileExtension(STRING FileName)
```

**Parameters:**
- `FileName`: File name to extract extension from

**Returns:** File extension in upper case, without the dot (e.g., 'TXT')

### Directory Operations

#### `CreateDirectoriesFromPath`

Recursively creates directories in a path if they don't exist.

```clarion
CreateDirectoriesFromPath(STRING DirectoryPath)
```

**Parameters:**
- `DirectoryPath`: Folder to create. The whole value is treated as a folder, so strip any file name first

**Returns:** TRUE if successful, FALSE if failed

### Filling the Queue Without a Dialog

#### `AddZipFolder`

Adds a folder and everything under it to the queue, including empty folders and hidden and system files. Records already in the queue are kept.

```clarion
AddZipFolder(*CSTRING FolderPath, *ZipQueueType FileQueue, BYTE IncludeBaseFolder, *CSTRING BaseFolder)
```

**Parameters:**
- `FolderPath`: Folder to add. If blank, nothing happens. Returns the path with a trailing backslash and with `.` and `..` parts resolved
- `FileQueue`: Queue to add to
- `IncludeBaseFolder`: TRUE to keep the folder's own name in entry names. It has no effect on a drive root
- `BaseFolder`: Returns the path to strip from queue names. It is also stored in each queue record

#### `AddSelectedFiles`

Adds the result of a `FILEDIALOG` to the queue, with each file's date, time and size. Records already in the queue are kept.

```clarion
AddSelectedFiles(*CSTRING Found, *ZipQueueType FileQueue)
```

**Parameters:**
- `Found`: A full file path, or `folder|name1|name2...` for a multiple selection
- `FileQueue`: Queue to add the files to

### File Selection Operations

#### `SelectFiles`

Shows file dialog to select files to add to a ZIP.

```clarion
SelectFiles(*ZipQueueType FileQueue)
```

**Parameters:**
- `FileQueue`: Queue to add selected files to

**Returns:** TRUE if files were selected, FALSE if cancelled

#### `SelectZipFolder`

Shows folder dialog to select a folder to add to a ZIP.

```clarion
SelectZipFolder(*ZipQueueType FileQueue, BYTE IncludeBaseFolder=TRUE, *CSTRING BaseFolder)
```

**Parameters:**
- `FileQueue`: Queue to add selected folder and its contents to
- `IncludeBaseFolder`: TRUE to include the folder itself in the ZIP, FALSE to make folder contents the root
- `BaseFolder`: Returns the path to strip from queue names

**Returns:** TRUE if a folder was selected, FALSE if cancelled

#### `SelectFolder`

Shows folder dialog to select a folder.

```clarion
SelectFolder(String Title, String FileTypeSelection)
```

**Parameters:**
- `Title`: Dialog title
- `FileTypeSelection`: File type filter

**Returns:** Selected folder path or empty string if cancelled

#### `SelectFile`

Shows file dialog to select a single file.

```clarion
SelectFile(String Title, String FileTypeSelection)
```

**Parameters:**
- `Title`: Dialog title
- `FileTypeSelection`: File type filter (e.g., 'ZIP Files|*.zip|All Files|*.*')

**Returns:** Selected file path or empty string if cancelled

## Usage Examples

### Path Manipulation

```clarion
MyFileUtils &ZipFileUtilitiesClass
FilePath STRING(260)
DirPath STRING(260)
FileName STRING(260)
FileExt STRING(10)

! Create a new instance
MyFileUtils &= NEW ZipFileUtilitiesClass

! Set a file path
FilePath = 'C:\Documents\Reports\Annual\2025\Q1Report.pdf'

! Extract directory path and file name
DirPath = MyFileUtils.PathOnly(FilePath)    ! 'C:\Documents\Reports\Annual\2025'
FileName = MyFileUtils.FileNameOnly(FilePath)  ! 'Q1Report.pdf'
FileExt = MyFileUtils.GetFileExtension(FilePath)  ! 'PDF'

! Clean up
DISPOSE(MyFileUtils)
```

### Directory Operations

```clarion
MyFileUtils &ZipFileUtilitiesClass
DirPath STRING(260)
FolderPath CSTRING(FILE:MaxFilePath+1)
FileQ ZipQueueType
BaseFolder CSTRING(FILE:MaxFilePath+1)

! Create a new instance
MyFileUtils &= NEW ZipFileUtilitiesClass

! Create a directory structure
DirPath = 'C:\Output\Reports\2025\Q1'
IF MyFileUtils.CreateDirectoriesFromPath(DirPath)
  MESSAGE('Directory created successfully')
ELSE
  MESSAGE('Error creating directory')
END

! Add a folder and its contents to the queue
FolderPath = 'C:\Documents\Reports'
MyFileUtils.AddZipFolder(FolderPath, FileQ, TRUE, BaseFolder)
MESSAGE('The queue holds ' & RECORDS(FileQ) & ' files and folders')

! Clean up
DISPOSE(MyFileUtils)
```

### File Selection Operations

```clarion
MyFileUtils &ZipFileUtilitiesClass
FileQ ZipQueueType
FilePath STRING(260)
BaseFolder CSTRING(FILE:MaxFilePath+1)

! Create a new instance
MyFileUtils &= NEW ZipFileUtilitiesClass

! Select files to add to a ZIP
IF MyFileUtils.SelectFiles(FileQ)
  MESSAGE('Files selected: ' & RECORDS(FileQ))
ELSE
  MESSAGE('File selection cancelled')
END

! Select a folder to add to a ZIP
IF MyFileUtils.SelectZipFolder(FileQ, TRUE, BaseFolder)
  MESSAGE('Folder selected and added to queue')
ELSE
  MESSAGE('Folder selection cancelled')
END

! Select a single file
FilePath = MyFileUtils.SelectFile('Select a ZIP file', 'ZIP Files|*.zip|All Files|*.*')
IF FilePath <> ''
  MESSAGE('Selected file: ' & FilePath)
ELSE
  MESSAGE('File selection cancelled')
END

! Clean up
DISPOSE(MyFileUtils)
```

## Implementation Details

The `ZipFileUtilitiesClass` provides essential file system operations for the ZIP library:

1. **Path Manipulation**: Handles file paths, extracts file names and extensions, and normalizes paths
2. **Directory Creation**: Creates directory structures recursively
3. **File Selection**: Provides user interfaces for selecting files and folders
4. **Directory Scanning**: Recursively scans directories and adds files to queues

## Performance Optimizations

The `ZipFileUtilitiesClass` includes several optimizations:

1. **Efficient Path Handling**: Uses optimized string operations for path manipulation
   - Normalizes paths by replacing forward slashes with backslashes
   - Removes duplicate separators
   - Improves performance for operations on many files

2. **Retry Logic**: Implements retry logic for directory creation
   - Handles transient file system errors
   - Increases delay between retries
   - Improves reliability in network environments