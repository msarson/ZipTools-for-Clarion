!=============================================================
! ZipToolsWClass - ZipToolsClass for file names in Unicode
!
! Every name is a USTRING, so files, folders and ZIP files can have any name that
! Windows allows, whatever the code page of the PC. Only in Clarion 12 with USTRING:
! elsewhere this file declares nothing.
!
! It is a ZipToolsClass: Cancel, IsCancelled, GetErrorCode, GetErrorMessage, Comment
! and ShowCancelButton are the same. This class is linked into each program or DLL
! that uses it, and is not exported.
!=============================================================
  INCLUDE('ZipToolsClass.inc'),ONCE
  COMPILE('**u**',_USTRING_)

ZipToolsWClass    CLASS(ZipToolsClass),TYPE,THREAD,MODULE('ZipToolsWClass.clw'),LINK('ZipToolsWClass.clw',1)
OptionsW        LIKE(ZipOptionsWType)
UnzipOptionsW   LIKE(UnzipOptionsWType)
ErrorFileW      USTRING(FILE:MaxFilePath + 1)     ! After CreateZipFile, ExtractZipFile, ExtractFiles and TestZipFile: the file the error code is about, blank if none
BaseFolderW     USTRING(FILE:MaxFilePath + 1)     ! Base folder for names in the ZIP, for queue records that have none

! The same as in ZipToolsClass, with names in Unicode
SelectFilesToZip    PROCEDURE(*ZipQueueWType FileQueue),BOOL,VIRTUAL
SelectFolderToZip   PROCEDURE(*ZipQueueWType FileQueue, BYTE IncludeBaseFolder=TRUE),BOOL,VIRTUAL
CreateZipFile       PROCEDURE(*ZipQueueWType FileQueue, *ZipOptionsWType Options),LONG,VIRTUAL
ExtractZipFile      PROCEDURE(*UnzipOptionsWType Options),LONG,VIRTUAL
ExtractFiles        PROCEDURE(*UnzipOptionsWType Options, USTRING Pattern),LONG,VIRTUAL
ExtractFiles        PROCEDURE(*UnzipOptionsWType Options, *ZipQueueWType Files),LONG,VIRTUAL
TestZipFile         PROCEDURE(*UnzipOptionsWType Options),LONG,VIRTUAL
Reset               PROCEDURE()

! The same as in ZipReaderClass. An error is also in GetErrorCode of this class
GetZipContents      PROCEDURE(USTRING ZipFileName, *ZipQueueWType ContentsQueue),BOOL,VIRTUAL
GetZipFileCount     PROCEDURE(USTRING ZipFileName),LONG
GetZipTotalBytes    PROCEDURE(USTRING ZipFileName),REAL

! The same as in ZipFileUtilitiesClass. AddZipFolder sets BaseFolderW
AddZipFolder        PROCEDURE(USTRING FolderPath, *ZipQueueWType FileQueue, BYTE IncludeBaseFolder=TRUE)
AddSelectedFiles    PROCEDURE(*USTRING Found, *ZipQueueWType FileQueue)
SelectFolder        PROCEDURE(USTRING Title, USTRING FileTypeSelection),USTRING,VIRTUAL
SelectFile          PROCEDURE(USTRING Title, USTRING FileTypeSelection),USTRING,VIRTUAL

SetUtf8             PROCEDURE(BYTE IsOn),PRIVATE
ReadWith            PROCEDURE(BYTE What, *UnzipOptionsWType Options, *CSTRING Pattern, *ZipQueueType Files),LONG,PRIVATE
                END
  **u**
