!=============================================================
! ZipToolsWClass - ZipToolsClass for file names in Unicode
!
! The methods turn the names into UTF-8, call the method of ZipToolsClass with the
! same name, and turn the names it returns back. ZipApiWrapper.Utf8Names tells the
! rest of the library that names are UTF-8: it is only set while such a call runs.
!=============================================================
          MEMBER
          MAP
  COMPILE('**u**',_USTRING_)
            wz_ToUtf8(*ZipQueueWType Source, *ZipQueueType Dest, <*ZipApiWrapper Api>)
            wz_Join(*ZipApiWrapper Api, *CSTRING AnyName)
            wz_AddFolder(USTRING Folder, *ZipQueueWType FileQueue, *USTRING BasePath)
            wz_FileSize(REAL Size),ULONG
            MODULE('Windows')
              wz_GetCurrentDirectory(ULONG nBufferLength, LONG lpBuffer),ULONG,PROC,PASCAL,RAW,NAME('GetCurrentDirectoryW')
              wz_SetCurrentDirectory(LONG lpPathName),BOOL,PROC,PASCAL,RAW,NAME('SetCurrentDirectoryW')
            END
  **u**
          END
  INCLUDE('ZipToolsWClass.inc'),ONCE
  COMPILE('**u**',_USTRING_)

WZ_EXTRACT        EQUATE(1)                        ! For ReadWith
WZ_PATTERN        EQUATE(2)
WZ_QUEUE          EQUATE(3)
WZ_TEST           EQUATE(4)

WZ_ATTRIBUTES     EQUATE(ff_:NORMAL+ff_:HIDDEN+ff_:SYSTEM+ff_:DIRECTORY)
WZ_MAX_PATH       EQUATE(259)                      ! The longest path that Windows opens

! Copies the records of Source. With Api the letters with accents get their usual form,
! as in the names of a ZIP. Without it a name stays exactly as it is, as on the disk.
! The record buffer and the position of Source do not change
wz_ToUtf8 PROCEDURE(*ZipQueueWType Source, *ZipQueueType Dest, <*ZipApiWrapper Api>)
Saved             LIKE(ZipQueueWType)
SavedPointer      LONG,AUTO
i                 LONG,AUTO
  CODE
  Saved :=: Source
  SavedPointer = POINTER(Source)
  LOOP i = 1 TO RECORDS(Source)
    GET(Source, i)
    CLEAR(Dest)
    Dest :=: Source
    Dest.ZipFileName = TOANSI(Source.ZipFileName, CZ_CP_UTF8)
    Dest.BaseFolder  = TOANSI(Source.BaseFolder, CZ_CP_UTF8)
    IF NOT OMITTED(Api) THEN wz_Join(Api, Dest.ZipFileName).
    ADD(Dest)
  END
  IF SavedPointer THEN GET(Source, SavedPointer).
  Source :=: Saved

! An accent can be a part of the letter or a character of its own. The names in a ZIP are
! compared in the first form
wz_Join PROCEDURE(*ZipApiWrapper Api, *CSTRING AnyName)
Joined            CSTRING(LEN(AnyName) * 3 + 1),AUTO
  CODE
  IF AnyName = '' THEN RETURN.
  IF Api.ConvertName(CZ_CP_UTF8, CZ_CP_UTF8, AnyName, Joined) AND LEN(Joined) < SIZE(AnyName) THEN AnyName = Joined.

! Adds everything in Folder, which ends in a backslash
wz_AddFolder PROCEDURE(USTRING Folder, *ZipQueueWType FileQueue, *USTRING BasePath)
Found             QUEUE(FILE:QueueW),PRE(wzd)
                  END
AnyPath           USTRING(FILE:MaxFilePath * 2 + 2)   ! Folder and a name
ShortName         CSTRING(4)
i                 LONG,AUTO
  CODE
  AnyPath = Folder & '*.*'
  DIRECTORY(Found, AnyPath, WZ_ATTRIBUTES)
  LOOP i = 1 TO RECORDS(Found)
    GET(Found, i)
    IF LEN(Found.Name) <= 2
      ShortName = TOANSI(Found.Name, CZ_CP_UTF8)
      IF ShortName = '.' OR ShortName = '..' THEN CYCLE.
    END
    AnyPath = Folder & Found.Name
    CLEAR(FileQueue)
    FileQueue.ZipFileDate = Found.Date
    FileQueue.ZipFileTime = Found.Time
    FileQueue.BaseFolder = BasePath
    IF BAND(Found.Attrib, CZ_FILE_ATTRIBUTE_DIRECTORY) = 0
      FileQueue.ZipFileName = AnyPath
      FileQueue.uncompressed_size = wz_FileSize(Found.Size)
      ADD(FileQueue)
    ELSIF LEN(AnyPath) + 4 > WZ_MAX_PATH
      ! Windows cannot list this folder. As a file it gives an error in CreateZipFile, so
      ! nobody thinks that its files are in the ZIP
      FileQueue.ZipFileName = AnyPath
      ADD(FileQueue)
    ELSE
      AnyPath = AnyPath & '\'
      FileQueue.ZipFileName = AnyPath
      FileQueue.IsFolder = 1
      ADD(FileQueue)
      wz_AddFolder(AnyPath, FileQueue, BasePath)
    END
  END
  FREE(Found)

