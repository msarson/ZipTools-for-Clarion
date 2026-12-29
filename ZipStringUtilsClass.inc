    INCLUDE('ZipAPIWrapper.inc'),ONCE

ZipStringUtilsClass   CLASS,TYPE,MODULE('ZipStringUtilsClass.CLW'),LINK('ZipStringUtilsClass.CLW')

! Public interface
Construct               PROCEDURE()
Destruct                PROCEDURE()
EndsWith                PROCEDURE(STRING suffix),BYTE
SetValue                PROCEDURE(STRING s)
GetValue                PROCEDURE(),STRING
Append                  PROCEDURE(STRING s)
ReplaceAt               PROCEDURE(LONG pos, LONG skip, STRING replacement)
ReplaceAll              PROCEDURE(STRING find, STRING replacement)
GetFileExtension        PROCEDURE(STRING fName),STRING
Start                   PROCEDURE()

! Path handling utilities
NormalizePath           PROCEDURE(STRING path),STRING
EnsureTrailingSlash     PROCEDURE(STRING path),STRING
GetFileNameOnly         PROCEDURE(STRING path),STRING
GetPathOnly             PROCEDURE(STRING path),STRING
GetEntryName            PROCEDURE(STRING path, STRING baseFolder, BYTE isFolder),STRING
IsInFolder              PROCEDURE(STRING path, STRING baseFolder, BYTE isFolder),BYTE
ResolvePath             PROCEDURE(STRING path, BYTE always=FALSE),STRING

! Private state
Buffer                  &STRING,PRIVATE
Capacity                LONG,PRIVATE
Length                  LONG,PRIVATE
  OMIT('**u**',_USTRING_)
ZipApi                  &ZipAPIWrapper,PRIVATE
  **u**
  COMPILE('**u**',_USTRING_)
ZipApi                  &ZipAPIWrapper          ! For the library itself: ZipToolsWClass sets its Utf8Names
  **u**

! Private helpers
EnsureCap               PROCEDURE(LONG newCap),PRIVATE
SplitPath               PROCEDURE(STRING path, STRING baseFolder, BYTE isFolder, *CSTRING FullName, *CSTRING Prefix),BYTE,PRIVATE
NeedsFullPath           PROCEDURE(*CSTRING path),BYTE,PRIVATE

                      END
