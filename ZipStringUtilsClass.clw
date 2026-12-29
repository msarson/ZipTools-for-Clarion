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
  replaceLen = LEN(replacement)            ! Spaces at its end are part of it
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
  IF LEN(CLIP(find)) = 0 THEN RETURN.
  skip = LEN(find)                         ! Spaces at its end are part of it
  LOOP WHILE start <= SELF.Length
    pos = SELF.ZipApi.FindText(find, SELF.Buffer[1:SELF.Length], start)
    IF ~pos THEN BREAK.
    SELF.ReplaceAt(pos, skip, replacement)
    start = pos + LEN(replacement)         ! The inserted text is not searched again
  END

ZipStringUtilsClass.GetFileExtension PROCEDURE(STRING fileName)
pos   LONG
ext   STRING(32)
  CODE
  pos = INSTRING('.', fileName, -1, LEN(CLIP(fileName)))
  ! A dot before the last path separator belongs to a folder name
  IF pos > 1 AND ~SELF.ZipApi.FindText('\', fileName, pos) AND ~INSTRING('/', fileName, 1, pos)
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
  LOOP WHILE SELF.ZipApi.FindText('\\', SELF.GetValue())
    SELF.ReplaceAll('\\', '\')
  END

  IF IsUNC
    RETURN '\' & SELF.GetValue()
  END
  RETURN SELF.GetValue()

! The variables for paths below are three times as large while names are in UTF-8, and
! only then: ZipToolsClass keeps the limits it always had
ZipStringUtilsClass.EnsureTrailingSlash PROCEDURE(STRING path)
  OMIT('**u**',_USTRING_)
NormalizedPath STRING(FILE:MaxFilePath)
  **u**
  COMPILE('**u**',_USTRING_)
NormalizedPath STRING(FILE:MaxFilePath * (1 + 2 * SELF.ZipApi.Utf8Names))
  **u**

  CODE
  ! First normalize the path
  NormalizedPath = SELF.NormalizePath(path)

  ! Handle empty path
  IF ~NormalizedPath
    RETURN ''
  END

  ! Check if path already ends with a backslash
  IF NOT SELF.ZipApi.EndsInBackslash(CLIP(NormalizedPath))
    RETURN CLIP(NormalizedPath) & '\'
  END
  RETURN CLIP(NormalizedPath)
  



ZipStringUtilsClass.GetFileNameOnly PROCEDURE(STRING path)
i        LONG
  OMIT('**u**',_USTRING_)
FilePath STRING(FILE:MaxFilePath)
  **u**
  COMPILE('**u**',_USTRING_)
FilePath STRING(FILE:MaxFilePath * (1 + 2 * SELF.ZipApi.Utf8Names))
  **u**
  CODE
  ! Handle empty path
  IF ~path
    RETURN ''
  END

  ! First normalize the path
  FilePath = SELF.NormalizePath(path)

  ! Without a backslash the whole thing is the file name
  i = SELF.ZipApi.LastBackslash(FilePath)
  RETURN SUB(FilePath, i+1, LEN(FilePath)-i)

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
  OMIT('**u**',_USTRING_)
FullName   CSTRING(FILE:MaxFilePath+2)
Prefix     CSTRING(FILE:MaxFilePath+2)
EntryName  CSTRING(FILE:MaxFilePath+2)
  **u**
  COMPILE('**u**',_USTRING_)
FullName   CSTRING(FILE:MaxFilePath * (1 + 2 * SELF.ZipApi.Utf8Names) + 2)
Prefix     CSTRING(FILE:MaxFilePath * (1 + 2 * SELF.ZipApi.Utf8Names) + 2)
EntryName  CSTRING(FILE:MaxFilePath * (1 + 2 * SELF.ZipApi.Utf8Names) + 2)
  **u**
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
    OMIT('**u**',_USTRING_)
    EntryName = CLIP(SELF.GetFileNameOnly(SUB(FullName, 1, LEN(FullName) - 1)))
    **u**
    COMPILE('**u**',_USTRING_)
    ! In two steps: CLIP of a function result can remove the last byte of a UTF-8 name, if that is A0h
    EntryName = SELF.GetFileNameOnly(SUB(FullName, 1, LEN(FullName) - 1))
    EntryName = CLIP(EntryName)
    **u**
    IF INSTRING(':', EntryName) > 0 THEN EntryName = ''.
  ELSE
    OMIT('**u**',_USTRING_)
    EntryName = CLIP(SELF.GetFileNameOnly(FullName))
    **u**
    COMPILE('**u**',_USTRING_)
    EntryName = SELF.GetFileNameOnly(FullName)
    EntryName = CLIP(EntryName)
    **u**
    IF SUB(EntryName, 2, 1) = ':' THEN EntryName = SUB(EntryName, 3, LEN(EntryName) - 2).
  END
  IF EntryName = '.' OR EntryName = '..' THEN EntryName = ''.
  IF isFolder = 1 AND EntryName <> '' THEN EntryName = EntryName & '\'.

!--------------------------------------------------------------------
! IsInFolder - Tells if a file or folder is the base folder or under it,
! in the way GetEntryName sees it. Parameters as for GetEntryName
!--------------------------------------------------------------------
ZipStringUtilsClass.IsInFolder PROCEDURE(STRING path, STRING baseFolder, BYTE isFolder)
  OMIT('**u**',_USTRING_)
FullName   CSTRING(FILE:MaxFilePath+2)
Prefix     CSTRING(FILE:MaxFilePath+2)
  **u**
  COMPILE('**u**',_USTRING_)
FullName   CSTRING(FILE:MaxFilePath * (1 + 2 * SELF.ZipApi.Utf8Names) + 2)
Prefix     CSTRING(FILE:MaxFilePath * (1 + 2 * SELF.ZipApi.Utf8Names) + 2)
  **u**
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
  OMIT('**u**',_USTRING_)
UpperStart   CSTRING(FILE:MaxFilePath+2)
UpperPrefix  CSTRING(FILE:MaxFilePath+2)
  **u**
  COMPILE('**u**',_USTRING_)
UpperStart   CSTRING(FILE:MaxFilePath * (1 + 2 * SELF.ZipApi.Utf8Names) + 2)
UpperPrefix  CSTRING(FILE:MaxFilePath * (1 + 2 * SELF.ZipApi.Utf8Names) + 2)
Slashes      LONG
i            LONG,AUTO
  **u**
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

  COMPILE('**u**',_USTRING_)
  IF SELF.ZipApi.Utf8Names
    ! In UTF-8 a letter and its capital can have a different length, so the start of FullName
    ! is found by its number of backslashes. Prefix gets its text: callers use the length
    LOOP i = 1 TO LEN(Prefix)
      IF Prefix[i] = '\' THEN Slashes += 1.
    END
    LOOP i = 1 TO LEN(FullName)
      IF FullName[i] = '\' THEN Slashes -= 1.
      IF Slashes = 0 THEN BREAK.
    END
    IF Slashes > 0 THEN RETURN FALSE.
    UpperStart = FullName[1 : i]
    UpperPrefix = Prefix
    SELF.ZipApi.UpperCase(UpperStart)
    SELF.ZipApi.UpperCase(UpperPrefix)
    IF UpperStart <> UpperPrefix THEN RETURN FALSE.
    Prefix = FullName[1 : i]
    RETURN TRUE
  END
  **u**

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
  OMIT('**u**',_USTRING_)
Parts      CSTRING(FILE:MaxFilePath+4)
  **u**
  COMPILE('**u**',_USTRING_)
Parts      CSTRING(FILE:MaxFilePath * (1 + 2 * SELF.ZipApi.Utf8Names) + 4)
  **u**
  CODE
  IF SUB(path, 2, 1) = ':' AND SUB(path, 3, 1) <> '\' THEN RETURN TRUE.
  Parts = '\' & path & '\'
  RETURN CHOOSE(SELF.ZipApi.FindText('\.\', Parts) > 0 OR SELF.ZipApi.FindText('\..\', Parts) > 0, TRUE, FALSE)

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
  OMIT('**u**',_USTRING_)
Source     CSTRING(FILE:MaxFilePath+2)
FullPath   CSTRING(FILE:MaxFilePath+2)
  **u**
  COMPILE('**u**',_USTRING_)
Source     CSTRING(FILE:MaxFilePath * (1 + 2 * SELF.ZipApi.Utf8Names) + 2)
FullPath   CSTRING(FILE:MaxFilePath * (1 + 2 * SELF.ZipApi.Utf8Names) + 2)
  **u**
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
  OMIT('**u**',_USTRING_)
FilePath STRING(FILE:MaxFilePath)
  **u**
  COMPILE('**u**',_USTRING_)
FilePath STRING(FILE:MaxFilePath * (1 + 2 * SELF.ZipApi.Utf8Names))
  **u**
  CODE
  ! Handle empty path
  IF ~path
    RETURN ''
  END

  ! First normalize the path
  FilePath = SELF.NormalizePath(path)

  ! Return up to (but not including) the last '\'
  i = SELF.ZipApi.LastBackslash(FilePath)
  IF i THEN RETURN SUB(FilePath, 1, i-1).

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
  IF SUB(SELF.GetValue(), start, sLen) = CLIP(suffix) AND SELF.ZipApi.IsCharStart(SELF.GetValue(), start)
    RETURN 1
  ELSE
    RETURN 0
  END
  
