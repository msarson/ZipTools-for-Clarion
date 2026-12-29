
!---------------------------------------------------------
! ZipWorkerClass.inc
!
! Thread worker class for parallel ZIP file operations
! Handles file compression and writing in separate threads
!
! Last revision: 23-9-2025
!---------------------------------------------------------
    INCLUDE('ZipEquates.inc'),ONCE
    INCLUDE('ZipAPIWrapper.inc'),ONCE
    INCLUDE('ZipFileUtilitiesClass.inc'),ONCE
    INCLUDE('ZipErrorClass.inc'),ONCE
    INCLUDE('ZipStringUtilsClass.inc'),ONCE

!*************************************************************************
! Thread data class for passing data to the thread
!*************************************************************************
ZipWorkerClass   CLASS,TYPE,THREAD,MODULE('ZipWorkerClass.clw'),LINK('ZipWorkerClass.clw')!,_ZIPLinkMode_),DLL(_ZIPDllMode_)
ZipApi        &ZipAPIWrapper  ! Reference to the ZIP API wrapper
Writer        &ZipWriterClass ! Reference to the ZIP writer class
Errors        &ZipErrorClass  ! Reference to the error handling class
StringUtils   &ZipStringUtilsClass ! Reference to the string utilities class
ZipHandle           LONG        ! Handle to the ZIP file
ErrorCount          LONG        ! Number of errors encountered
CallerThread        LONG        ! Thread ID of the caller
ThreadNumber        LONG        ! Thread number (1-8) for identification
ZipMutex            &IMutex     ! Mutex for ZIP file access
FileQueue           &ZipQueueType       ! Reference to the file queue
StartTime           LONG        ! Thread start time (for timing measurements)
EndTime             LONG        ! Thread end time (for timing measurements)
ElapsedTime         REAL        ! Elapsed time in seconds
RawBuf              &STRING     ! No longer used, always NULL
RawCap              ULONG       ! No longer used
CompBuf             &STRING     ! Buffer for file data, allocated for the first file
CompCap             ULONG       ! Capacity of CompBuf
ErrorFile           CSTRING(FILE:MaxFilePath+1)  ! The file the error code is about
StartIdx            LONG        ! Start index for this thread's file slice
EndIdx              LONG        ! End index for this thread's file slice
SourceQueue         &ZipQueueType       ! Reference to the source file queue
BaseFolder      CSTRING(FILE:MaxFilePath+1)  ! Base folder path for relative paths in ZIP
Options         LIKE(ZipOptionsType)
FilesDone           LONG        ! Files handled so far, including failed ones (for the progress bar)
CancelFlag          &LONG       ! Not 0 = stop as soon as possible. NULL if the operation cannot be cancelled
Ran                 BYTE        ! TRUE once the thread runs and has everything it needs
Stopped             BYTE        ! TRUE if the thread stopped because of CancelFlag and left files out
CutFile             CSTRING(FILE:MaxFilePath+1)  ! The file whose entry was cut short by that, blank if none
Finished            BYTE        ! TRUE once the thread will never touch this object again: only then may it be disposed

! Constructor and Destructor
Construct           PROCEDURE()
Destruct            PROCEDURE()
! Legacy initialization method - replaced by InitThreadData
Init                PROCEDURE(LONG pStartIdx, LONG pEndIdx, *ZipQueueType pSourceQueue, LONG pZipHandle, LONG ShowProgress, *IMutex pZipMutex, LONG pThreadNum, *ZipToolsClass pZipClass)
! Modern initialization method with improved workload distribution
InitThreadData      PROCEDURE(LONG ZipHandle, *IMutex ZipMutex, *ZipQueueType FileQueue, LONG ThreadNum, LONG FilesPerThread, LONG ThreadCount, *ZipToolsClass zipBase, <ULONG TotalFileSize>),PROC,VIRTUAL
BuildQueue          PROCEDURE(),LONG,PROC,VIRTUAL
Kill                PROCEDURE()
! For the library itself: is the operation cancelled?
Stopping            PROCEDURE(),BYTE
! Debug and error handling
Trace                   PROCEDURE(STRING Message)
WritePrecompressedToZip PROCEDURE(LONG ZipHandle, *CSTRING ZipEntryName, *zip_fileinfo_s zipfi, LONG pCompBuf, ULONG CompSize, ULONG UncSize, ULONG Crc, *IMutex ZipMutex, BYTE UseStoreMethod, *CSTRING ZipPath),LONG,Virtual
CompressFileToBuffer    PROCEDURE(*CSTRING FileName, *ULONG OutUncSize, *ULONG OutCrc, *ULONG OutCompSize),LONG
ReadFileToBuffer        PROCEDURE(STRING FileName, *STRING BufRef, ULONG MaxSize, *ULONG OutSize, *ULONG OutCrc),LONG
                  END