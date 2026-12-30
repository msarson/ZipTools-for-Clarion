# ZipToolsClass Documentation

`ZipToolsClass` is the main class for ZIP operations in this library. It provides high-level methods for creating and extracting ZIP files, with support for password protection and progress reporting. ZIP creation is multi-threaded; extraction uses one thread. The implementation uses an adaptive compression strategy that automatically selects the optimal compression method and level based on file type and size.

## Class Methods

### Creating ZIP Files

#### `CreateZipFile`

Creates a ZIP file from a queue of files using multiple threads for improved performance.

```clarion
CreateZipFile(*ZipQueueType FileQueue, *ZipOptionsType Options)
```

**Parameters:**
- `FileQueue`: Queue of files to add to the ZIP (ZipQueueType type)
- `Options`: ZIP options structure containing settings like:
  - `ZipName`: Name of the ZIP file to create
  - `Threads`: Number of worker threads, 1 to 8. A new options group has 0, which means 1 thread. `Reset` sets `MyZip.Options.Threads` to 8
  - `Password`: Optional password for encryption
  - `Encryption`: How the password encrypts: `CZ_ZIP_ENCRYPT_ZIPCRYPTO` (0, the default) or `CZ_ZIP_ENCRYPT_AES256` (1). See [AES](#aes)
  - `Overwrite`: Overwrite behavior (0=Ask, 1=Fail, 2=Overwrite, 3=Append)
  - `ShowProgress`: Whether to show progress window
  - `Comment`: Optional ZIP comment, up to 511 characters. If blank, the `Comment` property is used. When appending with both blank, the comment already in the ZIP is kept

**Returns:** 0 on success, otherwise the number of errors. It is not an error code: use `GetErrorCode` for that, and `ErrorFile` for the file it is about.

**How files are stored:**
- Each file's date and time come from the file on disk.
- Folders, including empty ones, get their own entry.
- A file name is stored relative to the queue record's `BaseFolder`, or if that is blank or does not contain the file, to the `BaseFolder` property. With neither, only the file name is stored.
- `.` and `..` parts in a path are resolved first, so they never end up in the ZIP.
- If two files would get the same name in the ZIP (upper and lower case count as the same, also for accented letters), the first is stored, the others are left out and the error is -1008.
- Files over 4 MB are read in pieces. Files over 4 GB are stored using Zip64.
- When an existing ZIP is replaced, the new one is written to a temporary file in the same folder and takes its place at the end. This needs disk space for both. The new ZIP takes over the attributes, permissions and creation time of the old one, but only at the end: until then the temporary file has the permissions that the folder gives to new files.
  - The old ZIP is kept, and the new one deleted, after a cancel, if writing or closing the new ZIP fails, if it cannot take the place of the old one, if an entry is incomplete (-1010), or if a worker thread did not run (-1001).
  - A file that cannot be opened (-1004), or whose name is already used (-1008), does not stop the replacement: the new ZIP takes the place of the old one, without that file.
  - In a rare case Windows renames the old ZIP and then cannot put the new one in its place or undo that. The error is then -1007, `ErrorFile` is the path of the old ZIP (`zt` with a number, and `.tmp`), and the new ZIP is left in the same folder under another name like that.
  - Where a temporary file is not possible, the old ZIP is written directly, and is lost if something goes wrong. See [When it cannot be cancelled](#when-it-cannot-be-cancelled).
- With `CZ_ZIP_OVERWRITE_APPEND` the existing ZIP is changed in place. A name that is already in the ZIP is added a second time.

**Names:** they are stored as UTF-8. This works in every Clarion version and needs no Clarion Unicode support. On the PC, a name is limited to the characters of the Windows language setting; other names give error -214. In Clarion 12 versions with `USTRING`, [ZipToolsWClass](ZipToolsWClass.md) has no such limit. ZIPs made by earlier versions of this library keep their names correct only on a PC with the same language setting.

**Passwords:** by default a password encrypts with ZipCrypto. That is weak protection. Do not rely on it for sensitive data: use [AES](#aes). A password of only spaces is refused with error -209. Folders are stored without encryption, because they have no data. With ZipCrypto the same is true for empty files.

### AES

```clarion
ZipOpts.Password = 'a long password that is hard to guess'
ZipOpts.Encryption = CZ_ZIP_ENCRYPT_AES256
MyZip.CreateZipFile(FileQ, ZipOpts)
```

This encrypts each file with AES-256. Extracting and testing need no setting: they recognize AES, also AES-128 and AES-192 of other ZIP programs. One ZIP can have files with AES, with ZipCrypto and without a password.

**Before you use it:**
- `ZipOptionsType` is longer than in version 1.7.0. Compile all programs and DLLs that use the library again, together.
- The program that opens the ZIP must support AES in ZIP files. We do not expect that Windows Explorer can open these ZIPs; this was not tested. For such programs, use the default.
- Windows does the encryption, with `bcrypt.dll`. If that or one of the ZIP DLLs lacks a function for AES, the error is -213. If Windows has the functions but cannot encrypt, it is -211. `CreateZipFile` checks this first: no ZIP is made, and an existing one stays as it was.

**What is not protected:**
- The names, sizes, dates and attributes of the files, the names of folders, and the comment. Everyone can read them without the password.
- The list of files. Someone without the password can remove files, change names and dates, or add files that are not encrypted.
- What the ZIP says about how a file is compressed, and its size. Someone without the password can change that, so that you get the compressed data instead of the file, **without an error**. This is a limit of AES in ZIP files. Only the encrypted data itself cannot be changed without an error. If you must be sure that nobody changed the ZIP, check that in another way, for example with a digital signature of the whole ZIP.
- A password that is easy to guess. The ZIP format makes only 1000 rounds of the key calculation, which is few today. Use a long password.

**The password:**
- With `Encryption = CZ_ZIP_ENCRYPT_AES256` a blank password gives -209. The ZIP is never made with other encryption than you asked for.
- Spaces at the end do not count, as for ZipCrypto.
- More than 99 characters are allowed, but some other ZIP programs may refuse such a password.
- It is used in the Windows code page. Use only plain ASCII characters if the ZIP goes to another PC or another program. When extracting, the password is also tried as UTF-8, and with its spaces at the end.

**Errors when extracting or testing:**
- -209: the ZIP needs a password and there is none.
- `CZ_ZIP_ERR_PASSWORD` (-217): the password is wrong. The extraction stops. One in 65536 wrong passwords is not noticed at once, and then gives -206.
- -206: the data of a file is damaged or was changed. That file is not written, and the other files are still extracted.
- -103: the ZIP says something about the encryption that cannot be right.

**Speed:** AES takes about as long as ZipCrypto for large files. Making the key takes about 4 ms for each file on one thread, so many small files take longer. More threads help when creating.

**If the last step fails:** when all files are written, `CreateZipFile` goes through the ZIP once more to mark the files as AES. This takes a fraction of a second and cannot be cancelled. If it fails, the error is -1005 and a ZIP that was being replaced stays as it was. If it fails or the program ends there with a new ZIP, or a ZIP that was added to, some files are not marked yet. This library can still read them, with the password, but other programs cannot. Add any file to that ZIP with `CZ_ZIP_OVERWRITE_APPEND`, and all files are marked.

<!-- Note: The CreateZipFileMultiThreaded and CreatePasswordProtectedZip methods have been replaced by the more flexible CreateZipFile method with the Options parameter -->

### Selecting Files for ZIP

#### `SelectFilesToZip`

Shows a file dialog to select files to add to a ZIP.

```clarion
SelectFilesToZip(*ZipQueueType FileQueue)
```

**Parameters:**
- `FileQueue`: Queue to add selected files to (ZipQueueType type)

**Returns:** TRUE if files were selected, FALSE if cancelled

#### `SelectFolderToZip`

Shows a folder dialog to select a folder to add to a ZIP.

```clarion
SelectFolderToZip(*ZipQueueType FileQueue, BYTE IncludeBaseFolder=TRUE)
```

**Parameters:**
- `FileQueue`: Queue to add selected folder and its contents to (ZipQueueType type)
- `IncludeBaseFolder` (optional): TRUE to include the folder itself in the ZIP, FALSE to make folder contents the root (defaults to TRUE)

**Returns:** TRUE if a folder was selected, FALSE if cancelled

### Extracting ZIP Files

#### `ExtractZipFile`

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

**Note:** Progress is displayed automatically if ShowProgress is TRUE

**Returns:** 0 on success, error code on failure. `ErrorFile` is the file it is about

- In a rare case Windows renames an existing file, and then cannot put the new one in its place or undo that. The error is then -1007, whatever else went wrong, and `ErrorFile` is the path of the existing file (`zt` with a number, and `.tmp`). Rename it to get it back.
- A Zip64 ZIP with other data in front of it, such as a self-extracting program, cannot be opened (-1004) if the positions in it do not count that data. This is a limit of `zlibwapi.dll`.

<!-- Note: The ExtractSpecificFile and ExtractPasswordProtectedZip methods have been replaced by the more flexible ExtractZipFile method with the Options parameter -->

<!-- Note: The ZIP Information Methods (GetZipContents, GetZipFileCount, GetZipTotalSize, GetZipTotalBytes) are now implemented in the ZipReaderClass -->

#### `ExtractFiles`

Extracts only the files you choose, with a pattern or with a queue.

```clarion
ExtractFiles(*UnzipOptionsType Options, STRING Pattern)
ExtractFiles(*UnzipOptionsType Options, *ZipQueueType Files)
```

```clarion
Result = MyZip.ExtractFiles(UnzipOpts, '*.txt|docs/')
```

The options are those of `ExtractZipFile`, and work the same for every chosen file. Folders in the paths are kept. Files that are not chosen are skipped: a damaged file or an unsafe name among them is not an error.

**Pattern:** one or more patterns, separated by `|`. `*` stands for any text, also with slashes in it, and `?` for one character.

| Pattern | Extracts |
|---|---|
| `*.txt` | Every file with this extension, in any folder |
| `readme.txt` | Every file with this name, in any folder |
| `docs/*.txt` | The `.txt` files in the folder `docs` and the folders in it |
| `docs/` | Everything in the folder `docs` |
| `/readme.txt`, `/*.txt` | Only files that are not in a folder |
| `*/docs/` | Everything in each folder `docs` that is inside another folder |

- Without a slash, a pattern is compared with the file name; with a slash, with the whole path. `/` and `\` are the same.
- Upper and lower case are the same, also for accented letters.
- `?` also matches a slash.
- The pattern `/` means everything.
- A folder itself, such as an empty one, has no file name. Of the patterns without a slash, only `*` includes it.
- Spaces at the end of a pattern are ignored.
- A name that this PC cannot use (error -214) never matches. If the ZIP has one, the files that do match are extracted, and the error is then -214.

**Queue:** records from [`GetZipContents`](ZipReaderClass.md#getzipcontents). Delete the ones you do not want, or make a queue yourself.

```clarion
IF MyZip.Reader.GetZipContents(ZipFile, ContentsQ)
  LOOP i = RECORDS(ContentsQ) TO 1 BY -1
    GET(ContentsQ, i)
    IF ContentsQ.uncompressed_size > 1000000 THEN DELETE(ContentsQ).
  END
  Result = MyZip.ExtractFiles(UnzipOpts, ContentsQ)
END
```

- Only `ZipFileName` is used. It must be exactly the name in the ZIP, including case, slashes and spaces at the end.
- The order of the records does not matter, and a name can be there twice.
- A record for a folder makes only that folder, and does not extract the files in it.
- The records and the position of the queue do not change. In the record buffer only the fields of `ZipQueueType` are put back: fields that you added yourself can hold another value afterwards.

**Returns:** 0 on success, error code on failure. `ErrorFile` is the file or pattern it is about. If there are several problems, you get the first of these:

1. An error while extracting, as with `ExtractZipFile`
2. `CZ_ZIP_ERR_NOT_FOUND` (-216): a pattern matches nothing, or a record is not in the ZIP. The other files are extracted, and `ErrorFile` is the first one that was not found
3. `CZ_ZIP_ERR_NAME` (-214): see above, only with a pattern
4. `CZ_ZIP_ERR_FILE_EXISTS` (-1002): existing files were kept

A blank pattern, a pattern of more than 260 characters between two `|`, and an empty queue give -209. Nothing is extracted then. If the program closes before the end, the result is -215.

#### `TestZipFile`

Checks a ZIP without extracting it: reads every file completely, and compares its size and CRC with what the ZIP says. Nothing is written to disk.

```clarion
TestZipFile(*UnzipOptionsType Options)
```

```clarion
UnzipOpts.ZipName = 'C:\Backup\Archive.zip'
UnzipOpts.ShowProgress = TRUE
IF MyZip.TestZipFile(UnzipOpts) <> 0
  MESSAGE('The ZIP is not good: ' & MyZip.ErrorFile & '|' & MyZip.GetErrorMessage())
END
```

**Parameters:**
- `Options`: Only `ZipName`, `Password` and `ShowProgress` are used

**Returns:** 0 if every file is good, otherwise the error code that extracting that file gives. The test stops at the first damaged file, and `ErrorFile` is its name. It is blank if the ZIP itself cannot be opened or its list of files is damaged.

- A ZIP with a password needs the password: a missing one gives -209. A wrong one gives -217 with AES, and is reported as damage with ZipCrypto.
- The number of files must be what the ZIP says: if not, the error is -103. The number is not checked if the end of the ZIP is in a form that this library does not know.
- Not checked: names, so a ZIP can be good and still have a name that `ExtractZipFile` refuses, and folder entries without data. If `zlibwapi.dll` does not have the function `unzGetCurrentFileInfo64`, a size that is wrong by exactly 4 GB is not noticed.
- If the program closes before the end, the result is -215.

### Cancelling

`CreateZipFile`, `ExtractZipFile`, `ExtractFiles` and `TestZipFile` can be cancelled in three ways:

- **The Cancel button** in the progress window. Esc and closing the window do the same. There is no confirmation.
- **`Cancel()`**, for example from another thread.
- **`IsCancelled()`**, if you override it.

They normally stop within a tenth of a second, also halfway a large file. A read or write that Windows itself keeps waiting, on a lost network drive for example, has to end first.

#### What is left

| Operation | After a cancel |
|---|---|
| New ZIP | It is deleted |
| Replacing a ZIP | The old ZIP is unchanged |
| Adding to a ZIP | The entries it had, and the files that were completely added. It keeps its own comment |
| Extracting | The files already extracted. The file in progress is not written, and an existing one stays as it was |
| Testing | Nothing was written |

`GetErrorCode()` is `CZ_ZIP_ERR_CANCELLED` (-215). The methods that extract or test return that code too, and `CreateZipFile` returns the number of errors, which is then at least 1. A cancel that comes when all the work is already done has no effect: the result is complete and there is no error.

If the ZIP could not be cleaned up you do not get -215 but the real problem: -1010 if an incomplete entry or a new ZIP is left (see `ErrorFile`), or -1005 if a ZIP that was added to could not be closed. After extracting it can be -1007, if an existing file is left under another name (see [ExtractZipFile](#extractzipfile)).

#### When it cannot be cancelled

`CreateZipFile` shows no button and ignores a cancel when it could not undo its work:

- An existing ZIP has to be written directly, because a temporary file cannot be created in its folder, another program has the ZIP open in a way that prevents replacing it, or the ZIP is a link or has more than one hard link.
- Files are added to a ZIP with a directory that the library does not recognise.

#### `Cancel`

```clarion
Cancel()
```

Stops the running operation. It returns at once; the operation ends a moment later. Without a running operation it does nothing: each operation starts by clearing an old request. It does not close the question about an existing file.

The object must be the same one. An object declared with `,THREAD` has a separate copy in each thread, so another thread would cancel its own copy.

#### `IsCancelled`

```clarion
IsCancelled(),BYTE,VIRTUAL
```

Override this to decide yourself. It is called about ten times a second, always on the thread that called the running method, so it must be quick. Return TRUE to stop, otherwise the result of `PARENT.IsCancelled()`.

```clarion
MyZip     CLASS(ZipToolsClass)
IsCancelled PROCEDURE(),BYTE,DERIVED
          END

MyZip.IsCancelled PROCEDURE()
  CODE
  IF CLOCK() > StopTime THEN RETURN TRUE.
  RETURN PARENT.IsCancelled()
```

### Error Handling

#### `GetErrorMessage`

Returns the message for an error code.

```clarion
GetErrorMessage(<LONG zErrCode>)
```

**Parameters:**
- `zErrCode` (optional): The error code. If omitted, the last error

**Returns:** Error message string. See [ZipErrorClass](ZipErrorClass.md) for the codes.

#### `GetErrorCode`

Returns the last error code.

```clarion
GetErrorCode()
```

**Returns:** Error code

#### `GetzError`

Legacy method for backward compatibility. Returns error message for the last error.

```clarion
GetzError()
```

**Returns:** Error message string

### Debugging

<!-- Note: Debug mode is now controlled through the CZ_TRACEON equate in ZipEquates.inc -->

#### `Trace`

Writes a debug message to the debug output if debug mode is enabled.

```clarion
Trace(Message)
```

**Parameters:**
- `Message`: Debug message to write

**Note:** Debug messages are only output when the CZ_TRACEON equate is set to 1 in ZipEquates.inc

## Configuration Properties

### `ShowCancelButton`

TRUE (the default) shows a Cancel button in the progress window. With FALSE the window has no button, and Esc does nothing. `Cancel` and `IsCancelled` work either way.

### `ErrorFile`

After `CreateZipFile`, `ExtractZipFile`, `ExtractFiles` and `TestZipFile`, the file the error code is about; after `ExtractFiles` it can also be a pattern. Blank if there is none.

### `BaseFolder`

The path to strip from file names that have no `BaseFolder` in their queue record. `SelectFolderToZip` sets it.

### `Comment`

ZIP comment, up to 1000 characters, used when `Options.Comment` is blank.

### `Reset`

```clarion
Reset()
```

Sets `Options.Threads` to 8, `Options.ShowProgress` to TRUE and `Options.Overwrite` to Ask, `ShowCancelButton` to TRUE, and clears `BaseFolder`, `Comment` and `ErrorFile`. It applies to the class's own `Options` property, not to an options group you declare yourself.

### `CompressionMethod`

Not used. The compression method and level are chosen for each file, as described below.

### Adaptive Compression

The class uses an adaptive compression strategy that automatically selects the optimal compression method and level based on file type and size:

1. If file extension is one of the already-compressed formats (PNG, JPG, JPEG, GIF, ZIP, RAR, MP3, MP4, PACK, JAR, APK, AAC, WEBP, PDF, DOCX, XLSX, PPTX, OGG, 7Z, BZ2, GZ, TGZ, EPUB, MOBI) → use STORE method (no compression)
2. If file is under 1024 bytes → use STORE method
3. If file extension is TXT, XML, HTML, CSS, JS, CSV, LOG → use level 9 (maximum compression)
4. If file is over 50 MB (52,428,800 bytes) and extension is EXE, DLL, BIN → use level 1 (fastest)
5. Otherwise → use level 6 (balanced default)

## Usage Examples

### Creating a ZIP File

```clarion
MyZip ZipToolsClass
FileQ ZipQueueType
ZipOpts LIKE(ZipOptionsType)

! Set ZIP file name
ZipOpts.ZipName = 'C:\Output\LargeArchive.zip'
ZipOpts.ShowProgress = TRUE
ZipOpts.Threads = 8  ! Left at 0, one thread is used
ZipOpts.Overwrite = CZ_ZIP_OVERWRITE_ASK

! Select files to add to the ZIP
IF MyZip.SelectFilesToZip(FileQ)
  ! Create the ZIP file (progress window displays automatically)
  IF MyZip.CreateZipFile(FileQ, ZipOpts) = 0
    MESSAGE('ZIP file created successfully')
  ELSE
    MESSAGE('Error: ' & MyZip.Errors.GetErrorMessage())
  END
END
```

### Creating a Password-Protected ZIP File

```clarion
MyZip ZipToolsClass
FileQ ZipQueueType
ZipOpts LIKE(ZipOptionsType)

! Set ZIP file name and password
ZipOpts.ZipName = 'C:\Output\ProtectedArchive.zip'
ZipOpts.Password = 'MySecretPassword'
ZipOpts.ShowProgress = TRUE
ZipOpts.Threads = 8  ! Left at 0, one thread is used
ZipOpts.Overwrite = CZ_ZIP_OVERWRITE_ASK

! Select files to add to the ZIP
IF MyZip.SelectFilesToZip(FileQ)
  ! Create the password-protected ZIP file (progress window displays automatically)
  IF MyZip.CreateZipFile(FileQ, ZipOpts) = 0
    MESSAGE('Password-protected ZIP file created successfully')
  ELSE
    MESSAGE('Error: ' & MyZip.Errors.GetErrorMessage())
  END
END
```

### Getting ZIP File Information

```clarion
MyZip ZipToolsClass
ZipFile STRING(260)
ContentsQ ZipQueueType
FileCount LONG
TotalSize REAL

! Set ZIP file name
ZipFile = 'C:\Input\Archive.zip'

! Get ZIP file information using the Reader reference
FileCount = MyZip.Reader.GetZipFileCount(ZipFile)
TotalSize = MyZip.Reader.GetZipTotalBytes(ZipFile)

IF FileCount > 0
  MESSAGE('ZIP file contains ' & FileCount & ' entries with a total size of ' & TotalSize & ' bytes')
  
  ! Get detailed contents
  IF MyZip.Reader.GetZipContents(ZipFile, ContentsQ)
    ! Process contents queue
    ! ...
  END
ELSE
  MESSAGE('Error reading ZIP file: ' & MyZip.Reader.Errors.GetErrorMessage())
END