! The field of the queue has no room for more than 4 GB
wz_FileSize PROCEDURE(REAL Size)
  CODE
  IF Size > 4294967295 THEN RETURN 4294967295.
  RETURN Size

!--------------------------------------------------------------------
! SelectFilesToZip - Shows a dialog to select files, and adds them to the queue
!
! Returns:
!   TRUE if files were selected, FALSE if cancelled
!--------------------------------------------------------------------
ZipToolsWClass.SelectFilesToZip PROCEDURE(*ZipQueueWType FileQueue)
Found                   USTRING(10000)
CurrentPath             USTRING(FILE:MaxFilePath * 2)
IsSelected              BOOL,AUTO
  CODE
  wz_GetCurrentDirectory(SIZE(CurrentPath) / 2, ADDRESS(CurrentPath))
  IsSelected = FILEDIALOG('Pick 1 or more files to add to zip', Found, 'All Files | *.* ', FILE:KeepDir+FILE:Multi+FILE:LongName)
  wz_SetCurrentDirectory(ADDRESS(CurrentPath))
  IF IsSelected THEN SELF.AddSelectedFiles(Found, FileQueue).
  RETURN IsSelected

!--------------------------------------------------------------------
! AddSelectedFiles - Adds the result of a FILEDIALOG to the queue
!
! Parameters:
!   Found - A full file path, or 'folder|name1|name2...' for a multiple selection
!   FileQueue - Queue to add the files to, each with its full path
!--------------------------------------------------------------------
ZipToolsWClass.AddSelectedFiles PROCEDURE(*USTRING Found, *ZipQueueWType FileQueue)
FoundFiles              QUEUE(FILE:QueueW),PRE(wzs)
                        END
Path                    USTRING(FILE:MaxFilePath + 2)
FullName                USTRING(FILE:MaxFilePath * 2 + 2)
Pos                     LONG,AUTO
NameStart               LONG(1)
  CODE
  LOOP Pos = 1 TO LEN(Found) + 1
    IF Pos <= LEN(Found) AND VAL(Found[Pos]) <> 124 THEN CYCLE.   ! 124 = |
    IF NameStart = 1 AND Pos <= LEN(Found)
      Path = Found[1 : Pos - 1]
      IF Pos > 2 AND VAL(Found[Pos - 1]) <> 92 THEN Path = Path & '\'.
    ELSIF Pos > NameStart
      FullName = Path & Found[NameStart : Pos - 1]
      DO AddFile
    END
    NameStart = Pos + 1
  END
  FREE(FoundFiles)

AddFile ROUTINE
  CLEAR(FileQueue)
  FileQueue.ZipFileName = FullName
  FREE(FoundFiles)
  DIRECTORY(FoundFiles, FullName, WZ_ATTRIBUTES)
  GET(FoundFiles, 1)
  IF NOT ERRORCODE()
    FileQueue.ZipFileDate       = FoundFiles.Date
    FileQueue.ZipFileTime       = FoundFiles.Time
    FileQueue.uncompressed_size = wz_FileSize(FoundFiles.Size)
  END
  ADD(FileQueue)

!--------------------------------------------------------------------
! SelectFolderToZip - Shows a dialog to select a folder, and adds it to the queue
!
! Returns:
!   TRUE if a folder was selected, FALSE if cancelled
!--------------------------------------------------------------------
ZipToolsWClass.SelectFolderToZip PROCEDURE(*ZipQueueWType FileQueue, BYTE IncludeBaseFolder=TRUE)
FolderPath              USTRING(FILE:MaxFilePath + 1)
  CODE
  FolderPath = SELF.SelectFolder('Select a folder to add to zip', 'All Files | *.* ')
  IF LEN(FolderPath) = 0 THEN RETURN FALSE.
  SELF.AddZipFolder(FolderPath, FileQueue, IncludeBaseFolder)
  RETURN TRUE

