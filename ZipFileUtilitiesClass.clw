   MEMBER()
   INCLUDE('ZipFileUtilitiesClass.inc'),ONCE
   MAP
   END

ZipFileUtilitiesClass.CONSTRUCT      PROCEDURE()
  CODE
   Self.ZipApi &= NEW ZipAPIWrapper
   Self.StringUtils &= NEW ZipStringUtilsClass
ZipFileUtilitiesClass.DESTRUCT       PROCEDURE()
   CODE
   DISPOSE(Self.ZipApi)
   DISPOSE(Self.StringUtils)

ZipFileUtilitiesClass.SelectFiles    PROCEDURE(*ZipQueueType FileQueue)
Found                           CSTRING(10000)
FilesSelected                   BOOL
CurrentPath                     CSTRING(File:MaxFilePath + 1)  ! To store current path

  CODE
  FilesSelected = FALSE

  ! Store current path
  CurrentPath = PATH()

  ! Use standard file dialog for file selection
  IF FILEDIALOG('Pick 1 or more files to add to zip', Found, 'All Files | *.* ', FILE:KeepDir+FILE:Multi+FILE:LongName)
    FilesSelected = TRUE
    Self.AddSelectedFiles(Found, FileQueue)
  END

  ! Restore original path
  SETPATH(CurrentPath)

  RETURN FilesSelected

!--------------------------------------------------------------------
! AddSelectedFiles - Adds the result of a FILEDIALOG to the queue
!
! Parameters:
!   Found - A full file path, or 'folder|name1|name2...' for a multiple selection
!   FileQueue - Queue to add the files to, each with its full path
!--------------------------------------------------------------------
ZipFileUtilitiesClass.AddSelectedFiles    PROCEDURE(*CSTRING Found, *ZipQueueType FileQueue)
Path                            CSTRING(File:MaxFilePath + 1)
FullName                        CSTRING(File:MaxFilePath + 1)
Pos                             UNSIGNED
NameStart                       UNSIGNED
aFILE:queue                     QUEUE
name                              STRING(FILE:MAXFILENAME)
shortname                         STRING(13)
date                              LONG
time                              LONG
size                              LONG
attrib                            BYTE
                                END

  CODE
  Pos = INSTRING('|', Found, 1, 1)

  IF Pos  ! Multi-Selected files
    ASSERT(Pos > 1)
    Path = Found[1 : Pos-1]
    IF Found[Pos-1] <> '\'
      Path = Path & '\'
    END

    LOOP
      NameStart = Pos + 1
      Pos = INSTRING('|', Found, 1, NameStart)
      IF ~Pos THEN Pos = LEN(Found) + 1.

      FullName = Path & Found[NameStart : Pos-1]
      DO AddFile
    WHILE Pos <= LEN(Found)
  ELSE
    ! Single file selected
    FullName = Found
    DO AddFile
  END

  FREE(aFILE:queue)

AddFile  ROUTINE
  CLEAR(FileQueue)
  FileQueue.ZipFileName = FullName
  FileQueue.IsFolder = 0  ! This is a file

  FREE(aFILE:queue)
  DIRECTORY(aFILE:queue, FullName, ff_:NORMAL+ff_:HIDDEN+ff_:SYSTEM+ff_:DIRECTORY)
  GET(aFILE:queue, 1)
  IF ~ERRORCODE()
    FileQueue.ZipFileDate       = aFILE:queue.date
    FileQueue.ZipFileTime       = aFILE:queue.time
    FileQueue.uncompressed_size = aFILE:queue.size
  END
  ADD(FileQueue)

ZipFileUtilitiesClass.SelectZipFolder   PROCEDURE(*ZipQueueType FileQueue, BYTE IncludeBaseFolder=true, *CSTRING BaseFolder)
FolderPath                      CSTRING(File:MaxFilePath + 1)
FolderSelected                  BOOL
CurrentPath                     CSTRING(File:MaxFilePath + 1)  ! To store current path

  CODE
  FolderSelected = FALSE
  
  ! Store current path
  
  FolderPath = SELF.SelectFolder('Select a folder to add to zip', 'All Files | *.* ')
  ! Use directory dialog for folder selection
  IF FolderPath
    FolderSelected = TRUE
    Self.AddZipFolder(FolderPath, FileQueue, IncludeBaseFolder, BaseFolder)
  ELSE
    FolderSelected = FALSE
  END

  ! Restore original path
  RETURN FolderSelected

