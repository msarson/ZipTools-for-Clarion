
!---------------------------------------------------------
! ZipToolsClass.clw
!
! Implementation of the ZipToolsClass wrapper for zlibwapi.dll
! Provides functionality for creating, manipulating, and extracting ZIP files
! using a multi-threaded approach for improved performance.
!
! Last revision: 23-9-2025
!---------------------------------------------------------
          MEMBER
  include('CWSYNCHM.INC'),once
          MAP
            
            ! Thread procedure
            ProcessFilesThread(STRING pAddr, STRING ThreadNo)


          END
!====================================================================
  INCLUDE('ZipApiWrapper.inc')
  INCLUDE('ZipToolsClass.inc'),ONCE
  INCLUDE('SVAPI.inc'),ONCE


!--------------------------------------------------------------------
! SelectFilesToZip - Shows file selection dialog to select files to add to a ZIP
!
! Parameters:
!   FileQueue - Queue to add selected files to
!
! Returns:
!   TRUE if files were selected, FALSE if cancelled
!--------------------------------------------------------------------

ZipToolsClass.SelectFilesToZip    PROCEDURE(*ZipQueueType FileQueue)
FileUtilities ZipFileUtilitiesClass

  CODE
  return FileUtilities.SelectFiles(FileQueue)

!--------------------------------------------------------------------
! SelectFolderToZip - Shows folder dialog to select a folder to add to a ZIP
!
! Parameters:
!   FileQueue - Queue to add selected folder and its contents to
!
! Returns:
!   TRUE if a folder was selected, FALSE if cancelled
!--------------------------------------------------------------------
ZipToolsClass.SelectFolderToZip   PROCEDURE(*ZipQueueType FileQueue, BYTE IncludeBaseFolder=true)
FilesUtility ZipFileUtilitiesClass
  CODE
  Return FilesUtility.SelectZipFolder(FileQueue, IncludeBaseFolder,Self.BaseFolder)
!--------------------------------------------------------------------
! GetErrorMessage - Gets error message for a specific error code
!
! Parameters:
!   zErrCode - Error code to get message for. If omitted, the last error
!
! Returns:
!   Error message string
!
! This method delegates to the ZipErrorClass for centralized error handling
!--------------------------------------------------------------------
ZipToolsClass.GetErrorMessage PROCEDURE(<LONG zErrCode>)
  CODE
  IF OMITTED(zErrCode) THEN RETURN Self.Errors.GetErrorMessage().
  RETURN Self.Errors.GetErrorMessage(zErrCode)

!--------------------------------------------------------------------
! GetErrorCode - Gets the current error code
!
! Returns:
!   Current error code
!
! This method delegates to the ZipErrorClass for centralized error handling
!--------------------------------------------------------------------
ZipToolsClass.GetErrorCode    PROCEDURE()
  CODE
  RETURN Self.Errors.GetErrorCode()


!--------------------------------------------------------------------
! GetzError - Legacy method for backward compatibility
! Returns error message for the last error
!--------------------------------------------------------------------
ZipToolsClass.GetzError   PROCEDURE()
  CODE
  RETURN Self.Errors.GetzError()

!--------------------------------------------------------------------
! Construct - Class constructor, initializes default values
!--------------------------------------------------------------------
ZipToolsClass.Construct   PROCEDURE()
  CODE
  ! Initialize compression settings
  SELF.CompressionMethod = CZ_Z_DEFLATED
  SELF.ShowCancelButton = TRUE
  
  ! Initialize compression buffer with fixed size

  ! Create API wrapper and specialized classes
  Self.ZipApi &= NEW ZipApiWrapper
  Self.Writer &= NEW ZipWriterClass
  Self.Reader &= NEW ZipReaderClass
  Self.Errors &= NEW ZipErrorClass
  Self.StringUtils &= NEW ZipStringUtilsClass

!--------------------------------------------------------------------
! Trace - Outputs debug messages if debug mode is enabled
!
! Parameters:
!   pmsg - Message to output to debug console
!--------------------------------------------------------------------
ZipToolsClass.Trace   PROCEDURE(STRING pmsg)
cmsg                CSTRING(LEN(CLIP(pmsg)) + 1)
  CODE
  COMPILE('TraceOn',CZ_TRACEON=1); 
  ! Only log if debug mode is on
  CMsg = pmsg
  SELF.ZipApi.ODS(CMsg)
  !TraceOn
  
!====================================================================

  !--------------------------------------------------------------------
  ! Destruct - Class destructor, cleans up allocated resources
  !--------------------------------------------------------------------
ZipToolsClass.Destruct    PROCEDURE()
  CODE
  ! Clean up resources
  DISPOSE(SELF.ZipApi)
  DISPOSE(SELF.Writer)
  DISPOSE(SELF.Reader)
  DISPOSE(SELF.Errors)
  DISPOSE(SELF.StringUtils)

!--------------------------------------------------------------------
! Reset - Resets the class state for reuse
!
! This method resets all state variables to their initial values
! without recreating the objects, allowing the class to be reused
! for multiple operations without memory leaks or state conflicts.
!--------------------------------------------------------------------
ZipToolsClass.Reset    PROCEDURE()
 CODE
 ! Dispose of existing objects
 DISPOSE(SELF.ZipApi)
 DISPOSE(SELF.Writer)
 DISPOSE(SELF.Reader)
 DISPOSE(SELF.Errors)
 DISPOSE(SELF.StringUtils)
 
 ! Recreate all objects
 Self.ZipApi &= NEW ZipApiWrapper
 Self.Writer &= NEW ZipWriterClass
 Self.Reader &= NEW ZipReaderClass
 Self.Errors &= NEW ZipErrorClass
 Self.StringUtils &= NEW ZipStringUtilsClass
 
 ! Reset compression settings to defaults
 SELF.CompressionMethod = CZ_Z_DEFLATED
 
 ! Clear options structures
 CLEAR(SELF.Options)
 CLEAR(SELF.UnzipOptions)
 
 ! Reset default options to their initial values
 SELF.Options.Threads = 8            ! Default number of worker threads
 SELF.Options.ShowProgress = TRUE    ! Show progress window by default
 SELF.Options.Overwrite = CZ_ZIP_OVERWRITE_ASK  ! Ask before overwriting
 SELF.ShowCancelButton = TRUE
 
 ! Clear base folder, comment and the file of the last error
 SELF.BaseFolder = ''
 SELF.Comment = ''
 SELF.ErrorFile = ''

!--------------------------------------------------------------------
! Cancel - Stops the operation that this object is running: CreateZipFile,
! ExtractZipFile, ExtractFiles or TestZipFile
!
! Only sets a flag, so any thread can call it; it returns at once. The operation
! itself ends a moment later, with error CZ_ZIP_ERR_CANCELLED. The next operation
! starts by clearing the flag, so calling this in between has no effect.
!--------------------------------------------------------------------
ZipToolsClass.Cancel  PROCEDURE()
  CODE
  SELF.CancelRequest = TRUE

!--------------------------------------------------------------------
! IsCancelled - Tells whether the running operation must stop
!
! Called about 10 times a second, on the thread that called CreateZipFile,
! ExtractZipFile, ExtractFiles or TestZipFile. A derived class can return TRUE
! here to stop the operation. It must be quick. Returning FALSE does not undo a
! call to Cancel.
!--------------------------------------------------------------------
ZipToolsClass.IsCancelled PROCEDURE()
  CODE
  RETURN CHOOSE(SELF.CancelRequest <> 0, TRUE, FALSE)

! Calls IsCancelled if that is due, and returns TRUE if the operation must stop
ZipToolsClass.CheckCancel PROCEDURE()
  CODE
  IF ABS(CLOCK() - SELF.LastAsked) >= 10             ! hundredths of a second; ABS because of midnight
    SELF.LastAsked = CLOCK()
    IF SELF.IsCancelled() THEN SELF.Cancel().
  END
  RETURN CHOOSE(SELF.CancelRequest <> 0, TRUE, FALSE)

