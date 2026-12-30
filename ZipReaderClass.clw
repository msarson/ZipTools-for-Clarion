
!---------------------------------------------------------
! ZipReaderClass.clw
!
! Implementation of the ZipReaderClass for ZIP reading and extraction
! Handles all reading and extraction operations for ZIP files
!
! Last revision: 18-9-2025
!---------------------------------------------------------
          MEMBER
  include('CWSYNCHM.INC'),once
          MAP
  COMPILE('**u**',_USTRING_)
            uz_NameLen(STRING AnyName, BYTE Utf8Names),LONG
            uz_CutName(*CSTRING AnyName, BYTE Utf8Names)
  **u**
          END
  Include('ZipReaderClass.inc'),ONCE
  INCLUDE('ZipToolsClass.inc'),ONCE

! Windows API values used while extracting
UZ_CREATE_NEW              EQUATE(1)    ! CreateFile: fail if the file exists
UZ_ERROR_FILE_EXISTS       EQUATE(80)
UZ_REPLACE_IGNORE_MERGE    EQUATE(2)    ! ReplaceFile: go on if a permission cannot be copied
UZ_ERROR_OLD_FILE_MOVED    EQUATE(1177) ! ReplaceFile: failed, old file has the backup name

! What a pattern of ExtractFiles is compared with
UZ_SCOPE_NAME              EQUATE(0)    ! The file name, in any folder
UZ_SCOPE_PATH              EQUATE(1)    ! The whole path
UZ_SCOPE_TOP               EQUATE(2)    ! The file name, only of files that are not in a folder
  COMPILE('**u**',_USTRING_)

UZ_SHOWN_NAME              EQUATE(20000) ! Bytes shown of a name that is too long in UTF-8: a byte can become 3
  **u**

!====================================================================
! AesReaderType - Reads entries with AES, only for ReadEntries
!
! The DLL refuses method 99, so this opens the ZIP a second time and reads the entry
! itself. Everything in the ZIP can be wrong, by accident or on purpose. So nothing is
! used before it is checked, and the directory and the local header must agree.
!====================================================================
AesRangeQueue     QUEUE,TYPE
Start               REAL                       ! First byte of an entry, from the start of the file
Stop                REAL                       ! First byte after it
                  END

AesReaderType     CLASS,TYPE
ZipApi              &ZipApiWrapper
Writer              &ZipWriterClass            ! It knows how a directory is built
Aes                 &ZipAesClass
ZipPath             CSTRING(CZ_NAME_SIZE)
hFile               LONG(CZ_INVALID_HANDLE_VALUE)
EndKnown            BYTE                       ! ZipEnd is filled in
ZipEnd              LIKE(ZipEndType)
Record              &STRING                    ! Directory record of the entry, and later the extra field in it
Header              &STRING                    ! Local header of the entry
InBuf               &STRING                    ! Encrypted data. Then decrypted, for inflate
Ranges              &AesRangeQueue             ! The entries that were read, to find overlap
GoodPassword        LONG                       ! Form of the password that was right for the last entry
! The open entry
Method              LONG                       ! Of the data after decryption: 0 or 8
Version             LONG                       ! 1 = with a CRC, 2 = without
Strength            LONG
DataPos             REAL                       ! Next byte to read
Left                REAL                       ! Encrypted bytes after that, without the code
FullSize            REAL                       ! Size of the file
Total               REAL                       ! Bytes of it that were given to the caller
Crc                 ULONG
WantedCrc           ULONG
StreamOpen          BYTE
StreamEnd           BYTE
zs                  LIKE(z_stream_s_type)
Construct           PROCEDURE()
Destruct            PROCEDURE()
Init                PROCEDURE(*ZipApiWrapper Api, *CSTRING AnyPath)
Prepare             PROCEDURE(),LONG
OpenFile            PROCEDURE(),BYTE
IsAes               PROCEDURE(LONG unzFH, *UnzipFileInfoType FileInfo),BYTE
IsAesInside         PROCEDURE(LONG unzFH),BYTE
Open                PROCEDURE(LONG unzFH, *UnzipFileInfoType FileInfo, *CSTRING Password, *REAL EntrySize),LONG
CheckHeaders        PROCEDURE(LONG unzFH, *UnzipFileInfoType FileInfo),BYTE
Zip64Value          PROCEDURE(*STRING Buf, LONG First, LONG Last, LONG Number),REAL
FindKey             PROCEDURE(*CSTRING Password),LONG
Read                PROCEDURE(*STRING Buf),LONG
Check               PROCEDURE(),LONG
Close               PROCEDURE()
                  END

!--------------------------------------------------------------------
! AesReaderType methods
!--------------------------------------------------------------------
AesReaderType.Construct PROCEDURE()
  CODE

AesReaderType.Destruct PROCEDURE()
  CODE
  SELF.Close()
  IF SELF.hFile <> CZ_INVALID_HANDLE_VALUE THEN SELF.ZipApi.CloseFile(SELF.hFile).
  DISPOSE(SELF.Record)
  DISPOSE(SELF.Header)
  DISPOSE(SELF.InBuf)
  IF NOT SELF.Ranges &= NULL
    FREE(SELF.Ranges)
    DISPOSE(SELF.Ranges)
  END
  DISPOSE(SELF.Aes)
  DISPOSE(SELF.Writer)

! Only keeps the full path: a ZIP without AES costs nothing more
AesReaderType.Init PROCEDURE(*ZipApiWrapper Api, *CSTRING AnyPath)
PathLength        LONG,AUTO
  CODE
  SELF.ZipApi &= Api
  PathLength = Api.GetFullPathName(AnyPath, SELF.ZipPath)
  IF PathLength = 0 OR PathLength >= SIZE(SELF.ZipPath) THEN SELF.ZipPath = AnyPath.

! Gets what is needed to read entries, once. Returns 0 or an error
AesReaderType.Prepare PROCEDURE()
  CODE
  IF SELF.Writer &= NULL
    SELF.Writer &= NEW ZipWriterClass
    IF SELF.Writer &= NULL THEN RETURN CZ_ZIP_ERR_ALLOC.
    COMPILE('**u**',_USTRING_)
    SELF.Writer.ZipApi.Utf8Names = SELF.ZipApi.Utf8Names
    **u**
  END
  IF SELF.Record &= NULL THEN SELF.Record &= NEW STRING(46 + 3 * 65535).
  IF SELF.Header &= NULL THEN SELF.Header &= NEW STRING(30 + 2 * 65535).
  IF SELF.InBuf  &= NULL THEN SELF.InBuf  &= NEW STRING(262144).
  IF SELF.Ranges &= NULL THEN SELF.Ranges &= NEW AesRangeQueue.
  IF SELF.Aes    &= NULL THEN SELF.Aes    &= NEW ZipAesClass.
  IF SELF.Record &= NULL OR SELF.Header &= NULL OR SELF.InBuf &= NULL OR SELF.Ranges &= NULL OR SELF.Aes &= NULL
    RETURN CZ_ZIP_ERR_ALLOC
  END
  RETURN 0

! TRUE if the directory says that the current entry has AES: by its method or by the extra field.
! One of the two is enough, so that Open can refuse the entry if they do not agree
AesReaderType.IsAes PROCEDURE(LONG unzFH, *UnzipFileInfoType FileInfo)
Info              LIKE(UnzipFileInfoType)
NoName            CSTRING(2)
FieldPos          LONG
Size              LONG,AUTO
  CODE
  IF FileInfo.compression_method = CZ_AES_METHOD THEN RETURN TRUE.
  Size = FileInfo.size_file_extra
  IF Size < 4 OR Size > 65535 THEN RETURN FALSE.
  IF SELF.Prepare() <> 0 THEN RETURN TRUE.                 ! Open reports it
  IF SELF.ZipApi.unzGetCurrentFileInfo(unzFH, Info, NoName, 0, ADDRESS(SELF.Record), Size, CZ_NULL, 0) <> CZ_Z_OK THEN RETURN FALSE.
  RETURN CHOOSE(SELF.Writer.FindAesField(SELF.Record, 1, Size, FieldPos) <> 0, TRUE, FALSE)

! The same for the local header, of an entry that the DLL has opened. The directory did not say
! that it has AES, so then one of the two is false
AesReaderType.IsAesInside PROCEDURE(LONG unzFH)
FieldPos          LONG
Size              LONG,AUTO
Position          REAL
Start             REAL,AUTO
NameSize          LONG,AUTO
ExtraSize         LONG,AUTO
  CODE
  Size = SELF.ZipApi.unzGetLocalExtrafield(unzFH, CZ_NULL, 0)
  IF Size < 4 OR Size > 65535 THEN RETURN FALSE.
  IF SELF.Prepare() <> 0 THEN RETURN TRUE.
  DO ReadHeader
  ! Only if that is not possible the DLL reads it: with data in front of the ZIP it reads at the wrong place
  Size = SELF.ZipApi.unzGetLocalExtrafield(unzFH, ADDRESS(SELF.Record), Size)
  IF Size < 4 THEN RETURN FALSE.
  RETURN CHOOSE(SELF.Writer.FindAesField(SELF.Record, 1, Size, FieldPos) <> 0, TRUE, FALSE)

! Finds the local header with the directory record. Returns from the procedure if that worked
ReadHeader ROUTINE
  IF NOT SELF.OpenFile() THEN EXIT.
  IF SELF.ZipApi.unzGetRecordPos(unzFH, Position) <> CZ_Z_OK THEN EXIT.
  IF SELF.EndKnown THEN Position += SELF.ZipEnd.InFront.
  IF NOT SELF.Writer.ReadAt(SELF.hFile, Position, SELF.Record[1 : 46]) THEN EXIT.
  IF SELF.Writer.GetNumber(SELF.Record, 1, 4) <> 33639248 THEN EXIT.                         ! PK 1 2
  NameSize  = SELF.Writer.GetNumber(SELF.Record, 29, 2)
  ExtraSize = SELF.Writer.GetNumber(SELF.Record, 31, 2)
  Start = SELF.Writer.GetNumber(SELF.Record, 43, 4)
  IF Start = 4294967295
    IF ExtraSize = 0 THEN EXIT.
    IF NOT SELF.Writer.ReadAt(SELF.hFile, Position + 46 + NameSize, SELF.Record[47 : 46 + ExtraSize]) THEN EXIT.
    Start = SELF.Zip64Value(SELF.Record, 47, 46 + ExtraSize, 1 + |
      CHOOSE(SELF.Writer.GetNumber(SELF.Record, 25, 4) = 4294967295, 1, 0) + CHOOSE(SELF.Writer.GetNumber(SELF.Record, 21, 4) = 4294967295, 1, 0))
    IF Start < 0 THEN EXIT.
  END
  IF SELF.EndKnown THEN Start += SELF.ZipEnd.InFront.
  IF NOT SELF.Writer.ReadAt(SELF.hFile, Start, SELF.Header[1 : 30]) THEN EXIT.
  IF SELF.Writer.GetNumber(SELF.Header, 1, 4) <> 67324752 THEN EXIT.                         ! PK 3 4
  NameSize = SELF.Writer.GetNumber(SELF.Header, 27, 2)
  IF SELF.Writer.GetNumber(SELF.Header, 29, 2) <> Size THEN EXIT.
  IF NOT SELF.Writer.ReadAt(SELF.hFile, Start + 30 + NameSize, SELF.Header[1 : Size]) THEN EXIT.
  RETURN CHOOSE(SELF.Writer.FindAesField(SELF.Header, 1, Size, FieldPos) <> 0, TRUE, FALSE)

! Opens the ZIP a second time, when that is first needed
AesReaderType.OpenFile PROCEDURE()
  CODE
  IF SELF.hFile <> CZ_INVALID_HANDLE_VALUE THEN RETURN TRUE.
  SELF.hFile = SELF.ZipApi.CreateFile(SELF.ZipPath, CZ_GENERIC_READ, CZ_FILE_SHARE_ALL,,CZ_OPEN_EXISTING, 0, CZ_NULL)
  IF SELF.hFile = CZ_INVALID_HANDLE_VALUE THEN RETURN FALSE.
  SELF.EndKnown = SELF.Writer.ReadEnd(SELF.hFile, SELF.ZipEnd)
  RETURN TRUE

!--------------------------------------------------------------------
! Open - Opens the current entry
!
! Parameters:
!   unzFH, FileInfo - The ZIP, and what the DLL says about its current entry
!   Password        - The password of the caller
!   EntrySize       - Receives the size of the file
!
! Returns:
!   0 on success. CZ_ZIP_BADZIPFILE if anything in the ZIP is not right,
!   CZ_ZIP_ERR_PASSWORD if the password is wrong, CZ_ZIP_ERR_DLL if a DLL lacks a
!   function for AES, or another error if the ZIP cannot be read
!--------------------------------------------------------------------
AesReaderType.Open PROCEDURE(LONG unzFH, *UnzipFileInfoType FileInfo, *CSTRING Password, *REAL EntrySize)
ZlibVersion       CSTRING(CZ_ZLIB_VERSION)
Result            LONG,AUTO
  CODE
  SELF.Close()
  IF NOT SELF.ZipApi.CanUseAes(TRUE) THEN RETURN CZ_ZIP_ERR_DLL.
  Result = SELF.Prepare()
  IF Result <> 0 THEN RETURN Result.
  IF NOT SELF.OpenFile() THEN RETURN CZ_ZIP_ERR_FILE_OPEN.
  IF NOT SELF.CheckHeaders(unzFH, FileInfo) THEN RETURN CZ_ZIP_BADZIPFILE.
  Result = SELF.FindKey(Password)
  IF Result <> 0 THEN RETURN Result.

  SELF.Total = 0
  SELF.Crc = 0
  SELF.StreamEnd = FALSE
  IF SELF.Method = CZ_Z_DEFLATED
    CLEAR(SELF.zs)
    IF SELF.ZipApi.inflateInit2_(SELF.zs, -CZ_Z_WINDOW_BITS, ZlibVersion, SIZE(SELF.zs)) <> CZ_Z_OK
      SELF.Aes.Stop()
      RETURN CZ_ZIP_ERR_MEMORY
    END
    SELF.StreamOpen = TRUE
  END
  EntrySize = SELF.FullSize
  RETURN 0