!--------------------------------------------------------------------
! AddZipFolder - Adds a folder and everything under it to the queue
!
! Parameters:
!   FolderPath - Folder to add (a trailing backslash is added if missing)
!   FileQueue - Queue to add to
!   IncludeBaseFolder - TRUE to keep the folder's own name in entry names
!   BaseFolder - Returns the path to strip from queue names to make entry names
!
! A drive root has no name of its own, so IncludeBaseFolder has no effect on it
!--------------------------------------------------------------------
ZipFileUtilitiesClass.AddZipFolder   PROCEDURE(*CSTRING FolderPath, *ZipQueueType FileQueue, BYTE IncludeBaseFolder, *CSTRING BaseFolder)
BasePath                        CSTRING(File:MaxFilePath + 1)
Pos                             LONG,AUTO

  CODE
  IF FolderPath = '' THEN RETURN.  ! No folder: leave FileQueue and BaseFolder as they are
  IF FolderPath[LEN(CLIP(FolderPath))] <> '\'
    FolderPath = CLIP(FolderPath) & '\'
  END
  BasePath = FolderPath

  IF IncludeBaseFolder
    ! The base path is the parent: cut back to the backslash before the last one
    LOOP Pos = LEN(CLIP(FolderPath)) - 1 TO 1 BY -1
      IF FolderPath[Pos] = '\'
        BasePath = FolderPath[1 : Pos]
        BREAK
      END
    END
  END

  ! When BasePath equals FolderPath the folder itself is not added to the queue
  Self.ScanFolderRecursively(FolderPath, FileQueue, BasePath, BaseFolder)

ZipFileUtilitiesClass.SelectFolder PROCEDURE(String Title, String FileTypeSelection)
FolderPath                      CSTRING(File:MaxFilePath + 1)
CurrentPath                     CSTRING(File:MaxFilePath + 1)  ! To store current path

  CODE
  ! Store current path
  CurrentPath = PATH()
  
  ! Use directory dialog for folder selection
  IF NOT FILEDIALOG(Title, FolderPath, FileTypeSelection, FILE:KeepDir+FILE:Directory+FILE:LongName)
    FolderPath = ''
  END
  SETPATH(CurrentPath)
  RETURN FolderPath
  
!--------------------------------------------------------------------
! SelectFile - Shows file dialog to select a single file
!
! Parameters:
!   Title - Dialog title
!   FileTypeSelection - File type filter (e.g., 'ZIP Files|*.zip|All Files|*.*')
!
! Returns:
!   Selected file path or empty string if cancelled
!--------------------------------------------------------------------
ZipFileUtilitiesClass.SelectFile PROCEDURE(String Title, String FileTypeSelection)
FilePath                      CSTRING(File:MaxFilePath + 1)
CurrentPath                   CSTRING(File:MaxFilePath + 1)  ! To store current path

 CODE
 ! Store current path
 CurrentPath = PATH()
 
 ! Use standard file dialog for single file selection
 IF NOT FILEDIALOG(Title, FilePath, FileTypeSelection, FILE:KeepDir+FILE:LongName)
   FilePath = ''
 END
 
 ! Restore original path
 SETPATH(CurrentPath)
 
 RETURN FilePath

ZipFileUtilitiesClass.ScanFolderRecursively   PROCEDURE(*CSTRING FolderPath, *ZipQueueType FileQueue, <*CSTRING BasePath>, *CSTRING BaseFolder)
FolderFiles                         QUEUE(FILE:Queue),PRE(ff)
                                    END