!--------------------------------------------------------------------
! ExtractZipFile - Extracts all files from a ZIP file to a folder
!
! Parameters:
!   ZipFileName - Name of the ZIP file to extract
!   OutputFolder - Folder to extract files to
!   ProgressFEQ - Optional progress bar control
!
! Returns:
!   0 on success, error code on failure
!--------------------------------------------------------------------
!--------------------------------------------------------------------
! ExtractZipFile - Extracts all files from a ZIP file to a folder
!
! Parameters:
!   Options - UnzipOptions structure containing extraction settings
!
! Returns:
!   0 on success, error code on failure
!--------------------------------------------------------------------
ZipToolsClass.ExtractZipFile PROCEDURE(*UnzipOptionsType Options)
Result                   LONG,AUTO
  CODE
  SELF.StartReading('ExtractZipFile', Options)
  Result = Self.Reader.ExtractZipFile(Options)
  Self.ErrorFile = Self.Reader.ErrorFile
  RETURN SELF.EndReading('ExtractZipFile', Result)

!--------------------------------------------------------------------
! ExtractFiles - Extracts only the files that match a pattern
!
! Parameters:
!   Options - UnzipOptions structure containing extraction settings
!   Pattern - One or more patterns with * and ?, separated by |
!
! Returns:
!   0 on success, error code on failure. CZ_ZIP_ERR_NOT_FOUND if a pattern matches
!   nothing: the other files are extracted, and ErrorFile is the first such pattern
!--------------------------------------------------------------------
ZipToolsClass.ExtractFiles PROCEDURE(*UnzipOptionsType Options, STRING Pattern)
Result                   LONG,AUTO
  CODE
  SELF.StartReading('ExtractFiles', Options)
  Result = Self.Reader.ExtractFiles(Options, Pattern)
  Self.ErrorFile = Self.Reader.ErrorFile
  RETURN SELF.EndReading('ExtractFiles', Result)

!--------------------------------------------------------------------
! ExtractFiles - Extracts only the entries in a queue
!
! Parameters:
!   Options - UnzipOptions structure containing extraction settings
!   Files   - Records from Reader.GetZipContents. It is not changed
!
! Returns:
!   0 on success, error code on failure. CZ_ZIP_ERR_NOT_FOUND if a record is not in
!   the ZIP: the other files are extracted, and ErrorFile is the first such name
!--------------------------------------------------------------------
ZipToolsClass.ExtractFiles PROCEDURE(*UnzipOptionsType Options, *ZipQueueType Files)
Result                   LONG,AUTO
  CODE
  SELF.StartReading('ExtractFiles', Options)
  Result = Self.Reader.ExtractFiles(Options, Files)
  Self.ErrorFile = Self.Reader.ErrorFile
  RETURN SELF.EndReading('ExtractFiles', Result)

!--------------------------------------------------------------------
! TestZipFile - Checks every entry of a ZIP without writing anything
!
! Parameters:
!   Options - Only ZipName, Password and ShowProgress are used
!
! Returns:
!   0 if every entry is good, otherwise the error that extraction would give.
!   It stops at the first damaged entry: ErrorFile is its name
!--------------------------------------------------------------------
ZipToolsClass.TestZipFile PROCEDURE(*UnzipOptionsType Options)
Result                   LONG,AUTO
  CODE
  SELF.StartReading('TestZipFile', Options)
  Result = Self.Reader.TestZipFile(Options)
  Self.ErrorFile = Self.Reader.ErrorFile
  RETURN SELF.EndReading('TestZipFile', Result)

! Prepares the Reader for one of the methods above
ZipToolsClass.StartReading PROCEDURE(STRING Method, *UnzipOptionsType Options)
  CODE
  SELF.CancelRequest = FALSE                         ! an earlier request does not count
  SELF.LastAsked = 0
  Self.UnzipOptions = Options
  Self.Reader.UnzipOptions = Options
  Self.Reader.Owner &= SELF                          ! it asks this object whether to stop
  IF Method = 'TestZipFile'
    Self.Trace(Method & ': Start testing ' & Options.ZipName)
  ELSE
    Self.Trace(Method & ': Start extracting from ' & Options.ZipName & ' to ' & Options.OutputFolder)
  END

! Takes the error code from the Reader and returns it
ZipToolsClass.EndReading PROCEDURE(STRING Method, LONG Result)
  CODE
  Self.Reader.Owner &= NULL
  ! The Reader records errors on its OWN ZipErrorClass instance. Surface it on
  ! the main class so the caller's GetErrorCode()/GetErrorMessage() report the
  ! real cause instead of a stale (or zero "Success") code. SetError with
  ! CZ_Z_OK simply clears it on a clean extraction.
  Self.Errors.SetError(Method, Self.Reader.Errors.GetErrorCode())
  Self.Trace(Method & ': Result = ' & Result)
  RETURN Self.Errors.GetErrorCode()




!--------------------------------------------------------------------
! CreateZipFile - Creates a ZIP file from a queue of files using multiple threads
!
! Parameters:
!   ZipFileName - Name of the ZIP file to create
!   FileQueue - Queue of files to add to the ZIP
!   ProgressFEQ - Optional progress bar control
!   NotifyFEQ - Optional control for notification events
!
! Returns:
!   0 on success, error count on failure
!--------------------------------------------------------------------
!--------------------------------------------------------------------
! CreateZipFile - Creates a ZIP file from a queue of files using multiple threads
!
! Parameters:
!   FileQueue - Queue of files to add to the ZIP
!   Options - ZipOptions structure containing compression settings
!
! Returns:
!   0 on success, error count on failure
!
! After a cancel the error code is CZ_ZIP_ERR_CANCELLED. A new ZIP is then deleted.
! When adding to a ZIP, the files that were completely added stay in it. When
! overwriting, the old ZIP is still there: the new one is written to a temporary
! file, which replaces it at the end. Where that is not possible the old ZIP is
! written directly, and the operation cannot be cancelled: see PrepareReplace.
!--------------------------------------------------------------------
ZipToolsClass.CreateZipFile   PROCEDURE(*ZipQueueType FileQueue, *ZipOptionsType Options)
i                           LONG
FilesPerThread              LONG
ErrorCount                  LONG
zipFH                       LONG
AppendMode                  LONG(CZ_ZIP_APPEND_STATUS_CREATE)
FileHandle                  LONG
td                          &ZipWorkerClass
Workers                     QUEUE                    ! this call's workers; never shared with another call
Ref                           &ZipWorkerClass
ThreadNo                      LONG
                            END
WorkQueue                   QUEUE(ZipQueueType)      ! the records to store
                            END
Names                       QUEUE                    ! entry names already used in this call
EntryName                     CSTRING(CZ_NAME_SIZE + 1)
                            END
DuplicateCount              LONG                     ! files left out because their name was already used
  OMIT('**u**',_USTRING_)
DuplicateFile               CSTRING(FILE:MaxFilePath + 1) ! the first of them
  **u**
  COMPILE('**u**',_USTRING_)
DuplicateFile               CSTRING(FILE:MaxFilePath * (1 + 2 * SELF.ZipApi.Utf8Names) + 1)
  **u**
ZipMutex                    &IMutex
AllFinished                BYTE
FilesDone                   LONG
StartErrors                 LONG                     ! workers that could not be created
w                           LONG
ThreadCount                 LONG(8)
  OMIT('**u**',_USTRING_)
FileToZip                   CSTRING(FILE:MaxFileName + 1)
  **u**
  COMPILE('**u**',_USTRING_)
! Room for a UTF-8 name while ZipToolsWClass works. Otherwise the limits of Clarion 10
NameLimit                   LONG,AUTO
JoinedName                  CSTRING(CZ_NAME_SIZE + 1)
FileToZip                   CSTRING(CHOOSE(SELF.ZipApi.Utf8Names = TRUE, CZ_NAME_SIZE, FILE:MaxFileName + 1))
ZipPath                     CSTRING(CHOOSE(SELF.ZipApi.Utf8Names = TRUE, CZ_NAME_SIZE, FILE:MaxFileName + 1))
  **u**
FileCount                   LONG
MAX_THREADS                 EQUATE(8)
UserResponse                LONG
  OMIT('**u**',_USTRING_)
ZipPath                     CSTRING(FILE:MaxFileName + 1)
  **u**
FileUtility                 ZipFileUtilitiesClass
Window                      WINDOW('Zipping Files'),AT(,,218,88),CENTER,GRAY,FONT('Segoe UI',9),TIMER(2)
                              PROGRESS,AT(13,21,187,24),USE(?PROGRESS1),RANGE(0,100)
                              BUTTON('Cancel'),AT(79,58,60,16),USE(?CancelButton),KEY(27),SKIP
                            END