!--------------------------------------------------------------------
! CheckHeaders - Reads and checks the directory record and the local header
!
! An entry must have method 99 and one good extra field for AES in both places. The only
! exception is a ZIP of this library where ZipWriterClass.FinishAes was interrupted: there the
! method can still be the one of the data inside, 0 or 8. All the rest must then be exactly
! what this library writes, and the entry is read as one with AES, never as another kind.
!
! Returns:
!   TRUE if everything is right. The fields of the open entry are filled in then
!--------------------------------------------------------------------
AesReaderType.CheckHeaders PROCEDURE(LONG unzFH, *UnzipFileInfoType FileInfo)
Position          REAL                         ! Of the record, and then of the local header
DirPos            REAL,AUTO                    ! No data can be from here on
NameSize          LONG,AUTO
ExtraSize         LONG,AUTO
CommentSize       LONG,AUTO
FieldPos          LONG
LocalField        LONG
LocalExtra        LONG,AUTO
CompSize          REAL,AUTO
LocalSize         REAL,AUTO
StoredMethod      LONG,AUTO
LocalMethod       LONG,AUTO
Streamed          BYTE,AUTO                    ! The local header may have zeros: the sizes come after the data
Number            LONG(0)
Start             REAL,AUTO
Extra             LONG,AUTO                    ! Bytes that are not data: salt, verifier and code
i                 LONG,AUTO
  CODE
  ! ---- The directory record. It must be the one that the DLL is at
  IF SELF.ZipApi.unzGetRecordPos(unzFH, Position) <> CZ_Z_OK THEN RETURN FALSE.
  IF SELF.EndKnown THEN Position += SELF.ZipEnd.InFront.
  IF NOT SELF.Writer.ReadAt(SELF.hFile, Position, SELF.Record[1 : 46]) THEN RETURN FALSE.
  IF SELF.Writer.GetNumber(SELF.Record, 1, 4) <> 33639248 THEN RETURN FALSE.                 ! PK 1 2
  NameSize    = SELF.Writer.GetNumber(SELF.Record, 29, 2)
  ExtraSize   = SELF.Writer.GetNumber(SELF.Record, 31, 2)
  CommentSize = SELF.Writer.GetNumber(SELF.Record, 33, 2)
  StoredMethod = SELF.Writer.GetNumber(SELF.Record, 11, 2)
  IF NameSize <> FileInfo.size_filename OR ExtraSize <> FileInfo.size_file_extra OR CommentSize <> FileInfo.size_file_comment THEN RETURN FALSE.
  IF StoredMethod <> FileInfo.compression_method THEN RETURN FALSE.
  IF SELF.Writer.GetNumber(SELF.Record, 9, 2) <> FileInfo.flag OR SELF.Writer.GetNumber(SELF.Record, 17, 4) <> FileInfo.crc THEN RETURN FALSE.
  IF NameSize + ExtraSize = 0 THEN RETURN FALSE.
  DirPos = CHOOSE(SELF.EndKnown = TRUE, SELF.ZipEnd.DirPos, Position)
  IF NOT SELF.Writer.ReadAt(SELF.hFile, Position, SELF.Record[1 : 46 + NameSize + ExtraSize]) THEN RETURN FALSE.

  ! Encrypted, and not with the "strong encryption" of another format (bits 6 and 13)
  IF BAND(FileInfo.flag, 1) = 0 OR BAND(FileInfo.flag, 2040h) <> 0 THEN RETURN FALSE.
  IF SELF.Writer.FindAesField(SELF.Record, 47 + NameSize, 46 + NameSize + ExtraSize, FieldPos) <> 1 THEN RETURN FALSE.
  SELF.Version  = SELF.Writer.GetNumber(SELF.Record, FieldPos + 4, 2)
  SELF.Strength = VAL(SELF.Record[FieldPos + 8])
  SELF.Method   = SELF.Writer.GetNumber(SELF.Record, FieldPos + 9, 2)
  IF SELF.Version < 1 OR SELF.Version > 2 THEN RETURN FALSE.
  IF VAL(SELF.Record[FieldPos + 6]) <> 65 OR VAL(SELF.Record[FieldPos + 7]) <> 69 THEN RETURN FALSE.   ! AE
  IF SELF.Strength < 1 OR SELF.Strength > 3 THEN RETURN FALSE.
  IF SELF.Method <> CZ_Z_STORE AND SELF.Method <> CZ_Z_DEFLATED THEN RETURN FALSE.
  SELF.WantedCrc = FileInfo.crc
  IF StoredMethod <> CZ_AES_METHOD             ! The exception: see above
    IF StoredMethod <> SELF.Method OR SELF.Version <> 2 OR SELF.Strength <> 3 OR FileInfo.crc <> 0 THEN RETURN FALSE.
  END

  ! ---- Sizes and position. Those that are FFFFFFFFh are in the Zip64 field, in this order
  SELF.FullSize = SELF.Writer.GetNumber(SELF.Record, 25, 4)
  IF SELF.FullSize = 4294967295
    Number += 1
    SELF.FullSize = SELF.Zip64Value(SELF.Record, 47 + NameSize, 46 + NameSize + ExtraSize, Number)
  END
  CompSize = SELF.Writer.GetNumber(SELF.Record, 21, 4)
  IF CompSize = 4294967295
    Number += 1
    CompSize = SELF.Zip64Value(SELF.Record, 47 + NameSize, 46 + NameSize + ExtraSize, Number)
  END
  Start = SELF.Writer.GetNumber(SELF.Record, 43, 4)
  IF Start = 4294967295
    Number += 1
    Start = SELF.Zip64Value(SELF.Record, 47 + NameSize, 46 + NameSize + ExtraSize, Number)
  END
  IF SELF.FullSize < 0 OR CompSize < 0 OR Start < 0 THEN RETURN FALSE.
  Extra = 4 + SELF.Strength * 4 + CZ_AES_VERIFIER_SIZE + CZ_AES_CODE_SIZE
  IF CompSize < Extra THEN RETURN FALSE.
  IF SELF.Method = CZ_Z_STORE AND SELF.FullSize <> CompSize - Extra THEN RETURN FALSE.
  IF SELF.Method = CZ_Z_DEFLATED AND CompSize = Extra THEN RETURN FALSE.                     ! Even no data has some deflate data
  IF SELF.EndKnown THEN Start += SELF.ZipEnd.InFront.
  IF Start + 30 + CompSize > DirPos THEN RETURN FALSE.

  ! ---- The local header must say the same
  IF NOT SELF.Writer.ReadAt(SELF.hFile, Start, SELF.Header[1 : 30]) THEN RETURN FALSE.
  IF SELF.Writer.GetNumber(SELF.Header, 1, 4) <> 67324752 THEN RETURN FALSE.                 ! PK 3 4
  IF SELF.Writer.GetNumber(SELF.Header, 27, 2) <> NameSize THEN RETURN FALSE.
  LocalExtra  = SELF.Writer.GetNumber(SELF.Header, 29, 2)
  LocalMethod = SELF.Writer.GetNumber(SELF.Header, 9, 2)
  IF BAND(SELF.Writer.GetNumber(SELF.Header, 7, 2), 2041h) <> 1 THEN RETURN FALSE.           ! The same three flags
  IF LocalMethod <> CZ_AES_METHOD
    ! FinishAes changes the local header first, so this is only right if the directory has not changed either
    IF StoredMethod = CZ_AES_METHOD OR LocalMethod <> SELF.Method THEN RETURN FALSE.
  END
  SELF.DataPos = Start + 30 + NameSize + LocalExtra
  IF SELF.DataPos + CompSize > DirPos THEN RETURN FALSE.
  IF NOT SELF.Writer.ReadAt(SELF.hFile, Start, SELF.Header[1 : 30 + NameSize + LocalExtra]) THEN RETURN FALSE.
  LOOP i = 1 TO NameSize                       ! By number: a comparison of text can see different bytes as equal
    IF VAL(SELF.Header[30 + i]) <> VAL(SELF.Record[46 + i]) THEN RETURN FALSE.
  END
  IF SELF.Writer.FindAesField(SELF.Header, 31 + NameSize, 30 + NameSize + LocalExtra, LocalField) <> 1 THEN RETURN FALSE.
  LOOP i = 4 TO 10
    IF VAL(SELF.Header[LocalField + i]) <> VAL(SELF.Record[FieldPos + i]) THEN RETURN FALSE.
  END

  Streamed = CHOOSE(BAND(SELF.Writer.GetNumber(SELF.Header, 7, 2), 8) <> 0, TRUE, FALSE)
  IF NOT Streamed AND SELF.Writer.GetNumber(SELF.Header, 15, 4) <> FileInfo.crc THEN RETURN FALSE.
  Number = 0
  LocalSize = SELF.Writer.GetNumber(SELF.Header, 23, 4)
  IF LocalSize = 4294967295
    Number += 1
    LocalSize = SELF.Zip64Value(SELF.Header, 31 + NameSize, 30 + NameSize + LocalExtra, Number)
  END
  IF LocalSize <> SELF.FullSize AND NOT (Streamed AND LocalSize = 0) THEN RETURN FALSE.
  LocalSize = SELF.Writer.GetNumber(SELF.Header, 19, 4)
  IF LocalSize = 4294967295
    Number += 1
    LocalSize = SELF.Zip64Value(SELF.Header, 31 + NameSize, 30 + NameSize + LocalExtra, Number)
  END
  IF LocalSize <> CompSize AND NOT (Streamed AND LocalSize = 0) THEN RETURN FALSE.

  ! ---- No byte may belong to two entries with AES
  SELF.Ranges.Start = Start
  GET(SELF.Ranges, SELF.Ranges.Start)
  IF NOT ERRORCODE() THEN RETURN FALSE.
  SELF.Ranges.Start = Start
  SELF.Ranges.Stop  = SELF.DataPos + CompSize
  ADD(SELF.Ranges, SELF.Ranges.Start)
  IF ERRORCODE() THEN RETURN FALSE.
  i = POINTER(SELF.Ranges)
  IF i > 1
    GET(SELF.Ranges, i - 1)
    IF SELF.Ranges.Stop > Start THEN RETURN FALSE.
  END
  IF i < RECORDS(SELF.Ranges)
    GET(SELF.Ranges, i + 1)
    IF SELF.Ranges.Start < SELF.DataPos + CompSize THEN RETURN FALSE.
  END
  SELF.Left = CompSize - Extra
  RETURN TRUE

! Gets a number of 8 bytes from the Zip64 extra field: Number is 1 for the first. -1 if it is not there
AesReaderType.Zip64Value PROCEDURE(*STRING Buf, LONG First, LONG Last, LONG Number)
Pos               LONG,AUTO
Size              LONG,AUTO
  CODE
  Pos = First
  LOOP WHILE Pos + 3 <= Last
    Size = SELF.Writer.GetNumber(Buf, Pos + 2, 2)
    IF Pos + 3 + Size > Last THEN RETURN -1.
    IF SELF.Writer.GetNumber(Buf, Pos, 2) = 1
      IF Number * 8 > Size THEN RETURN -1.
      RETURN SELF.Writer.GetNumber(Buf, Pos + 4 + (Number - 1) * 8, 8)
    END
    Pos += 4 + Size
  END
  RETURN -1

!--------------------------------------------------------------------
! FindKey - Reads the salt and makes the keys
!
! This library encrypts with the password without spaces at the end, in the Windows code
! page. Another program can use the spaces too, or UTF-8. So those are tried next.
!
! Returns:
!   0 on success, CZ_ZIP_ERR_PASSWORD if every form is wrong, or another error. One in
!   65536 wrong passwords passes here: then the code at the end shows it
!--------------------------------------------------------------------
AesReaderType.FindKey PROCEDURE(*CSTRING Password)
Salt              STRING(16 + CZ_AES_VERIFIER_SIZE)
SaltSize          LONG,AUTO
Clipped           CSTRING(256)
Utf8              CSTRING(1021)
Attempt           LONG,AUTO
Form              LONG,AUTO
Result            LONG,AUTO
  CODE
  SaltSize = 4 + SELF.Strength * 4
  IF NOT SELF.Writer.ReadAt(SELF.hFile, SELF.DataPos, Salt[1 : SaltSize + CZ_AES_VERIFIER_SIZE]) THEN RETURN CZ_ZIP_ERR_FILE_READ.
  SELF.DataPos += SaltSize + CZ_AES_VERIFIER_SIZE
  Clipped = CLIP(Password)
  Result = CZ_ZIP_ERR_PASSWORD
  LOOP Attempt = 0 TO 3
    ! First the form that was right for the entry before this one
    Form = CHOOSE(Attempt = 0, SELF.GoodPassword, Attempt - 1)
    IF Attempt > 0 AND Form = SELF.GoodPassword THEN CYCLE.
    CASE Form
    OF 0
      Result = SELF.Aes.Start(Clipped, ADDRESS(Salt), SELF.Strength)
    OF 1
      IF LEN(Clipped) = LEN(Password) THEN CYCLE.
      Result = SELF.Aes.Start(Password, ADDRESS(Salt), SELF.Strength)
    OF 2
      IF SELF.ZipApi.IsUtf8(Clipped) THEN CYCLE.           ! Also if it is ASCII: then nothing changes
      IF NOT SELF.ZipApi.ConvertName(CZ_CP_ACP, CZ_CP_UTF8, Clipped, Utf8) THEN CYCLE.
      Result = SELF.Aes.Start(Utf8, ADDRESS(Salt), SELF.Strength)
    END
    IF Result <> 0 THEN BREAK.
    IF VAL(SELF.Aes.Verifier[1]) = VAL(Salt[SaltSize + 1]) AND VAL(SELF.Aes.Verifier[2]) = VAL(Salt[SaltSize + 2])
      SELF.GoodPassword = Form
      BREAK
    END
    Result = CZ_ZIP_ERR_PASSWORD
  END
  CLEAR(Clipped)
  CLEAR(Utf8)
  IF Result <> 0 THEN SELF.Aes.Stop().
  RETURN Result