SubFolderPath                       CSTRING(FILE:MaxFilePath+1)
FullPath                            CSTRING(FILE:MaxFilePath+1)
RelativePath                        CSTRING(FILE:MaxFilePath+1)
FileCount                           LONG,AUTO
BasePathLen                         LONG,AUTO
LocalBasePath                       CSTRING(FILE:MaxFilePath+1)
SkipBaseFolder                      BYTE,AUTO
BatchSize                           LONG(100)  ! Process files in batches for better performance
BatchCount                          LONG,AUTO
ParentPath                          CSTRING(FILE:MaxFilePath+1)
CurrentPath                         CSTRING(FILE:MaxFilePath+1)
SlashPos                            LONG,AUTO
  CODE
  FileCount = 0
  
  ! Ensure folder path ends with a backslash - simplified
  IF FolderPath[LEN(CLIP(FolderPath))] <> '\'
    FolderPath = CLIP(FolderPath) & '\'
  END
  
  ! Base path determination for proper subfolder handling
  SkipBaseFolder = FALSE
  
  IF OMITTED(BasePath)
    LocalBasePath = FolderPath
    ! Store the base folder path in the class property for use in ProcessFileForZip
    BaseFolder = FolderPath
  ELSE
    LocalBasePath = BasePath
    ! Store the base folder path in the class property for use in ProcessFileForZip
    BaseFolder = BasePath
    ! Check if BasePath equals FolderPath (meaning we should skip the base folder)
    IF CLIP(LocalBasePath) = CLIP(FolderPath)
      SkipBaseFolder = TRUE
    END
  END
  BasePathLen = LEN(CLIP(LocalBasePath))
  
  ! Add the folder itself to the queue only if we're not skipping the base folder
  IF NOT SkipBaseFolder
    FileQueue.ZipFileName = FolderPath
    FileQueue.ZipFileDate = TODAY()
    FileQueue.ZipFileTime = CLOCK()
    FileQueue.uncompressed_size = 0
    FileQueue.compressed_size = 0
    CLEAR(FileQueue.crc)
    FileQueue.IsFolder = 1
    ADD(FileQueue)
  END
  
  ! Optimized file scanning - use batch processing
  DIRECTORY(FolderFiles, FolderPath & '*.*', ff_:NORMAL+ff_:HIDDEN+ff_:SYSTEM+ff_:DIRECTORY)
  BatchCount = 0
  
  LOOP WHILE RECORDS(FolderFiles)
    GET(FolderFiles, 1)
    DELETE(FolderFiles)
    
    ! Skip . and .. entries
    IF ff:name = '.' OR ff:name = '..'
      CYCLE
    END
    
    ! Build full path - simplified string operation
    FullPath = FolderPath & CLIP(ff:name)
    
    ! Check if it's a directory
    IF BAND(ff:attrib, CZ_FILE_ATTRIBUTE_DIRECTORY)
      ! Recursively scan subfolder - ensure path ends with backslash
      SubFolderPath = FullPath
      IF SubFolderPath[LEN(CLIP(SubFolderPath))] <> '\'
        SubFolderPath = CLIP(SubFolderPath) & '\'
      END
      
      ! Add this folder to the queue even if it's empty
      FileQueue.ZipFileName = SubFolderPath
      FileQueue.ZipFileDate = ff:date
      FileQueue.ZipFileTime = ff:time
      FileQueue.uncompressed_size = 0
      FileQueue.compressed_size = 0
      CLEAR(FileQueue.crc)
      FileQueue.IsFolder = 1
      ADD(FileQueue)
      
      FileCount += Self.ScanFolderRecursively(SubFolderPath, FileQueue, LocalBasePath, BaseFolder)
    ELSE
      ! It's a file, add it to the queue - simplified relative path calculation
      FileQueue.ZipFileName = FullPath
      FileQueue.ZipFileDate = ff:date
      FileQueue.ZipFileTime = ff:time
      FileQueue.uncompressed_size = ff:size
      FileQueue.compressed_size = 0
      CLEAR(FileQueue.crc)
      FileQueue.IsFolder = 0
      ADD(FileQueue)
      FileCount += 1
      BatchCount += 1
      
      ! Only log occasionally to reduce overhead
      IF (BatchCount % BatchSize = 0)
      END
    END
  END
  
  RETURN FileCount

ZipFileUtilitiesClass.PathOnly    PROCEDURE(<STRING fPath>)
  CODE
  ! Handle empty or omitted path
  IF OMITTED(fPath) OR SIZE(fPath) = 0
    RETURN ''
  END
   
  ! Use the StringUtils class to get the path only
  RETURN SELF.StringUtils.GetPathOnly(fPath)
  