TotalFileSize               ULONG
ZipComment                  CSTRING(1001)            ! blank keeps the comment of a zip that is appended to
  OMIT('**u**',_USTRING_)
FullPath                    CSTRING(FILE:MaxFilePath + 1) ! of the zip: the current folder can change while this runs
PathLength                  LONG,AUTO
TempPath                    CSTRING(FILE:MaxFilePath + 1) ! written instead of an existing zip; blank if that is not done
  **u**
  COMPILE('**u**',_USTRING_)
FullPath                    CSTRING(FILE:MaxFilePath * (1 + 2 * SELF.ZipApi.Utf8Names) + 1)
PathLength                  LONG,AUTO
TempPath                    CSTRING(FILE:MaxFilePath * (1 + 2 * SELF.ZipApi.Utf8Names) + 1)
  **u**
OldHandle                   LONG(CZ_INVALID_HANDLE_VALUE) ! the existing zip, kept open until it is replaced
CanCancel                   BYTE(TRUE)
ButtonShown                 BYTE
ProgramCloses               BYTE(FALSE)
Cancelled                   BYTE                     ! work was left undone because of a cancel
StartStopped                BYTE                     ! cancelled before every worker was started
AssignedCount               LONG                     ! records given to the workers
FirstPos                    REAL(-1)                 ! where files are added to an existing zip
CutFile                     CSTRING(CZ_NAME_SIZE)    ! its entry was cut short by a cancel
WriteFailed                 BYTE
CloseFailed                 BYTE
WorkerMissing               BYTE                     ! a worker did not run, so its files are not in the zip
Aes                         &ZipAesClass             ! only to try if Windows can encrypt
AesSalt                     STRING(16)
AesResult                   LONG,AUTO
  CODE
  SELF.CancelRequest = FALSE                         ! an earlier request does not count
  SELF.LastAsked = 0
  ! Clear any error left over from a previous operation so GetErrorCode()
  ! reflects only this run.
  Self.Errors.SetError('CreateZipFile: Start', CZ_Z_OK)
  Self.ErrorFile = ''
  IF Self.ZipApi.LoadLibs() <> LEVEL:Benign          ! before anything is asked or created
    Self.Errors.SetError('CreateZipFile: DLL not available', CZ_ZIP_ERR_DLL)
    RETURN 1
  END
  IF LEN(Options.Password) > 0 AND Options.Password = ''
    ! Clarion sees only spaces as blank, so the files would be stored unencrypted
    Self.Errors.SetError('CreateZipFile: the password has only spaces', CZ_ZIP_ERR_INVALID_PARAMETER)
    RETURN 1
  END
  IF Options.Encryption <> CZ_ZIP_ENCRYPT_ZIPCRYPTO
    ! Never write something else than what was asked for
    IF Options.Encryption <> CZ_ZIP_ENCRYPT_AES256 OR Options.Password = ''
      Self.Errors.SetError('CreateZipFile: unknown Encryption, or AES without a password', CZ_ZIP_ERR_INVALID_PARAMETER)
      RETURN 1
    END
    IF NOT SELF.ZipApi.CanUseAes(FALSE)
      Self.Errors.SetError('CreateZipFile: a DLL lacks a function for AES', CZ_ZIP_ERR_DLL)
      RETURN 1
    END
    ! Try the encryption of Windows too. Later it would fail for every file, and an
    ! existing ZIP would be replaced by one without them
    AesResult = CZ_ZIP_ERR_ALLOC
    Aes &= NEW ZipAesClass
    IF NOT Aes &= NULL
      AesResult = Aes.NewSalt(AesSalt)
      IF AesResult = 0 THEN AesResult = Aes.Start(Options.Password, ADDRESS(AesSalt), 3).
      DISPOSE(Aes)                                   ! Removes the key
    END
    IF AesResult <> 0
      Self.Errors.SetError('CreateZipFile: Windows cannot encrypt with AES', AesResult)
      RETURN 1
    END
  END
  Self.Options = Options
  ZipComment = CHOOSE(Self.Options.Comment <> '', CLIP(Self.Options.Comment), CLIP(Self.Comment))
  IF Self.Options.Threads < 1
    ThreadCount = 1
  ELSIF Self.Options.Threads > MAX_THREADS
    ThreadCount = MAX_THREADS
  ELSE
    ThreadCount = Self.Options.Threads
  END
  Self.Trace('CreateZipFile: Start')
  COMPILE('**u**',_USTRING_)
  NameLimit = FILE:MaxFilePath * (1 + 2 * SELF.ZipApi.Utf8Names)
  FileUtility.ZipApi.Utf8Names = SELF.ZipApi.Utf8Names
  FileUtility.StringUtils.ZipApi.Utf8Names = SELF.ZipApi.Utf8Names
  **u**
  FileToZip = CLIP(Self.Options.ZipName)
  IF FileToZip
    !Ensures full path exists
    zipPath = Self.StringUtils.GetPathOnly(FileToZip)
    IF zipPath
      FileUtility.CreateDirectoriesFromPath(zipPath)
    END


  END
  PathLength = SELF.ZipApi.GetFullPathName(FileToZip, FullPath)
  IF PathLength = 0 OR PathLength >= SIZE(FullPath)
    FullPath  = FileToZip
    CanCancel = FALSE                                ! what is deleted or replaced at the end must be certain
  END
  OMIT('**u**',_USTRING_)
  IF EXISTS(FullPath)
  **u**
  COMPILE('**u**',_USTRING_)
  IF (SELF.ZipApi.Utf8Names AND SELF.ZipApi.GetFileAttributes(FullPath) <> -1) OR (NOT SELF.ZipApi.Utf8Names AND EXISTS(FullPath))
  **u**
    Self.Trace('CreateZipFile: File already exists: ' & FileToZip & ' Overwrite=' & Self.Options.OverWrite) 

    CASE Self.Options.Overwrite
    OF CZ_ZIP_OVERWRITE_ASK   ! Ask user
      SetCursor()  ! Reset cursor for message box
      COMPILE('**u**',_USTRING_)
      IF SELF.ZipApi.Utf8Names
        UserResponse = MESSAGE(TOUNICODE('The file "' & FileToZip & '" already exists.|Do you want to overwrite it?', CZ_CP_UTF8), 'File Exists', ICON:Question, BUTTON:Yes+BUTTON:No, BUTTON:No)
      ELSE
      **u**
      UserResponse = MESSAGE('The file "' & FileToZip & '" already exists.|Do you want to overwrite it?', 'File Exists', ICON:Question, BUTTON:Yes+BUTTON:No, BUTTON:No)
      COMPILE('**u**',_USTRING_)
      END
      **u**
      SetCursor(Cursor:Wait)  ! Restore wait cursor

      IF UserResponse = BUTTON:No
        Self.Errors.SetError('CreateZipFile: User chose not to overwrite existing file',CZ_ZIP_ERR_FILE_EXISTS)
        SetCursor()
        RETURN 1
      END

      Self.Trace('CreateZipFile: User chose to overwrite existing file') 

    OF CZ_ZIP_OVERWRITE_FAIL   ! Fail if exists
      Self.Errors.SetError('CreateZipFile: Overwrite=1 ? Failing since file exists',CZ_ZIP_ERR_FILE_EXISTS)
      SetCursor()
      RETURN 1

    OF CZ_ZIP_OVERWRITE_SILENT   ! Overwrite silently
      Self.Trace('CreateZipFile: Overwrite=2 ? Overwriting silently') 

    OF CZ_ZIP_OVERWRITE_APPEND   ! Add to the existing archive
      Self.Trace('CreateZipFile: Overwrite=3 (Append) - adding to existing file')
      AppendMode = CZ_ZIP_APPEND_STATUS_ADDINZIP
    END
    IF AppendMode = CZ_ZIP_APPEND_STATUS_ADDINZIP
      FirstPos = SELF.Writer.FindDirectory(FullPath)
      IF FirstPos < 0 THEN CanCancel = FALSE.        ! an entry that is cut short could not be taken out again
    ELSE
      DO PrepareReplace
    END
  END

  ! Create the ZIP file
  IF TempPath
    zipFH = SELF.ZipApi.zipOpen(TempPath, AppendMode)
  ELSE
    zipFH = SELF.ZipApi.zipOpen(FullPath, AppendMode)
  END
  IF zipFH = 0 AND AppendMode = CZ_ZIP_APPEND_STATUS_ADDINZIP
    ! The existing file has not been changed. Tell a file that cannot be opened
    ! for writing (locked, read-only) from one that is not a valid zip.
    FileHandle = SELF.ZipApi.CreateFile(FullPath, BOR(CZ_GENERIC_READ, CZ_GENERIC_WRITE), CZ_FILE_SHARE_READ,,CZ_OPEN_EXISTING, 0, 0)
    IF FileHandle = CZ_INVALID_HANDLE_VALUE
      Self.Errors.SetError('CreateZipFile: cannot open existing zip to append', CZ_ZIP_ERR_FILE_OPEN)
    ELSE
      SELF.ZipApi.CloseFile(FileHandle)
      Self.Errors.SetError('CreateZipFile: existing file is not a valid zip', CZ_ZIP_BADZIPFILE)
    END
    RETURN 1
  END
  IF zipFH <= 0
    DO DropTempFile
    Self.Errors.SetError('CreateZipFile: zipOpen failed', CZ_ZIP_ERR_CREATE)
    COMPILE('**u**',_USTRING_)
    IF SELF.ZipApi.Utf8Names
      MESSAGE(TOUNICODE('Failed to create zip file: ' & Options.ZipName, CZ_CP_UTF8), 'Error')
      RETURN 1
    END
    **u**
    MESSAGE('Failed to create zip file: ' & Options.ZipName, 'Error')
    RETURN 1
  END

  ! Setup Mutex
  ZipMutex &= NewMutex()
  IF ZipMutex &= NULL
    SELF.ZipApi.zipClose(zipFH, ZipComment)
    DO DropTempFile
    Self.Errors.SetError('CreateZipFile: NewMutex failed', CZ_ZIP_INTERNALERROR)
    MESSAGE('Failed to create mutex', 'Error')
    RETURN 1
  END

  ! Copy the queue, leaving out records whose name in the zip is already taken,
  ! and calculate total file size and count. The caller's queue keeps its order.
  FileCount = 0

  LOOP i = 1 TO RECORDS(FileQueue)
    GET(FileQueue, i)
    WorkQueue = FileQueue
    COMPILE('**u**',_USTRING_)
    IF LEN(WorkQueue.ZipFileName) > NameLimit THEN WorkQueue.ZipFileName = WorkQueue.ZipFileName[1 : NameLimit].
    IF LEN(WorkQueue.BaseFolder) > NameLimit THEN WorkQueue.BaseFolder = WorkQueue.BaseFolder[1 : NameLimit].
    **u**
    WorkQueue.IsFolder = CHOOSE(FileQueue.IsFolder = 1, 1, 0)     ! any other value is a file, for every later step
    ! The base folder is decided here, for this check and for the worker. A record's own
    ! base folder does not count if it is not the file's: then it was left from another file
    IF WorkQueue.BaseFolder = '' OR |
       NOT Self.StringUtils.IsInFolder(WorkQueue.ZipFileName, WorkQueue.BaseFolder, WorkQueue.IsFolder)
      WorkQueue.BaseFolder = Self.BaseFolder
      COMPILE('**u**',_USTRING_)
      IF LEN(WorkQueue.BaseFolder) > NameLimit THEN WorkQueue.BaseFolder = WorkQueue.BaseFolder[1 : NameLimit].
      **u**
    END
    CLEAR(Names)
    ! Compared without case, because Windows cannot extract both a.txt and A.TXT. The first
    ! record with a name claims it, even if its file then cannot be opened
    Names.EntryName = Self.StringUtils.GetEntryName(WorkQueue.ZipFileName, WorkQueue.BaseFolder, WorkQueue.IsFolder)
    IF WorkQueue.IsFolder = 1 AND Names.EntryName = '' THEN CYCLE.   ! the base folder itself: nothing to store
    COMPILE('**u**',_USTRING_)
    IF SELF.ZipApi.Utf8Names                         ! as zipOpenNewEntry stores it: an accent can be a separate character
      IF SELF.ZipApi.ConvertName(CZ_CP_UTF8, CZ_CP_UTF8, Names.EntryName, JoinedName) THEN Names.EntryName = JoinedName.
    END
    **u**
    Self.ZipApi.UpperCase(Names.EntryName)
    GET(Names, Names.EntryName)
    IF NOT ERRORCODE()
      IF WorkQueue.IsFolder = 0                      ! a repeated folder entry loses nothing
        Self.Trace('CreateZipFile: name already used in this zip, not added: ' & FileQueue.ZipFileName)
        DuplicateCount += 1
        IF DuplicateCount = 1 THEN DuplicateFile = FileQueue.ZipFileName.
      END
      CYCLE
    END
    IF CanCancel AND SELF.CheckCancel()              ! only here, where there is something to store
      Cancelled = TRUE
      BREAK
    END
    ADD(Names, Names.EntryName)
    ADD(WorkQueue)
    IF WorkQueue.IsFolder = 0
      FileCount += 1
      TotalFileSize += WorkQueue.uncompressed_size
    END
  END
  FREE(Names)

  ! Sort the queue by file size (descending) to better distribute workload
  SORT(WorkQueue, -WorkQueue.uncompressed_size)

  ! Files per thread - we'll still calculate this for backward compatibility
  FilesPerThread = RECORDS(WorkQueue) / ThreadCount
  IF FilesPerThread < 1
    FilesPerThread = 1
  END

  ErrorCount = 0
  IF NOT Cancelled THEN DO RunWorkers.

  ErrorCount += StartErrors
  IF StartErrors > 0 THEN WorkerMissing = TRUE.
  IF RECORDS(Workers) = 0 AND StartErrors = 0 AND NOT StartStopped   ! the window never opened
    ErrorCount += 1
    WorkerMissing = TRUE
  END
  IF StartStopped AND AssignedCount < RECORDS(WorkQueue) THEN Cancelled = TRUE.
  DO CollectErrors
  DO CloseZip
  IF NOT Cancelled AND NOT CloseFailed THEN DO FinishAes.
  IF Cancelled
    DO CleanUpCancel
  ELSIF TempPath
    DO ReplaceOldZip
  END

  ! Final safety net: if errors were counted (e.g. a worker thread failed to
  ! start) but no specific error code was captured, set a generic one so a
  ! non-zero return is never paired with an error code of 0 (Success).
  IF ErrorCount > 0 AND Self.Errors.GetErrorCode() = CZ_Z_OK
    Self.Errors.SetError('CreateZipFile: Completed with errors', CZ_ZIP_ERR_CREATE)
  END

  Self.Trace('CreateZipFile: End')
  RETURN ErrorCount