!--------------------------------------------------------------------
! Read - Gives the next part of the file
!
! Returns:
!   The number of bytes in Buf. 0 after the last part, when the code and the size are right.
!   CZ_ZIP_ERR_EXTRACT if anything in the data is wrong: the caller cannot see what, because
!   the difference could help to find out something about the encrypted data.
!   CZ_ZIP_ERR_FILE_READ if the ZIP cannot be read
!--------------------------------------------------------------------
AesReaderType.Read PROCEDURE(*STRING Buf)
Step              LONG,AUTO
Got               LONG,AUTO
Result            LONG,AUTO
  CODE
  IF SELF.Method = CZ_Z_STORE
    IF SELF.Left = 0 THEN RETURN SELF.Check().
    Step = CHOOSE(SELF.Left > SIZE(Buf), SIZE(Buf), SELF.Left)
    IF NOT SELF.Writer.ReadAt(SELF.hFile, SELF.DataPos, Buf[1 : Step]) THEN RETURN CZ_ZIP_ERR_FILE_READ.
    IF SELF.Aes.Decrypt(ADDRESS(Buf), Step) <> 0 THEN RETURN CZ_ZIP_ERR_EXTRACT.
    SELF.DataPos += Step
    SELF.Left -= Step
    Got = Step
  ELSE
    IF NOT SELF.StreamOpen THEN RETURN CZ_ZIP_ERR_EXTRACT.
    LOOP
      IF SELF.StreamEnd THEN RETURN SELF.Check().
      IF SELF.zs.avail_in = 0 AND SELF.Left > 0
        Step = CHOOSE(SELF.Left > SIZE(SELF.InBuf), SIZE(SELF.InBuf), SELF.Left)
        IF NOT SELF.Writer.ReadAt(SELF.hFile, SELF.DataPos, SELF.InBuf[1 : Step]) THEN RETURN CZ_ZIP_ERR_FILE_READ.
        IF SELF.Aes.Decrypt(ADDRESS(SELF.InBuf), Step) <> 0 THEN RETURN CZ_ZIP_ERR_EXTRACT.
        SELF.DataPos += Step
        SELF.Left -= Step
        SELF.zs.next_in  = ADDRESS(SELF.InBuf)
        SELF.zs.avail_in = Step
      END
      SELF.zs.next_out  = ADDRESS(Buf)
      SELF.zs.avail_out = SIZE(Buf)
      Step = SELF.zs.avail_in
      Result = SELF.ZipApi.inflate(ADDRESS(SELF.zs), CZ_Z_NO_FLUSH)
      Got = SIZE(Buf) - SELF.zs.avail_out
      IF Result = CZ_Z_STREAM_END
        SELF.StreamEnd = TRUE
        IF SELF.zs.avail_in > 0 OR SELF.Left > 0 THEN RETURN CZ_ZIP_ERR_EXTRACT.  ! Data after the end
      ELSIF Result <> CZ_Z_OK AND Result <> CZ_Z_BUF_ERROR
        RETURN CZ_ZIP_ERR_EXTRACT
      ELSIF Got = 0 AND SELF.zs.avail_in = Step
        RETURN CZ_ZIP_ERR_EXTRACT                          ! Nothing happened: the data ends too early
      END
      IF Got > 0 THEN BREAK.
    END
  END
  SELF.Total += Got
  IF SELF.Total > SELF.FullSize THEN RETURN CZ_ZIP_ERR_EXTRACT.    ! Before it can fill the disk
  IF SELF.Version = 1 THEN SELF.Crc = SELF.ZipApi.crc32(SELF.Crc, Buf, Got).
  RETURN Got

! After all data: 0 if the encrypted data is what was written with this password. The code is
! only over that data. Someone can change the compression method, the version and the size in
! both headers: then this gives 0 too, and the file has for example the compressed data
AesReaderType.Check PROCEDURE()
Stored            STRING(CZ_AES_CODE_SIZE)
Code              STRING(CZ_AES_CODE_SIZE)
Difference        LONG(0)
i                 LONG,AUTO
  CODE
  IF NOT SELF.Writer.ReadAt(SELF.hFile, SELF.DataPos, Stored) THEN RETURN CZ_ZIP_ERR_FILE_READ.
  IF SELF.Aes.Finish(Code) <> 0 THEN RETURN CZ_ZIP_ERR_EXTRACT.
  LOOP i = 1 TO SIZE(Code)                                 ! Always all bytes
    Difference = BOR(Difference, BXOR(VAL(Code[i]), VAL(Stored[i])))
  END
  IF Difference <> 0 OR SELF.Total <> SELF.FullSize THEN RETURN CZ_ZIP_ERR_EXTRACT.
  IF SELF.Version = 1 AND SELF.Crc <> SELF.WantedCrc THEN RETURN CZ_ZIP_ERR_EXTRACT.
  RETURN 0

AesReaderType.Close PROCEDURE()
  CODE
  IF SELF.StreamOpen THEN SELF.ZipApi.inflateEnd(SELF.zs).
  SELF.StreamOpen = FALSE
  IF NOT SELF.InBuf &= NULL AND SELF.Method = CZ_Z_DEFLATED THEN CLEAR(SELF.InBuf).   ! It has decrypted data
  SELF.Method = CZ_Z_STORE
  IF NOT SELF.Aes &= NULL THEN SELF.Aes.Stop().

!====================================================================

  COMPILE('**u**',_USTRING_)
! Length of a name in the way Windows counts it: characters of UTF-16 for a name in UTF-8, otherwise bytes
uz_NameLen PROCEDURE(STRING AnyName, BYTE Utf8Names)
NameLen           LONG
i                 LONG,AUTO
  CODE
  IF NOT Utf8Names THEN RETURN LEN(AnyName).
  LOOP i = 1 TO LEN(AnyName)
    IF BAND(VAL(AnyName[i]), 0C0h) <> 80h THEN NameLen += 1.   ! The other bytes of a character do not count,
    IF VAL(AnyName[i]) >= 0F0h THEN NameLen += 1.              ! but one of 4 bytes counts for two
  END
  RETURN NameLen

! Cuts a name in a field of a record or class: without UTF-8 to the size that such a field has in Clarion 10.
! In UTF-8 only a name that fills its field is cut: it loses its last character if that has more than one byte,
! also when that character is complete
uz_CutName PROCEDURE(*CSTRING AnyName, BYTE Utf8Names)
i                 LONG,AUTO
  CODE
  IF NOT Utf8Names
    IF LEN(AnyName) > FILE:MaxFilePath THEN AnyName = AnyName[1 : FILE:MaxFilePath].
    RETURN
  END
  IF LEN(AnyName) < SIZE(AnyName) - 1 THEN RETURN.
  LOOP i = LEN(AnyName) TO 1 BY -1
    IF BAND(VAL(AnyName[i]), 0C0h) <> 80h THEN BREAK.
  END
  IF i > 1 AND VAL(AnyName[i]) >= 0C0h THEN AnyName = AnyName[1 : i-1].
  **u**

!--------------------------------------------------------------------
! ZipReaderClass methods
!--------------------------------------------------------------------
ZipReaderClass.Construct PROCEDURE()
  CODE
  Self.ZipApi &= NEW ZipApiWrapper
  Self.Errors &= NEW ZipErrorClass
  Self.StringUtils &= NEW ZipStringUtilsClass
  
ZipReaderClass.Destruct  PROCEDURE()
  CODE
  Dispose(Self.ZipApi)
  Dispose(Self.Errors)
  Dispose(Self.StringUtils)

!--------------------------------------------------------------------
! ExtractZipFile - Extracts all files from a ZIP file to a folder
!
! Parameters:
!   Options - Extraction options
!
! Returns:
!   0 on success, error code on failure
!--------------------------------------------------------------------
ZipReaderClass.ExtractZipFile PROCEDURE(*UnzipOptionsType Options)
  CODE
  RETURN SELF.ReadEntries(Options, FALSE)

!--------------------------------------------------------------------
! TestZipFile - Reads every entry and checks its size and CRC
!
! Nothing is written. It stops at the first damaged entry: ErrorFile is its name.
! Only the data is checked: a name that extraction would refuse is not an error.
!
! Parameters:
!   Options - Only ZipName, Password and ShowProgress are used
!
! Returns:
!   0 if every entry is good, otherwise the error that extraction would give
!--------------------------------------------------------------------
ZipReaderClass.TestZipFile PROCEDURE(*UnzipOptionsType Options)
  CODE
  RETURN SELF.ReadEntries(Options, TRUE)

