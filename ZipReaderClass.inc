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
    INCLUDE('ZipAesClass.inc'),ONCE

! Files written by the current ExtractZipFile or ExtractFiles call
UnzipWrittenQueueType QUEUE,TYPE
FileKey                 CSTRING(CZ_NAME_SIZE)          ! Full path in upper case
                      END

! Files to extract, for ExtractFiles with a queue
UnzipNameQueueType    QUEUE,TYPE
Hash                    ULONG                          ! CRC of the name. The queue is sorted by this
Name                    CSTRING(CZ_NAME_SIZE)
Order                   LONG                           ! Place in the queue of the caller
Found                   BYTE
                      END

! Files to extract, for ExtractFiles with a pattern
UnzipPatternQueueType QUEUE,TYPE
Pattern                 CSTRING(CZ_NAME_SIZE+1)        ! In upper case, with / and without a leading slash
Scope                   BYTE                           ! What it is compared with: one of the UZ_SCOPE equates
Original                CSTRING(CZ_NAME_SIZE)          ! As the caller wrote it
Found                   BYTE
                      END

!*************************************************************************
! ZipReaderClass - Class for ZIP reading and extraction operations
!*************************************************************************
ZipReaderClass   CLASS,TYPE,THREAD,MODULE('ZipReaderClass.clw'),LINK('ZipReaderClass.clw',_ZIPLinkMode_),DLL(_ZIPDllMode_)
ZipApi           &ZipAPIWrapper  ! Reference to the ZIP API wrapper
Errors           &ZipErrorClass  ! Reference to the error handling class
StringUtils      &ZipStringUtilsClass  ! Reference to the string utilities class
UnzipOptions     LIKE(UnzipOptionsType)
Owner            &ZipToolsClass  ! For the library itself: set while ZipToolsClass extracts or tests, is asked whether to stop
ErrorFile        CSTRING(CZ_NAME_SIZE)  ! After ExtractZipFile, ExtractFiles and TestZipFile: the entry, file or pattern the error code is about, blank if none
MovedOldFile     CSTRING(CZ_NAME_SIZE)  ! For the library itself: set by MoveIntoPlace if the old file is left under this name
CancelPressed    BYTE,PRIVATE    ! The Cancel button was pressed; only used without Owner

! Constructor and Destructor
Construct        PROCEDURE()
Destruct         PROCEDURE()

! Core extraction and reading methods
! Extraction operations
ExtractZipFile   PROCEDURE(*UnzipOptionsType Options),LONG,VIRTUAL  ! Extract all files from a ZIP

ExtractFiles     PROCEDURE(*UnzipOptionsType Options, STRING Pattern),LONG,VIRTUAL  ! Extract the files that match
ExtractFiles     PROCEDURE(*UnzipOptionsType Options, *ZipQueueType Files),LONG,VIRTUAL  ! Extract these entries of GetZipContents
TestZipFile      PROCEDURE(*UnzipOptionsType Options),LONG,VIRTUAL  ! Read and check every entry, write nothing

! ZIP information methods
GetZipContents   PROCEDURE(*STRING ZipFileName, *ZipQueueType ContentsQueue),BOOL,VIRTUAL  ! Get list of files in ZIP
GetZipFileCount  PROCEDURE(*STRING ZipFileName),LONG  ! Get number of files in ZIP
GetZipTotalSize  PROCEDURE(*STRING ZipFileName),LONG  ! Get total uncompressed size of ZIP contents, up to 2 GB
GetZipTotalBytes PROCEDURE(*STRING ZipFileName),REAL  ! Get total uncompressed size of ZIP contents, any size

! Extraction helpers
ReadEntries      PROCEDURE(*UnzipOptionsType Options, BYTE TestOnly, <*UnzipNameQueueType Names>, <*UnzipPatternQueueType Patterns>),LONG,PRIVATE
HasAllEntries    PROCEDURE(*CSTRING ZipPath),BYTE,PRIVATE
NameHash         PROCEDURE(*CSTRING EntryName),ULONG,PRIVATE
IsChosenName     PROCEDURE(*UnzipNameQueueType Names, *CSTRING EntryName),BYTE,PRIVATE
IsChosenPattern  PROCEDURE(*UnzipPatternQueueType Patterns, *CSTRING EntryName, BYTE IsFolder),BYTE,PRIVATE
MatchesPattern   PROCEDURE(*CSTRING AnyName, LONG Start, *CSTRING Pattern),BYTE,PRIVATE
UseSlashes       PROCEDURE(*CSTRING AnyName),PRIVATE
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