! Shows the window, starts the workers and waits until all of them have ended
RunWorkers ROUTINE
  OPEN(Window)
  ButtonShown = CHOOSE(Options.ShowProgress AND CanCancel AND SELF.ShowCancelButton, TRUE, FALSE)
  IF NOT ButtonShown
    DISABLE(?CancelButton)                           ! or Esc would still press it
    HIDE(?CancelButton)
    Window{PROP:Height} = 72
  END
  ACCEPT
    CASE EVENT()
    OF EVENT:Accepted
      IF FIELD() = ?CancelButton AND ButtonShown THEN SELF.Cancel().
    OF EVENT:CloseDown
      ProgramCloses = TRUE
    OF EVENT:CloseWindow
      ! Alt+F4, Shift+Esc, or Esc without a Cancel button. The window stays until the workers have
      ! ended, and only the button allows to stop
      IF NOT ProgramCloses
        IF ButtonShown THEN SELF.Cancel().
        CYCLE
      END
    OF EVENT:OpenWindow
      ! Initialize progress bar once window is visible
      IF Options.ShowProgress
        ?PROGRESS1{PROP:RangeLow}  = 0
        ?PROGRESS1{PROP:RangeHigh} = FileCount
        ?PROGRESS1{PROP:Progress}  = 0
        DISPLAY(?PROGRESS1)
      ELSE
        Window{prop:hide} = TRUE
      END
      

      ! Initialize and start threads
      LOOP i = 1 TO ThreadCount
        IF CanCancel AND SELF.CheckCancel()
          StartStopped = TRUE
          BREAK
        END
        td &= NEW ZipWorkerClass
        IF td &= NULL
          Self.Trace('Error newing data class')
          StartErrors += 1
          CYCLE
        END

        ! Pass total file size to InitThreadData for better workload distribution
        td.InitThreadData(zipFH, ZipMutex, WorkQueue, i, FilesPerThread, ThreadCount, self, TotalFileSize)
        IF CanCancel THEN td.CancelFlag &= SELF.CancelRequest.
        IF NOT td.FileQueue &= NULL THEN AssignedCount += RECORDS(td.FileQueue).
        CLEAR(Workers)
        Workers.Ref &= td
        Workers.ThreadNo = START(ProcessFilesThread, 32000, ADDRESS(td), i)
        ADD(Workers)

        IF Workers.ThreadNo = 0
          ! No thread will ever report for this worker, so report for it
          Self.Trace('Failed to start thread ' & i) 
          td.ErrorCount += 1
          td.Finished = TRUE
        ELSE
          Self.Trace('Thread ' & i & ' started') 
        END
      END

    END

    ! The workers send no events: a NOTIFY goes to whichever window is on top of
    ! this thread, which could be the caller's own. The timer keeps this running.
    DO CheckWorkers
    IF CanCancel AND SELF.CheckCancel() AND ButtonShown AND ?CancelButton{PROP:Disable} = FALSE
      ?CancelButton{PROP:Text} = 'Cancelling...'
      DISABLE(?CancelButton)
    END
    IF Options.ShowProgress AND ?PROGRESS1{PROP:Progress} <> FilesDone
      ?PROGRESS1{PROP:Progress} = FilesDone
      DISPLAY(?PROGRESS1)
    END
    IF AllFinished THEN BREAK.
  END

  ! Never go on while a worker thread is running: it uses the zip handle, the
  ! mutex and its worker object. Normally this is over at once, but ACCEPT can
  ! also end early, for example when the application is closing. Then a thread that
  ! was just started has to be resumed: normally it only begins to run in ACCEPT.
  IF NOT AllFinished
    LOOP i = 1 TO RECORDS(Workers)
      GET(Workers, i)
      td &= Workers.Ref
      IF NOT td.Finished THEN RESUME(Workers.ThreadNo).
    END
  END
  LOOP i = 1 TO RECORDS(Workers)
    GET(Workers, i)
    td &= Workers.Ref
    LOOP UNTIL td.Finished
      IF CanCancel THEN SELF.CheckCancel().
      SELF.ZipApi.Sleep(1)
    END
    ErrorCount += td.ErrorCount
    IF NOT td.Ran THEN WorkerMissing = TRUE.
    IF td.Stopped THEN Cancelled = TRUE.
    IF td.CutFile THEN CutFile = td.CutFile.
    IF NOT td.Writer &= NULL
      IF td.Writer.WriteFailed THEN WriteFailed = TRUE.
    END
    Self.Trace('CreateZipFile: Thread ' & i & ': ' & FORMAT(td.ElapsedTime, @n5.2) & ' seconds, ' & RECORDS(td.FileQueue) & ' files, ' & td.ErrorCount & ' errors')
  END
  CLOSE(Window)

