!=============================================================
! ZipToolsClass - Simplified zLib wrapper class
!
! This class provides a streamlined wrapper for the zlibwapi.dll functions
! to create, manipulate, and extract ZIP files with improved performance
! and maintainability. ZIP files are created by up to 8 threads; extraction
! uses one thread.
!
! Last revision: 14-9-2025
!=============================================================
  INCLUDE('ZipTypes.inc'),ONCE
  INCLUDE('ZipEquates.inc'),ONCE
  INCLUDE('ZipAPIWrapper.inc'),ONCE
  INCLUDE('ZipFileUtilitiesClass.inc'),ONCE
  INCLUDE('ZipErrorClass.inc'),ONCE
  INCLUDE('ZipWorkerClass.inc'),ONCE
  INCLUDE('ZipWriterClass.inc'),ONCE
  INCLUDE('ZipReaderClass.inc'),ONCE
  INCLUDE('ZipStringUtilsClass.inc'),ONCE


!*************************************************************************
! ZipToolsClass - Main class for ZIP operations
!*************************************************************************
ZipToolsClass     CLASS,TYPE,THREAD,MODULE('ZipToolsClass.clw'),LINK('ZipToolsClass.clw',_ZIPLinkMode_),DLL(_ZIPDllMode_)
ZipApi          &ZipAPIWrapper  ! Reference to the ZIP API wrapper
Writer          &ZipWriterClass ! Reference to the ZIP writer class
Reader          &ZipReaderClass ! Reference to the ZIP reader class
Errors          &ZipErrorClass  ! Reference to the error handling class
StringUtils     &ZipStringUtilsClass ! Reference to the string utilities class
! Helper methods for thread management

! Constructor and Destructor
Construct       PROCEDURE()
Destruct        PROCEDURE()
Options         LIKE(ZipOptionsType)
UnzipOptions    LIKE(UnzipOptionsType)
! Public properties

Comment         CSTRING(1001)             ! Comment for the ZIP file, used when Options.Comment is blank
ErrorFile       CSTRING(FILE:MaxFilePath+1)  ! After CreateZipFile, ExtractZipFile, ExtractFiles and TestZipFile: the file the error code is about, blank if none

BaseFolder      CSTRING(FILE:MaxFilePath+1)  ! Base folder for names in the ZIP, for queue records that have none

ShowCancelButton BYTE                     ! TRUE (default) = the progress windows have a Cancel button, which Esc presses too
CancelRequest   LONG,PRIVATE              ! Set by Cancel, read by the worker threads
LastAsked       LONG,PRIVATE              ! When CheckCancel last called IsCancelled

! Compression settings
! The class now uses an adaptive compression strategy that automatically selects
! the optimal compression method and level based on file type and size:
!
! Adaptive Compression Rules:
! 1. If file extension is one of the already-compressed formats (PNG, JPG, JPEG, GIF, ZIP, RAR,
!    MP3, MP4, PACK, JAR, APK, AAC, WEBP, PDF, DOCX, XLSX, PPTX, OGG, 7Z, BZ2, GZ, TGZ, EPUB, MOBI)
!    -> use STORE method (no compression)
! 2. If file is under 1024 bytes -> use STORE method
! 3. If file extension is TXT, XML, HTML, CSS, JS, CSV, LOG -> use level 9 (maximum compression)
! 4. If file is over 50 MB (52428800 bytes) and extension is EXE, DLL, BIN -> use level 1 (fastest)
! 5. Otherwise -> use level 6 (balanced default)
!
CompressionMethod   LONG              ! Not used: the method and level are chosen for each file

! Public methods

AddFilesToThreadQueue   PROCEDURE(*ZipWorkerClass ThreadData, *ZipQueueType FileQueue, LONG StartIdx, LONG EndIdx),LONG,PROC
AddFilesToThreadQueueBySize PROCEDURE(*ZipWorkerClass ThreadData, *ZipQueueType FileQueue, LONG ThreadNum, LONG ThreadCount, ULONG TotalFileSize),LONG,PROC
! Select files to add to a ZIP (without embedded window code)
! Returns TRUE if files were selected, FALSE if cancelled
SelectFilesToZip    PROCEDURE(*ZipQueueType FileQueue),BOOL,VIRTUAL

! Select a folder to add to a ZIP (without embedded window code)
! Returns TRUE if a folder was selected, FALSE if cancelled
! IncludeBaseFolder: TRUE to include the folder itself in the zip, FALSE to make folder contents the root
SelectFolderToZip   PROCEDURE(*ZipQueueType FileQueue, BYTE IncludeBaseFolder=TRUE),BOOL,VIRTUAL


! Get the message for an error code, or for the last error without one (delegates to Errors)
GetErrorMessage PROCEDURE(<LONG zErrCode>),STRING

!Legacy error handling (delegates to Errors)
GetzError       PROCEDURE(),STRING
! Get the last error code (delegates to Errors)
GetErrorCode    PROCEDURE(),LONG


! Write a debug message to the debug output
Trace           PROCEDURE(STRING Message)
! ExtractZipFile returns 0 or an error code; CreateZipFile returns the number of errors
ExtractZipFile  PROCEDURE(*UnzipOptionsType Options),LONG,VIRTUAL
CreateZipFile   PROCEDURE(*ZipQueueType FileQueue, *ZipOptionsType Options),LONG,VIRTUAL
! Extracts only the files that match a pattern, such as '*.txt|docs/', or that are in a queue from GetZipContents
ExtractFiles    PROCEDURE(*UnzipOptionsType Options, STRING Pattern),LONG,VIRTUAL
ExtractFiles    PROCEDURE(*UnzipOptionsType Options, *ZipQueueType Files),LONG,VIRTUAL
! Reads every entry and checks its size and CRC, without writing anything. Returns 0 if the ZIP is good
TestZipFile     PROCEDURE(*UnzipOptionsType Options),LONG,VIRTUAL
! Stops the running CreateZipFile, ExtractZipFile, ExtractFiles or TestZipFile of this object. Can be called from any thread
Cancel          PROCEDURE()
! Asked about 10 times a second while one of those runs, on the thread that called it.
! Override it to cancel from there: return TRUE to stop. The default: was Cancel called?
IsCancelled     PROCEDURE(),BYTE,VIRTUAL
! For the library itself: calls IsCancelled when it is time to, and tells if the operation must stop
CheckCancel     PROCEDURE(),BYTE,PROC
StartReading    PROCEDURE(STRING Method, *UnzipOptionsType Options),PRIVATE
EndReading      PROCEDURE(STRING Method, LONG Result),LONG,PRIVATE
Reset           PROCEDURE()
              END