!--------------------------------------------------------------------
! AddZipFolder - Adds a folder and everything under it to the queue
!
! Parameters:
!   FolderPath - Folder to add, with or without a backslash at the end
!   FileQueue - Queue to add to
!   IncludeBaseFolder - TRUE to keep the folder's own name in entry names
!
! Sets BaseFolderW. A drive root has no name of its own, so IncludeBaseFolder has no
! effect on it. A folder with a path that is too long for Windows is added as a file,
! so CreateZipFile reports it
!--------------------------------------------------------------------
ZipToolsWClass.AddZipFolder PROCEDURE(USTRING FolderPath, *ZipQueueWType FileQueue, BYTE IncludeBaseFolder=TRUE)
Folder                  CSTRING(CZ_NAME_SIZE + 1)      ! UTF-8
FolderW                 USTRING(FILE:MaxFilePath + 2)
BasePath                USTRING(FILE:MaxFilePath + 1)
Pos                     LONG,AUTO
  CODE
  IF LEN(FolderPath) = 0 THEN RETURN.                  ! No folder: leave FileQueue and BaseFolderW as they are
  SELF.SetUtf8(TRUE)
  Folder = TOANSI(FolderPath, CZ_CP_UTF8)
  IF NOT SELF.ZipApi.EndsInBackslash(Folder) THEN Folder = Folder & '\'.
  Folder = SELF.StringUtils.ResolvePath(Folder)        ! C:\a\b\.. is C:\a, whose name is "a"
  FolderW = TOUNICODE(Folder, CZ_CP_UTF8)
  BasePath = FolderW
  IF IncludeBaseFolder
    ! The base path is the parent: cut back to the backslash before the last one
    Pos = SELF.ZipApi.LastBackslash(SUB(Folder, 1, LEN(Folder) - 1))
    IF Pos
      Folder = Folder[1 : Pos]
      BasePath = TOUNICODE(Folder, CZ_CP_UTF8)
    END
  END
  SELF.SetUtf8(FALSE)
  SELF.BaseFolderW = BasePath

  IF LEN(FolderW) + 3 > WZ_MAX_PATH
    CLEAR(FileQueue)
    FileQueue.ZipFileName = FolderW[1 : LEN(FolderW) - 1]
    FileQueue.BaseFolder = BasePath
    ADD(FileQueue)
  ELSE
    ! When the base path is the folder itself, the folder has no entry name, so it is not added
    IF LEN(BasePath) <> LEN(FolderW)
      CLEAR(FileQueue)
      FileQueue.ZipFileName = FolderW
      FileQueue.ZipFileDate = TODAY()
      FileQueue.ZipFileTime = CLOCK()
      FileQueue.IsFolder = 1
      FileQueue.BaseFolder = BasePath
      ADD(FileQueue)
    END
    wz_AddFolder(FolderW, FileQueue, BasePath)
  END
  CLEAR(FileQueue)                                     ! a caller may reuse the buffer: it must not keep this BaseFolder

! Shows a dialog to select a folder. Returns its path, blank if cancelled
ZipToolsWClass.SelectFolder PROCEDURE(USTRING Title, USTRING FileTypeSelection)
FolderPath              USTRING(FILE:MaxFilePath + 1)
CurrentPath             USTRING(FILE:MaxFilePath * 2)
  CODE
  wz_GetCurrentDirectory(SIZE(CurrentPath) / 2, ADDRESS(CurrentPath))
  IF NOT FILEDIALOG(Title, FolderPath, FileTypeSelection, FILE:KeepDir+FILE:Directory+FILE:LongName) THEN CLEAR(FolderPath).
  wz_SetCurrentDirectory(ADDRESS(CurrentPath))
  RETURN FolderPath

! Shows a dialog to select one file. FileTypeSelection is, for example,
! 'ZIP Files|*.zip|All Files|*.*'. Returns its path, blank if cancelled
ZipToolsWClass.SelectFile PROCEDURE(USTRING Title, USTRING FileTypeSelection)
FilePath                USTRING(FILE:MaxFilePath + 1)
CurrentPath             USTRING(FILE:MaxFilePath * 2)
  CODE
  wz_GetCurrentDirectory(SIZE(CurrentPath) / 2, ADDRESS(CurrentPath))
  IF NOT FILEDIALOG(Title, FilePath, FileTypeSelection, FILE:KeepDir+FILE:LongName) THEN CLEAR(FilePath).
  wz_SetCurrentDirectory(ADDRESS(CurrentPath))
  RETURN FilePath