! Takes the error code from the workers, and disposes them
CollectErrors ROUTINE
  ! Each worker records errors on its OWN ZipErrorClass instance, which is
  ! disposed with the worker. Surface the first worker error on the main class
  ! BEFORE disposing the thread data, so the caller's GetErrorCode()/
  ! GetErrorMessage() report the real cause (e.g. a file still open for output
  ! -> CZ_ZIP_ERR_FILE_OPEN) instead of leaving the code at 0 (Success).
  IF Self.Errors.GetErrorCode() = CZ_Z_OK
    LOOP i = 1 TO RECORDS(Workers)
      GET(Workers, i)
      td &= Workers.Ref
      IF NOT td.Errors &= NULL
        IF td.Errors.GetErrorCode() <> CZ_Z_OK
          ! The first error counts, but an incomplete entry in the zip matters more
          IF Self.Errors.GetErrorCode() = CZ_Z_OK OR td.Errors.GetErrorCode() = CZ_ZIP_ERR_INCOMPLETE
            Self.Errors.SetError('CreateZipFile: Worker thread ' & i, td.Errors.GetErrorCode())
            Self.ErrorFile = td.ErrorFile
          END
          IF Self.Errors.GetErrorCode() = CZ_ZIP_ERR_INCOMPLETE THEN BREAK.
        END
      END
    END
  END

  ErrorCount += DuplicateCount
  IF DuplicateCount > 0 AND Self.Errors.GetErrorCode() = CZ_Z_OK
    Self.Errors.SetError('CreateZipFile: ' & DuplicateCount & ' file(s) with a name that is already used', CZ_ZIP_ERR_DUPLICATE)
    Self.ErrorFile = DuplicateFile
  END

  ! Dispose this call's workers
  LOOP i = 1 TO RECORDS(Workers)
    GET(Workers, i)
    td &= Workers.Ref
    DISPOSE(td)
  END
  FREE(Workers)

CloseZip ROUTINE
  IF NOT ZipMutex &= NULL
    ZipMutex.Kill()
    ZipMutex &= NULL
  END

  IF Cancelled THEN ZipComment = ''.                 ! a zip that was added to keeps its own comment
  ! zipClose writes the central directory: if it fails the archive is unreadable
  IF SELF.ZipApi.zipClose(zipFH, ZipComment) <> CZ_ZIP_OK
    CloseFailed = TRUE
    ErrorCount += 1
    IF Self.Errors.GetErrorCode() = CZ_Z_OK          ! keep an earlier write error: it is the cause
      Self.Errors.SetError('CreateZipFile: zipClose failed', CZ_ZIP_ERR_FILE_CLOSE)
    END
  END

! The last pass for entries with AES: see ZipWriterClass.FinishAes. Also each time files are
! added to a zip, whatever their encryption: that completes a zip where this pass was
! interrupted. It takes a fraction of a second, and a cancel does not stop it
FinishAes ROUTINE
  DATA
PassResult  LONG,AUTO
  CODE
  IF Self.Options.Encryption <> CZ_ZIP_ENCRYPT_AES256 AND AppendMode <> CZ_ZIP_APPEND_STATUS_ADDINZIP THEN EXIT.
  IF TempPath
    PassResult = SELF.Writer.FinishAes(TempPath, 0)
  ELSE
    PassResult = SELF.Writer.FinishAes(FullPath, CHOOSE(AppendMode = CZ_ZIP_APPEND_STATUS_ADDINZIP AND FirstPos > 0, FirstPos, 0))
  END
  ! Without AES there is nothing of this call that could have gone wrong
  IF PassResult <> 0 AND Self.Options.Encryption = CZ_ZIP_ENCRYPT_AES256
    CloseFailed = TRUE                               ! so an existing zip is not replaced
    ErrorCount += 1
    IF Self.Errors.GetErrorCode() = CZ_Z_OK
      Self.Errors.SetError('CreateZipFile: the last step for AES failed', PassResult)
    END
  END

!--------------------------------------------------------------------
! PrepareReplace - Prepares writing to a temporary file instead of an existing zip
!
! TempPath stays blank, and CanCancel becomes FALSE, if the existing zip has to be
! written directly: a temporary file cannot be created in its folder, or the zip
! cannot be replaced, because another program has it open for example. Links are
! written directly too, so that the file they lead to is updated.
!
! The existing zip stays open until it is replaced. So nothing else can open it in
! a way that prevents that, and it cannot be added to the new zip by accident.
!--------------------------------------------------------------------
PrepareReplace ROUTINE
  DATA
Attributes  LONG,AUTO
Handle      LONG,AUTO
  CODE
  IF NOT CanCancel THEN EXIT.                        ! the full path is not known
  CanCancel = FALSE
  Attributes = SELF.ZipApi.GetFileAttributes(FullPath)
  IF Attributes = -1 OR BAND(Attributes, CZ_FILE_ATTRIBUTE_REPARSE_POINT + CZ_FILE_ATTRIBUTE_DIRECTORY) <> 0 THEN EXIT.
  OldHandle = SELF.ZipApi.CreateFile(FullPath, BOR(CZ_GENERIC_WRITE, CZ_DELETE_ACCESS), CZ_FILE_SHARE_READ_WRITE,,CZ_OPEN_EXISTING, 0, CZ_NULL)
  IF OldHandle = CZ_INVALID_HANDLE_VALUE THEN EXIT.
  IF SELF.ZipApi.GetFileLinks(OldHandle) = 1
    Handle = SELF.Reader.CreateTempFile(FullPath, TempPath)
    IF Handle <> CZ_INVALID_HANDLE_VALUE
      SELF.ZipApi.CloseFile(Handle)
      CanCancel = TRUE
      EXIT
    END
  END
  DO ReleaseOldZip
  Self.Trace('CreateZipFile: the existing file is written directly, so this cannot be cancelled')

