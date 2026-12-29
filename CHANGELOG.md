# Changelog

All notable changes to the ZipTools project will be documented in this file.

## [Unreleased]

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

### Added
- `CZ_ZIP_OVERWRITE_APPEND` adds files to an existing ZIP. Before, it replaced the ZIP (#6). Adding a name that is already in the ZIP makes a second entry with that name. The existing ZIP is changed in place, so keep a copy if you cannot afford to lose it
- `ZipFileUtilitiesClass.AddSelectedFiles` and `AddZipFolder`, to fill the file queue without showing a dialog (#14, #17)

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