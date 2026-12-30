[![Build Status](https://img.shields.io/badge/status-stable-brightgreen)]()
[![Last Commit](https://img.shields.io/github/last-commit/msarson/ZipTools-for-Clarion)](https://github.com/msarson/ZipTools-for-Clarion/commits/master)
[![Issues](https://img.shields.io/github/issues/msarson/ZipTools-for-Clarion)](https://github.com/msarson/ZipTools-for-Clarion/issues)
[![Stars](https://img.shields.io/github/stars/msarson/ZipTools-for-Clarion?style=social)](https://github.com/msarson/ZipTools-for-Clarion/stargazers)
# ZipTools-for-Clarion Optimized ZIP Library🗜️

Modern ZIP/UNZIP for Clarion: multi-threaded ZIP creation, password support, progress reporting.

A high-performance ZIP library for Clarion applications that provides simple interfaces for creating, manipulating, and extracting ZIP files.

> **Important:** The ZipTools template requires cape01.tpw and cape02.tpw files to be installed. These are available with any Capesoft product - their free GUTS or REFLECTION addons include these files. See the [Installation and Usage](#installation-and-usage) section for details.

## ⚠️ Breaking Changes in Version 1.8.0 ⚠️

These are the changes most likely to affect your program. The [CHANGELOG](CHANGELOG.md) has the full list.

- There are two new library files, `ZipAesClass.inc` and `ZipAesClass.clw`. Put them in the folder with the other library files
- `ZipOptionsType` and `ZipOptionsWType` are longer. Compile all your programs and DLLs that use the library again, together
- Files encrypted with AES can now be extracted, so a missing password gives error -209, and a wrong one the new error `CZ_ZIP_ERR_PASSWORD` (-217)

## Breaking Changes in Version 1.7.0

If you are updating from a version before 1.7.0, you also need these changes:

- **Put `zlibwapi.dll` and `zlib1.dll` in your program's folder.** They are no longer loaded from the current folder, such as "Start in" of a shortcut. If they are only there, every operation gives error -213
- In Clarion 12 versions with `USTRING`, the fields for file names are larger. Compile all your programs and DLLs that use the library again, together

## Breaking Changes in Version 1.6.0

If you are updating from a version before 1.6.0, you also need these changes:

- The progress windows have a Cancel button, so zipping and extracting can end with the new error `CZ_ZIP_ERR_CANCELLED` (-215). Set `ShowCancelButton` to FALSE to leave the button out
- Replacing an existing ZIP needs disk space for both the old and the new one, because the old one is kept until the new one is ready
- A class derived from one of the library's classes may need another name for a member that the library now has too

## Breaking Changes in Version 1.5.0

If you are updating from a version before 1.5.0, you also need these changes:

- **Extracting follows the `Overwrite` option.** Before, existing files were always replaced. The default is now to ask, so a program that runs unattended must set `UZ_OVERWRITE_SILENT`, or it will wait for an answer
- Extraction stops with an error at an entry with an unsafe name, such as `..\file.txt`, and a blank `OutputFolder` is an error
- `IncludeBaseFolder=TRUE`, the default when selecting a folder, now puts that folder's name in the ZIP
- When two files would get the same name in the ZIP, only the first is stored and the other gives an error
- `GetZipContents` returns real Clarion dates and times, so remove any conversion your code does
- Several error codes changed. Check any code that tests for a specific number

## Breaking Changes in Version 1.2.0

If you are updating from a version before 1.2.0, you also need these changes:

- The main class has been renamed from `CZipClass` to `ZipToolsClass` for better naming consistency
- Several type names have been updated for clarity and consistency (see [CHANGELOG](CHANGELOG.md) for details)

### Updating Your Code

1. **If using the template:**
   - Run the updated `InstallZipTools.bat` script which will automatically remove obsolete files
   - Open your application in the Clarion IDE
   - Go to Application > Global Properties
   - Select the "Extensions" tab
   - Open the "Activate ZipTools" extension
   - Go to the "Classes" tab and click "Refresh"

2. **If using the local extension:**
   - Open the extension dialog in your procedure
   - If you see the Class Name is set to "CZipClass", change it to "ZipToolsClass"

3. **If using hand-coded projects:**
   - Update your include statements from `include('CZipClass.Inc'),Once` to `include('ZipToolsClass.Inc'),Once`
   - Update any variable declarations from `CZipClass` to `ZipToolsClass`

For a detailed list of changes and version history, see the [CHANGELOG](CHANGELOG.md).

## Quick Start

### Basic Zipping

```clarion
MyZip ZipToolsClass
FileQ ZipQueueType
ZipOpts LIKE(ZipOptionsType)

! Add files to queue using file selection dialog
IF MyZip.SelectFilesToZip(FileQ)
  ! Configure ZIP options
  ZipOpts.ZipName = 'C:\Output\MyArchive.zip'
  ZipOpts.ShowProgress = TRUE
  ZipOpts.Threads = 8
  ZipOpts.Overwrite = CZ_ZIP_OVERWRITE_ASK
  
  ! Create ZIP file (progress window displays automatically)
  IF MyZip.CreateZipFile(FileQ, ZipOpts) = 0
    MESSAGE('ZIP file created successfully')
  ELSE
    MESSAGE('Error: ' & MyZip.Errors.GetErrorMessage())
  END
END
```

### Zipping a Folder

```clarion
MyZip ZipToolsClass
FileQ ZipQueueType
ZipOpts LIKE(ZipOptionsType)

! Add folder contents to queue using folder selection dialog
! Second parameter (false) means don't include the base folder itself, just its contents
IF MyZip.SelectFolderToZip(FileQ, FALSE)
  ! Configure ZIP options
  ZipOpts.ZipName = 'C:\Output\FolderContents.zip'
  ZipOpts.ShowProgress = TRUE
  ZipOpts.Threads = 8
  ZipOpts.Overwrite = CZ_ZIP_OVERWRITE_ASK
  
  ! Create ZIP file (progress window displays automatically)
  IF MyZip.CreateZipFile(FileQ, ZipOpts) = 0
    MESSAGE('Folder contents zipped successfully')
  ELSE
    MESSAGE('Error: ' & MyZip.Errors.GetErrorMessage())
  END
END
```

### Zipping a Folder Including Base Directory

```clarion
MyZip ZipToolsClass
FileQ ZipQueueType
ZipOpts LIKE(ZipOptionsType)

! Add folder and all its contents to queue using folder selection dialog
! Default or TRUE for second parameter includes the base folder in the zip
IF MyZip.SelectFolderToZip(FileQ, TRUE)
  ! Configure ZIP options
  ZipOpts.ZipName = 'C:\Output\FolderWithContents.zip'
  ZipOpts.ShowProgress = TRUE
  ZipOpts.Threads = 8
  ZipOpts.Overwrite = CZ_ZIP_OVERWRITE_ASK
  
  ! Create ZIP file (progress window displays automatically)
  IF MyZip.CreateZipFile(FileQ, ZipOpts) = 0
    MESSAGE('Folder with contents zipped successfully')
  ELSE
    MESSAGE('Error: ' & MyZip.Errors.GetErrorMessage())
  END
END
```

### Basic Unzipping

```clarion
MyZip ZipToolsClass
UnzipOpts LIKE(UnzipOptionsType)

! Configure unzip options
UnzipOpts.ZipName = 'C:\Input\Archive.zip'
UnzipOpts.OutputFolder = 'C:\Output\ExtractedFiles'
UnzipOpts.ShowProgress = TRUE
UnzipOpts.Overwrite = UZ_OVERWRITE_SILENT

! Extract ZIP file (progress window displays automatically)
IF MyZip.ExtractZipFile(UnzipOpts) = 0
  MESSAGE('ZIP file extracted successfully')
ELSE
  MESSAGE('Error: ' & MyZip.Errors.GetErrorMessage())
END
```

### Extracting Only Some Files

```clarion
! Every .txt file, and everything in the folder docs
Result = MyZip.ExtractFiles(UnzipOpts, '*.txt|docs/')

! The records of a queue that GetZipContents filled
Result = MyZip.ExtractFiles(UnzipOpts, ContentsQ)
```

If a pattern matches nothing, or a record is not in the ZIP, the other files are extracted and the error is `CZ_ZIP_ERR_NOT_FOUND` (-216). See [ExtractFiles](docs/ZipToolsClass.md#extractfiles).

### Testing a ZIP

```clarion
! Reads and checks every file, and writes nothing
IF MyZip.TestZipFile(UnzipOpts) <> 0
  MESSAGE('Damaged: ' & MyZip.ErrorFile & '|' & MyZip.GetErrorMessage())
END
```

See [TestZipFile](docs/ZipToolsClass.md#testzipfile).

## Options Structures

The library uses two main options structures to control ZIP operations:

### Key Features

- **Multi-threaded compression** for improved performance
- **Password protection** with AES-256, or with ZipCrypto for programs that cannot read AES
- **Progress reporting** with customizable UI
- **Extracting only the files you choose**, with a pattern or a queue
- **Testing a ZIP** without extracting it
- **Cancelling** with a button, from another thread or from your own code
- **Adaptive compression** that optimizes based on file type
- **Dynamic string handling** with the ZipStringUtilsClass for efficient path operations

### ZipOptionsType

Used for creating ZIP files with `CreateZipFile`:

```clarion
ZipOpts LIKE(ZipOptionsType)
ZipOpts.ZipName = 'C:\Output\MyArchive.zip'  ! Name of the ZIP file to create
ZipOpts.Threads = 8                          ! Number of worker threads, 1-8 (left at 0: 1)
ZipOpts.Password = 'SecretPassword'          ! Optional password for encryption
ZipOpts.Encryption = CZ_ZIP_ENCRYPT_AES256   ! With a password: AES-256 (left at 0: ZipCrypto)
ZipOpts.Overwrite = CZ_ZIP_OVERWRITE_ASK     ! Overwrite behavior
ZipOpts.ShowProgress = TRUE                  ! Whether to show progress window
ZipOpts.Comment = 'Archive created by ZipToolsClass'  ! Optional ZIP comment
```

If `Comment` is blank, `MyZip.Comment` is used. When appending with both blank, the comment already in the ZIP is kept.

`CreateZipFile` returns 0 on success, otherwise the number of errors. `MyZip.Errors.GetErrorMessage()` gives the error and `MyZip.ErrorFile` the file it is about.

**Overwrite Options:**
- `CZ_ZIP_OVERWRITE_ASK` (0): Ask user before overwriting
- `CZ_ZIP_OVERWRITE_FAIL` (1): Fail if file exists
- `CZ_ZIP_OVERWRITE_SILENT` (2): Overwrite silently
- `CZ_ZIP_OVERWRITE_APPEND` (3): Append to existing zip

**Note on Compression:**
The library uses an adaptive compression strategy that automatically selects the optimal compression method and level based on file type and size:

1. If file extension is one of the already-compressed formats (PNG, JPG, JPEG, GIF, ZIP, RAR, MP3, MP4, PACK, JAR, APK, AAC, WEBP, PDF, DOCX, XLSX, PPTX, OGG, 7Z, BZ2, GZ, TGZ, EPUB, MOBI) → use STORE method (no compression)
2. If file is under 1024 bytes → use STORE method
3. If file extension is TXT, XML, HTML, CSS, JS, CSV, LOG → use level 9 (maximum compression)
4. If file is over 50 MB (52,428,800 bytes) and extension is EXE, DLL, BIN → use level 1 (fastest)
5. Otherwise → use level 6 (balanced default)

### Cancelling

The progress window has a Cancel button, and Esc presses it. Set `MyZip.ShowCancelButton = FALSE` to leave it out. You can also call `MyZip.Cancel()` from another thread, or override `MyZip.IsCancelled`; both work without a progress window.

`MyZip.GetErrorCode()` is then `CZ_ZIP_ERR_CANCELLED` (-215). A new ZIP is deleted, a ZIP that was being replaced stays as it was, and a ZIP that was added to keeps only complete files. When extracting, files that are already extracted stay. See [ZipToolsClass](docs/ZipToolsClass.md#cancelling).

Replacing an existing ZIP needs disk space for the old and the new one together.

### Files and Names

- Each file keeps the date and time it has on disk. Folders, including empty ones, get their own entry.
- A queue record's `BaseFolder` is stripped from its file name, and wins over `MyZip.BaseFolder`.
- If two files would get the same name in the ZIP, the first is stored and the others are left out (error -1008).
- Files over 4 MB are read in pieces. Files over 4 GB are stored using Zip64.
- Names are stored as UTF-8. This works in every Clarion version and needs no Clarion Unicode support. On the PC, a name is limited to the characters of the Windows language setting (error -214 otherwise). In Clarion 12 versions with `USTRING`, `ZipToolsWClass` has no such limit.
- ZIPs made by earlier versions of this library keep their names correct only on a PC with the same language setting.

### File Names in Unicode

In Clarion 12 versions with `USTRING`, use `ZipToolsWClass` for files, folders and ZIPs with any name that Windows allows, such as Greek and Japanese names together:

```clarion
  INCLUDE('ZipToolsWClass.inc'),ONCE

MyZip ZipToolsWClass
FileQ QUEUE(ZipQueueWType)
      END
ZipOpts LIKE(ZipOptionsWType)

IF MyZip.SelectFilesToZip(FileQ)
  ZipOpts.ZipName = U'C:\Output\<937>.zip'      ! 937 = the Greek capital omega
  IF MyZip.CreateZipFile(FileQ, ZipOpts) <> 0
    MESSAGE('Error: ' & MyZip.GetErrorMessage() & '|' & MyZip.ErrorFileW)
  END
END
```

`ZipToolsClass` works as before in every Clarion version. See [ZipToolsWClass](docs/ZipToolsWClass.md).

### Passwords

By default a password encrypts with ZipCrypto. Almost every ZIP program can read that, but it is weak protection. Do not rely on it for sensitive data.

Set `ZipOpts.Encryption = CZ_ZIP_ENCRYPT_AES256` to encrypt with AES-256. The program that opens the ZIP must support AES too. We do not expect that Windows Explorer can open these ZIPs; this was not tested. File names, sizes and dates are never encrypted. Extracting recognizes AES by itself. See [AES](docs/ZipToolsClass.md#aes).

### UnzipOptionsType

Used for `ExtractZipFile`, `ExtractFiles` and `TestZipFile`:

```clarion
UnzipOpts LIKE(UnzipOptionsType)
UnzipOpts.ZipName = 'C:\Input\Archive.zip'     ! Name of the ZIP file to extract
UnzipOpts.OutputFolder = 'C:\Output\Files'     ! Folder to extract files to
UnzipOpts.Threads = 1                          ! Not used: extraction uses one thread
UnzipOpts.Password = 'SecretPassword'          ! Optional password for encrypted ZIPs
UnzipOpts.Overwrite = UZ_OVERWRITE_SILENT      ! Overwrite behavior
UnzipOpts.ShowProgress = TRUE                  ! Whether to show progress window
```

**Overwrite Options:**
- `UZ_OVERWRITE_ASK` (0): Prompt user if file exists (Yes, Yes to all, No, Cancel). This is the default if you do not set `Overwrite`
- `UZ_OVERWRITE_FAIL` (1): Keep existing files, extract the rest and return -1002
- `UZ_OVERWRITE_SILENT` (2): Overwrite existing files without asking

> **Changed in 1.5.0:** earlier versions ignored this option and always overwrote. Programs that run unattended must now set `UZ_OVERWRITE_SILENT`, or they will wait for an answer.

### Listing a ZIP

`MyZip.Reader` has `GetZipContents`, `GetZipFileCount`, `GetZipTotalSize` and `GetZipTotalBytes`. `GetZipTotalBytes` returns a REAL and works for any size; `GetZipTotalSize` returns a LONG and gives -1 with error -212 for 2 GB or more. See [ZipReaderClass](docs/ZipReaderClass.md).

## Detailed Documentation

- [ZipToolsClass](docs/ZipToolsClass.md) - Main class for ZIP operations
- [ZipToolsWClass](docs/ZipToolsWClass.md) - The same with file names in Unicode, for Clarion 12 with `USTRING`
- [ZipWorkerClass](docs/ZipWorkerClass.md) - Handles threading and worker operations
- [ZipWriterClass](docs/ZipWriterClass.md) - Manages ZIP file creation
- [ZipReaderClass](docs/ZipReaderClass.md) - Manages ZIP file extraction
- [ZipApiWrapper](docs/ZipApiWrapper.md) - Low-level wrapper for zLib functions
- [ZipErrorClass](docs/ZipErrorClass.md) - Error handling functionality
- [ZipFileUtilitiesClass](docs/ZipFileUtilitiesClass.md) - File system utilities
- [ZipStringUtilsClass](docs/ZipStringUtilsClass.md) - Dynamic string handling and path manipulation utilities

## Dependencies

This repository includes the required zLib DLL files:
- `zlib1.dll` - Standard zLib library
- `zlibwapi.dll` - Windows API version of zLib

**Ship both DLLs with your application.** The `zlibwapi.dll` in this repository does not contain the core zLib functions and needs `zlib1.dll`.

The library loads these DLLs at runtime, from the program's folder first, then from the Windows folders and the folders in `PATH`. It never takes them from the current folder, such as "Start in" of a shortcut, unless that is one of these folders. See [LoadLibs](docs/ZipApiWrapper.md#loadlibs) for the full order. The core zLib functions are taken from zlib1.dll if it is there, otherwise from zlibwapi.dll. `zlib1.dll` is optional only with a `zlibwapi.dll` that contains the core functions, such as the one that comes with other Clarion tools. If a DLL is missing, the program keeps running and the operation fails with error -213.

## Installation and Usage

### Using the Clarion Template

The repository now includes a Clarion template (`ZipTools.tpl`) that makes it easy to integrate the ZIP functionality into your Clarion applications:

1. Run the `InstallZipTools.bat` script with the path to your Clarion root folder:
   ```
   InstallZipTools.bat "C:\Clarion\Clarion11.1"
   ```
   This will copy all necessary files to the appropriate Clarion directories.

2. Register the `ZipTools.tpl` template in your Clarion IDE:
   - Open the Clarion IDE
   - Go to Tools > Template Registry
   - Click "Register"
   - Navigate to your Clarion template directory (e.g., `C:\Clarion\Clarion11.1\Accessory\Template\win`)
   - Select `ZipTools.tpl` and click "Open"

3. Add the ZipTools template to your application:
   - Open your application
   - Go to Application > Global Properties
   - Select the "Extensions" tab
   - Add "Activate ZipTools" extension

**Note:** The ZipTools template requires at least one Capesoft product that contains cape01.tpw and cape02.tpw to be installed in order to be able to register. If you don't have them, you can get them from [Capesoft](https://capesoft.com/clarion) - their GUTS or REFLECTION addons are free and contain these.

### Manual Project Configuration

To use ZipToolsClass in your Clarion application without the template, you must define the following in your project file:

```clarion
_ZIPLinkMode_=>1
_ZIPDllMode_=>0
```

- Set `_ZIPLinkMode_=>1` if the class should be linked into your project
- Set `_ZIPDllMode_=>1` if the object is exported from another DLL

### Using ZipToolsClass in a Hand-Coded Project

To add ZipToolsClass to a hand-coded project (with no APP and hence no Global Extension template), do the following:

1. Add this include statement to your main module:
   ```clarion
   include('ZipToolsClass.Inc'),Once
   ```

2. Add the `_ZIPLinkMode_` and `_ZIPDllMode_` project defines to your project as described above.

### Important Note About DLL Versions

This library contains an updated version of zlib1.dll and zlibwapi.dll. Some third-party tools (like StringTheory from CapeSoft) contain an earlier version of these DLLs in the clarion\accessories\bin directory. If you are adding this library to your application, be aware that the shipping DLLs may be overwritten by the older version when deploying your application.

The library also loads the older versions, so no static library files (zlib1.lib and zlibwapi.lib) are needed. However, **extracting ZIPs with a ZipCrypto password does not work with the older (2010) `zlibwapi.dll`**; creating them does. AES works in both directions.

### Testing

The repository includes a ZipClassTesting solution that can be used for testing the functionality of the library.

### Third-Party Tool Compatibility

**Capesoft StringTheory**: Some third-party tools, specifically Capesoft StringTheory, ship with zLib version 1.2.8. ZipTools can use these DLLs, with these limits:

- Extracting ZIPs with a ZipCrypto password does not work with the older (2010) `zlibwapi.dll`. AES does work
- Storing files of 4 GB or more may need a newer `zlibwapi.dll` (error -1009)
- Performance improvements and bug fixes of newer versions won't be present

## zlib Library Attribution

This project uses the [zlib](https://zlib.net/) compression library (zlibwapi.dll).

zlib is Copyright (C) 1995-2024 Jean-loup Gailly and Mark Adler.

zlib is distributed under the zlib License:

> This software is provided 'as-is', without any express or implied warranty. In no event will the authors be held liable for any damages arising from the use of this software.
>
> Permission is granted to anyone to use this software for any purpose, including commercial applications, and to alter it and redistribute it freely, subject to the following restrictions:
>
> 1. The origin of this software must not be misrepresented; you must not claim that you wrote the original software. If you use this software in a product, an acknowledgment in the product documentation would be appreciated but is not required.
> 2. Altered source versions must be plainly marked as such, and must not be misrepresented as being the original software.
> 3. This notice may not be removed or altered from any source distribution.

## Attribution

This project was inspired by work originally shared by Marcelo_Sanseau in the ClarionHub thread "Zip / Unzip options within an APP?" (posted 27-Nov-2023):

https://clarionhub.com/t/zip-unzip-options-within-an-app/6805

While Marcelo's ClarionZipClass provided the initial inspiration, this library is actually a complete rewrite from the ground up rather than a modification of the original code.

The current implementation features a different architecture with:
- Multi-threaded processing
- Adaptive compression strategies
- Comprehensive error handling
- Password protection support
- Progress reporting
- Extraction capabilities
- Improved memory management

If you're familiar with Marcelo's original work, you'll find this implementation takes a significantly different approach while addressing the same fundamental need for ZIP functionality in Clarion applications.

### Capesoft

The ZipTools template uses cape01.tpw and cape02.tpw from Capesoft. I would like to thank Capesoft for their excellent Clarion tools and templates that have made this integration possible. Their GUTS or REFLECTION addons, which include these template files, are available for free from [Capesoft](https://capesoft.com/clarion).

## License

This project is licensed under the MIT License - see the [LICENSE](LICENSE) file for details.
