# Changelog

All notable changes to the ZipTools project will be documented in this file.

## [1.8.0] - 2026-12-30

### ⚠️ Breaking Changes ⚠️
- `ZipOptionsType` and `ZipOptionsWType` have a new field `Encryption` at the end, so they are longer. **Compile all programs and DLLs that use the library again, together** (#42)
- There is a new class file: add `ZipAesClass.inc` and `ZipAesClass.clw` to the folder with the other files of the library (#42)
- An entry with AES now needs the right password: a missing one gives -209 and a wrong one the new error `CZ_ZIP_ERR_PASSWORD` (-217). Before, every entry with AES gave an error (#42)
- An entry whose local header has the extra field for AES, but whose record in the list of files has not, is refused with error -103 (#42)
- A class derived from one of these classes may need another name for a member that is now in the class itself (#42):
  - `ZipWriterClass`: `FinishAes`, `FindAesField`, `Aes`, `IsFolder`, `CheckEncryption`, `AddAesFile`, `OpenAesEntry`, `CloseAesEntry`, `WriteAesPieces`. `ReadEnd`, `ReadAt` and `GetNumber` are no longer private
  - `ZipApiWrapper`: `CanUseAes`, `zipCloseFileInZipRaw64`, `unzGetLocalExtrafield`, `unzGetRecordPos`, `inflateInit2_`, `inflate`, `inflateEnd`

### Added
- Create ZIPs with AES-256: set `Encryption` in the options to `CZ_ZIP_ENCRYPT_AES256`. The default is still ZipCrypto. See [AES](docs/ZipToolsClass.md#aes) (#42)
- Extract, test and add to ZIPs with AES-128, AES-192 and AES-256, also from other ZIP programs. This needs no setting (#42)
- `ZipWriterClass.FinishAes`, for programs that call `AddFileToZip` or `WritePrecompressedToZip` themselves with AES (#42)

## [1.7.1] - 2026-12-30

### Fixed
- `CreateZipFile` could crash the program in `ClaRUN.dll` while it started its worker threads, also with one thread. This was rare. All earlier versions of the library have it; it was seen with Clarion 10 and 12 (#47)

## [1.7.0] - 2026-12-30

### ⚠️ Breaking Changes ⚠️
- Only in Clarion 12 versions with `USTRING`: the fields for file names in `ZipQueueType`, `ZipOptionsType`, `UnzipOptionsType` and the classes are larger, 781 bytes instead of 261. **Compile all programs and DLLs that use the library again, together.** The limits of `ZipToolsClass` stay the same, and code that uses these fields compiles unchanged. A queue record needs more memory. Other Clarion versions are not affected (#43)
- Also only there, a class derived from `ZipApiWrapper` may need another name for a member `Utf8Names` (#43)
- `zlibwapi.dll` and `zlib1.dll` are no longer taken from the current folder, for example "Start in" of a shortcut. If they are only there, every operation gives error -213. **Put both DLLs in the program's folder.** The Windows folders and `PATH` still work, but blank and relative parts of `PATH`, such as `.`, are skipped (#46)
- If one of these DLLs needs a DLL other than these two, such as `VCRUNTIME140.dll`, that one must be in the same folder, in the program's folder, in the Windows system folder or in a folder that the program added with `AddDllDirectory` or `SetDllDirectory`. It is no longer found if it is only somewhere else in `PATH`. Windows 7 without update KB2533623 still uses the old search for such DLLs (#46)

### Added
- `ZipToolsWClass`, for Clarion 12 versions with `USTRING`: the same as `ZipToolsClass`, for files, folders and ZIPs with any name that Windows allows, whatever the language setting of the PC. The types are `ZipQueueWType`, `ZipOptionsWType` and `UnzipOptionsWType`. It can be chosen in the template. On Windows 7 and 8.1 it needs the update with the Universal C Runtime. See [ZipToolsWClass](docs/ZipToolsWClass.md) (#43)

### Fixed
- In Clarion 12, a file name without its folder lost a non-breaking space at its end (#43)
- Security: if `zlibwapi.dll` or `zlib1.dll` was missing from the program's folder, a file with that name in the current folder could be loaded, even before the one in `PATH`. The current folder is never used now, also not for the DLLs that these two need. On Windows 7 without update KB2533623 this does not include `VCRUNTIME140.dll` (#46)
- A `zlibwapi.dll` or `zlib1.dll` that cannot be loaded no longer stops the search: the next folder is tried (#46)

## [1.6.0] - 2026-12-29

### ⚠️ Breaking Changes ⚠️
- The progress windows have a Cancel button when `ShowProgress` is TRUE, and Esc presses it. Zipping and extracting can therefore end with the new error `CZ_ZIP_ERR_CANCELLED` (-215). Set `ShowCancelButton` to FALSE for windows without the button (#39)
- Replacing an existing ZIP (`CZ_ZIP_OVERWRITE_SILENT`, or Yes to the question) writes the new one to a temporary file in the same folder, and swaps them at the end. This needs disk space for both. The old ZIP is kept if the new one cannot be written, closed or put in its place (-1007 or -1005), if an entry is incomplete (-1010), or if a worker thread did not run (-1001). Before, the old ZIP was lost. A file that cannot be opened still does not stop the replacement (#39)
- That is only done where it is possible. The old ZIP is written directly, as before, if a temporary file cannot be created in its folder, if another program has it open in a way that prevents replacing it, or if it is a link or has more than one hard link. This cannot be cancelled (#39)
- If the program closes while it extracts, the extraction stops and returns -215. Before, it returned 0 (#39)
- `ExtractZipFile` sets `ZipToolsClass.ErrorFile` to the file the error is about, or clears it. Before, it did not change it (#44)
- `ZipWriterClass.AddFileToZip` and `WritePrecompressedToZip` refuse a password of only spaces with error -209, as `CreateZipFile` does. Before, they stored the file without encryption (#44)
- `WritePrecompressedToZip` with `UseStoreMethod` gives error -209 if the two sizes differ (#44)
- A class derived from one of these classes may need another name for a member that is now in the class itself (#39):
  - `ZipToolsClass`: `Cancel`, `IsCancelled`, `CheckCancel`, `ShowCancelButton`, `CancelRequest`, `LastAsked`
  - `ZipReaderClass`: `Owner`, `MovedOldFile`, `CancelPressed`, `Stopping`, `CreateTempFile`, `MoveIntoPlace`
  - `ZipWriterClass`: `CancelFlag`, `EntryCut`, `WriteFailed`, `Stopping`, `WritePiece`, `FindDirectory`, `RemoveLastEntry`, `ReadEnd`, `ReadAt`, `WriteAt`, `GetNumber`, `PutNumber`
  - `ZipWorkerClass`: `CancelFlag`, `Ran`, `Stopped`, `CutFile`, `Stopping`
  - `ZipApiWrapper`: `SeekFile`, `TruncateFile`, `GetFileLinks`
- The same for these members (#40, #41):
  - `ZipToolsClass`: `TestZipFile`, `ExtractFiles`, `StartReading`, `EndReading`
  - `ZipReaderClass`: `TestZipFile`, `ExtractFiles`, `ErrorFile`, `ReadEntries`, `HasAllEntries`, `NameHash`, `IsChosenName`, `IsChosenPattern`, `MatchesPattern`, `UseSlashes`
  - `ZipWriterClass`: `CheckDirectory`, `RecordSize`
  - `ZipApiWrapper`: `NextChar`, `HasFileSize64`
- The same for `ZipWriterClass.IsBlankPassword`, and for `ListHandle` and `ListEntry` in `ZipApiWrapper` (#44)

### Added
- `ZipToolsClass.TestZipFile` checks every file in a ZIP without writing anything. It returns 0 if the ZIP is good; otherwise `ErrorFile` is the first damaged file. See [ZipToolsClass](docs/ZipToolsClass.md#testzipfile) (#40)
- `ZipToolsClass.ExtractFiles` extracts only the files that match a pattern, such as `'*.txt|docs/'`, or the records of a queue from `GetZipContents`. If one of them is not in the ZIP, the others are extracted and the error is the new `CZ_ZIP_ERR_NOT_FOUND` (-216). See [ZipToolsClass](docs/ZipToolsClass.md#extractfiles) (#41)
- Cancel a running `CreateZipFile` or `ExtractZipFile`: with the button, with `ZipToolsClass.Cancel` from any thread, or by overriding `ZipToolsClass.IsCancelled`. Nothing that is incomplete is left behind; if the clean-up itself fails, the error is -1010 or -1005 instead of -215. See [ZipToolsClass](docs/ZipToolsClass.md#cancelling) (#39)
- `ZipWriterClass.FindDirectory` and `RemoveLastEntry`, and `ZipApiWrapper.SeekFile`, `TruncateFile` and `GetFileLinks` (#39)

### Fixed
- `WritePrecompressedToZip` compressed its data a second time, so extracting gave the compressed data instead of the file. It now stores the data unchanged, with the size and CRC of the original file. `CreateZipFile` does not use this method (#44)
- Extracting, testing or listing a ZIP with exactly 65535 files gave error -103 at the end, although the ZIP was good (#44)
- If Windows renames an existing file while it is being replaced during extraction, and it cannot get its name back, the error is -1007 and `ErrorFile` is where it is now (#44)
- Extracting a file compares its whole size with what the ZIP says. Before, a wrong size was not noticed if it was wrong by exactly 4 GB or a multiple of it. A `zlibwapi.dll` without the function `unzGetCurrentFileInfo64` still works as before (#40)
- `CreateZipFile` could wait forever if the program closed at the moment the zip started (#39)
- An existing ZIP with the hidden attribute can be replaced (#39)

## [1.5.0] - 2026-12-29

### ⚠️ Breaking Changes ⚠️
- **Extracting now follows the `Overwrite` option.** Before, existing files were always replaced, whatever the option said (#7).
  - `UZ_OVERWRITE_ASK` (0) shows a message for each file that already exists: Yes, Yes to all, No or Cancel. **0 is the default, so a program that never sets `Overwrite` now shows this message.** Programs that run unattended must set `UZ_OVERWRITE_SILENT` to keep the old behaviour. No keeps the file and is not an error. Cancel stops the extraction and returns `CZ_ZIP_ERR_FILE_EXISTS2` (-210).
  - `UZ_OVERWRITE_FAIL` (1) keeps existing files, extracts the rest, and returns `CZ_ZIP_ERR_FILE_EXISTS` (-1002).
- A file that another program has open is only replaced if that program allows it to be deleted. Otherwise the old file stays and the error is -1007 (#8)
- Extraction stops with error -206 at an entry whose name is unsafe, such as `..\file.txt`, `C:\file.txt` or a device name, or whose full path is too long (260 characters or more). Files extracted before it stay on disk (#3)
- A blank `OutputFolder` is now an error (-209) instead of meaning the current folder (#3)
- A missing password returns -209 instead of -206. An entry with less data than the ZIP says is now an error (#8)
- `IncludeBaseFolder=TRUE`, the default when selecting a folder, now puts that folder's name in the ZIP entry names. It had no effect before (#17)
- `CreateZipFile` returns one error for each failed file (it was usually two), plus one for each worker that cannot start and one if closing the ZIP fails. Write errors return their own code instead of -1001 (#12, #16, #23)
- `CreateDirectoriesFromPath` treats its whole argument as a folder. Remove the file name before calling it (#5)
- `ZipApiWrapper.WaitForThread` takes a Windows handle, not a Clarion thread number, and has an optional timeout (#30)
- Removed the internal `ThreadDataGroup` from ZipToolsClass.inc (#11)
- `CreateZipFile` no longer sends the `CZ_ZIP_NOTIFY` notifications (#16)
- Trace messages are off by default. Set `CZ_TRACEON` to 1 in ZipEquates.inc to turn them on (#13)
- `GetZipContents` returns real Clarion values in `ZipFileDate` and `ZipFileTime`, or 0 if the stored value is invalid. Before, they were swapped and in DOS format, so remove any conversion your code does (#1)
- `GetZipContents` returns the CRC as 8 hexadecimal digits. Before, it was a decimal number that could be cut off (#19)
- `GetZipTotalSize` returns -1 with error -212 when the total is more than a `LONG` can hold (2 GB). Use the new `GetZipTotalBytes` for any size (#24)
- Listing a damaged ZIP is an error. Before, you could get part of the list with no error. Listing a ZIP that does not exist gives -1004 instead of -1 (#24)
- A missing or unusable zlib DLL no longer closes the program. Every call returns error -213 instead, and the next call tries again (#25)
- A file name that cannot be used on this PC gives error -214. When extracting, this stops at that entry; files extracted before it stay on disk (#2)
- When two files would get the same name in the ZIP, the first is stored and the other gives error -1008. Upper and lower case count as the same, also for accented letters (#18)
- `.` and `..` parts in a path are resolved before the file gets its name in the ZIP. `AddZipFolder` returns the resolved path in `FolderPath` (#18)
- The date in the ZIP comes from the file itself. The date in the queue is only used if that cannot be read (#34)
- A password of only spaces is refused with error -209. Before, it made a ZIP without encryption. In a ZIP with a password, empty files are now stored without encryption, because they have no data (#22)
- A failed write gives -1010 instead of -1007 (#10)
- When the PC's Windows language setting is Japanese, Chinese, Korean or UTF-8, an entry whose name is not valid text there is refused with error -206. Windows would write it under another name (#35)
- `ZipStringUtilsClass.ReplaceAt` and `ReplaceAll` no longer ignore spaces at the end of the text to find and of the replacement, so use `CLIP` on padded variables. Before, a replacement that ended in a space cut off the end of the result (#37)
- `ReplaceAll` does not search the inserted text again: replacing `\\` with `\` turns four backslashes into two (#37)

### Added
- Files of 4 GB and more, and ZIP files of more than 4 GB. With a zlibwapi.dll that is too old for this, such a file gives error -1009 (#9)
- `ZipFileUtilitiesClass` and your own code can set a `BaseFolder` for each queue record, so one ZIP can hold files from several folders. It goes before `ZipToolsClass.BaseFolder`, and is ignored if the file is not in it (#18)
- `ZipToolsClass.ErrorFile` is the name of the file that the error code is about (#10)
- `ZipReaderClass.GetZipTotalBytes` (#24)
- `CZ_ZIP_OVERWRITE_APPEND` adds files to an existing ZIP. Before, it replaced the ZIP (#6). Adding a name that is already in the ZIP makes a second entry with that name. The existing ZIP is changed in place, so keep a copy if you cannot afford to lose it
- `ZipFileUtilitiesClass.AddSelectedFiles` and `AddZipFolder`, to fill the file queue without showing a dialog (#14, #17)
- More threads now make zipping faster. Files of up to 4 MB are compressed at the same time instead of one by one: 30 files of 1 to 4 MB took about a quarter of the time with 8 threads as with one. Larger files are still compressed one at a time. 8 threads use about 35 MB more memory than before (#38)
- `GetErrorMessage` can be called without an error code: it then returns the text of the last error (#37)
- `ZipApiWrapper` methods for names on any Windows language setting: `UpperCase`, `IsMultiByte`, `IsCharStart`, `FindText`, `LastBackslash` and `EndsInBackslash` (#35, #36)

### Fixed
- Random access violation when zipping with several threads (#4)
- Two `CreateZipFile` calls at the same time could crash each other (#11)
- `CreateZipFile` could wait forever when a worker did not start (#16)
- `CreateZipFile` reported success when closing the ZIP failed (#12)
- `BaseFolder` works with or without a trailing backslash. Without one, entry names started with a slash. Upper and lower case no longer matter: before, a file whose path differed only in case lost its folder (#11)
- Unsafe entry names could write files outside the output folder (#3)
- A wrong password or damaged entry destroyed the existing file. Files are now replaced only after the entry has been read completely (#8)
- Files in folders with a dot in the name were not extracted (#5)
- Network (UNC) paths and short relative output paths did not work (#15, #28)
- Extracted files keep their original date and time (#27)
- Selecting several files lost their folder (#14)
- Passwords were written to the debug output (#13)
- File and ZIP handles were left open after some errors (#29)
- InstallZipTools.bat works with spaces and special characters in paths and from any current folder, and reports failed copies. Put quotes around a path with spaces (#26)
- Template: removed two options that did nothing and a missing image (#31)
- Test program: keeps the options you choose and shows extraction errors (#33)
- File names with accents and other non-English letters are stored as UTF-8, so other programs read them correctly, and names from other programs are read correctly. Names are limited to the letters of the PC's Windows language setting. ZIP files made by earlier versions keep their right names only on a PC with the same setting (#2)
- Files over 4 GB were cut short without an error (#9)
- Large files were read into memory whole. Files over 4 MB are now read in pieces, so memory use stays low (#10)
- `ZipOptions.Comment` was ignored (#21)
- The rules for storing files and for the compression level were never applied (#20)
- Empty folders were left out of the ZIP (#22)
- Files changed in the other half of the year were stored one hour off because of summer time (#34)
- Folders were not marked as folders in `GetZipContents` (#19)
- Folder and file names with Japanese, Chinese or Korean characters could be cut in the middle of a character (#35)
- Two entries whose names differ only in the case of an accented letter, such as `é.txt` and `É.txt`, are the same file when extracting, as they are for Windows (#36)
- Several error codes had no text (#37)

### Known limits
- If writing a file to the ZIP fails, or reading a file over 4 MB fails halfway, `CreateZipFile` returns -1010 and an incomplete entry for that file stays in the ZIP, because zlib cannot remove it. Extracting a file of up to 4 MB then stops there with an error. A file over 4 MB can be extracted as a shorter file without an error, so do not use a ZIP after -1010
- Password-protected ZIP files use the old ZIP encryption, which is weak. AES is not supported

## [1.4.0] - 2025-10-03

### Added
- New bugs.md file for tracking bug reports and fixes
- Added CZ_NULL constant to replace literal zeros for better code clarity
- Added CZ_TRACEON equate in ZipEquates.inc to centralize debug control

### Changed
- Enhanced DLL loading mechanism for better compatibility with third-party tools
- Improved InstallZipTools.bat with interactive prompts before overwriting existing zlib DLLs
- Removed dependency on static library files (zlib1.lib and zlibwapi.lib) in favor of dynamic loading
- Standardized debug handling via CZ_TRACEON instead of hardcoded czDebugOn flags
- Improved code organization in ZipFileUtilitiesClass with better variable grouping

### Fixed
- Fixed bug with file metadata not being included when zipping single files
- Fixed bug in ZipStringUtilsClass.GetFileExtension function
- Enhanced path handling logic in ZipFileUtilitiesClass.CreateDirectoriesFromPath
- Improved error handling in installation script

## [1.3.0] - 2025-09-24

### Changed
- Added ,VIRTUAL to key methods across the codebase to improve extensibility:
  - ZipToolsClass: SelectFilesToZip, SelectFolderToZip, ExtractZipFile, CreateZipFile
  - ZipErrorClass: SetError, GetErrorMessage
  - ZipFileUtilitiesClass: CreateDirectoriesFromPath, SelectFiles, SelectZipFolder, SelectFolder, SelectFile
  - ZipReaderClass: ExtractZipFile, GetZipContents
  - ZipWriterClass: CompressFileToBuffer, ReadFileToBuffer, WritePrecompressedToZip
  - ZipWorkerClass: InitThreadData, BuildQueue
  
  ### Added
  - GitHub contribution templates:
    - Bug report issue template
    - Feature request issue template
    - Pull request template
  - Comprehensive CONTRIBUTING.md guide with:
    - Repository setup instructions
    - Clarion environment setup
    - Coding standards and conventions
    - Testing procedures
    - Contribution workflow
  
  ### Improved
- Enhanced inheritance support by marking key extension points as virtual
- Better support for derived classes to customize behavior without rewriting entire classes

## [1.2.0] - 2025-09-24

### ⚠️ Breaking Changes ⚠️
- Renamed `CZipClass` → `ZipToolsClass` for better naming consistency with library
- Renamed `ZipQ` → `ZipQueueType` for better type clarity
- Renamed `ZipOptions` → `ZipOptionsType` for consistency
- Renamed `UnzipOptions` → `UnzipOptionsType` for consistency
- Renamed `UnzipFileInfo` → `UnzipFileInfoType` for consistency
- Renamed `FileUtilitiesClass` → `ZipFileUtilitiesClass` for better naming consistency

### Added
- Enhanced InstallZipTools.bat script to automatically remove obsolete files from previous versions

## [1.1.0] - 2025-09-24

### Added
- Dynamic loading of zlib and zlibwapi DLLs at runtime
- Clarion template (ZipTools.tpl) for easy integration
- InstallZipTools.bat script for copying files to Clarion directories
- Developer resource details to zlibwapi.dll

### Changed
- Updated documentation to reflect new features
- Improved DLL loading mechanism for better compatibility

### Fixed
- Potential DLL conflicts with other libraries

## [1.0.0] - 2025-09-23

### Added
- Initial release of CZipClass
- Multi-threaded ZIP file creation and extraction
- Adaptive compression strategies
- Password protection support
- Progress reporting
- Comprehensive error handling
- Memory management optimizations