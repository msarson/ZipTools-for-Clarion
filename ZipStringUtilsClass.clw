           MEMBER
           MAP
           END
INCLUDE('ZipStringUtilsClass.inc'),ONCE

ZipStringUtilsClass.Construct PROCEDURE()
  CODE
  SELF.Buffer &= NULL
  SELF.Capacity = 0
  SELF.Length   = 0
  SELF.ZipApi &= NEW ZipApiWrapper

ZipStringUtilsClass.Destruct PROCEDURE()
  CODE
  DISPOSE(SELF.ZipApi)
  IF ~SELF.Buffer &= NULL
    DISPOSE(SELF.Buffer)
  END
  SELF.Buffer &= NULL
  SELF.Capacity = 0
  SELF.Length   = 0

ZipStringUtilsClass.EnsureCap PROCEDURE(LONG required)
oldBuf &STRING
  CODE
  IF required > SELF.Capacity
    oldBuf &= SELF.Buffer
    SELF.Buffer &= NEW STRING(required)
    IF NOT oldBuf &= NULL
      SELF.Buffer[1 : SELF.Length] = oldBuf[1 : SELF.Length]
      DISPOSE(oldBuf)
    END
    SELF.Capacity = required
  END


ZipStringUtilsClass.SetValue PROCEDURE(STRING s)
len LONG
  CODE
  len = LEN(CLIP(s))
  SELF.EnsureCap(len)
  SELF.Buffer[1 : len] = s
  SELF.Length = len

ZipStringUtilsClass.GetValue PROCEDURE()
result STRING(SELF.Length)
  CODE
  IF SELF.Buffer &= NULL
    RETURN ''
  ELSE
    result = SELF.Buffer[1 : SELF.Length]
    RETURN result
  END

ZipStringUtilsClass.Start PROCEDURE()
  CODE
  SELF.Length = 0
  IF ~SELF.Buffer &= NULL
    SELF.Buffer[1 : SELF.Capacity] = ''
  END

ZipStringUtilsClass.Append PROCEDURE(STRING s)
len LONG
newLen LONG
  CODE
  len = LEN(CLIP(s))
  newLen = SELF.Length + len
  SELF.EnsureCap(newLen)
  SELF.Buffer[SELF.Length+1 : newLen] = s
  SELF.Length = newLen


ZipStringUtilsClass.ReplaceAt PROCEDURE(LONG pos, LONG skip, STRING replacement)
sourceLen   LONG
replaceLen  LONG
newLen      LONG
temp        &STRING
  CODE
  IF pos < 1 OR pos > SELF.Length
    RETURN
  END
  sourceLen = SELF.Length
  replaceLen = LEN(CLIP(replacement))
  newLen = sourceLen - skip + replaceLen
  SELF.EnsureCap(newLen)

  temp &= NEW STRING(newLen)
  temp = SUB(SELF.Buffer,1,pos-1) & replacement & |
         SUB(SELF.Buffer,pos+skip,sourceLen-(pos+skip)+1)

  SELF.SetValue(temp)
  DISPOSE(temp)

ZipStringUtilsClass.ReplaceAll PROCEDURE(STRING find, STRING replacement)
pos    LONG
skip   LONG
start  LONG(1)
  CODE
  skip = LEN(CLIP(find))
  IF skip = 0 THEN RETURN.
  LOOP WHILE start <= SELF.Length
    pos = INSTRING(find, SELF.Buffer[1:SELF.Length], 1, start)
    IF ~pos THEN BREAK.
    SELF.ReplaceAt(pos, skip, replacement)
    start = pos + LEN(CLIP(replacement))   ! The inserted text is not searched again
  END