!--------------------------------------------------------------------
! CreateZipFile - Creates a ZIP file from a queue of files: see ZipToolsClass.CreateZipFile
!
! Returns:
!   0 on success, error count on failure
!--------------------------------------------------------------------
ZipToolsWClass.CreateZipFile PROCEDURE(*ZipQueueWType FileQueue, *ZipOptionsWType Options)
Files                   QUEUE(ZipQueueType)
                        END
ZipOptions              LIKE(ZipOptionsType)
SavedOptions            LIKE(ZipOptionsType)
SavedFolder             CSTRING(CZ_NAME_SIZE)
Result                  LONG,AUTO
  CODE
  SELF.OptionsW = Options
  ZipOptions :=: Options
  ZipOptions.ZipName = TOANSI(Options.ZipName, CZ_CP_UTF8)
  wz_ToUtf8(FileQueue, Files)
  SavedOptions = SELF.Options
  SavedFolder  = SELF.BaseFolder
  SELF.BaseFolder = TOANSI(SELF.BaseFolderW, CZ_CP_UTF8)
  SELF.SetUtf8(TRUE)
  Result = SELF.CreateZipFile(Files, ZipOptions)
  SELF.SetUtf8(FALSE)
  SELF.Options    = SavedOptions
  SELF.BaseFolder = SavedFolder
  SELF.ErrorFileW = TOUNICODE(SELF.ErrorFile, CZ_CP_UTF8)
  SELF.ErrorFile  = SELF.ErrorFileW                    ! in the code page of the PC
  FREE(Files)
  RETURN Result

! These work as in ZipToolsClass, and return 0 or an error code
ZipToolsWClass.ExtractZipFile PROCEDURE(*UnzipOptionsWType Options)
Files                   QUEUE(ZipQueueType)
                        END
NoPattern               CSTRING(2)
  CODE
  RETURN SELF.ReadWith(WZ_EXTRACT, Options, NoPattern, Files)

ZipToolsWClass.ExtractFiles PROCEDURE(*UnzipOptionsWType Options, USTRING Pattern)
Files                   QUEUE(ZipQueueType)
                        END
Utf8Pattern             CSTRING(LEN(Pattern) * 9 + 1)  ! 3 bytes for each character, and 3 times that for wz_Join
  CODE
  Utf8Pattern = TOANSI(Pattern, CZ_CP_UTF8)
  RETURN SELF.ReadWith(WZ_PATTERN, Options, Utf8Pattern, Files)

ZipToolsWClass.ExtractFiles PROCEDURE(*UnzipOptionsWType Options, *ZipQueueWType Files)
Utf8Files               QUEUE(ZipQueueType)
                        END
NoPattern               CSTRING(2)
Result                  LONG,AUTO
  CODE
  SELF.SetUtf8(TRUE)
  wz_ToUtf8(Files, Utf8Files, SELF.ZipApi)
  Result = SELF.ReadWith(WZ_QUEUE, Options, NoPattern, Utf8Files)
  FREE(Utf8Files)
  RETURN Result

ZipToolsWClass.TestZipFile PROCEDURE(*UnzipOptionsWType Options)
Files                   QUEUE(ZipQueueType)
                        END
NoPattern               CSTRING(2)
  CODE
  RETURN SELF.ReadWith(WZ_TEST, Options, NoPattern, Files)

! Calls the method of ZipToolsClass that What stands for
ZipToolsWClass.ReadWith PROCEDURE(BYTE What, *UnzipOptionsWType Options, *CSTRING Pattern, *ZipQueueType Files)
ReadOptions             LIKE(UnzipOptionsType)
SavedOptions            LIKE(UnzipOptionsType)
Result                  LONG
  CODE
  SELF.UnzipOptionsW = Options
  ReadOptions :=: Options
  ReadOptions.ZipName      = TOANSI(Options.ZipName, CZ_CP_UTF8)
  ReadOptions.OutputFolder = TOANSI(Options.OutputFolder, CZ_CP_UTF8)
  SavedOptions = SELF.UnzipOptions
  SELF.SetUtf8(TRUE)
  CASE What
  OF WZ_EXTRACT
    Result = SELF.ExtractZipFile(ReadOptions)
  OF WZ_PATTERN
    wz_Join(SELF.ZipApi, Pattern)
    Result = SELF.ExtractFiles(ReadOptions, Pattern)
  OF WZ_QUEUE
    Result = SELF.ExtractFiles(ReadOptions, Files)
  OF WZ_TEST
    Result = SELF.TestZipFile(ReadOptions)
  END
  SELF.SetUtf8(FALSE)
  SELF.UnzipOptions = SavedOptions
  SELF.ErrorFileW = TOUNICODE(SELF.ErrorFile, CZ_CP_UTF8)
  SELF.ErrorFile  = SELF.ErrorFileW                    ! in the code page of the PC
  RETURN Result

