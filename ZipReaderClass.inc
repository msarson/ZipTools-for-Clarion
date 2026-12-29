!=============================================================
! ZipReaderClass - Class for ZIP reading and extraction operations
!
! This class handles all ZIP reading and extraction operations,
! providing a clean separation of concerns from writing operations.
! It implements efficient extraction with password support and
! customizable overwrite behavior.
!
! Last revision: 23-9-2025
!=============================================================
    INCLUDE('ZipEquates.inc'),ONCE
    INCLUDE('ZipAPIWrapper.inc'),ONCE
    INCLUDE('ZipTypes.inc'),ONCE
    INCLUDE('ZipFileUtilitiesClass.inc'),ONCE
    INCLUDE('ZipErrorClass.inc'),ONCE
    INCLUDE('ZipStringUtilsClass.inc'),ONCE

! Files written by the current ExtractZipFile call
UnzipWrittenQueueType QUEUE,TYPE
FileKey                 CSTRING(FILE:MaxFilePath+1)    ! Full path in upper case
                      END

!*************************************************************************
! ZipReaderClass - Class for ZIP reading and extraction operations
!*************************************************************************
ZipReaderClass   CLASS,TYPE,THREAD,MODULE('ZipReaderClass.clw'),LINK('ZipReaderClass.clw',_ZIPLinkMode_),DLL(_ZIPDllMode_)
ZipApi           &ZipAPIWrapper  ! Reference to the ZIP API wrapper
Errors           &ZipErrorClass  ! Reference to the error handling class
StringUtils      &ZipStringUtilsClass  ! Reference to the string utilities class
UnzipOptions     LIKE(UnzipOptionsType)
Owner            &ZipToolsClass  ! For the library itself: set while ZipToolsClass.ExtractZipFile runs, is asked whether to stop
MovedOldFile     CSTRING(FILE:MaxFilePath+1)  ! For the library itself: set by MoveIntoPlace if the old file is left under this name
CancelPressed    BYTE,PRIVATE    ! The Cancel button was pressed; only used without Owner

! Constructor and Destructor
Construct        PROCEDURE()
Destruct         PROCEDURE()

! Core extraction and reading methods
! Extraction operations
ExtractZipFile   PROCEDURE(*UnzipOptionsType Options),LONG,VIRTUAL  ! Extract all files from a ZIP

! ZIP information methods
GetZipContents   PROCEDURE(*STRING ZipFileName, *ZipQueueType ContentsQueue),BOOL,VIRTUAL  ! Get list of files in ZIP
GetZipFileCount  PROCEDURE(*STRING ZipFileName),LONG  ! Get number of files in ZIP
GetZipTotalSize  PROCEDURE(*STRING ZipFileName),LONG  ! Get total uncompressed size of ZIP contents, up to 2 GB
GetZipTotalBytes PROCEDURE(*STRING ZipFileName),REAL  ! Get total uncompressed size of ZIP contents, any size

! Extraction helpers
OpenErrorCode    PROCEDURE(),LONG,PRIVATE
GetEntryInfo     PROCEDURE(LONG unzFH, *UnzipFileInfoType FileInfo, *CSTRING EntryName),LONG,PRIVATE
EndsInSlash      PROCEDURE(*CSTRING EntryName),BYTE,PRIVATE
GetEntryTarget   PROCEDURE(*CSTRING OutputDir, *CSTRING EntryName, *CSTRING FilePath),BYTE,PRIVATE
Stopping         PROCEDURE(),BYTE,PRIVATE
KeepExistingFile PROCEDURE(*CSTRING FilePath, *UnzipWrittenQueueType Written, *LONG MoveFlags, *LONG RefusedCount, *BYTE Cancelled),BYTE,PRIVATE
! For the library itself: not PRIVATE because CreateZipFile uses them too
CreateTempFile   PROCEDURE(*CSTRING FilePath, *CSTRING TempPath),LONG
MoveIntoPlace    PROCEDURE(*CSTRING TempPath, *CSTRING FilePath, LONG MoveFlags),BYTE

! Debug and error handling
Trace            PROCEDURE(STRING Message)
                END