ZipStringUtilsClass.GetFileExtension PROCEDURE(STRING fileName)
pos   LONG
ext   STRING(32)
  CODE
  pos = INSTRING('.', fileName, -1, LEN(CLIP(fileName)))
  ! A dot before the last path separator belongs to a folder name
  IF pos > 1 AND ~INSTRING('\', fileName, 1, pos) AND ~INSTRING('/', fileName, 1, pos)
    ext = SUB(fileName, pos+1, LEN(CLIP(fileName)) - pos)
    RETURN UPPER(ext)
  ELSE
    RETURN ''
  END

ZipStringUtilsClass.NormalizePath PROCEDURE(STRING path)
IsUNC    BYTE
  CODE
  ! Handle empty path
  IF ~path
    RETURN ''
  END

  ! Load the string into our dynamic string class
  SELF.Start()
  SELF.SetValue(CLIP(path))

  ! Normalize path: forward slashes to backslashes
  SELF.ReplaceAll('/', '\')

  ! A leading double backslash marks a network (UNC) path and must be kept
  IsUNC = CHOOSE(SUB(SELF.GetValue(), 1, 2) = '\\', TRUE, FALSE)

  ! Collapse double backslashes; one pass only halves a longer run
  LOOP WHILE INSTRING('\\', SELF.GetValue(), 1, 1)
    SELF.ReplaceAll('\\', '\')
  END

  IF IsUNC
    RETURN '\' & SELF.GetValue()
  END
  RETURN SELF.GetValue()

ZipStringUtilsClass.EnsureTrailingSlash PROCEDURE(STRING path)
NormalizedPath STRING(FILE:MaxFilePath)

  CODE
  ! First normalize the path
  NormalizedPath = SELF.NormalizePath(path)

  ! Handle empty path
  IF ~NormalizedPath
    RETURN ''
  END

  ! Check if path already ends with a backslash
  IF NormalizedPath[LEN(CLIP(NormalizedPath))] <> '\'
    RETURN CLIP(NormalizedPath) & '\'
  END
  RETURN CLIP(NormalizedPath)
  



ZipStringUtilsClass.GetFileNameOnly PROCEDURE(STRING path)
i        LONG
pLen     LONG
FilePath STRING(FILE:MaxFilePath)
  CODE
  ! Handle empty path
  IF ~path
    RETURN ''
  END

  ! First normalize the path
  FilePath = SELF.NormalizePath(path)
  pLen = LEN(FilePath)

  ! Walk backwards for the last backslash
  LOOP i = pLen TO 1 BY -1
    IF FilePath[i] = '\'
      RETURN SUB(FilePath, i+1, pLen-i)
    END
  END

  ! No backslash found - whole thing is the file name
  RETURN FilePath

!--------------------------------------------------------------------
! GetEntryName - Name a file or folder gets in the zip, with backslashes
!
! Parameters:
!   path       - Path of the file or folder
!   baseFolder - Path to strip. A path that is not under it gives its last name only
!   isFolder   - 1 for a folder: the name then ends in a backslash
!
! Returns:
!   The name, or blank for a folder without one (the base folder, a drive root).
!   It never has a drive letter or a "." or ".." part: extractors refuse those
!--------------------------------------------------------------------
ZipStringUtilsClass.GetEntryName PROCEDURE(STRING path, STRING baseFolder, BYTE isFolder)
FullName   CSTRING(FILE:MaxFilePath+2)
Prefix     CSTRING(FILE:MaxFilePath+2)
EntryName  CSTRING(FILE:MaxFilePath+2)
  CODE
  IF SELF.SplitPath(path, baseFolder, isFolder, FullName, Prefix)
    EntryName = SUB(FullName, LEN(Prefix) + 1, LEN(FullName) - LEN(Prefix))
  ELSIF Prefix <> '' OR INSTRING(':', FullName) > 0 OR SUB(FullName, 1, 1) = '\'
    DO LastNameOnly
  ELSE
    EntryName = FullName
  END

  ! Only when Windows could not give the full path, for example because it is too long
  IF SELF.NeedsFullPath(EntryName) THEN DO LastNameOnly.

  ! An entry name must never start with a separator
  LOOP WHILE SUB(EntryName, 1, 1) = '\'
    EntryName = SUB(EntryName, 2, LEN(EntryName) - 1)
  END
  RETURN EntryName

LastNameOnly ROUTINE
  IF isFolder = 1
    EntryName = CLIP(SELF.GetFileNameOnly(SUB(FullName, 1, LEN(FullName) - 1)))
    IF INSTRING(':', EntryName) > 0 THEN EntryName = ''.
  ELSE
    EntryName = CLIP(SELF.GetFileNameOnly(FullName))
    IF SUB(EntryName, 2, 1) = ':' THEN EntryName = SUB(EntryName, 3, LEN(EntryName) - 2).
  END
  IF EntryName = '.' OR EntryName = '..' THEN EntryName = ''.
  IF isFolder = 1 AND EntryName <> '' THEN EntryName = EntryName & '\'.

!--------------------------------------------------------------------
! IsInFolder - Tells if a file or folder is the base folder or under it,
! in the way GetEntryName sees it. Parameters as for GetEntryName
!--------------------------------------------------------------------
ZipStringUtilsClass.IsInFolder PROCEDURE(STRING path, STRING baseFolder, BYTE isFolder)
FullName   CSTRING(FILE:MaxFilePath+2)
Prefix     CSTRING(FILE:MaxFilePath+2)
  CODE
  RETURN SELF.SplitPath(path, baseFolder, isFolder, FullName, Prefix)

!--------------------------------------------------------------------
! SplitPath - Prepares a path and its base folder for comparing
!
! Returns:
!   TRUE if FullName starts with Prefix. Both have backslashes only, and
!   Prefix ends in one unless it is blank
!--------------------------------------------------------------------
ZipStringUtilsClass.SplitPath PROCEDURE(STRING path, STRING baseFolder, BYTE isFolder, *CSTRING FullName, *CSTRING Prefix)
UpperStart   CSTRING(FILE:MaxFilePath+2)
UpperPrefix  CSTRING(FILE:MaxFilePath+2)
  CODE
  ! The trailing backslash makes C:\src match C:\src\a.txt but not C:\src2\a.txt
  Prefix = SELF.EnsureTrailingSlash(baseFolder)
  IF isFolder = 1
    FullName = SELF.EnsureTrailingSlash(path)
  ELSE
    FullName = SELF.NormalizePath(path)
  END

  IF SELF.NeedsFullPath(FullName) OR SELF.NeedsFullPath(Prefix)
    ! Without a base, .\sub\a.txt keeps the name that sub\a.txt has
    IF Prefix = '' AND SUB(FullName, 1, 1) <> '\' AND SUB(FullName, 2, 1) <> ':' THEN Prefix = '.\'.
    FullName = SELF.ResolvePath(FullName, TRUE)
    IF Prefix <> '' THEN Prefix = SELF.EnsureTrailingSlash(SELF.ResolvePath(Prefix, TRUE)).
  END
  IF Prefix = '' THEN RETURN FALSE.

  ! Windows paths ignore case; the entry keeps the case of the file name
  UpperStart = SUB(FullName, 1, LEN(Prefix))
  UpperPrefix = Prefix
  IF NOT SELF.ZipApi &= NULL
    SELF.ZipApi.UpperCase(UpperStart)
    SELF.ZipApi.UpperCase(UpperPrefix)
  END
  RETURN CHOOSE(UpperStart = UpperPrefix, TRUE, FALSE)

!--------------------------------------------------------------------
! NeedsFullPath - Tells if a path with backslashes has a "." or ".." part, or
! is relative to the current folder of a drive, such as C:a.txt
!--------------------------------------------------------------------
ZipStringUtilsClass.NeedsFullPath PROCEDURE(*CSTRING path)
Parts      CSTRING(FILE:MaxFilePath+4)
  CODE
  IF SUB(path, 2, 1) = ':' AND SUB(path, 3, 1) <> '\' THEN RETURN TRUE.
  Parts = '\' & path & '\'
  RETURN CHOOSE(INSTRING('\.\', Parts, 1, 1) > 0 OR INSTRING('\..\', Parts, 1, 1) > 0, TRUE, FALSE)

!--------------------------------------------------------------------
! ResolvePath - Gives the full path of a path with "." or ".." parts
!
! Parameters:
!   path   - The path. It does not have to exist
!   always - TRUE to give the full path of any relative path
!
! Returns:
!   The path with backslashes. It is not changed further when there is nothing
!   to resolve, or when Windows cannot do it
!--------------------------------------------------------------------
ZipStringUtilsClass.ResolvePath PROCEDURE(STRING path, BYTE always=FALSE)
Source     CSTRING(FILE:MaxFilePath+2)
FullPath   CSTRING(FILE:MaxFilePath+2)
PathLen    ULONG,AUTO
  CODE
  Source = SELF.NormalizePath(path)
  IF Source = '' OR SELF.ZipApi &= NULL THEN RETURN Source.
  IF NOT always AND NOT SELF.NeedsFullPath(Source) THEN RETURN Source.
  PathLen = SELF.ZipApi.GetFullPathName(Source, FullPath)
  IF PathLen = 0 OR PathLen >= SIZE(FullPath) THEN RETURN Source.
  RETURN FullPath

ZipStringUtilsClass.GetPathOnly PROCEDURE(STRING path)
i        LONG
pLen     LONG
FilePath STRING(FILE:MaxFilePath)
  CODE
  ! Handle empty path
  IF ~path
    RETURN ''
  END

  ! First normalize the path
  FilePath = SELF.NormalizePath(path)
  pLen = LEN(FilePath)

  ! Check for last backslash
  LOOP i = pLen TO 1 BY -1
    IF FilePath[i] = '\'
      ! Return up to (but not including) the last '\'
      RETURN SUB(FilePath, 1, i-1)
    END
  END

  ! No path separator found
  RETURN ''
  
ZipStringUtilsClass.EndsWith PROCEDURE(STRING suffix)
sLen   LONG
bLen   LONG
start  LONG
  CODE
  IF SELF.Buffer &= NULL OR SELF.Length = 0
    RETURN 0
  END

  sLen = LEN(CLIP(suffix))
  IF sLen = 0
    RETURN 1   ! Empty suffix always matches
  END

  bLen = LEN(CLIP(SELF.GetValue()))
  IF sLen > bLen
    RETURN 0   ! Suffix longer than string
  END

  start = bLen - sLen + 1
  IF SUB(SELF.GetValue(), start, sLen) = CLIP(suffix)
    RETURN 1
  ELSE
    RETURN 0
  END
  