!--------------------------------------------------------------------
! GetZipContents - Lists the entries of a ZIP
!
! Parameters:
!   ZipFileName - ZIP file to read
!   ContentsQueue - Is emptied first, then gets one record for each entry
!
! Returns:
!   TRUE on success. On FALSE see GetErrorCode
!--------------------------------------------------------------------
ZipToolsWClass.GetZipContents PROCEDURE(USTRING ZipFileName, *ZipQueueWType ContentsQueue)
Contents                QUEUE(ZipQueueType)
                        END
ZipName                 STRING(CZ_NAME_SIZE)
Result                  BOOL,AUTO
i                       LONG,AUTO
  CODE
  ZipName = TOANSI(ZipFileName, CZ_CP_UTF8)
  FREE(ContentsQueue)
  SELF.SetUtf8(TRUE)
  Result = SELF.Reader.GetZipContents(ZipName, Contents)
  SELF.SetUtf8(FALSE)
  SELF.Errors.SetError('GetZipContents', SELF.Reader.Errors.GetErrorCode())
  LOOP i = 1 TO RECORDS(Contents)
    GET(Contents, i)
    CLEAR(ContentsQueue)
    ContentsQueue :=: Contents
    ContentsQueue.ZipFileName = TOUNICODE(Contents.ZipFileName, CZ_CP_UTF8)
    ContentsQueue.BaseFolder  = TOUNICODE(Contents.BaseFolder, CZ_CP_UTF8)
    ADD(ContentsQueue)
  END
  FREE(Contents)
  RETURN Result

! Number of files in a ZIP, -1 on an error
ZipToolsWClass.GetZipFileCount PROCEDURE(USTRING ZipFileName)
ZipName                 STRING(CZ_NAME_SIZE)
Result                  LONG,AUTO
  CODE
  ZipName = TOANSI(ZipFileName, CZ_CP_UTF8)
  SELF.SetUtf8(TRUE)
  Result = SELF.Reader.GetZipFileCount(ZipName)
  SELF.SetUtf8(FALSE)
  SELF.Errors.SetError('GetZipFileCount', SELF.Reader.Errors.GetErrorCode())
  RETURN Result

! Size of all files in a ZIP together, -1 on an error
ZipToolsWClass.GetZipTotalBytes PROCEDURE(USTRING ZipFileName)
ZipName                 STRING(CZ_NAME_SIZE)
Result                  REAL,AUTO
  CODE
  ZipName = TOANSI(ZipFileName, CZ_CP_UTF8)
  SELF.SetUtf8(TRUE)
  Result = SELF.Reader.GetZipTotalBytes(ZipName)
  SELF.SetUtf8(FALSE)
  SELF.Errors.SetError('GetZipTotalBytes', SELF.Reader.Errors.GetErrorCode())
  RETURN Result

! Resets the class for reuse, as in ZipToolsClass
ZipToolsWClass.Reset PROCEDURE()
  CODE
  PARENT.Reset()
  CLEAR(SELF.OptionsW)
  CLEAR(SELF.UnzipOptionsW)
  SELF.OptionsW.Threads      = SELF.Options.Threads
  SELF.OptionsW.ShowProgress = SELF.Options.ShowProgress
  SELF.OptionsW.Overwrite    = SELF.Options.Overwrite
  CLEAR(SELF.ErrorFileW)
  CLEAR(SELF.BaseFolderW)

! Tells every object that works with names whether they are UTF-8. CreateZipFile and the
! Reader pass it on to the objects that they create themselves
ZipToolsWClass.SetUtf8 PROCEDURE(BYTE IsOn)
  CODE
  SELF.ZipApi.Utf8Names                    = IsOn
  SELF.StringUtils.ZipApi.Utf8Names        = IsOn
  SELF.Writer.ZipApi.Utf8Names             = IsOn
  SELF.Writer.StringUtils.ZipApi.Utf8Names = IsOn
  SELF.Reader.ZipApi.Utf8Names             = IsOn
  SELF.Reader.StringUtils.ZipApi.Utf8Names = IsOn
  **u**