!--------------------------------------------------------------------
! FileNameOnly - Extracts just the file name from a file path
!
! Parameters:
!   fPath - File path to extract file name from
!
! Returns:
!   File name without the directory path
!--------------------------------------------------------------------
ZipFileUtilitiesClass.FileNameOnly    PROCEDURE(<STRING fPath>)
  CODE
  ! Handle empty or omitted path
  IF OMITTED(fPath) OR SIZE(fPath) = 0
    RETURN ''
  END
    
  ! Use the StringUtils class to get the file name only
  RETURN SELF.StringUtils.GetFileNameOnly(fPath)

ZipFileUtilitiesClass.GetFileExtension   PROCEDURE(STRING FileName)
  CODE
  ! Use the StringUtils class to get the file extension
  RETURN SELF.StringUtils.GetFileExtension(FileName)

!--------------------------------------------------------------------
! EnsureDirectoryExists - Recursively creates directories in a path if they don't exist
!
! Parameters:
!   DirectoryPath - Path to create
!
! Returns:
!   TRUE if successful, FALSE if failed
!--------------------------------------------------------------------
ZipFileUtilitiesClass.CreateDirectoriesFromPath PROCEDURE(STRING DirectoryPath)
  ! Path variables
CleanPath                                         STRING(FILE:MaxFilePath)
DirectoryPathCString                              CSTRING(FILE:MaxFilePath+1)
TempPath                                          CSTRING(FILE:MaxFilePath+1)
CurrentPath                                       CSTRING(FILE:MaxFilePath+1)

  ! Iterators
Pos                                               LONG
i                                                 LONG
NextSlash                                         LONG

  ! Retry/error state
RetryCount                                        LONG
MaxRetries                                        LONG(3)
LastError                                         LONG
Success                                           BOOL(TRUE)
  CODE
   
  ! If path is empty, return success
  IF ~DirectoryPath
    RETURN TRUE
  END
  
  ! The argument is always a folder. Folder names may contain dots, so never
  ! guess that the last part is a file name; callers strip file names first.
  CleanPath = DirectoryPath

  ! Convert STRING parameter to CSTRING
  DirectoryPathCString = CleanPath
  
  ! Normalize path and ensure it ends with a backslash
  TempPath = SELF.StringUtils.EnsureTrailingSlash(SELF.StringUtils.NormalizePath(DirectoryPathCString))
   
  ! Create each directory level, ensuring each parent exists before creating children
  IF SUB(TempPath, 1, 2) = '\\'
    ! Network path: "\\server\share\" cannot be created, so start after it
    i = INSTRING('\', TempPath, 1, 3)
    IF i THEN i = INSTRING('\', TempPath, 1, i + 1).
    IF i = 0 THEN RETURN FALSE.  ! No share name
    i += 1
  ELSE
    i = 1                                       ! Relative path, e.g. "ab\cd\"
    IF SUB(TempPath, 2, 1) = ':' THEN i = 3.    ! After the drive, e.g. "C:"
    IF SUB(TempPath, i, 1) = '\' THEN i += 1.   ! After the root backslash
  END
  LOOP WHILE i <= LEN(CLIP(TempPath))
    ! Find the next backslash
    NextSlash = INSTRING('\', TempPath, 1, i)
    IF NextSlash = 0
      NextSlash = LEN(CLIP(TempPath)) + 1
    END
     
    ! Extract the current path segment
    CurrentPath = SUB(TempPath, 1, NextSlash - 1)
     
    ! Create this directory level with retry logic
    RetryCount = 0
    LOOP
      IF Self.ZipApi.CreateDirectory(CurrentPath) <> 0
        ! Directory created successfully
        BREAK
      END
      
      LastError = SELF.ZipApi.GetLastError()
      IF LastError = 183  ! 183 = ERROR_ALREADY_EXISTS
        ! Directory already exists, not an error
        BREAK
      END
      
      ! Log error information
      
      
      ! Retry logic
      RetryCount += 1
      IF RetryCount >= MaxRetries
        Success = FALSE
        BREAK
      END
      
      ! Wait a bit before retrying
      SELF.ZipApi.Sleep(100 * RetryCount)  ! Increasing delay with each retry
    END
     
    ! Move to the next segment
    i = NextSlash + 1
  END
   
  RETURN Success  