ReleaseOldZip ROUTINE
  IF OldHandle <> CZ_INVALID_HANDLE_VALUE
    SELF.ZipApi.CloseFile(OldHandle)
    OldHandle = CZ_INVALID_HANDLE_VALUE
  END

! Leaves the existing zip as it was
DropTempFile ROUTINE
  DO ReleaseOldZip
  IF TempPath
    IF NOT SELF.ZipApi.DeleteFile(TempPath)
      Self.Trace('CreateZipFile: Could not delete temporary file [' & TempPath & ']')
    END
    TempPath = ''
  END

! Puts the new zip in place of the existing one, unless it is not a usable zip. A file
! that could not be opened does not prevent that: the error tells that it is missing
ReplaceOldZip ROUTINE
  DO ReleaseOldZip
  IF WriteFailed                                     ! the disk is full, for example
    Self.Errors.SetError('CreateZipFile: writing failed, the existing zip is kept', CZ_ZIP_ERR_FILE_WRITE)
    Self.ErrorFile = FileToZip
  ELSIF CloseFailed OR Self.Errors.GetErrorCode() = CZ_ZIP_ERR_INCOMPLETE
    Self.Trace('CreateZipFile: the new zip is not complete, the existing zip is kept')
  ELSIF WorkerMissing
    Self.Errors.SetError('CreateZipFile: a worker did not run, the existing zip is kept', CZ_ZIP_ERR_CREATE)
    Self.ErrorFile = FileToZip
  ELSE
    IF SELF.Reader.MoveIntoPlace(TempPath, FullPath, UZ_MOVEFILE_REPLACE) THEN EXIT.
    ErrorCount += 1
    Self.Errors.SetError('CreateZipFile: the existing zip could not be replaced', CZ_ZIP_ERR_FILE_WRITE)
    Self.ErrorFile = FileToZip
    IF SELF.Reader.MovedOldFile
      ! The existing zip now has this name, and could not get its own name back. Keep both files
      Self.ErrorFile = SELF.Reader.MovedOldFile
      Self.Trace('CreateZipFile: the new zip is [' & TempPath & ']')
      EXIT
    END
  END
  DO DropTempFile

! Deletes a new zip, or takes the entry that was cut short out of a zip that was added to
CleanUpCancel ROUTINE
  DATA
Tries       LONG,AUTO
Clean       BYTE(FALSE)
  CODE
  ErrorCount += 1
  IF TempPath
    DO DropTempFile
    Clean = TRUE
  ELSIF AppendMode = CZ_ZIP_APPEND_STATUS_ADDINZIP
    IF CloseFailed
      Self.Errors.SetError('CreateZipFile: zipClose failed after a cancel', CZ_ZIP_ERR_FILE_CLOSE)
      Self.ErrorFile = ''
    ELSE
      IF CutFile
        IF NOT SELF.Writer.RemoveLastEntry(FullPath, FirstPos)
          Self.Errors.SetError('CreateZipFile: cancelled, but an incomplete entry is left', CZ_ZIP_ERR_INCOMPLETE)
          Self.ErrorFile = CutFile
        END
      END
      ! The files that were completely added stay in the zip
      DO FinishAes
      IF CloseFailed
        Self.Errors.SetError('CreateZipFile: cancelled, and the last step for AES failed', CZ_ZIP_ERR_FILE_CLOSE)
        Self.ErrorFile = ''
      ELSIF Self.Errors.GetErrorCode() <> CZ_ZIP_ERR_INCOMPLETE
        Clean = TRUE                                 ! an earlier file can also have failed halfway
      END
    END
  ELSE
    LOOP Tries = 1 TO 10                             ! a virus scanner can have it open for a moment
      IF SELF.ZipApi.DeleteFile(FullPath) THEN Clean = TRUE ; BREAK.
      SELF.ZipApi.Sleep(50)
    END
    IF NOT Clean
      Self.Errors.SetError('CreateZipFile: cancelled, but the zip could not be deleted', CZ_ZIP_ERR_INCOMPLETE)
      Self.ErrorFile = FileToZip
    END
  END
  IF Clean
    Self.Errors.SetError('CreateZipFile: cancelled', CZ_ZIP_ERR_CANCELLED)
    Self.ErrorFile = ''
  END

CheckWorkers ROUTINE
  AllFinished = CHOOSE(StartStopped OR RECORDS(Workers) + StartErrors >= ThreadCount, TRUE, FALSE)
  FilesDone = 0
  LOOP w = 1 TO RECORDS(Workers)
    GET(Workers, w)
    td &= Workers.Ref
    IF NOT td.Finished THEN AllFinished = FALSE.
    FilesDone += td.FilesDone
  END

  
!--------------------------------------------------------------------
! AddFilesToThreadQueue - Adds files to a thread's queue
!
! Parameters:
!   ThreadData - Reference to the ThreadData object
!   FileQueue - Source queue containing files to add
!   StartIdx - Starting index in the source queue
!   EndIdx - Ending index in the source queue
!
! Returns:
!   Number of files added
!--------------------------------------------------------------------
ZipToolsClass.AddFilesToThreadQueue   PROCEDURE(*ZipWorkerClass ThreadData, *ZipQueueType FileQueue, LONG StartIdx, LONG EndIdx)
i                                   LONG
FilesAdded                          LONG
  CODE
  ! Only log in debug mode
  Self.Trace('AddFilesToThreadQueue: Adding files from index ' & StartIdx & ' to ' & EndIdx) 

  ! Quick validation
  IF ThreadData &= NULL OR ThreadData.FileQueue &= NULL
    RETURN 0
  END
  
  ! Ensure indices are valid
  IF StartIdx < 1 OR EndIdx > RECORDS(FileQueue) OR StartIdx > EndIdx
    RETURN 0
  END
  
  ! Add files to the thread's queue
  FilesAdded = 0
  LOOP i = StartIdx TO EndIdx
    GET(FileQueue, i)
    IF ERRORCODE()
      CYCLE
    END
    
    ! Add to thread's queue
    CLEAR(ThreadData.FileQueue)
    ThreadData.FileQueue.ZipFileName = FileQueue.ZipFileName
    ThreadData.FileQueue.version = FileQueue.version
    ThreadData.FileQueue.version_needed = FileQueue.version_needed
    ThreadData.FileQueue.flag = FileQueue.flag
    ThreadData.FileQueue.compression_method = FileQueue.compression_method
    ThreadData.FileQueue.crc = FileQueue.crc
    ThreadData.FileQueue.compressed_size = FileQueue.compressed_size
    ThreadData.FileQueue.uncompressed_size = FileQueue.uncompressed_size
    ThreadData.FileQueue.ZipFileDate = FileQueue.ZipFileDate
    ThreadData.FileQueue.ZipFileTime = FileQueue.ZipFileTime
    ThreadData.FileQueue.IsFolder = FileQueue.IsFolder
    ThreadData.FileQueue.BaseFolder = FileQueue.BaseFolder
    ADD(ThreadData.FileQueue)
    FilesAdded += 1
  END
  
  ! Only log in debug mode
  Self.Trace('AddFilesToThreadQueue: Added ' & FilesAdded & ' files to thread queue') 
  RETURN FilesAdded
  
