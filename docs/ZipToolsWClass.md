# ZipToolsWClass Documentation

`ZipToolsWClass` is [ZipToolsClass](ZipToolsClass.md) for file names in Unicode. Files, folders and ZIPs can have any name that Windows allows, such as Greek and Japanese names together, whatever the language setting of the PC.

It is only there in Clarion 12 versions with the `USTRING` type. In other versions `ZipToolsWClass.inc` can be included, but declares nothing. `ZipToolsClass` works in every version.

## Using It

```clarion
  INCLUDE('ZipToolsWClass.inc'),ONCE

MyZip     ZipToolsWClass
FileQ     QUEUE(ZipQueueWType)
          END
ZipOpts   LIKE(ZipOptionsWType)
UnzipOpts LIKE(UnzipOptionsWType)

  CODE
  MyZip.AddZipFolder(U'C:\Data\<937>', FileQ)          ! 937 = the Greek capital omega
  ZipOpts.ZipName   = U'C:\Output\<937>.zip'
  ZipOpts.Threads   = 8
  ZipOpts.Overwrite = CZ_ZIP_OVERWRITE_SILENT
  IF MyZip.CreateZipFile(FileQ, ZipOpts) <> 0
    MESSAGE(MyZip.GetErrorMessage() & '|' & MyZip.ErrorFileW)
  END

  UnzipOpts.ZipName      = ZipOpts.ZipName
  UnzipOpts.OutputFolder = U'C:\Output\<937>'
  UnzipOpts.Overwrite    = UZ_OVERWRITE_SILENT
  IF MyZip.ExtractZipFile(UnzipOpts) <> 0
    MESSAGE(MyZip.GetErrorMessage() & '|' & MyZip.ErrorFileW)
  END
```

To write such a name in your source, use `U'...'` with the number of the character between `<` and `>`, or save the source file as UTF-8 with a BOM.

**With the template:** choose `ZipToolsWClass` as the class name in the local extension. The template lists it in every Clarion version, but it only compiles in one with `USTRING`.

**In a program with several DLLs:** `ZipToolsClass` can be in another DLL, exported as before. `ZipToolsWClass` is not exported: every program or DLL that uses it gets its own copy.

## Types

| Type | The same as | Fields in Unicode |
| --- | --- | --- |
| `ZipQueueWType` | `ZipQueueType` | `ZipFileName`, `BaseFolder` |
| `ZipOptionsWType` | `ZipOptionsType` | `ZipName` |
| `UnzipOptionsWType` | `UnzipOptionsType` | `ZipName`, `OutputFolder` |

`Password` and `Comment` are not in Unicode. `Encryption` works as in `ZipToolsClass`: see [AES](ZipToolsClass.md#aes).

## Properties

- `ErrorFileW`: The file the error code is about, blank if none. `ErrorFile` has the same name in the Windows code page, where characters can be missing
- `BaseFolderW`: Base folder for queue records that have none. Use it instead of `BaseFolder`
- `OptionsW`, `UnzipOptionsW`: The options of the last call. `Reset` sets the same defaults as in `ZipToolsClass`

`Comment`, `ShowCancelButton`, `Cancel`, `IsCancelled`, `GetErrorCode` and `GetErrorMessage` are those of `ZipToolsClass`.

## Methods

These work as in [ZipToolsClass](ZipToolsClass.md):

```clarion
SelectFilesToZip(*ZipQueueWType FileQueue),BOOL
SelectFolderToZip(*ZipQueueWType FileQueue, BYTE IncludeBaseFolder=TRUE),BOOL
CreateZipFile(*ZipQueueWType FileQueue, *ZipOptionsWType Options),LONG
ExtractZipFile(*UnzipOptionsWType Options),LONG
ExtractFiles(*UnzipOptionsWType Options, USTRING Pattern),LONG
ExtractFiles(*UnzipOptionsWType Options, *ZipQueueWType Files),LONG
TestZipFile(*UnzipOptionsWType Options),LONG
Reset()
```

These work as in [ZipReaderClass](ZipReaderClass.md). Call them on `ZipToolsWClass` itself, not on `MyZip.Reader`. An error is in `MyZip.GetErrorCode()`:

```clarion
GetZipContents(USTRING ZipFileName, *ZipQueueWType ContentsQueue),BOOL
GetZipFileCount(USTRING ZipFileName),LONG
GetZipTotalBytes(USTRING ZipFileName),REAL
```

These work as in [ZipFileUtilitiesClass](ZipFileUtilitiesClass.md):

```clarion
AddZipFolder(USTRING FolderPath, *ZipQueueWType FileQueue, BYTE IncludeBaseFolder=TRUE)   ! Sets BaseFolderW
AddSelectedFiles(*USTRING Found, *ZipQueueWType FileQueue)                                ! The result of a FILEDIALOG
SelectFolder(USTRING Title, USTRING FileTypeSelection),USTRING
SelectFile(USTRING Title, USTRING FileTypeSelection),USTRING
```

The methods of `ZipToolsClass`, with its own types, also work on the same object.

## Names

- A name can have accents as part of the letter, or as characters of their own that follow it. The ZIP gets the first form. Two files whose names differ only in this get the same name in the ZIP: the first is stored, and the other gives error -1008. When extracting, names get the first form too.
- A path can have up to 259 characters. A longer one gives an error: -1004 for a file or folder to store, -206 for a file to extract. A character outside the first 65,536, such as an emoji, counts as two.
- In a ZIP made by another program, a name that is not marked as UTF-8 is read as in `ZipToolsClass`.

## Requirements

- Windows 10 or later, or Windows 7 or 8.1 with the update for the Universal C Runtime (`ucrtbase.dll`). Without it, everything that opens a ZIP gives error -213: creating, extracting, testing and listing. `AddZipFolder` and the dialogs do not need it
- The two DLLs of this library, or a `zlibwapi.dll` with the functions `zipOpen2_64` and `unzOpen2_64`
- Programs and DLLs that use the library must be compiled with the same version of it
