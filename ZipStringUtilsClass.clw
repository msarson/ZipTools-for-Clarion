           MEMBER
           MAP
           END
INCLUDE('ZipStringUtilsClass.inc'),ONCE

ZipStringUtilsClass.Construct PROCEDURE()
  CODE
  SELF.Buffer &= NULL
  SELF.Capacity = 0
  SELF.Length   = 0

ZipStringUtilsClass.Destruct PROCEDURE()
  CODE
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
  CODE
  skip = LEN(CLIP(find))
  IF skip = 0 THEN RETURN.
  LOOP
    pos = INSTRING(find, SELF.Buffer[1:SELF.Length], 1, 1)
    IF ~pos THEN BREAK.
    SELF.ReplaceAt(pos, skip, replacement)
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

  ! Collapse double backslashes
  SELF.ReplaceAll('\\', '\')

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
!   path       - Full path of the file or folder
!   baseFolder - Path to strip. A path that is not under it gives its last name only
!   isFolder   - 1 for a folder: the name then ends in a backslash
!
! Returns:
!   The name, or blank for a folder without one (the base folder, a drive root)
!--------------------------------------------------------------------
ZipStringUtilsClass.GetEntryName PROCEDURE(STRING path, STRING baseFolder, BYTE isFolder)
FullName   CSTRING(FILE:MaxFilePath+2)
Prefix     CSTRING(FILE:MaxFilePath+2)
EntryName  CSTRING(FILE:MaxFilePath+2)
  CODE
  ! The trailing backslash makes C:\src match C:\src\a.txt but not C:\src2\a.txt
  Prefix = SELF.EnsureTrailingSlash(baseFolder)
  IF isFolder
    FullName = SELF.EnsureTrailingSlash(path)
  ELSE
    FullName = SELF.NormalizePath(path)
  END

  ! Windows paths ignore case; the entry keeps the case of the file name
  IF Prefix <> '' AND UPPER(SUB(FullName, 1, LEN(Prefix))) = UPPER(Prefix)
    EntryName = SUB(FullName, LEN(Prefix) + 1, LEN(FullName) - LEN(Prefix))
  ELSIF Prefix <> '' OR INSTRING(':', FullName) > 0 OR SUB(FullName, 1, 1) = '\'
    IF isFolder
      EntryName = CLIP(SELF.GetFileNameOnly(SUB(FullName, 1, LEN(FullName) - 1)))
      EntryName = CHOOSE(EntryName = '' OR INSTRING(':', EntryName) > 0, '', EntryName & '\')
    ELSE
      EntryName = CLIP(SELF.GetFileNameOnly(FullName))
    END
  ELSE
    EntryName = FullName
  END

  ! An entry name must never start with a separator
  LOOP WHILE SUB(EntryName, 1, 1) = '\'
    EntryName = SUB(EntryName, 2, LEN(EntryName) - 1)
  END
  RETURN EntryName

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
  