!--------------------------------------------------------------------
! AddFilesToThreadQueueBySize - Adds files to a thread's queue based on file size
!
! This method distributes files to threads based on file size rather than count,
! ensuring each thread processes approximately the same amount of data.
!
! Parameters:
!   ThreadData - Reference to the ThreadData object
!   FileQueue - Source queue containing files to add
!   ThreadNum - Thread number (1-based)
!   ThreadCount - Total number of threads
!   TotalFileSize - Total size of all files in bytes
!
! Returns:
!   Number of files added
!--------------------------------------------------------------------
ZipToolsClass.AddFilesToThreadQueueBySize PROCEDURE(*ZipWorkerClass ThreadData, *ZipQueueType FileQueue, LONG ThreadNum, LONG ThreadCount, ULONG TotalFileSize)
i                                   LONG
j                                   LONG
FilesAdded                          LONG
BytesPerThread ULONG                 ! Target bytes per thread
CurrentThreadSize ULONG              ! Current bytes assigned to this thread
ThreadSizes ULONG,DIM(8)  ! Track sizes for all threads
ThreadAssignments LONG,DIM(RECORDS(FileQueue))  ! Track which thread each file is assigned to
BestThreadIdx LONG                   ! Thread with smallest current size
SmallestSize ULONG                   ! Size of the thread with smallest workload
  CODE
  ! Only log in debug mode
  Self.Trace('AddFilesToThreadQueueBySize: Distributing files by size for thread ' & ThreadNum & ' of ' & ThreadCount)
  
  ! Quick validation
  IF ThreadData &= NULL OR ThreadData.FileQueue &= NULL
    RETURN 0
  END
  
  ! Calculate target bytes per thread
  BytesPerThread = TotalFileSize / ThreadCount
  Self.Trace('AddFilesToThreadQueueBySize: Total bytes: ' & TotalFileSize & ', Target per thread: ' & BytesPerThread)
  
  ! Initialize thread size tracking
  LOOP i = 1 TO ThreadCount
    ThreadSizes[i] = 0
  END
  
  ! First pass: Assign files to threads using a greedy algorithm
  ! Always assign to the thread with the smallest current size
  LOOP i = 1 TO RECORDS(FileQueue)
    GET(FileQueue, i)
    IF ERRORCODE()
      CYCLE
    END

    ! Find thread with smallest current size
    SmallestSize = 4294967295  ! ULONG max value
    BestThreadIdx = 1
    LOOP j = 1 TO ThreadCount
      IF ThreadSizes[j] < SmallestSize
        SmallestSize = ThreadSizes[j]
        BestThreadIdx = j
      END
    END
    
    ! Assign file to this thread
    ThreadAssignments[i] = BestThreadIdx
    ThreadSizes[BestThreadIdx] += FileQueue.uncompressed_size
  END
  
  ! Second pass: Add files assigned to this thread to its queue
  FilesAdded = 0
  LOOP i = 1 TO RECORDS(FileQueue)
    IF ThreadAssignments[i] <> ThreadNum
      CYCLE  ! Skip files not assigned to this thread
    END
    
    GET(FileQueue, i)
    IF ERRORCODE()
      CYCLE
    END

    ! Add to thread's queue
    CLEAR(ThreadData.FileQueue)
    ThreadData.FileQueue.ZipFileName = FileQueue.ZipFileName
    ThreadData.FileQueue.version = FileQueue.version
    ThreadData.FileQueue.version_needed = FileQueue.version_needed
    ThreadData.FileQueue.flag = FileQueue.flag
    ThreadData.FileQueue.compression_method = FileQueue.compression_method
    ThreadData.FileQueue.crc = FileQueue.crc
    ThreadData.FileQueue.compressed_size = FileQueue.compressed_size
    ThreadData.FileQueue.uncompressed_size = FileQueue.uncompressed_size
    ThreadData.FileQueue.ZipFileDate = FileQueue.ZipFileDate
    ThreadData.FileQueue.ZipFileTime = FileQueue.ZipFileTime
    ThreadData.FileQueue.IsFolder = FileQueue.IsFolder
    ThreadData.FileQueue.BaseFolder = FileQueue.BaseFolder
    ADD(ThreadData.FileQueue)
    FilesAdded += 1
  END
  
  ! Log thread assignment results
  Self.Trace('AddFilesToThreadQueueBySize: Thread ' & ThreadNum & ' assigned ' & FilesAdded & ' files, ' & ThreadSizes[ThreadNum] & ' bytes')
  
  RETURN FilesAdded
  