!--------------------------------------------------------------------
! ExtractFiles - Extracts the files that match a pattern
!
! Parameters:
!   Options - As for ExtractZipFile
!   Pattern - One or more patterns, separated by |. * stands for any text, slashes
!             included, and ? for one character. Case does not matter, / and \ are the same.
!             *.txt        compared with the file name, in any folder
!             docs/*.txt   compared with the whole path
!             /*.txt       only files that are not in a folder
!             docs/        everything in the folder docs
!
! Returns:
!   0 on success, error code on failure. CZ_ZIP_ERR_NOT_FOUND if a pattern matches
!   nothing: the other files are extracted, and ErrorFile is the first such pattern
!--------------------------------------------------------------------
ZipReaderClass.ExtractFiles PROCEDURE(*UnzipOptionsType Options, STRING Pattern)
Patterns          QUEUE(UnzipPatternQueueType)
                  END
PartStart         LONG(1)
PartEnd           LONG,AUTO
PartLen           LONG,AUTO
FromTop           BYTE,AUTO
IsFolder          BYTE,AUTO
  CODE
  SELF.ErrorFile = ''
  LOOP WHILE PartStart <= LEN(Pattern)
    PartEnd = SELF.ZipApi.FindText('|', Pattern, PartStart)
    IF PartEnd = 0 THEN PartEnd = LEN(Pattern) + 1.
    IF PartEnd > PartStart
      PartLen = LEN(CLIP(Pattern[PartStart : PartEnd - 1]))    ! No file name can end in a space
      OMIT('**u**',_USTRING_)
      IF PartLen > FILE:MaxFilePath                            ! A shortened one would match other files
      **u**
      COMPILE('**u**',_USTRING_)
      IF PartLen > FILE:MaxFilePath AND uz_NameLen(Pattern[PartStart : PartStart + PartLen - 1], SELF.ZipApi.Utf8Names) > FILE:MaxFilePath
      **u**
        SELF.ErrorFile = SUB(Pattern, PartStart, PartLen)
        COMPILE('**u**',_USTRING_)
        uz_CutName(SELF.ErrorFile, SELF.ZipApi.Utf8Names)
        **u**
        Self.Errors.SetError('ExtractFiles: A pattern is too long', CZ_ZIP_ERR_INVALID_PARAMETER)
        RETURN CZ_ZIP_ERR_INVALID_PARAMETER
      END
      IF PartLen > 0 THEN DO AddPattern.
    END
    PartStart = PartEnd + 1
  END
  IF RECORDS(Patterns) = 0
    Self.Errors.SetError('ExtractFiles: The pattern is blank', CZ_ZIP_ERR_INVALID_PARAMETER)
    RETURN CZ_ZIP_ERR_INVALID_PARAMETER
  END
  RETURN SELF.ReadEntries(Options, FALSE, , Patterns)

AddPattern ROUTINE
  CLEAR(Patterns)
  Patterns.Original = SUB(Pattern, PartStart, PartLen)
  Patterns.Pattern = Patterns.Original
  SELF.UseSlashes(Patterns.Pattern)
  SELF.ZipApi.UpperCase(Patterns.Pattern)
  OMIT('**u**',_USTRING_)
  IsFolder = CHOOSE(Patterns.Pattern[PartLen] = '/', TRUE, FALSE)
  **u**
  COMPILE('**u**',_USTRING_)
  IsFolder = CHOOSE(Patterns.Pattern[LEN(Patterns.Pattern)] = '/', TRUE, FALSE)   ! UpperCase can make it shorter than PartLen
  **u**
  IF IsFolder THEN Patterns.Pattern = Patterns.Pattern & '*'.
  FromTop = FALSE
  LOOP WHILE Patterns.Pattern[1] = '/'
    FromTop = TRUE
    Patterns.Pattern = SUB(Patterns.Pattern, 2, LEN(Patterns.Pattern) - 1)
  END
  IF IsFolder OR INSTRING('/', Patterns.Pattern, 1, 1) > 0
    Patterns.Scope = UZ_SCOPE_PATH
  ELSE
    Patterns.Scope = CHOOSE(FromTop = TRUE, UZ_SCOPE_TOP, UZ_SCOPE_NAME)
  END
  ADD(Patterns)

!--------------------------------------------------------------------
! ExtractFiles - Extracts the entries in a queue
!
! Parameters:
!   Options - As for ExtractZipFile
!   Files   - Records from GetZipContents. Only ZipFileName is used, and it must be
!             exactly the name in the ZIP. A folder record is only the folder itself
!             and not the files in it. The queue is not changed
!
! Returns:
!   0 on success, error code on failure. CZ_ZIP_ERR_NOT_FOUND if a record is not in
!   the ZIP: the other files are extracted, and ErrorFile is the first such name
!--------------------------------------------------------------------
ZipReaderClass.ExtractFiles PROCEDURE(*UnzipOptionsType Options, *ZipQueueType Files)
Names             QUEUE(UnzipNameQueueType)
                  END
Saved             QUEUE(ZipQueueType)                          ! The record buffer of the caller
                  END
SavedPointer      LONG,AUTO
i                 LONG,AUTO
  CODE
  SELF.ErrorFile = ''
  IF RECORDS(Files) = 0
    Self.Errors.SetError('ExtractFiles: The queue is empty', CZ_ZIP_ERR_INVALID_PARAMETER)
    RETURN CZ_ZIP_ERR_INVALID_PARAMETER
  END
  IF SELF.ZipApi.LoadLibs() <> LEVEL:Benign                    ! NameHash needs it
    Self.Errors.SetError('ExtractFiles: DLL not available', CZ_ZIP_ERR_DLL)
    RETURN CZ_ZIP_ERR_DLL
  END
  Saved = Files
  SavedPointer = POINTER(Files)
  LOOP i = 1 TO RECORDS(Files)
    GET(Files, i)
    CLEAR(Names)
    Names.Name = Files.ZipFileName
    COMPILE('**u**',_USTRING_)
    uz_CutName(Names.Name, SELF.ZipApi.Utf8Names)
    **u**
    Names.Hash = SELF.NameHash(Names.Name)
    Names.Order = i
    ADD(Names)
  END
  GET(Files, SavedPointer)
  Files = Saved
  SORT(Names, Names.Hash)                                      ! Makes finding a name fast, however many there are
  RETURN SELF.ReadEntries(Options, FALSE, Names)

!--------------------------------------------------------------------
! ReadEntries - Reads the entries of a ZIP: the work of ExtractZipFile,
! ExtractFiles and TestZipFile
!
! Parameters:
!   Options  - Extraction options
!   TestOnly - TRUE to read and check every entry without writing anything
!   Names    - Only extract these entries, sorted by Hash
!   Patterns - Only extract entries that match one of these
!
! Returns:
!   0 on success, error code on failure
!--------------------------------------------------------------------
ZipReaderClass.ReadEntries PROCEDURE(*UnzipOptionsType Options, BYTE TestOnly, <*UnzipNameQueueType Names>, <*UnzipPatternQueueType Patterns>)
unzFH             LONG
FileBuffer        &STRING
BufferSize        LONG(262144)        ! Default 256KB buffer size
BytesRead         LONG
BytesWritten      ULONG
FileHandle        LONG
FileName          CSTRING(65536)
FilePath          CSTRING(CZ_NAME_SIZE+FILE:MaxFilePath-1)
TempPath          CSTRING(CZ_NAME_SIZE)
TotalRead         REAL                ! A ULONG cannot count above 4 GB
EntrySize         REAL                ! Uncompressed size that the ZIP states
OnlyLowSize       BYTE(FALSE)         ! EntrySize has only the low 32 bits of that size
SizeUnknown       BYTE(FALSE)         ! The ZIP does not have the real size
Method            CSTRING(20)         ! The method that the caller used, for messages
EntryCrc          ULONG
FileComplete      BYTE(FALSE)
MoveFlags         LONG
RefusedCount      LONG                ! Existing files kept because of UZ_OVERWRITE_FAIL
Cancelled         BYTE(FALSE)
Written           QUEUE(UnzipWrittenQueueType)
                  END
DirectoryPath     CSTRING(CZ_NAME_SIZE)
Result            LONG
  OMIT('**u**',_USTRING_)
OutputDir         CSTRING(FILE:MaxFilePath+1)
  **u**
  COMPILE('**u**',_USTRING_)
OutputDir         CSTRING(FILE:MaxFilePath * (1 + 2 * SELF.ZipApi.Utf8Names) + 1)
  **u**
csZipName         CSTRING(CZ_NAME_SIZE)
TotalFiles        LONG
CurrentFile       LONG
FileUtility       ZipFileUtilitiesClass
ClosingWindow     BYTE(0)
FileInfo          LIKE(UnzipFileInfoType)
LocalPassword     CSTRING(256)
ReturnValue       LONG
Working           BYTE(FALSE)         ! Entries are being extracted, a part on each timer event
EntryOpen         BYTE(FALSE)         ! Halfway an entry: the temporary file is open too
ButtonShown       BYTE
ProgramCloses     BYTE(FALSE)
SliceStart        LONG
ByName            BYTE                ! Extract the entries in Names
ByPattern         BYTE                ! Extract the entries that match Patterns
Counting          BYTE(FALSE)         ! Chosen entries are being counted, for the progress bar
IsFolder          BYTE
Chosen            BYTE
EndReached        BYTE(FALSE)         ! Every entry was handled
SeenError         LONG                ! The error code that SELF.ErrorFile belongs to
KeptFile          CSTRING(CZ_NAME_SIZE)  ! First existing file kept because of UZ_OVERWRITE_FAIL
StrayFile         CSTRING(CZ_NAME_SIZE)  ! First old file that Windows renamed, and that did not get its name back
UnusableName      CSTRING(CZ_NAME_SIZE)  ! First entry that no pattern can choose
UnusableCount     LONG
MissingOrder      LONG                ! Place of the first record that is not in the ZIP
AesReader         AesReaderType       ! For entries with AES, which the DLL cannot read
AesEntry          BYTE(FALSE)         ! The current entry has AES
i                 LONG,AUTO
Window            WINDOW('Extracting Files'),AT(,,218,88),CENTER,GRAY,FONT('Segoe UI',9),TIMER(1)
                    PROGRESS,AT(13,21,187,24),USE(?PROGRESS1),RANGE(0,100)
                    BUTTON('Cancel'),AT(79,58,60,16),USE(?CancelButton),KEY(27),SKIP
                  END
  CODE
  ByName = CHOOSE(NOT OMITTED(Names))
  ByPattern = CHOOSE(NOT OMITTED(Patterns))
  Method = CHOOSE(TestOnly = TRUE, 'TestZipFile', CHOOSE(ByName OR ByPattern, 'ExtractFiles', 'ExtractZipFile'))
  Self.Trace(Method & ': Start')
  SetCursor(Cursor:Wait)
  Self.UnzipOptions = Options
  ! Reset any previous error state so success requires a new error to be set
  Self.Errors.SetError('',CZ_Z_OK)
  SELF.CancelPressed = FALSE
  SELF.ErrorFile = ''
  COMPILE('**u**',_USTRING_)
  FileUtility.ZipApi.Utf8Names = SELF.ZipApi.Utf8Names
  FileUtility.StringUtils.ZipApi.Utf8Names = SELF.ZipApi.Utf8Names
  **u**

  FileBuffer &= NEW STRING(BufferSize)

  OPEN(Window)
  IF TestOnly THEN Window{PROP:Text} = 'Testing Files'.
  ButtonShown = Self.UnzipOptions.ShowProgress
  IF ButtonShown AND NOT SELF.Owner &= NULL THEN ButtonShown = SELF.Owner.ShowCancelButton.
  IF NOT ButtonShown
    DISABLE(?CancelButton)                 ! Or Esc would still press it
    HIDE(?CancelButton)
    Window{PROP:Height} = 72
  END
  IF NOT Self.UnzipOptions.ShowProgress
    Window{PROP:Hide} = TRUE
  END

  ACCEPT
    CASE EVENT()

    OF EVENT:OpenWindow
      OutputDir = CLIP(Self.UnzipOptions.OutputFolder)
      ! Use StringUtils to ensure trailing slash
      FilePath = SELF.StringUtils.EnsureTrailingSlash(OutputDir)
      ! Work with the full path, so every entry can be checked against it
      Result = SELF.ZipApi.GetFullPathName(FilePath, OutputDir)
      IF NOT TestOnly AND (FilePath = '' OR Result = 0 OR Result >= SIZE(OutputDir))
        Self.Errors.SetError(Method & ': Output folder is blank or not valid [' & FilePath & ']', CZ_ZIP_ERR_INVALID_PARAMETER)
        ClosingWindow = 1
        POST(EVENT:CloseWindow)
        CYCLE
      END

      csZipName = CLIP(Self.UnzipOptions.ZipName)
      AesReader.Init(SELF.ZipApi, csZipName)
      unzFH = SELF.ZipApi.unzOpen(csZipName)
      IF unzFH <= 0
        Self.Errors.SetError(Method & ': Failed to open ZIP [' & csZipName & ']', SELF.OpenErrorCode())
        ClosingWindow = 1
        POST(EVENT:CloseWindow)
      ELSE
        IF Self.UnzipOptions.ShowProgress AND (ByName OR ByPattern)
          Counting = TRUE                  ! Takes longer, so it is done on the timer events too
        ELSIF Self.UnzipOptions.ShowProgress
          Result = SELF.ZipApi.unzGoToFirstFile(unzFH)
          LOOP WHILE Result = CZ_Z_OK AND NOT SELF.Stopping()
            TotalFiles += 1
            Result = SELF.ZipApi.unzGoToNextFile(unzFH)
          END
          ?PROGRESS1{PROP:RangeLow}  = 0
          ?PROGRESS1{PROP:RangeHigh} = TotalFiles
          ?PROGRESS1{PROP:Progress}  = 0
          DISPLAY(?PROGRESS1)
        END

        Result = SELF.ZipApi.unzGoToFirstFile(unzFH)
        IF Result = CZ_Z_OK
          CurrentFile = 0
          Working = TRUE
        ELSIF Result = CZ_END_OF_LIST
          SELF.Trace(Method & ': ZIP contains no files (END_OF_LIST)')
          EndReached = TRUE
          ClosingWindow = 1
          POST(EVENT:CloseWindow)
        ELSE
          Self.Errors.SetError(Method & ': unzGoToFirstFile', Result)
          ClosingWindow = 1
          POST(EVENT:CloseWindow)
        END
      END

    OF EVENT:Accepted
      IF FIELD() = ?CancelButton THEN DO PressCancel.

    OF EVENT:Timer
      ! Work for a tenth of a second and then let the window handle its events. Windows
      ! sends the next timer event at once if nothing else is waiting, so this costs no
      ! time. Posting an event instead would keep the button from ever being seen
      IF Working
        SliceStart = CLOCK()
        LOOP
          IF SELF.Stopping()
            DO StopExtracting
          ELSIF Counting
            DO CountEntry
          ELSIF EntryOpen
            DO ExtractPiece
          ELSE
            DO StartEntry
          END
          IF NOT Working OR ABS(CLOCK() - SliceStart) >= 10 THEN BREAK.
        END
        IF Self.UnzipOptions.ShowProgress AND ?PROGRESS1{PROP:Progress} <> CurrentFile
          ?PROGRESS1{PROP:Progress} = CurrentFile
          DISPLAY(?PROGRESS1)
        END
      END

    OF EVENT:CloseDown
      ProgramCloses = TRUE

    OF EVENT:CloseWindow
      ! Alt+F4, Shift+Esc, or Esc without a Cancel button. Only the button allows to stop
      IF Working AND NOT ProgramCloses
        DO PressCancel
        CYCLE
      END
      Self.Trace(Method & ': Closing window event received')
      BREAK
    END
  END

  ! ACCEPT can also end early, for example when the application is closing
  IF Working THEN DO StopExtracting.

  ! Without this a test that never ran would call the ZIP good
  IF (TestOnly OR ByName OR ByPattern) AND NOT EndReached AND Self.Errors.GetErrorCode() = CZ_ZIP_OK
    Self.Errors.SetError(Method & ': The window closed before the end', CZ_ZIP_ERR_CANCELLED)
  END

  ! The DLL stops without an error if the ZIP states fewer entries than it has
  IF TestOnly AND Self.Errors.GetErrorCode() = CZ_ZIP_OK
    IF NOT SELF.HasAllEntries(csZipName)
      Self.Errors.SetError(Method & ': The number of entries is not right, or the directory cannot be read', CZ_ZIP_BADZIPFILE)
    END
  END

  ! Report what was asked for and is not in the ZIP, unless something worse happened
  IF Self.Errors.GetErrorCode() = CZ_ZIP_OK
    IF ByName THEN DO CheckNames.
    IF ByPattern THEN DO CheckPatterns.
  END

  ! Report files that were not replaced, unless something worse happened
  IF RefusedCount > 0 AND Self.Errors.GetErrorCode() = CZ_ZIP_OK
    Self.Errors.SetError(Method & ': ' & RefusedCount & ' existing file(s) not replaced', CZ_ZIP_ERR_FILE_EXISTS)
    SELF.ErrorFile = KeptFile
  END

  ! Goes before every other error, also a cancel: the user's own file has another name now
  IF StrayFile
    Self.Errors.SetError(Method & ': An existing file is now [' & StrayFile & ']', CZ_ZIP_ERR_FILE_WRITE)
    SELF.ErrorFile = StrayFile
  END
  COMPILE('**u**',_USTRING_)
  uz_CutName(SELF.ErrorFile, SELF.ZipApi.Utf8Names)
  **u**

  ! Prepare return value
  IF ClosingWindow = 0 AND Self.Errors.GetErrorCode() = CZ_ZIP_OK
    Self.Trace(Method & ': Completed successfully')
    ReturnValue = CZ_ZIP_OK
  ELSE
    Self.Trace(Method & ': Ended with errors (ErrorCode=' & Self.Errors.GetErrorCode() & ')')
    ReturnValue = Self.Errors.GetErrorCode()
  END

  CLOSE(Window)

  IF unzFH > 0
    Result = SELF.ZipApi.unzClose(unzFH)
    IF Result <> CZ_Z_OK
      Self.Errors.SetError(Method & ': Failed to Close File', CZ_ZIP_ERR_EXTRACT)
    END
  END

  DISPOSE(FileBuffer)

  SetCursor()
  Self.Trace(Method & ': End with return value ' & ReturnValue)

  RETURN ReturnValue

! The user wants to stop. Has no effect if the Cancel button is not shown
PressCancel ROUTINE
  IF ButtonShown
    IF SELF.Owner &= NULL
      SELF.CancelPressed = TRUE
    ELSE
      SELF.Owner.Cancel()
    END
  END

! Ends the extraction before the last entry is complete
StopExtracting ROUTINE
  IF EntryOpen
    FileComplete = FALSE
    DO EndEntry
  END
  Self.Errors.SetError(Method & ': Cancelled', CZ_ZIP_ERR_CANCELLED)
  SELF.ErrorFile = ''
  Working = FALSE
  ClosingWindow = 1
  POST(EVENT:CloseWindow)

! Reads the name of the current entry, and decides whether the entry is wanted
LookAtEntry ROUTINE
  CLEAR(FileInfo)
  Result = SELF.GetEntryInfo(unzFH, FileInfo, FileName)
  IsFolder = CHOOSE(SELF.EndsInSlash(FileName) OR BAND(FileInfo.external_fa, CZ_FILE_ATTRIBUTE_DIRECTORY) <> 0, TRUE, FALSE)
  Chosen = TRUE
  IF ByName OR ByPattern
    IF Result = CZ_ZIP_ERR_NAME
      Chosen = FALSE                         ! The name is only for display
    ELSIF Result = CZ_Z_OK AND ByName
      Chosen = SELF.IsChosenName(Names, FileName)
    ELSIF Result = CZ_Z_OK
      Chosen = SELF.IsChosenPattern(Patterns, FileName, IsFolder)
    END
  END

! Counts the current entry if it is wanted. After the last one the real work starts
CountEntry ROUTINE
  DO LookAtEntry
  IF Chosen THEN TotalFiles += 1.
  IF SELF.ZipApi.unzGoToNextFile(unzFH) = CZ_Z_OK THEN EXIT.   ! An error is reported by NextEntry later
  Counting = FALSE
  ?PROGRESS1{PROP:RangeLow}  = 0
  ?PROGRESS1{PROP:RangeHigh} = TotalFiles
  ?PROGRESS1{PROP:Progress}  = 0
  DISPLAY(?PROGRESS1)
  Result = SELF.ZipApi.unzGoToFirstFile(unzFH)
  IF Result <> CZ_Z_OK
    Self.Errors.SetError(Method & ': unzGoToFirstFile', Result)
    Working = FALSE
    ClosingWindow = 1
    POST(EVENT:CloseWindow)
  END

! Handles the current entry. A file is only opened here: ExtractPiece does the rest
StartEntry ROUTINE
  DO LookAtEntry
  IF NOT Chosen
    IF Result = CZ_ZIP_ERR_NAME
      UnusableCount += 1
      IF UnusableCount = 1 THEN UnusableName = FileName.
    END
    DO NextEntry
    EXIT
  END
  CurrentFile += 1
  IF Result = CZ_Z_OK OR Result = CZ_ZIP_ERR_NAME
    IF TestOnly
      ! Extraction ignores what is in a folder entry, so without data there is nothing to check
      IF NOT IsFolder OR FileInfo.uncompressed_size > 0 THEN DO OpenEntry.
      IF EntryOpen THEN EXIT.
    ELSIF Result = CZ_ZIP_ERR_NAME
      Self.Errors.SetError(Method & ': Entry name cannot be used on this PC [' & CLIP(FileName) & ']', CZ_ZIP_ERR_NAME)
      ClosingWindow = 1
      POST(EVENT:CloseWindow)
    ELSIF FileInfo.size_filename <> 0 AND NOT SELF.GetEntryTarget(OutputDir, FileName, FilePath)
      Self.Errors.SetError(Method & ': Unsafe or invalid entry name refused [' & CLIP(FileName) & ']', CZ_ZIP_ERR_EXTRACT)
      ClosingWindow = 1
      POST(EVENT:CloseWindow)
    ELSIF FileName
      Self.Trace(Method & ': Processing [' & CLIP(FileName) & ']')

      IF IsFolder
        Self.Trace(Method & ': Creating directory [' & CLIP(FilePath) & ']')
        IF NOT FileUtility.CreateDirectoriesFromPath(FilePath)
          Self.Errors.SetError(Method & ': Failed to create directory [' & CLIP(FilePath) & ']', CZ_ZIP_ERR_EXTRACT)
          ClosingWindow = 1
          POST(EVENT:CloseWindow)
        END
      ELSIF SELF.KeepExistingFile(FilePath, Written, MoveFlags, RefusedCount, Cancelled)
        Self.Trace(Method & ': Keeping existing file [' & CLIP(FilePath) & ']')
        IF RefusedCount = 1 AND KeptFile = '' THEN KeptFile = FileName.
        IF Cancelled
          Self.Errors.SetError(Method & ': Cancelled by the user', CZ_ZIP_ERR_FILE_EXISTS2)
          ClosingWindow = 1
          POST(EVENT:CloseWindow)
        END
      ELSE
        DirectoryPath = SELF.StringUtils.GetPathOnly(FilePath)
        IF DirectoryPath
          IF NOT FileUtility.CreateDirectoriesFromPath(DirectoryPath)
            Self.Errors.SetError(Method & ': Failed to ensure directory exists [' & CLIP(DirectoryPath) & ']', CZ_ZIP_ERR_EXTRACT)
            ClosingWindow = 1
            POST(EVENT:CloseWindow)
          END
        END

        DO OpenEntry
        IF EntryOpen THEN EXIT.                      ! ExtractPiece goes on from here
      END
    END
  ELSE
    Self.Errors.SetError(Method & ': unzGetCurrentFileInfo failed', CZ_ZIP_ERR_EXTRACT)
    ClosingWindow = 1
    POST(EVENT:CloseWindow)
  END
  DO NextEntry

! Opens the current entry and its temporary file. EntryOpen tells if that worked
OpenEntry ROUTINE
  AesEntry = AesReader.IsAes(unzFH, FileInfo)
  ! Handle encrypted files
  IF BAND(FileInfo.flag,1) <> 0
    ! Explicit empty-string test - clearer than '~Password' and
    ! consistent with the rest of the code. No CLIP needed -
    ! comparing a string to '' already ignores trailing blanks.
    IF Self.UnzipOptions.Password = ''
      Self.Errors.SetError(Method & ': Encrypted file, no password provided [' & CLIP(FileName) & ']', CZ_ZIP_ERR_INVALID_PARAMETER)
      Result = CZ_ZIP_ERR_INVALID_PARAMETER   ! The entry is not open
      ClosingWindow = 1
      POST(EVENT:CloseWindow)
    ELSIF AesEntry
      Result = AesReader.Open(unzFH, FileInfo, Self.UnzipOptions.Password, EntrySize)
    ELSE
      LocalPassword = CLIP(Self.UnzipOptions.Password)
      Result = SELF.ZipApi.unzOpenCurrentFilePassword(unzFH, LocalPassword)
      SELF.Trace(Method & ': Result from unzOpenCurrentFilePassword = ' & Result)
    END
  ELSIF AesEntry
    Result = CZ_ZIP_BADZIPFILE               ! AES, but the flag says that the entry is not encrypted
  ELSE
    Result = SELF.ZipApi.unzOpenCurrentFile(unzFH)
    SELF.Trace(Method & ': Result from unzOpenCurrentFile = ' & Result)
  END
  IF Result = CZ_Z_OK AND NOT AesEntry
    IF AesReader.IsAesInside(unzFH)
      ! Only the local header says AES. Never give encrypted data to the caller as if it is the file
      SELF.ZipApi.unzCloseCurrentFile(unzFH)
      Result = CZ_ZIP_BADZIPFILE
    END
  END

  IF Result = CZ_Z_OK
    FileComplete = FALSE
    TotalRead = 0
    EntryCrc = 0
    ! FileInfo has only the low 32 bits of a Zip64 size, without any sign of that
    OnlyLowSize = TRUE
    IF AesEntry
      OnlyLowSize = FALSE                    ! AesReader has filled in EntrySize
    ELSIF SELF.ZipApi.HasFileSize64()
      IF SELF.ZipApi.unzGetCurrentFileSize(unzFH, EntrySize) = CZ_Z_OK THEN OnlyLowSize = FALSE.
    END
    IF OnlyLowSize THEN EntrySize = FileInfo.uncompressed_size.
    ! FFFFFFFFh means the real size is stored elsewhere, but the DLL did not find it.
    ! In decimal, because a ULONG is never equal to 0FFFFFFFFh in Clarion
    SizeUnknown = CHOOSE(EntrySize = 4294967295 AND NOT AesEntry, TRUE, FALSE)
    IF TestOnly
      EntryOpen = TRUE
      EXIT
    END
    ! Write to a temporary file, so an existing file is only replaced
    ! once the entry has been read and verified completely
    FileHandle = SELF.CreateTempFile(FilePath, TempPath)
    IF FileHandle <> CZ_INVALID_HANDLE_VALUE
      Self.Trace(Method & ': Writing to [' & CLIP(TempPath) & ']')
      EntryOpen = TRUE
      EXIT
    END
    Self.Errors.SetError(Method & ': Failed to create output file [' & CLIP(FilePath) & ']', CZ_ZIP_ERR_FILE_WRITE)
    DO EndEntry
  ELSE
    Self.Errors.SetError(Method & ': Failed to open file [' & CLIP(FileName) & ']',Result)
    ClosingWindow = 1
    POST(EVENT:CloseWindow)
  END

! Reads the next part of the open entry, and goes to the next entry after the last part
ExtractPiece ROUTINE
  IF AesEntry
    BytesRead = AesReader.Read(FileBuffer)
  ELSE
    BytesRead = SELF.ZipApi.unzReadCurrentFile(unzFH, FileBuffer, SIZE(FileBuffer))
  END
  IF BytesRead > 0
    IF TestOnly OR (SELF.ZipApi.WriteFile(FileHandle, FileBuffer, BytesRead, BytesWritten) AND BytesWritten = BytesRead)
      TotalRead += BytesRead
      IF OnlyLowSize AND TotalRead >= 4294967296.0 THEN TotalRead -= 4294967296.0.
      IF SizeUnknown THEN EntryCrc = SELF.ZipApi.crc32(EntryCrc, FileBuffer, BytesRead).
      EXIT
    END
    Self.Errors.SetError(Method & ': Write error, requested ' & BytesRead & ' wrote ' & BytesWritten, CZ_ZIP_ERR_FILE_WRITE)
    ClosingWindow = 1
  ELSIF AesEntry AND BytesRead = CZ_ZIP_ERR_EXTRACT
    ! As for a wrong CRC: this file is refused, and the next one is still tried
    Self.Errors.SetError(Method & ': The data is damaged or was changed [' & CLIP(FileName) & ']', CZ_ZIP_ERR_EXTRACT)
  ELSIF BytesRead < 0
    Self.Errors.SetError(Method & ': Read error = ' & BytesRead, CZ_ZIP_ERR_FILE_READ)
    ClosingWindow = 1
  ELSIF (NOT SizeUnknown AND TotalRead = EntrySize) OR (SizeUnknown AND EntryCrc = FileInfo.crc)
    ! The DLL checks the CRC only after reading the whole stated size, so
    ! without a known size it has to be checked here
    FileComplete = TRUE
  ELSE
    Self.Errors.SetError(Method & ': Entry is incomplete [' & CLIP(FileName) & ']', CZ_ZIP_ERR_FILE_READ)
  END
  DO EndEntry
  DO NextEntry

! Closes the open entry. A complete file gets its real name, otherwise nothing is left of it
EndEntry ROUTINE
  IF EntryOpen AND NOT TestOnly
    IF FileComplete AND NOT SELF.ZipApi.SetFileDosTime(FileHandle, FileInfo.dosDate)
      Self.Trace(Method & ': No valid date stored for [' & CLIP(FileName) & ']')
    END
    IF NOT SELF.ZipApi.CloseFile(FileHandle)
      Self.Errors.SetError(Method & ': Failed to close output file [' & CLIP(TempPath) & ']', CZ_ZIP_ERR_FILE_WRITE)
      FileComplete = FALSE
    END
  END
  EntryOpen = FALSE

  IF AesEntry
    AesReader.Close()                       ! ExtractPiece has checked the data already
    Result = CZ_Z_OK
  ELSE
    Result = SELF.ZipApi.unzCloseCurrentFile(unzFH)
  END
  IF Result <> CZ_Z_OK
    Self.Errors.SetError(Method & ': unzCloseCurrentFile returned error ', CZ_ZIP_ERR_EXTRACT)
    FileComplete = FALSE                    ! Also reports a CRC mismatch
  END

  IF TempPath
    IF FileComplete AND NOT SELF.MoveIntoPlace(TempPath, FilePath, MoveFlags)
      Self.Errors.SetError(Method & ': Failed to replace output file [' & CLIP(FilePath) & ']', CZ_ZIP_ERR_FILE_WRITE)
      IF StrayFile = '' THEN StrayFile = SELF.MovedOldFile.
      FileComplete = FALSE
    END
    IF FileComplete
      Written.FileKey = FilePath
      SELF.ZipApi.UpperCase(Written.FileKey)
      GET(Written, Written.FileKey)
      IF ERRORCODE() THEN ADD(Written, Written.FileKey).
    ELSIF NOT SELF.ZipApi.DeleteFile(TempPath)
      Self.Trace(Method & ': Could not delete temporary file [' & CLIP(TempPath) & ']')
    END
  END

! Goes to the next entry, or ends the extraction after the last one or an error
NextEntry ROUTINE
  IF Self.Errors.GetErrorCode() <> SeenError
    SeenError = Self.Errors.GetErrorCode()
    SELF.ErrorFile = FileName
  END
  IF TestOnly AND SeenError <> CZ_ZIP_OK             ! The first damaged entry ends the test
    Working = FALSE
    ClosingWindow = 1
    POST(EVENT:CloseWindow)
    EXIT
  END
  Result = SELF.ZipApi.unzGoToNextFile(unzFH)
  SELF.Trace(Method & ': unzGoToNextFile returned ' & Result)
  IF Result = CZ_Z_OK AND NOT ClosingWindow THEN EXIT.
  IF Result = CZ_END_OF_LIST
    SELF.Trace(Method & ': Reached end of file list')
    EndReached = TRUE
  ELSIF Result <> CZ_Z_OK
    Self.Errors.SetError(Method & ': Error from unzGoToNextFile',Result)
    SELF.ErrorFile = ''                              ! The list of files is damaged, not this entry
  END
  Working = FALSE
  ClosingWindow = 1
  POST(EVENT:CloseWindow)

! Sets the error for the first record of the caller's queue that is not in the ZIP
CheckNames ROUTINE
  LOOP i = 1 TO RECORDS(Names)
    GET(Names, i)
    IF NOT Names.Found AND (MissingOrder = 0 OR Names.Order < MissingOrder)
      MissingOrder = Names.Order
      SELF.ErrorFile = Names.Name
    END
  END
  IF MissingOrder > 0
    Self.Errors.SetError(Method & ': Not in the ZIP [' & SELF.ErrorFile & ']', CZ_ZIP_ERR_NOT_FOUND)
  END

! Sets the error for the first pattern that matched nothing, or for names that no pattern can choose
CheckPatterns ROUTINE
  LOOP i = 1 TO RECORDS(Patterns)
    GET(Patterns, i)
    IF Patterns.Found THEN CYCLE.
    Self.Errors.SetError(Method & ': No match for [' & Patterns.Original & ']', CZ_ZIP_ERR_NOT_FOUND)
    SELF.ErrorFile = Patterns.Original
    EXIT
  END
  IF UnusableCount > 0
    Self.Errors.SetError(Method & ': ' & UnusableCount & ' name(s) cannot be used on this PC', CZ_ZIP_ERR_NAME)
    SELF.ErrorFile = UnusableName
  END

! Tells if the directory of the ZIP has as many entries as the ZIP says
ZipReaderClass.HasAllEntries PROCEDURE(*CSTRING ZipPath)
Writer            ZipWriterClass                               ! It knows how a directory is built
  CODE
  COMPILE('**u**',_USTRING_)
  Writer.ZipApi.Utf8Names = SELF.ZipApi.Utf8Names
  **u**
  RETURN Writer.CheckDirectory(ZipPath)

! CRC of an entry name, for finding it in a queue
ZipReaderClass.NameHash PROCEDURE(*CSTRING EntryName)
Buffer            STRING(CZ_NAME_SIZE-1),AUTO
  CODE
  Buffer = EntryName
  RETURN SELF.ZipApi.crc32(0, Buffer, LEN(EntryName))

! Tells if an entry is in the queue of ExtractFiles, and marks its records as found. The queue is searched by
! position: with 60000 records the first GET with a key took seconds, and during that nothing could be cancelled
ZipReaderClass.IsChosenName PROCEDURE(*UnzipNameQueueType Names, *CSTRING EntryName)
Hash              ULONG,AUTO
First             LONG(1)
Last              LONG,AUTO
Middle            LONG,AUTO
Chosen            BYTE(FALSE)
i                 LONG,AUTO
  CODE
  OMIT('**u**',_USTRING_)
  IF LEN(EntryName) = 0 OR LEN(EntryName) > FILE:MaxFilePath THEN RETURN FALSE.   ! Does not fit in a record
  **u**
  COMPILE('**u**',_USTRING_)
  IF LEN(EntryName) = 0 THEN RETURN FALSE.
  IF LEN(EntryName) > FILE:MaxFilePath AND uz_NameLen(EntryName, SELF.ZipApi.Utf8Names) > FILE:MaxFilePath THEN RETURN FALSE.
  **u**
  Hash = SELF.NameHash(EntryName)
  Last = RECORDS(Names) + 1
  LOOP WHILE First < Last                                      ! Ends at the first record with this hash
    Middle = INT((First + Last) / 2)
    GET(Names, Middle)
    IF Names.Hash < Hash
      First = Middle + 1
    ELSE
      Last = Middle
    END
  END
  LOOP i = First TO RECORDS(Names)
    GET(Names, i)
    IF Names.Hash <> Hash THEN BREAK.
    ! Compare the length too, because spaces at the end do not count in a comparison
    IF LEN(Names.Name) <> LEN(EntryName) OR Names.Name <> EntryName THEN CYCLE.
    IF Names.Found THEN RETURN TRUE.                           ! Then all of them are marked
    Names.Found = TRUE
    PUT(Names)
    Chosen = TRUE
  END
  RETURN Chosen

! Tells if an entry matches a pattern of ExtractFiles, and marks every pattern it matches as found
ZipReaderClass.IsChosenPattern PROCEDURE(*UnzipPatternQueueType Patterns, *CSTRING EntryName, BYTE IsFolder)
FullName          CSTRING(65537),AUTO
FirstChar         LONG(1)             ! After leading slashes: extraction drops those too
NameStart         LONG,AUTO           ! Of the last part: the file name
Matches           BYTE,AUTO
Chosen            BYTE(FALSE)
i                 LONG,AUTO
  CODE
  FullName = EntryName
  SELF.UseSlashes(FullName)
  SELF.ZipApi.UpperCase(FullName)
  LOOP WHILE FullName[FirstChar] = '/'
    FirstChar += 1
  END
  IF FirstChar > LEN(FullName) THEN RETURN FALSE.              ! Nothing to extract
  ! A folder can also be marked by its attribute. With a slash its last part is always blank, so only * matches that
  IF IsFolder AND FullName[LEN(FullName)] <> '/' THEN FullName = FullName & '/'.
  LOOP NameStart = LEN(FullName) + 1 TO FirstChar + 1 BY -1
    IF FullName[NameStart - 1] = '/' THEN BREAK.
  END
  LOOP i = 1 TO RECORDS(Patterns)
    GET(Patterns, i)
    IF Chosen AND Patterns.Found THEN CYCLE.
    CASE Patterns.Scope
    OF UZ_SCOPE_PATH
      Matches = SELF.MatchesPattern(FullName, FirstChar, Patterns.Pattern)
    OF UZ_SCOPE_TOP
      Matches = CHOOSE(NameStart = FirstChar AND SELF.MatchesPattern(FullName, NameStart, Patterns.Pattern), TRUE, FALSE)
    ELSE
      Matches = SELF.MatchesPattern(FullName, NameStart, Patterns.Pattern)
    END
    IF NOT Matches THEN CYCLE.
    Chosen = TRUE
    IF NOT Patterns.Found
      Patterns.Found = TRUE
      PUT(Patterns)
    END
  END
  RETURN Chosen

! Compares a name, from position Start on, with a pattern with * and ?. Both must have the same case
ZipReaderClass.MatchesPattern PROCEDURE(*CSTRING AnyName, LONG Start, *CSTRING Pattern)
NameLen           LONG,AUTO
PatternLen        LONG,AUTO
NamePos           LONG,AUTO
PatternPos        LONG(1)
StarPos           LONG(0)             ! The last * in the pattern
StarEnd           LONG(0)             ! Where the text that this * stands for ends
  CODE
  NameLen = LEN(AnyName)
  PatternLen = LEN(Pattern)
  NamePos = Start
  LOOP WHILE NamePos <= NameLen
    IF PatternPos <= PatternLen
      IF Pattern[PatternPos] = '*'
        StarPos = PatternPos
        StarEnd = NamePos
        PatternPos += 1
        CYCLE
      ELSIF Pattern[PatternPos] = '?'
        NamePos = SELF.ZipApi.NextChar(AnyName, NamePos)
        PatternPos += 1
        CYCLE
      ELSIF VAL(Pattern[PatternPos]) = VAL(AnyName[NamePos])
        NamePos += 1
        PatternPos += 1
        CYCLE
      END
    END
    IF StarPos = 0 THEN RETURN FALSE.
    StarEnd = SELF.ZipApi.NextChar(AnyName, StarEnd)           ! Let the * stand for one more character
    NamePos = StarEnd
    PatternPos = StarPos + 1
  END
  LOOP WHILE PatternPos <= PatternLen AND Pattern[PatternPos] = '*'
    PatternPos += 1
  END
  RETURN CHOOSE(PatternPos > PatternLen, TRUE, FALSE)

! Turns every backslash into a slash, which is never the second byte of a character
ZipReaderClass.UseSlashes PROCEDURE(*CSTRING AnyName)
NameLen           LONG,AUTO
i                 LONG(1)
  CODE
  NameLen = LEN(AnyName)
  LOOP WHILE i <= NameLen
    IF AnyName[i] = '\' THEN AnyName[i] = '/'.
    i = SELF.ZipApi.NextChar(AnyName, i)
  END

! TRUE if the extraction is cancelled
ZipReaderClass.Stopping PROCEDURE()
  CODE
  IF SELF.Owner &= NULL THEN RETURN SELF.CancelPressed.
  RETURN SELF.Owner.CheckCancel()

!--------------------------------------------------------------------
! OpenErrorCode - Returns the reason why unzOpen failed: the zlib DLLs or the file
!--------------------------------------------------------------------
ZipReaderClass.OpenErrorCode PROCEDURE()
  CODE
  IF SELF.ZipApi.LoadLibs() <> LEVEL:Benign THEN RETURN CZ_ZIP_ERR_DLL.
  RETURN CZ_ZIP_ERR_FILE_OPEN

!--------------------------------------------------------------------
! GetEntryInfo - Gets the information and the name of the current entry
!
! The name is converted to the Windows code page, or to UTF-8 while ZipToolsWClass works. Everything that uses a name
! on this PC, the safety checks included, must use this one. Looking an entry up
! in the archive by name would need the stored bytes instead.
!
! Parameters:
!   unzFH     - Handle from unzOpen
!   FileInfo  - Receives the entry information
!   EntryName - Receives the converted name
!
! Returns:
!   0 on success, or CZ_ZIP_ERR_NAME if the name is not valid or cannot be
!   represented in the Windows code page: EntryName is then only for display and
!   must not be used as a file name. Any other value is an error from the DLL
!--------------------------------------------------------------------
ZipReaderClass.GetEntryInfo PROCEDURE(LONG unzFH, *UnzipFileInfoType FileInfo, *CSTRING EntryName)
StoredName        CSTRING(65536),AUTO           ! The longest name a ZIP can hold
CodePage          ULONG,AUTO
Result            LONG,AUTO
  CODE
  EntryName = ''
  StoredName = ''
  Result = SELF.ZipApi.unzGetCurrentFileInfo(unzFH, FileInfo, StoredName, SIZE(StoredName), CZ_NULL, CZ_NULL, CZ_NULL, CZ_NULL)
  IF Result <> CZ_Z_OK THEN RETURN Result.

  IF BAND(FileInfo.flag, CZ_ZIP_FLAG_UTF8) <> 0
    CodePage = CZ_CP_UTF8
  ELSIF FileInfo.version = 0
    ! Without the flag the name should be in the OEM code page. Older versions of
    ! this library stored it in the Windows code page. They can be recognised by
    ! "version made by": minizip leaves it 0, other programs fill it in
    CodePage = CZ_CP_ACP
  ELSIF INLIST(BAND(BSHIFT(FileInfo.version, -8), 0FFh), 3, 19) AND SELF.ZipApi.IsUtf8(StoredName)
    ! Unix (3) and macOS (19) programs often store UTF-8 without the flag. Text in
    ! another code page is hardly ever valid UTF-8 by chance
    CodePage = CZ_CP_UTF8
  ELSE
    CodePage = CZ_CP_OEM
  END
  OMIT('**u**',_USTRING_)
  IF NOT SELF.ZipApi.ConvertName(CodePage, CZ_CP_ACP, StoredName, EntryName) THEN RETURN CZ_ZIP_ERR_NAME.
  **u**
  COMPILE('**u**',_USTRING_)
  IF NOT SELF.ZipApi.ConvertName(CodePage, CHOOSE(SELF.ZipApi.Utf8Names = TRUE, CZ_CP_UTF8, CZ_CP_ACP), StoredName, EntryName)
    IF SELF.ZipApi.Utf8Names AND EntryName = '' AND LEN(StoredName) > UZ_SHOWN_NAME
      ! In UTF-8 the name does not fit. Its start is enough to show, and is still too long to be used
      StoredName[UZ_SHOWN_NAME + 1] = '<0>'
      Result = SELF.ZipApi.ConvertName(CodePage, CZ_CP_UTF8, StoredName, EntryName)
    END
    RETURN CZ_ZIP_ERR_NAME
  END
  **u**
  ! A different length means the name contains a null character
  IF LEN(StoredName) <> FileInfo.size_filename
    EntryName = EntryName & '?'
    RETURN CZ_ZIP_ERR_NAME
  END
  RETURN CZ_Z_OK

! TRUE if an entry name ends in a slash or backslash, which means it is a folder
ZipReaderClass.EndsInSlash PROCEDURE(*CSTRING EntryName)
  CODE
  IF LEN(EntryName) = 0 THEN RETURN FALSE.
  IF EntryName[LEN(EntryName)] = '/' THEN RETURN TRUE.
  RETURN SELF.ZipApi.EndsInBackslash(EntryName)

!--------------------------------------------------------------------
! GetEntryTarget - Works out where a ZIP entry may be written
!
! Entry names come from the archive and cannot be trusted. A name that could
! leave the output folder, or that Windows would open as something else
! (device, stream, name with trailing dots or spaces), is refused as it is.
! It is never changed into another name, except that leading slashes are
! dropped: "/a.txt" means a.txt in the output folder.
!
! Parameters:
!   OutputDir - Full path of the output folder, with a trailing backslash
!   EntryName - Entry name in the Windows code page, from GetEntryInfo
!   FilePath  - Receives the full path to write to, blank if the name is only
!               slashes and there is nothing to write
!
! Returns:
!   TRUE if the entry is safe to extract, FALSE if it must be refused
!--------------------------------------------------------------------
ZipReaderClass.GetEntryTarget PROCEDURE(*CSTRING OutputDir, *CSTRING EntryName, *CSTRING FilePath)
  COMPILE('**u**',_USTRING_)
CodePage          ULONG,AUTO                      ! Of EntryName
  **u**
RawPath           CSTRING(CZ_NAME_SIZE)
PartName          STRING(CZ_NAME_SIZE-1)
OneChar           CSTRING(6)
Converted         CSTRING(FILE:MaxFilePath*3+1)
NameLen           LONG,AUTO
NameStart         LONG(1)
PartStart         LONG,AUTO
DotPos            LONG,AUTO
Result            LONG,AUTO
i                 LONG,AUTO
  CODE
  FilePath = ''
  NameLen = LEN(EntryName)
  IF NameLen = 0 THEN RETURN FALSE.
  ! Drop leading slashes; everything below checks what is left
  LOOP WHILE NameStart <= NameLen AND (EntryName[NameStart] = '\' OR EntryName[NameStart] = '/')
    NameStart += 1
  END
  IF NameStart > NameLen THEN RETURN TRUE.          ! Nothing to write
  ! Windows cannot open longer paths, and a truncated one is another file
  OMIT('**u**',_USTRING_)
  IF LEN(OutputDir) + NameLen - NameStart + 1 >= FILE:MaxFilePath THEN RETURN FALSE.
  **u**
  COMPILE('**u**',_USTRING_)
  CodePage = CHOOSE(SELF.ZipApi.Utf8Names = TRUE, CZ_CP_UTF8, CZ_CP_ACP)
  IF uz_NameLen(OutputDir, SELF.ZipApi.Utf8Names) + uz_NameLen(EntryName[NameStart : NameLen], SELF.ZipApi.Utf8Names) >= FILE:MaxFilePath THEN RETURN FALSE.
  **u**
  ! On a code page with characters of more than one byte, Windows turns a name with
  ! invalid bytes into another one: it can drop the last byte, for example, or see a
  ! second byte as a character of its own
  IF SELF.ZipApi.IsMultiByte()
    RawPath = EntryName[NameStart : NameLen]
    OMIT('**u**',_USTRING_)
    IF NOT SELF.ZipApi.ConvertName(CZ_CP_ACP, CZ_CP_UTF8, RawPath, Converted) THEN RETURN FALSE.
    **u**
    COMPILE('**u**',_USTRING_)
    IF NOT SELF.ZipApi.ConvertName(CodePage, CZ_CP_UTF8, RawPath, Converted) THEN RETURN FALSE.
    **u**
  END

  PartStart = NameStart
  LOOP i = NameStart TO NameLen + 1
    IF i > NameLen OR EntryName[i] = '/' OR (EntryName[i] = '\' AND SELF.ZipApi.IsCharStart(EntryName, i))
      IF i > PartStart
        ! Also covers '..'. A folder part that is exactly '.' is harmless; test
        ! its length, because comparing with '.' would also accept '. '
        IF (EntryName[i-1] = '.' OR EntryName[i-1] = ' ') AND |
           NOT (EntryName[i-1] = '.' AND i - PartStart = 1 AND i <= NameLen)
          RETURN FALSE
        END

        ! Device names are reserved with any extension
        PartName = UPPER(EntryName[PartStart : i-1])
        DotPos = INSTRING('.', PartName, 1, 1)
        IF DotPos THEN PartName = SUB(PartName, 1, DotPos-1).
        CASE PartName
        OF 'CON' OROF 'PRN' OROF 'AUX' OROF 'NUL' OROF 'CONIN$' OROF 'CONOUT$' OROF 'CLOCK$'
          RETURN FALSE
        END
        IF (PartName[1:3] = 'COM' OR PartName[1:3] = 'LPT') AND PartName[4] <> '' AND PartName[8 : SIZE(PartName)] = ''
          ! Windows also accepts superscript 1, 2 and 3. Their codes differ for each code
          ! page, some with two bytes, so look at the character in code page 1252. Take it
          ! from EntryName: UPPER can change the second byte
          OneChar = EntryName[PartStart+3 : PartStart+LEN(CLIP(PartName))-1]
          OMIT('**u**',_USTRING_)
          IF SELF.ZipApi.ConvertName(CZ_CP_ACP, 1252, OneChar, Converted) AND LEN(Converted) = 1
          **u**
          COMPILE('**u**',_USTRING_)
          IF SELF.ZipApi.ConvertName(CodePage, 1252, OneChar, Converted) AND LEN(Converted) = 1
          **u**
            IF INSTRING(Converted, '123456789<185,178,179>', 1, 1) THEN RETURN FALSE.
          END
        END
      END
      PartStart = i + 1
    ELSIF VAL(EntryName[i]) < 32 OR INSTRING(EntryName[i], ':*?"<<>|\', 1, 1)
      IF SELF.ZipApi.IsCharStart(EntryName, i) THEN RETURN FALSE.   ! Drive, stream or invalid character
    END
  END

  ! Second check: let Windows resolve the path and make sure it is still
  ! inside the output folder ('./' is the output folder itself). OutputDir is
  ! already a full path, so its case does not change
  RawPath = OutputDir & EntryName[NameStart : NameLen]
  Result = SELF.ZipApi.GetFullPathName(RawPath, FilePath)
  IF Result < LEN(OutputDir) OR Result >= SIZE(FilePath) OR |
     SUB(FilePath, 1, LEN(OutputDir)) <> OutputDir
    FilePath = ''
    RETURN FALSE
  END
  RETURN TRUE

!--------------------------------------------------------------------
! KeepExistingFile - Applies the Overwrite option to one target file
!
! Parameters:
!   FilePath     - Full path of the target file
!   Written      - Files written by this call. A zip can hold the same name
!                  twice; the later entry replaces the earlier one
!   MoveFlags    - Receives the MoveFileEx flags to use; replacing is only
!                  allowed when the option or the user said so
!   RefusedCount - Increased when the option forbids replacing the file
!   Cancelled    - Set to TRUE when the user stops the extraction
!
! Returns:
!   TRUE if the target exists and must be left alone, FALSE to extract
!--------------------------------------------------------------------
ZipReaderClass.KeepExistingFile PROCEDURE(*CSTRING FilePath, *UnzipWrittenQueueType Written, *LONG MoveFlags, *LONG RefusedCount, *BYTE Cancelled)
Answer            LONG,AUTO
  CODE
  MoveFlags = 0
  IF SELF.ZipApi.GetFileAttributes(FilePath) = -1 THEN RETURN FALSE.   ! No such file

  Written.FileKey = FilePath
  SELF.ZipApi.UpperCase(Written.FileKey)           ! UPPER() leaves accented letters alone
  GET(Written, Written.FileKey)
  IF NOT ERRORCODE()
    MoveFlags = UZ_MOVEFILE_REPLACE
    RETURN FALSE
  END

  CASE SELF.UnzipOptions.Overwrite
  OF UZ_OVERWRITE_SILENT
    MoveFlags = UZ_MOVEFILE_REPLACE
  OF UZ_OVERWRITE_ASK
    SETCURSOR()
    COMPILE('**u**',_USTRING_)
    IF SELF.ZipApi.Utf8Names
      Answer = MESSAGE(TOUNICODE('File already exists:|' & FilePath & '||Replace it?', CZ_CP_UTF8), 'Extract Files', ICON:Question, '&Yes|Yes to &all|&No|&Cancel', 3)
    ELSE
    **u**
    Answer = MESSAGE('File already exists:|' & FilePath & '||Replace it?', 'Extract Files', ICON:Question, '&Yes|Yes to &all|&No|&Cancel', 3)
    COMPILE('**u**',_USTRING_)
    END
    **u**
    SETCURSOR(CURSOR:Wait)
    CASE Answer
    OF 1                                            ! Yes
      MoveFlags = UZ_MOVEFILE_REPLACE
    OF 2                                            ! Yes to all: stop asking in this call
      SELF.UnzipOptions.Overwrite = UZ_OVERWRITE_SILENT
      MoveFlags = UZ_MOVEFILE_REPLACE
    OF 3                                            ! No
      RETURN TRUE
    ELSE                                            ! Cancel
      Cancelled = TRUE
      RETURN TRUE
    END
  ELSE
    RefusedCount += 1
    RETURN TRUE
  END
  RETURN FALSE

!--------------------------------------------------------------------
! MoveIntoPlace - Gives a complete temporary file its final name
!
! An existing file is replaced with ReplaceFile, so the new one keeps its
! permissions and attributes. The backup file is needed for safety: without
! one, a failed ReplaceFile can lose the old file. MoveFileEx is used when
! there is nothing to replace or the drive does not support ReplaceFile.
!
! Parameters:
!   TempPath  - Full path of the temporary file
!   FilePath  - Full path of the target file, in the same folder
!   MoveFlags - UZ_MOVEFILE_REPLACE if an existing file may be replaced
!
! Returns:
!   TRUE on success; FALSE if it failed, and then the old file is still there. In a
!   rare case it is left under another name, which is then in MovedOldFile
!--------------------------------------------------------------------
ZipReaderClass.MoveIntoPlace PROCEDURE(*CSTRING TempPath, *CSTRING FilePath, LONG MoveFlags)
BackupPath        CSTRING(CZ_NAME_SIZE)
Handle            LONG,AUTO
ErrorCode         LONG,AUTO
  CODE
  SELF.MovedOldFile = ''
  IF MoveFlags = UZ_MOVEFILE_REPLACE AND SELF.ZipApi.GetFileAttributes(FilePath) <> -1
    Handle = SELF.CreateTempFile(FilePath, BackupPath)      ! Reserves an unused name
    IF Handle <> CZ_INVALID_HANDLE_VALUE
      SELF.ZipApi.CloseFile(Handle)
      ErrorCode = 0
      IF NOT SELF.ZipApi.ReplaceFile(FilePath, TempPath, BackupPath, UZ_REPLACE_IGNORE_MERGE)
        ErrorCode = SELF.ZipApi.GetLastError()
      END
      IF ErrorCode = UZ_ERROR_OLD_FILE_MOVED
        IF NOT SELF.ZipApi.MoveFileEx(BackupPath, FilePath, 0)
          SELF.MovedOldFile = BackupPath
          SELF.Trace('MoveIntoPlace: The old file is now [' & BackupPath & ']')
        END
        RETURN FALSE
      END
      IF NOT SELF.ZipApi.DeleteFile(BackupPath)
        SELF.Trace('MoveIntoPlace: Could not delete [' & BackupPath & ']')
      END
      IF ErrorCode = 0 THEN RETURN TRUE.
    END
  END
  IF SELF.ZipApi.MoveFileEx(TempPath, FilePath, MoveFlags) THEN RETURN TRUE.
  RETURN FALSE

!--------------------------------------------------------------------
! CreateTempFile -Creates a new temporary file next to the target file
!
! Being in the same folder, it can be moved over the target in one step.
!
! Parameters:
!   FilePath - Full path of the target file
!   TempPath - Receives the path of the temporary file, blank on failure
!
! Returns:
!   File handle, or CZ_INVALID_HANDLE_VALUE on failure
!--------------------------------------------------------------------
ZipReaderClass.CreateTempFile PROCEDURE(*CSTRING FilePath, *CSTRING TempPath)
Folder            CSTRING(CZ_NAME_SIZE)
Handle            LONG,AUTO
Seed              LONG,AUTO
i                 LONG,AUTO
  CODE
  Folder = SUB(FilePath, 1, SELF.ZipApi.LastBackslash(FilePath))
  Seed = RANDOM(10000, 99000)
  LOOP i = 1 TO 100
    ! Short name, so it fits wherever the folder itself fits
    TempPath = Folder & 'zt' & Seed + i & '.tmp'
    Handle = SELF.ZipApi.CreateFile(TempPath, CZ_GENERIC_WRITE, 0,,UZ_CREATE_NEW, CZ_FILE_ATTRIBUTE_NORMAL, CZ_NULL)
    IF Handle <> CZ_INVALID_HANDLE_VALUE THEN RETURN Handle.
    IF SELF.ZipApi.GetLastError() <> UZ_ERROR_FILE_EXISTS THEN BREAK.
  END
  TempPath = ''
  RETURN CZ_INVALID_HANDLE_VALUE

!--------------------------------------------------------------------
! GetZipTotalSize - Get the total uncompressed size of a ZIP file
!
! Parameters:
!   ZipFileName - Name of the ZIP file to read
!
! Returns:
!   The size in bytes, or -1 on error. A LONG cannot hold more than 2 GB - 1:
!   above that the error is CZ_ZIP_ERR_TOO_LARGE; use GetZipTotalBytes instead
!--------------------------------------------------------------------
ZipReaderClass.GetZipTotalSize PROCEDURE(*STRING ZipFileName)
TotalSize                   REAL,AUTO
  CODE
  TotalSize = SELF.GetZipTotalBytes(ZipFileName)
  IF TotalSize > 7FFFFFFFh
    Self.Errors.SetError('GetZipTotalSize: The size does not fit in a LONG', CZ_ZIP_ERR_TOO_LARGE)
    RETURN -1
  END
  RETURN TotalSize

!--------------------------------------------------------------------
! GetZipTotalBytes - Same as GetZipTotalSize, but for any size
!
! Parameters:
!   ZipFileName - Name of the ZIP file to read
!
! Returns:
!   The size in bytes, or -1 on error
!--------------------------------------------------------------------
ZipReaderClass.GetZipTotalBytes PROCEDURE(*STRING ZipFileName)
unzFH                       LONG
FileName                    CSTRING(65536),AUTO
Result                      LONG,AUTO
csZipName                   CSTRING(CZ_NAME_SIZE)
TotalSize                   REAL
EntrySize                   REAL
FileInfo                    LIKE(UnzipFileInfoType)
LastError                   LONG
CurrentDir                  CSTRING(CZ_NAME_SIZE)  ! Current directory
AbsolutePath                CSTRING(CZ_NAME_SIZE)  ! Absolute path to ZIP file
FileHandle                  LONG
  CODE
  Self.Trace('GetZipTotalBytes: Start') 
 

 ! Initialize
  csZipName = CLIP(ZipFileName)
   Self.Trace('GetZipTotalBytes: ZIP file = [' & csZipName & ']') 
  Self.Errors.SetError('',CZ_ZIP_OK)  ! Reset error code
  TotalSize = 0
 
 ! Open the ZIP file - try to use absolute path if relative
  IF csZipName[1:2] = '.\' OR csZipName[1:2] = './'
   ! Convert relative path to absolute
    CurrentDir = ''
    SELF.ZipApi.GetCurrentDirectory(SIZE(CurrentDir), CurrentDir)
    IF CurrentDir
      CurrentDir = SELF.StringUtils.EnsureTrailingSlash(CurrentDir)
      AbsolutePath = CLIP(CurrentDir) & SUB(csZipName, 3, LEN(CLIP(csZipName)) - 2)
       Self.Trace('GetZipTotalBytes: Converting relative path [' & csZipName & '] to absolute path [' & AbsolutePath & ']')
      csZipName = AbsolutePath
    END
  END
 
 ! Try to open the ZIP file
   Self.Trace('GetZipTotalBytes: Attempting to open ZIP file: [' & csZipName & ']') 
  unzFH = SELF.ZipApi.unzOpen(csZipName)
  IF unzFH <= 0
    LastError = SELF.ZipApi.GetLastError()
    Self.Errors.SetError('GetZipTotalBytes: Failed to open ZIP file: [' & csZipName & ']', SELF.OpenErrorCode())
   
   ! Check if the file exists
    FileHandle = SELF.ZipApi.CreateFile(csZipName, CZ_GENERIC_READ, CZ_FILE_SHARE_READ,,CZ_OPEN_EXISTING, 0, CZ_NULL)
    IF FileHandle = CZ_INVALID_HANDLE_VALUE
       Self.Trace('GetZipTotalBytes: ZIP file does not exist or cannot be accessed: [' & csZipName & ']') 
    ELSE
      SELF.ZipApi.CloseFile(FileHandle)
       Self.Trace('GetZipTotalBytes: ZIP file exists but could not be opened by unzOpen') 
    END
   
    RETURN -1
  END
 
 ! Go to the first file in the ZIP
  Result = SELF.ZipApi.unzGoToFirstFile(unzFH)
   Self.Trace('GetZipTotalBytes: Result after GoToFirstFile = ' & Result) 
 
 ! Loop through all files in the ZIP
  LOOP WHILE Result = CZ_Z_OK
   ! Get the current file info
    Result = SELF.GetEntryInfo(unzFH, FileInfo, FileName)
    IF Result <> CZ_Z_OK AND Result <> CZ_ZIP_ERR_NAME          ! The name does not matter here
      Self.Errors.SetError('GetZipTotalBytes: Error getting file info',CZ_ZIP_ERR_EXTRACT)
      BREAK
    END
   
   ! Skip empty file names or single slashes
    IF LEN(CLIP(FileName)) = 0 OR CLIP(FileName) = '\' OR CLIP(FileName) = '/'
       Self.Trace('GetZipTotalBytes: Skipping empty or root entry: [' & FileName & ']') 
      Result = SELF.ZipApi.unzGoToNextFile(unzFH)
      CYCLE
    END
   
   ! Add the uncompressed size to the total
    Result = SELF.ZipApi.unzGetCurrentFileSize(unzFH, EntrySize)
    IF Result <> CZ_Z_OK THEN BREAK.                 ! Reported below
    TotalSize += EntrySize
     Self.Trace('GetZipTotalBytes: Added ' & EntrySize & ' bytes for [' & FileName & ']') 
   
   ! Go to the next file in the ZIP
    Result = SELF.ZipApi.unzGoToNextFile(unzFH)
  END
 ! Anything but the end of the list means that the archive is damaged
  IF Result <> CZ_Z_OK AND Result <> CZ_END_OF_LIST AND Self.Errors.GetErrorCode() = CZ_ZIP_OK
    Self.Errors.SetError('GetZipTotalBytes: Error reading the list of files', Result)
  END
 
 ! Close the ZIP file
  SELF.ZipApi.unzClose(unzFH)
 
   Self.Trace('GetZipTotalBytes: End - Total size = ' & TotalSize & ' bytes') 
  RETURN CHOOSE(Self.Errors.GetErrorCode() = CZ_ZIP_OK, TotalSize, -1)

!--------------------------------------------------------------------
! GetZipFileCount - Get the number of files in a ZIP file
!
! Parameters:
!   ZipFileName - Name of the ZIP file to read
!
! Returns:
!   The file count, or -1 on error
!--------------------------------------------------------------------
ZipReaderClass.GetZipFileCount PROCEDURE(*STRING ZipFileName)
unzFH                       LONG
FileName                    CSTRING(65536),AUTO
Result                      LONG,AUTO
csZipName                   CSTRING(CZ_NAME_SIZE)
FileCount                   LONG
LastError                   LONG
CurrentDir                  CSTRING(CZ_NAME_SIZE)  ! Current directory
AbsolutePath                CSTRING(CZ_NAME_SIZE)  ! Absolute path to ZIP file
FileHandle                        LONG
FileInfo  LIKE(UnzipFileInfoType)
  CODE
   Self.Trace('GetZipFileCount: Start') 
 
 ! Initialize
  csZipName = CLIP(ZipFileName)
   Self.Trace('GetZipFileCount: ZIP file = [' & csZipName & ']') 
  Self.Errors.SetError('',CZ_ZIP_OK)  ! Reset error code
  FileCount = 0
 
 ! Open the ZIP file - try to use absolute path if relative
  IF csZipName[1:2] = '.\' OR csZipName[1:2] = './'
   ! Convert relative path to absolute
    CurrentDir = ''
    SELF.ZipApi.GetCurrentDirectory(SIZE(CurrentDir), CurrentDir)
    IF CurrentDir
      CurrentDir = SELF.StringUtils.EnsureTrailingSlash(CurrentDir)
      AbsolutePath = CLIP(CurrentDir) & SUB(csZipName, 3, LEN(CLIP(csZipName)) - 2)
       Self.Trace('GetZipFileCount: Converting relative path [' & csZipName & '] to absolute path [' & AbsolutePath & ']')
      csZipName = AbsolutePath
    END
  END
 
 ! Try to open the ZIP file
   Self.Trace('GetZipFileCount: Attempting to open ZIP file: [' & csZipName & ']') 
  unzFH = SELF.ZipApi.unzOpen(csZipName)
  IF unzFH <= 0
    LastError = SELF.ZipApi.GetLastError()
    Self.Errors.SetError('GetZipFileCount: Failed to open ZIP file: [' & csZipName & ']', SELF.OpenErrorCode())
   
   ! Check if the file exists
    FileHandle = SELF.ZipApi.CreateFile(csZipName, CZ_GENERIC_READ, CZ_FILE_SHARE_READ,,CZ_OPEN_EXISTING, 0, CZ_NULL)
    IF FileHandle = CZ_INVALID_HANDLE_VALUE
       Self.Trace('GetZipFileCount: ZIP file does not exist or cannot be accessed: [' & csZipName & ']')
    ELSE
      SELF.ZipApi.CloseFile(FileHandle)
       Self.Trace('GetZipFileCount: ZIP file exists but could not be opened by unzOpen') 
    END
   
    RETURN -1
  END
 
 ! Go to the first file in the ZIP
  Result = SELF.ZipApi.unzGoToFirstFile(unzFH)
   Self.Trace('GetZipFileCount: Result after GoToFirstFile = ' & Result) 
 
 ! Loop through all files in the ZIP
  LOOP WHILE Result = CZ_Z_OK
   ! Get the current file info
    Result = SELF.GetEntryInfo(unzFH, FileInfo, FileName)
    IF Result <> CZ_Z_OK AND Result <> CZ_ZIP_ERR_NAME          ! The name does not matter here
      Self.Errors.SetError('GetZipFileCount: Error getting file info', CZ_ZIP_ERR_EXTRACT)
      BREAK
    END
   
   ! Skip empty file names or single slashes
    IF ~FileName OR CLIP(FileName) = '\' OR CLIP(FileName) = '/'
       Self.Trace('GetZipFileCount: Skipping empty or root entry: [' & FileName & ']') 
      Result = SELF.ZipApi.unzGoToNextFile(unzFH)
      CYCLE
    END
   
   ! Increment the file count
    FileCount += 1
   
   ! Go to the next file in the ZIP
    Result = SELF.ZipApi.unzGoToNextFile(unzFH)
  END
 ! Anything but the end of the list means that the archive is damaged
  IF Result <> CZ_Z_OK AND Result <> CZ_END_OF_LIST AND Self.Errors.GetErrorCode() = CZ_ZIP_OK
    Self.Errors.SetError('GetZipFileCount: Error reading the list of files', Result)
  END
 
 ! Close the ZIP file
  SELF.ZipApi.unzClose(unzFH)
 
   Self.Trace('GetZipFileCount: End - Found ' & FileCount & ' files') 
  RETURN CHOOSE(Self.Errors.GetErrorCode() = CZ_ZIP_OK, FileCount, -1)

!--------------------------------------------------------------------
! GetZipContents - Get contents of a ZIP file without extracting
!
! Parameters:
!   ZipFileName - Name of the ZIP file to read
!   ContentsQueue - Queue to populate with ZIP file contents
!
! Returns:
!   TRUE if successful, FALSE if failed
!--------------------------------------------------------------------
ZipReaderClass.GetZipContents  PROCEDURE(*STRING ZipFileName, *ZipQueueType ContentsQueue)
unzFH                       LONG
FileName                    CSTRING(65536),AUTO
Result                      LONG,AUTO
csZipName                   CSTRING(CZ_NAME_SIZE)
FileInfo                    Like(UnzipFileInfoType)

LastError                   LONG
CurrentDir                  CSTRING(CZ_NAME_SIZE)  ! Current directory
AbsolutePath                CSTRING(CZ_NAME_SIZE)  ! Absolute path to ZIP file
FileHandle                  LONG

FileInfoSplit               GROUP,OVER(FileInfo.DosDate)
TimeWord                      USHORT   ! lower 16 bits: hhhhhmmm mmmsssss (seconds / 2)
DateWord                      USHORT   ! upper 16 bits: yyyyyyym mmmddddd (years since 1980)
                            END
DosYear                     LONG,AUTO
DosMonth                    LONG,AUTO
DosDay                      LONG,AUTO
DosHour                     LONG,AUTO
DosMinute                   LONG,AUTO
DosSecond                   LONG,AUTO
i                           LONG,AUTO
  CODE
   Self.Trace('GetZipContents: Start') 
  SetCursor(Cursor:Wait)
 
 ! Initialize
  csZipName = CLIP(ZipFileName)
   Self.Trace('GetZipContents: ZIP file = [' & csZipName & ']') 
  Self.Errors.SetError('', CZ_ZIP_OK)  ! Reset error code
 
 ! Clear the contents queue
  LOOP WHILE RECORDS(ContentsQueue)
    GET(ContentsQueue, 1)
    DELETE(ContentsQueue)
  END
 
 ! Open the ZIP file - try to use absolute path if relative
  IF csZipName[1:2] = '.\' OR csZipName[1:2] = './'
   ! Convert relative path to absolute
    CurrentDir = ''
    SELF.ZipApi.GetCurrentDirectory(SIZE(CurrentDir), CurrentDir)
    IF CurrentDir
      CurrentDir = SELF.StringUtils.EnsureTrailingSlash(CurrentDir)
      AbsolutePath = CLIP(CurrentDir) & SUB(csZipName, 3, LEN(CLIP(csZipName)) - 2)
       Self.Trace('GetZipContents: Converting relative path [' & csZipName & '] to absolute path [' & AbsolutePath & ']')
      csZipName = AbsolutePath
    END
  END
 
 ! Try to open the ZIP file
   Self.Trace('GetZipContents: Attempting to open ZIP file: [' & csZipName & ']') 
  unzFH = SELF.ZipApi.unzOpen(csZipName)
  IF unzFH <= 0
    LastError = SELF.ZipApi.GetLastError()
    Self.Errors.SetError('GetZipContents: Failed to open ZIP file: [' & csZipName & ']', SELF.OpenErrorCode())
   
   ! Check if the file exists
    FileHandle = SELF.ZipApi.CreateFile(csZipName, CZ_GENERIC_READ, CZ_FILE_SHARE_READ,,CZ_OPEN_EXISTING, 0, CZ_NULL)
    IF FileHandle = CZ_INVALID_HANDLE_VALUE
       Self.Trace('GetZipContents: ZIP file does not exist or cannot be accessed: [' & csZipName & '] (Error: ' & SELF.ZipApi.GetLastError() & ')') 
    ELSE
      SELF.ZipApi.CloseFile(FileHandle)
       Self.Trace('GetZipContents: ZIP file exists but could not be opened by unzOpen') 
    END
   
    SetCursor()
    RETURN FALSE
  END
 
 ! Go to the first file in the ZIP
  Result = SELF.ZipApi.unzGoToFirstFile(unzFH)
   Self.Trace('GetZipContents: Result after GoToFirstFile = ' & Result) 
 
 ! Loop through all files in the ZIP
  LOOP WHILE Result = CZ_Z_OK
   ! Get the current file info
    Result = SELF.GetEntryInfo(unzFH, FileInfo, FileName)
    IF Result <> CZ_Z_OK AND Result <> CZ_ZIP_ERR_NAME          ! Shown with ? for missing characters
      Self.Errors.SetError('GetZipContents: Error getting file info', CZ_ZIP_ERR_EXTRACT)
      BREAK
    END
   
   ! Skip empty file names or single slashes
    IF ~FileName OR CLIP(FileName) = '\' OR CLIP(FileName) = '/'
       Self.Trace('GetZipContents: Skipping empty or root entry: [' & FileName & ']') 
      Result = SELF.ZipApi.unzGoToNextFile(unzFH)
      CYCLE
    END
   
     Self.Trace('GetZipContents: Processing entry: [' & FileName & ']') 
   
   ! A shortened name would be the name of another file
    OMIT('**u**',_USTRING_)
    IF LEN(FileName) >= SIZE(ContentsQueue.ZipFileName)
    **u**
    COMPILE('**u**',_USTRING_)
    IF LEN(FileName) > FILE:MaxFilePath AND uz_NameLen(FileName, SELF.ZipApi.Utf8Names) > FILE:MaxFilePath
    **u**
      Self.Errors.SetError('GetZipContents: Entry name is too long [' & FileName & ']', CZ_ZIP_ERR_NAME)
      Result = SELF.ZipApi.unzGoToNextFile(unzFH)
      CYCLE
    END
   
   ! Add the file info to the queue; clear what an earlier use of the queue left
    CLEAR(ContentsQueue)
    ContentsQueue.ZipFileName = FileName
    ContentsQueue.version = FileInfo.version
    ContentsQueue.version_needed = FileInfo.version_needed
    ContentsQueue.flag = FileInfo.flag
    ContentsQueue.compression_method = FileInfo.compression_method
   
   ! CRC as 8 hex digits, the usual notation; decimal can need 10
    LOOP i = 1 TO 8
      ContentsQueue.crc[i] = SUB('0123456789ABCDEF', BAND(BSHIFT(FileInfo.crc, (i - 8) * 4), 0Fh) + 1, 1)
    END
   
    ContentsQueue.compressed_size = FileInfo.compressed_size
    ContentsQueue.uncompressed_size = FileInfo.uncompressed_size
   
   ! Convert the DOS date and time to Clarion values; 0 if not valid
    ContentsQueue.ZipFileDate = 0
    ContentsQueue.ZipFileTime = 0
    DosYear  = BSHIFT(FileInfoSplit.DateWord, -9) + 1980
    DosMonth = BAND(BSHIFT(FileInfoSplit.DateWord, -5), 0Fh)
    DosDay   = BAND(FileInfoSplit.DateWord, 1Fh)
    IF DosMonth >= 1 AND DosMonth <= 12 AND DosDay >= 1
      ContentsQueue.ZipFileDate = DATE(DosMonth, DosDay, DosYear)
      ! DATE turns 31 February into a day in March
      IF DAY(ContentsQueue.ZipFileDate) <> DosDay THEN ContentsQueue.ZipFileDate = 0.
    END
    DosHour   = BSHIFT(FileInfoSplit.TimeWord, -11)
    DosMinute = BAND(BSHIFT(FileInfoSplit.TimeWord, -5), 3Fh)
    DosSecond = BAND(FileInfoSplit.TimeWord, 1Fh) * 2
    IF ContentsQueue.ZipFileDate AND DosHour <= 23 AND DosMinute <= 59 AND DosSecond <= 59
      ContentsQueue.ZipFileTime = ((DosHour * 60 + DosMinute) * 60 + DosSecond) * 100 + 1
    END

   
   ! Same test as ExtractZipFile: ends with a slash, or has the folder attribute
    ContentsQueue.IsFolder = CHOOSE(SELF.EndsInSlash(FileName) OR BAND(FileInfo.external_fa, CZ_FILE_ATTRIBUTE_DIRECTORY) <> 0, 1, 0)

   
    ADD(ContentsQueue)
     Self.Trace('GetZipContents: Added entry to queue: [' & FileName & ']') 
   
   ! Go to the next file in the ZIP
    Result = SELF.ZipApi.unzGoToNextFile(unzFH)
  END
 ! Anything but the end of the list means that the archive is damaged. That is
 ! worse than a name that is too long, but an entry error is already the cause
  IF Result <> CZ_Z_OK AND Result <> CZ_END_OF_LIST AND Self.Errors.GetErrorCode() <> CZ_ZIP_ERR_EXTRACT
    Self.Errors.SetError('GetZipContents: Error reading the list of files', Result)
  END
 
 ! Close the ZIP file
  SELF.ZipApi.unzClose(unzFH)
 
  SetCursor()
   Self.Trace('GetZipContents: End - Found ' & RECORDS(ContentsQueue) & ' entries') 
  RETURN CHOOSE(Self.Errors.GetErrorCode() = CZ_ZIP_OK, TRUE, FALSE)

ZipReaderClass.Trace   PROCEDURE(STRING pmsg)
cmsg                CSTRING(LEN(CLIP(pmsg)) + 1)
  CODE
  ! Only log if debug mode is on
  COMPILE('TraceOn',CZ_TRACEON=1); 
    CMsg = pmsg
    SELF.ZipApi.ODS(CMsg)
  !TraceOn