!--------------------------------------------------------------------
! ProcessFilesThread - Thread procedure for processing files in parallel
!
! Parameters:
!   pAddr - Address of the ZipWorkerClass object
!   ThreadNo - Thread number (1-based)
!
! This procedure is executed by each worker thread to process its assigned
! files. It handles file compression, CRC calculation, and adding files to
! the ZIP archive with appropriate synchronization.
!--------------------------------------------------------------------
ProcessFilesThread    PROCEDURE(String pAddr, STRING ThreadNo )
! Thread-local variables for processing files
i                       LONG
Result                  LONG
ThreadContext           &ZipWorkerClass
CMsg                    CSTRING(256)
ThreadNum               LONG
ProcessedFiles          LONG
RecordQueueCount        LONG
zip_fileinfo            LIKE(zip_fileinfo_s)
STime                   STRING(8),AUTO
RelativePath            CSTRING(CZ_NAME_SIZE+1)
UseStoreMethod          BYTE
CompressionLevel        LONG        ! Adaptive compression level
FileHandle              LONG
FileSize                REAL                         ! can be over 4 GB
DosTime                 ULONG                        ! modified time of the file, in ZIP format
NoData                  STRING(1)                    ! for folders
czFileName              CSTRING(CZ_NAME_SIZE)
FileUtility            ZipFileUtilitiesClass
FileExt                CSTRING(10)  ! For storing file extension

  CODE
  ThreadNum = ThreadNo + 0
  
  ! Convert the address string to a reference to the ZipWorkerClass
  ThreadContext &= pAddr + 0
  
  IF ThreadContext &= NULL THEN RETURN.  ! cannot happen: the caller only starts existing workers
  
  ! A failed NEW leaves one of these NULL
  IF ThreadContext.FileQueue &= NULL OR ThreadContext.ZipApi &= NULL OR ThreadContext.Writer &= NULL OR |
     ThreadContext.Errors &= NULL OR ThreadContext.StringUtils &= NULL OR |
     ThreadContext.Writer.ZipApi &= NULL OR ThreadContext.Writer.StringUtils &= NULL
    ThreadContext.ErrorCount += 1
    ThreadContext.Finished = TRUE            ! must be the last use of ThreadContext
    RETURN
  END
  ThreadContext.Ran = TRUE

  ! Record thread start time
  ThreadContext.StartTime = CLOCK()
  ThreadContext.Trace('Thread ' & ThreadNum & ' starting at ' & FORMAT(ThreadContext.StartTime, @T8))
  
    
  
  IF ThreadNum > 0
    ThreadContext.ThreadNumber = ThreadNum
  END
  
  RecordQueueCount = RECORDS(ThreadContext.FileQueue)
  IF RecordQueueCount = 0
    ThreadContext.Finished = TRUE            ! must be the last use of ThreadContext
    RETURN
  END
  
  ThreadContext.Writer.Options = ThreadContext.Options
  ThreadContext.Writer.CancelFlag &= ThreadContext.CancelFlag
  LOOP i = 1 TO RecordQueueCount
    IF ThreadContext.Stopping()
      ThreadContext.Stopped = TRUE
      BREAK
    END
    GET(ThreadContext.FileQueue, i)
    IF ERRORCODE()
      CYCLE
    END
    
    DosTime = 0

    ThreadContext.Trace('CreateZipFile: Processing file ' & ThreadContext.FileQueue.ZipFileName)

    czFileName = ThreadContext.FileQueue.ZipFileName

    IF ThreadContext.FileQueue.IsFolder = 1
      Result = 0                                   ! nothing to read: only a name ending in "/" is written
      UseStoreMethod = TRUE
      ThreadContext.Writer.CompressionLevel = CZ_Z_DEFAULT_LEVEL     ! not the level of the previous file
      FileHandle = ThreadContext.ZipApi.CreateFile(czFileName, CZ_FILE_READ_ATTRIBUTES, CZ_FILE_SHARE_ALL,,CZ_OPEN_EXISTING, CZ_FILE_FLAG_BACKUP_SEMANTICS, 0)
      IF FileHandle <> CZ_INVALID_HANDLE_VALUE
        DosTime = ThreadContext.ZipApi.GetFileDosTime(FileHandle)
        ThreadContext.ZipApi.CloseFile(FileHandle)
        FileHandle = CZ_INVALID_HANDLE_VALUE
      END
    ELSE
      ! The file stays open, and closed to writers, until it is in the zip
      FileHandle = ThreadContext.ZipApi.CreateFile(czFileName, CZ_GENERIC_READ, CZ_FILE_SHARE_READ,,CZ_OPEN_EXISTING, 0, 0)
      IF FileHandle = CZ_INVALID_HANDLE_VALUE
        Result = CZ_ZIP_ERR_FILE_OPEN
      ELSE
        Result = 0
        DosTime = ThreadContext.ZipApi.GetFileDosTime(FileHandle)
        FileSize = ThreadContext.ZipApi.GetFileSize64(FileHandle)
        IF FileSize < 0
          ThreadContext.Trace('GetFileSize64 failed, File=' & czFileName)
          Result = CZ_ZIP_ERR_FILE_READ
        ELSE
          DO ChooseCompression
          IF ThreadContext.CompBuf &= NULL           ! one buffer, used for every file of this worker
            ThreadContext.CompBuf &= NEW STRING(CZ_ZIP_PIECE_SIZE)
            IF ThreadContext.CompBuf &= NULL
              Result = CZ_ZIP_ERR_ALLOC
            ELSE
              ThreadContext.CompCap = SIZE(ThreadContext.CompBuf)
            END
          END
        END
      END
    END



    
   IF Result <> 0
     DO CloseSource
     DO NoteError
     ThreadContext.FilesDone += 1
     CYCLE
   END
   
   ! ---- Phase B: Write to ZIP ----
   STime = FORMAT(ThreadContext.FileQueue.ZipFileTime, @T4)
   zip_fileinfo.tmz_date.tm_hour = STime[1:2]
   zip_fileinfo.tmz_date.tm_min  = STime[4:5]
   zip_fileinfo.tmz_date.tm_sec  = STime[7:8]
   zip_fileinfo.tmz_date.tm_mday = DAY(ThreadContext.FileQueue.ZipFileDate)
   zip_fileinfo.tmz_date.tm_mon  = MONTH(ThreadContext.FileQueue.ZipFileDate) - 1
   zip_fileinfo.tmz_date.tm_year = YEAR(ThreadContext.FileQueue.ZipFileDate) 
   ! The file's own time wins. The queue's time comes from DIRECTORY(), which uses
   ! today's clock offset; it only counts when dosDate is 0
   zip_fileinfo.dosDate          = DosTime
   ! zip_fileinfo.flag is not used in this implementation
   zip_fileinfo.internal_fa      = 0
   zip_fileinfo.external_fa      = CHOOSE(ThreadContext.FileQueue.IsFolder = 1, CZ_FILE_ATTRIBUTE_DIRECTORY, 0)

   ! Relative path. CreateZipFile has put the base folder to use in the record
   RelativePath = ThreadContext.StringUtils.GetEntryName(ThreadContext.FileQueue.ZipFileName, |
     ThreadContext.FileQueue.BaseFolder, ThreadContext.FileQueue.IsFolder)

   ! The zip is locked inside AddFileToZip
   IF ThreadContext.FileQueue.IsFolder = 1
     Result = ThreadContext.Writer.AddFileToZip(ThreadContext.ZipHandle, RelativePath, zip_fileinfo, |
       CZ_INVALID_HANDLE_VALUE, 0, NoData, ThreadContext.ZipMutex, UseStoreMethod)
   ELSE
     Result = ThreadContext.Writer.AddFileToZip(ThreadContext.ZipHandle, RelativePath, zip_fileinfo, |
       FileHandle, FileSize, ThreadContext.CompBuf, ThreadContext.ZipMutex, UseStoreMethod)
   END
   DO CloseSource
   IF Result = CZ_ZIP_ERR_INCOMPLETE AND ThreadContext.Stopping() THEN ThreadContext.Stopped = TRUE.   ! the cancel can be the reason
   IF Result = CZ_ZIP_ERR_CANCELLED
     ThreadContext.Stopped = TRUE
     IF ThreadContext.Writer.EntryCut THEN ThreadContext.CutFile = ThreadContext.FileQueue.ZipFileName.
     BREAK
   END
   IF Result <> 0 THEN DO NoteError.

   ProcessedFiles += 1
   IF ThreadContext.FileQueue.IsFolder = 0 THEN ThreadContext.FilesDone += 1.   ! shown by the caller's timer
 END  ! End of LOOP i = 1 TO RecordQueueCount
 
 ! Record thread end time and calculate elapsed time
 ThreadContext.EndTime = CLOCK()
 ThreadContext.ElapsedTime = (ThreadContext.EndTime - ThreadContext.StartTime) / 100  ! Convert to seconds
 
 ThreadContext.Trace('Thread ' & ThreadNum & ' completed at ' & FORMAT(ThreadContext.EndTime, @T8))
 ThreadContext.Trace('Thread ' & ThreadNum & ' elapsed time: ' & FORMAT(ThreadContext.ElapsedTime, @n5.2) & ' seconds')
 ThreadContext.Trace('Thread ' & ThreadNum & ' processed ' & ProcessedFiles & ' files')
 
 ThreadContext.Finished = TRUE            ! must be the last use of ThreadContext
 RETURN

CloseSource ROUTINE
  IF FileHandle <> CZ_INVALID_HANDLE_VALUE
    ThreadContext.ZipApi.CloseFile(FileHandle)
    FileHandle = CZ_INVALID_HANDLE_VALUE
  END

! Counts a failed file. The first error is kept, unless a later one left an
! incomplete entry in the zip: that is the one the caller must know about.
NoteError ROUTINE
  ThreadContext.Trace('CreateZipFile: error ' & Result & ' for ' & ThreadContext.FileQueue.ZipFileName)
  IF ThreadContext.ErrorCount = 0 OR Result = CZ_ZIP_ERR_INCOMPLETE
    ThreadContext.Errors.SetError('CreateZipFile: ' & ThreadContext.FileQueue.ZipFileName, Result)
    ThreadContext.ErrorFile = ThreadContext.FileQueue.ZipFileName
  END
  ThreadContext.ErrorCount += 1

!---------------------------------------------------------------------------
! Adaptive Compression Strategy. Uses the size of the opened file, because
! the size in the queue is set by the caller and can be missing.
!
! Rules:
! 1. If file extension is one of the already-compressed formats: use STORE method (no compression)
! 2. If file is <1 KB: use STORE method
! 3. If file extension is TXT, XML, HTML, CSS, JS, CSV, LOG: use level 9 (maximum compression)
! 4. If file size is >50 MB and extension is EXE, DLL, BIN: use level 1 (fastest)
! 5. Otherwise: use level 6 (balanced default)
!---------------------------------------------------------------------------
ChooseCompression ROUTINE
  FileExt = ThreadContext.StringUtils.GetFileExtension(ThreadContext.FileQueue.ZipFileName)
  UseStoreMethod = FALSE
  CompressionLevel = CZ_Z_DEFAULT_LEVEL
  CASE FileExt
  OF   'PNG'  OROF 'JPG' OROF 'JPEG' OROF 'GIF'
  OROF 'ZIP'  OROF 'RAR' OROF 'MP3'  OROF 'MP4'
  OROF 'PACK' OROF 'JAR' OROF 'APK'  OROF 'AAC'
  OROF 'WEBP' OROF 'PDF' OROF 'DOCX' OROF 'XLSX'
  OROF 'PPTX' OROF 'OGG' OROF '7Z'   OROF 'BZ2'
  OROF 'GZ'   OROF 'TGZ' OROF 'EPUB' OROF 'MOBI'
    UseStoreMethod = TRUE
  OF   'TXT'  OROF 'XML' OROF 'HTML' OROF 'CSS'
  OROF 'JS'   OROF 'CSV' OROF 'LOG'
    CompressionLevel = CZ_Z_BEST_COMPRESSION
  OF   'EXE'  OROF 'DLL' OROF 'BIN'
    IF FileSize > 52428800 THEN CompressionLevel = CZ_Z_BEST_SPEED.
  END
  IF FileSize < 1024 THEN UseStoreMethod = TRUE.
  IF UseStoreMethod THEN CompressionLevel = CZ_Z_DEFAULT_LEVEL.    ! else the header flags would claim level 9
  ThreadContext.Writer.CompressionLevel = CompressionLevel
  ThreadContext.Trace('CreateZipFile: Store=' & UseStoreMethod & ' Level=' & CompressionLevel & ' for ' & ThreadContext.FileQueue.ZipFileName)
