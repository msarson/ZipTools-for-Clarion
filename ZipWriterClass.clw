!---------------------------------------------------------
! ZipWriterClass.clw
!
! Implementation of the ZipWriterClass for ZIP writing and compression
! Handles all compression and writing operations for ZIP files
!
! Last revision: 18-9-2025
!---------------------------------------------------------
          MEMBER
  include('CWSYNCHM.INC'),once
          MAP
          END
  Include('ZipWriterClass.inc'),ONCE
  INCLUDE('ZipToolsClass.inc'),ONCE

!====================================================================

!--------------------------------------------------------------------
! ZipWriterClass methods
!--------------------------------------------------------------------
ZipWriterClass.Construct PROCEDURE()
  CODE
  ! ZipCompBuf is only used by CompressFileToBuffer, which allocates it
  SELF.CompressionLevel = CZ_Z_DEFAULT_LEVEL

  Self.ZipApi &= NEW ZipApiWrapper
  Self.Errors &= NEW ZipErrorClass
  Self.StringUtils &= NEW ZipStringUtilsClass
  
ZipWriterClass.Destruct  PROCEDURE()
  CODE
  DISPOSE(Self.ZipCompBuf)
  DISPOSE(Self.PieceCompBuf)
  Dispose(Self.ZipApi)
  Dispose(Self.Errors)
  Dispose(Self.StringUtils)

!--------------------------------------------------------------------
! AddFileToZip - Adds one open file, of any size, or a folder to the ZIP
!
! Reads the file one buffer at a time. A file that fits in the buffer, and is not
! over CZ_ZIP_PIECE_SIZE, is read and compressed before the ZIP is locked, unless it
! is stored, so that several threads can do this at the same time. Larger files are
! compressed by the DLL as they are written, while other threads wait. The entry is
! the same either way.
!
! Parameters:
!   ZipHandle      - Handle to the ZIP file
!   ZipEntryName   - Name of the entry; ends in a backslash for a folder
!   zipfi          - Date and attributes
!   hFile          - The file, opened for reading and closed to writers, at its
!                    start. Not used when FileSize is 0
!   FileSize       - Exact size of the file
!   ReadBuf        - Work space; its size is the size of one piece
!   ZipMutex       - Locks the ZIP; may be NULL
!   UseStoreMethod - TRUE to store without compression
!
! Returns:
!   0 on success. After CZ_ZIP_ERR_INCOMPLETE the ZIP has an entry that is not
!   complete: minizip cannot remove it. If writing failed the entry is normally
!   damaged, and extraction stops there with an error. If reading failed it has only
!   the first part of the file, and extraction gives no error. After any other error
!   the ZIP has no data of the file, except when it is CZ_ZIP_ERR_CANCELLED and
!   EntryCut is set: then the last entry has only the first part. RemoveLastEntry can
!   take it out once the ZIP is closed. A password of only spaces is refused with
!   CZ_ZIP_ERR_INVALID_PARAMETER
!--------------------------------------------------------------------
ZipWriterClass.AddFileToZip PROCEDURE(LONG ZipHandle, *CSTRING ZipEntryName, *zip_fileinfo_s zipfi, LONG hFile, REAL FileSize, *STRING ReadBuf, *IMutex ZipMutex, BYTE UseStoreMethod)
BufAddress    LONG,AUTO
Password     CSTRING(256)
Crc           ULONG
BytesRead     ULONG
Done          REAL
Zip64         BYTE
CompSize      ULONG                                  ! Size of the data in PieceCompBuf; 0 = compress while writing
IsText        BYTE
EntryInfo     LIKE(zip_fileinfo_s),AUTO
Result        LONG,AUTO
CloseResult   LONG,AUTO
  CODE
  IF SELF.IsBlankPassword() THEN RETURN CZ_ZIP_ERR_INVALID_PARAMETER.
  BufAddress = ADDRESS(ReadBuf)
  EntryInfo = zipfi
  SELF.StringUtils.Start()
  SELF.StringUtils.SetValue(ZipEntryName)
  SELF.StringUtils.ReplaceAll('\', '/')
  ZipEntryName = SELF.StringUtils.GetValue()

  Zip64 = CHOOSE(FileSize >= CZ_ZIP64_FROM, 1, 0)
  ! Folders and empty files have no data to encrypt
  IF FileSize > 0 THEN Password = SELF.Options.Password.

  Result = SELF.ReadPiece(hFile, ReadBuf, FileSize, BytesRead)
  IF Result <> 0 THEN RETURN Result.

  IF FileSize > 0 AND BytesRead = FileSize AND BytesRead <= CZ_ZIP_PIECE_SIZE AND UseStoreMethod <> TRUE
    CompSize = SELF.CompressPiece(ReadBuf, BytesRead, IsText)
    IF IsText THEN EntryInfo.internal_fa = CZ_Z_ASCII.     ! as the DLL does when it compresses
  END

  IF Password <> '' OR CompSize > 0
    ! The CRC is needed before the entry is opened, so a larger file is read twice
    Crc = SELF.ZipApi.crc32(0, ReadBuf, BytesRead)
    IF BytesRead < FileSize
      Done = BytesRead
      LOOP WHILE Done < FileSize
        Result = SELF.ReadPiece(hFile, ReadBuf, FileSize - Done, BytesRead)
        IF Result <> 0 THEN RETURN Result.
        Crc = SELF.ZipApi.crc32(Crc, ReadBuf, BytesRead)
        Done += BytesRead
      END
      IF NOT SELF.ZipApi.RewindFile(hFile) THEN RETURN CZ_ZIP_ERR_FILE_READ.
      Result = SELF.ReadPiece(hFile, ReadBuf, FileSize, BytesRead)
      IF Result <> 0 THEN RETURN Result.
    END
  END

  IF NOT ZipMutex &= NULL THEN ZipMutex.Wait().
  IF SELF.Stopping()
    ! Another thread may have stopped halfway its entry, and nothing may come after that one
    IF NOT ZipMutex &= NULL THEN ZipMutex.Release().
    RETURN CZ_ZIP_ERR_CANCELLED
  END
  Result = SELF.ZipApi.zipOpenNewEntry(ZipHandle, ZipEntryName, EntryInfo, |
    CHOOSE(UseStoreMethod = TRUE, CZ_Z_STORE, CZ_Z_DEFLATED), SELF.CompressionLevel, Password, Crc, Zip64, CHOOSE(CompSize > 0, 1, 0))
  IF Result <> CZ_ZIP_OK
    SELF.Trace('AddFileToZip: open failed, Result=' & Result & ' Entry=' & ZipEntryName)
    IF Result = CZ_ZIP_ERRNO THEN SELF.WriteFailed = TRUE.
    IF Result = CZ_ZIP_ERR_DLL AND Zip64
      Result = CZ_ZIP_ERR_FILE_TOO_LARGE
    ELSIF Result <> CZ_ZIP_ERR_NAME
      Result = CZ_ZIP_ERR_ADD_FILE
    END
  ELSE
    Done = 0
    IF CompSize > 0
      Result = SELF.WritePiece(ZipHandle, ADDRESS(SELF.PieceCompBuf), CompSize)
    ELSE
      LOOP WHILE Done < FileSize
        Result = SELF.WritePiece(ZipHandle, BufAddress, BytesRead)
        IF Result <> CZ_ZIP_OK THEN BREAK.
        Done += BytesRead
        IF Done >= FileSize THEN BREAK.
        Result = SELF.ReadPiece(hFile, ReadBuf, FileSize - Done, BytesRead)
        IF Result <> 0 THEN BREAK.
      END
    END
    IF Result <> 0
      IF CompSize > 0
        SELF.Trace('AddFileToZip: failed to write ' & CompSize & ' compressed bytes, Result=' & Result & ' Entry=' & ZipEntryName)
      ELSE
        SELF.Trace('AddFileToZip: failed after ' & Done & ' of ' & FileSize & ' bytes, Result=' & Result & ' Entry=' & ZipEntryName)
      END
      IF Result <> CZ_ZIP_ERR_CANCELLED THEN Result = CZ_ZIP_ERR_INCOMPLETE.
    END
    IF CompSize > 0
      ! The whole file was read at once, so BytesRead is still FileSize
      CloseResult = SELF.ZipApi.zipCloseFileInZipRaw(ZipHandle, BytesRead, Crc)
    ELSE
      CloseResult = SELF.ZipApi.zipCloseFileInZip(ZipHandle)
    END
    IF CloseResult <> CZ_ZIP_OK
      Result = CZ_ZIP_ERR_INCOMPLETE                 ! also after a cancel: the entry cannot be removed safely
      SELF.WriteFailed = TRUE
    END
    IF Result = CZ_ZIP_ERR_CANCELLED THEN SELF.EntryCut = TRUE.
  END
  IF NOT ZipMutex &= NULL THEN ZipMutex.Release().
  RETURN Result

! TRUE if the password has only spaces. Clarion sees that as no password, so the data
! would be stored without encryption
ZipWriterClass.IsBlankPassword PROCEDURE()
  CODE
  IF LEN(SELF.Options.Password) = 0 OR SELF.Options.Password <> '' THEN RETURN FALSE.
  SELF.Errors.SetError('ZipWriterClass: the password has only spaces', CZ_ZIP_ERR_INVALID_PARAMETER)
  RETURN TRUE

! TRUE if the operation is cancelled
ZipWriterClass.Stopping PROCEDURE()
  CODE
  IF SELF.CancelFlag &= NULL THEN RETURN FALSE.
  RETURN CHOOSE(SELF.CancelFlag <> 0, TRUE, FALSE)

! Writes data to the open entry in small steps, so that a cancel does not have to wait.
! Returns 0, CZ_ZIP_ERR_CANCELLED or the error of the DLL
ZipWriterClass.WritePiece PROCEDURE(LONG ZipHandle, LONG pBuf, ULONG Size)
Done          ULONG
Step          ULONG,AUTO
Result        LONG
  CODE
  LOOP WHILE Done < Size
    IF SELF.Stopping() THEN RETURN CZ_ZIP_ERR_CANCELLED.
    Step = CHOOSE(Size - Done > CZ_ZIP_WORK_STEP, CZ_ZIP_WORK_STEP, Size - Done)
    Result = SELF.ZipApi.zipWriteInFileInZip(ZipHandle, pBuf + Done, Step)
    IF Result <> CZ_ZIP_OK
      SELF.WriteFailed = TRUE
      RETURN Result
    END
    Done += Step
  END
  RETURN CZ_ZIP_OK

!--------------------------------------------------------------------
! CompressPiece - Compresses the data of a whole file into PieceCompBuf
!
! Does not use the ZIP, so it needs no lock. Uses the same settings as the DLL
! does for an entry, so that the result is the same too. ZipCompBuf is not used: it
! can hold data that the caller got from CompressFileToBuffer and has yet to write.
!
! Parameters:
!   ReadBuf - The data
!   Size    - Its size, at most CZ_ZIP_PIECE_SIZE
!   IsText  - Receives TRUE if zlib takes the data for text
!
! Returns:
!   Size of the compressed data. 0 if it could not be compressed here, for example
!   because there is no memory: the caller can still let the DLL do it. Also 0 when
!   the operation is cancelled
!--------------------------------------------------------------------
ZipWriterClass.CompressPiece PROCEDURE(*STRING ReadBuf, ULONG Size, *BYTE IsText)
Done          ULONG
zs            LIKE(z_stream_s_type)
ZlibVersion   CSTRING(CZ_ZLIB_VERSION)
CompSize      ULONG
Result        LONG,AUTO
  CODE
  IsText = FALSE
  IF SELF.PieceCompBuf &= NULL
    ! One buffer for all files. Data that cannot be compressed grows by about 0.03%
    SELF.PieceCompBuf &= NEW STRING(CZ_ZIP_PIECE_SIZE + CZ_ZIP_PIECE_SIZE / 1000 + 100)
    IF SELF.PieceCompBuf &= NULL
      SELF.Trace('CompressPiece: no memory for the buffer, so the file is compressed while the ZIP is locked')
      RETURN 0
    END
  END

  CLEAR(zs)
  Result = SELF.ZipApi.deflateInit2_(zs, SELF.CompressionLevel, CZ_Z_DEFLATED, -CZ_Z_WINDOW_BITS, CZ_Z_MEM_LEVEL, CZ_Z_DEFAULT_STRATEGY, ZlibVersion, SIZE(zs))
  IF Result <> CZ_Z_OK
    SELF.Trace('CompressPiece: deflateInit2_ failed, Result=' & Result & ', so the file is compressed while the ZIP is locked')
    RETURN 0
  END
  zs.next_in   = ADDRESS(ReadBuf)
  zs.next_out  = ADDRESS(SELF.PieceCompBuf)
  zs.avail_out = SIZE(SELF.PieceCompBuf)
  LOOP WHILE Size - Done > CZ_ZIP_WORK_STEP          ! deflate moves next_in and next_out on
    IF SELF.Stopping()
      Result = CZ_ZIP_ERR_CANCELLED
      BREAK
    END
    zs.avail_in = CZ_ZIP_WORK_STEP
    Result = SELF.ZipApi.deflate(ADDRESS(zs), CZ_Z_NO_FLUSH)
    IF Result <> CZ_Z_OK THEN BREAK.
    IF zs.avail_in <> 0                              ! the output buffer is full
      Result = CZ_Z_BUF_ERROR
      BREAK
    END
    Done += CZ_ZIP_WORK_STEP
  END
  IF Result = CZ_Z_OK
    zs.avail_in = Size - Done
    Result = SELF.ZipApi.deflate(ADDRESS(zs), CZ_Z_FINISH)
  END
  IF Result = CZ_Z_STREAM_END
    CompSize = zs.total_out
    IF zs.data_type = CZ_Z_ASCII THEN IsText = TRUE.
  ELSE
    SELF.Trace('CompressPiece: deflate failed or ' & Size & ' bytes did not fit, Result=' & Result & ', so the file is compressed while the ZIP is locked')
  END
  SELF.ZipApi.deflateEnd(zs)
  RETURN CompSize

!--------------------------------------------------------------------
! ReadPiece - Fills the buffer from a file, or reads all that is wanted
!
! Returns:
!   0 if everything was read, CZ_ZIP_ERR_CANCELLED if the operation is cancelled,
!   otherwise CZ_ZIP_ERR_FILE_READ: also when the file ends too early
!--------------------------------------------------------------------
ZipWriterClass.ReadPiece PROCEDURE(LONG hFile, *STRING ReadBuf, REAL Wanted, *ULONG BytesRead)
Size          ULONG,AUTO
Step          ULONG,AUTO
Got           ULONG,AUTO
  CODE
  BytesRead = 0
  Size = CHOOSE(Wanted > SIZE(ReadBuf), SIZE(ReadBuf), Wanted)
  LOOP WHILE BytesRead < Size
    IF SELF.Stopping() THEN RETURN CZ_ZIP_ERR_CANCELLED.
    Got = 0
    Step = CHOOSE(Size - BytesRead > CZ_ZIP_READ_STEP, CZ_ZIP_READ_STEP, Size - BytesRead)
    IF SELF.ZipApi.ReadFile(hFile, ReadBuf[BytesRead + 1], Step, Got, CZ_NULL) = 0 OR Got = 0
      RETURN CZ_ZIP_ERR_FILE_READ
    END
    BytesRead += Got
  END
  RETURN 0

!--------------------------------------------------------------------
! FindDirectory - Finds where the directory of a ZIP starts
!
! That is also where the next entry goes when files are added to the ZIP.
!
! Returns:
!   The position, counted from 0, or -1 if the file cannot be read or is not a ZIP
!--------------------------------------------------------------------
ZipWriterClass.FindDirectory PROCEDURE(*CSTRING ZipPath)
hFile         LONG,AUTO
ZipEnd        LIKE(ZipEndType)
Found         BYTE,AUTO
  CODE
  hFile = SELF.ZipApi.CreateFile(ZipPath, CZ_GENERIC_READ, CZ_FILE_SHARE_ALL,,CZ_OPEN_EXISTING, 0, CZ_NULL)
  IF hFile = CZ_INVALID_HANDLE_VALUE THEN RETURN -1.
  Found = SELF.ReadEnd(hFile, ZipEnd)
  SELF.ZipApi.CloseFile(hFile)
  RETURN CHOOSE(Found = TRUE, ZipEnd.DirPos, -1)

!--------------------------------------------------------------------
! CheckDirectory - Checks that a ZIP has as many entries as its end record says
!
! The DLL believes that number: if it is too low, entries are left out without an error.
!
! Returns:
!   FALSE if the directory does not have that number of records, or cannot be read.
!   TRUE if it has, and also if the end of the file is not in a form that ReadEnd knows
!--------------------------------------------------------------------
ZipWriterClass.CheckDirectory PROCEDURE(*CSTRING ZipPath)
hFile         LONG,AUTO
ZipEnd        LIKE(ZipEndType)
Buf           &STRING                                ! Part of the directory
Done          REAL(0)                                ! Bytes of the directory before Buf
Count         REAL(0)
Pos           LONG(1)                                ! Next record in Buf
Size          LONG,AUTO
IsRight       BYTE(FALSE)
  CODE
  hFile = SELF.ZipApi.CreateFile(ZipPath, CZ_GENERIC_READ, CZ_FILE_SHARE_ALL,,CZ_OPEN_EXISTING, 0, CZ_NULL)
  IF hFile = CZ_INVALID_HANDLE_VALUE THEN RETURN FALSE.
  IF SELF.ReadEnd(hFile, ZipEnd)
    DO CountRecords
  ELSE
    IsRight = TRUE
  END
  DISPOSE(Buf)
  SELF.ZipApi.CloseFile(hFile)
  RETURN IsRight

CountRecords ROUTINE
  LOOP WHILE Done + Pos - 1 < ZipEnd.DirSize
    Size = 0
    IF NOT Buf &= NULL THEN Size = SELF.RecordSize(Buf, Pos).
    IF Size = 0 OR Pos + Size - 1 > SIZE(Buf)        ! Not completely in Buf: read on from this record
      IF NOT Buf &= NULL AND Pos = 1 THEN EXIT.      ! That was tried already
      Done += Pos - 1
      Pos = 1
      DISPOSE(Buf)
      Buf &= NEW STRING(CHOOSE(ZipEnd.DirSize - Done < 1048576, ZipEnd.DirSize - Done, 1048576))
      IF Buf &= NULL THEN EXIT.
      IF NOT SELF.ReadAt(hFile, ZipEnd.DirPos + Done, Buf) THEN EXIT.
      IF SIZE(Buf) >= 4
        IF Buf[1 : 4] = 'PK<5,5>' THEN BREAK.        ! A digital signature can come after the last record
      END
      CYCLE
    END
    Pos += Size
    Count += 1
  END
  IsRight = CHOOSE(Count = ZipEnd.Entries, TRUE, FALSE)

! Size of the directory record at Pos in Buf, or 0 if there is none
ZipWriterClass.RecordSize PROCEDURE(*STRING Buf, LONG Pos)
  CODE
  IF Pos + 45 > SIZE(Buf) THEN RETURN 0.
  IF Buf[Pos : Pos+3] <> 'PK<1,2>' THEN RETURN 0.
  RETURN 46 + SELF.GetNumber(Buf, Pos+28, 2) + SELF.GetNumber(Buf, Pos+30, 2) + SELF.GetNumber(Buf, Pos+32, 2)

!--------------------------------------------------------------------
! RemoveLastEntry - Takes the last entry out of a ZIP
!
! For the entry that AddFileToZip left when it was cancelled. minizip cannot do
! this. The new directory, without the entry, is written where the entry starts,
! and the file ends after that. The ZIP must be closed, and must be just written by
! minizip: everything is checked first, and if anything is not as expected the file
! is not changed. If writing fails, the old data is put back.
!
! Parameters:
!   ZipPath  - The ZIP file
!   FirstPos - Where the entries start that may be removed: see FindDirectory
!
! Returns:
!   TRUE if the entry is gone. FALSE if it is still there, or if writing failed
!--------------------------------------------------------------------
ZipWriterClass.RemoveLastEntry PROCEDURE(*CSTRING ZipPath, REAL FirstPos)
hFile         LONG,AUTO
ZipEnd        LIKE(ZipEndType)
Dir           &STRING                                ! Everything from the directory to the end of the file
Header        &STRING                                ! Local header and name of the entry
Old           &STRING                                ! What the new directory is written over
Total         REAL,AUTO
NewSize       LONG,AUTO
LastPos       LONG,AUTO                              ! Record of the last entry in Dir
LastSize      LONG,AUTO
EntryPos      REAL,AUTO                              ! Start of the entry in the file
DataSize      REAL,AUTO                              ! Compressed size of the entry
NameSize      LONG,AUTO
Pos           LONG,AUTO
FieldPos      LONG,AUTO
i             LONG,AUTO
Removed       BYTE(FALSE)
  CODE
  IF FirstPos < 0 THEN RETURN FALSE.
  hFile = SELF.ZipApi.CreateFile(ZipPath, BOR(CZ_GENERIC_READ, CZ_GENERIC_WRITE), CZ_FILE_SHARE_READ,,CZ_OPEN_EXISTING, 0, CZ_NULL)
  IF hFile = CZ_INVALID_HANDLE_VALUE
    SELF.Trace('RemoveLastEntry: cannot open the ZIP')
    RETURN FALSE
  END
  DO CheckAndRemove
  DISPOSE(Dir)
  DISPOSE(Header)
  DISPOSE(Old)
  IF NOT SELF.ZipApi.CloseFile(hFile) THEN Removed = FALSE.
  IF NOT Removed THEN SELF.Trace('RemoveLastEntry: the entry was not removed').
  RETURN Removed

CheckAndRemove ROUTINE
  IF NOT SELF.ReadEnd(hFile, ZipEnd) THEN EXIT.
  IF ZipEnd.Entries < 1 OR ZipEnd.DirPos <= FirstPos THEN EXIT.
  Total = ZipEnd.EndPos + ZipEnd.EndSize - ZipEnd.DirPos
  IF Total > 1000000000 THEN EXIT.
  Dir &= NEW STRING(Total)
  IF Dir &= NULL THEN EXIT.
  IF NOT SELF.ReadAt(hFile, ZipEnd.DirPos, Dir) THEN EXIT.

  ! Go through the directory. It must have exactly the stated size
  Pos = 1
  LOOP i = 1 TO ZipEnd.Entries
    IF Pos + 45 > ZipEnd.DirSize THEN EXIT.
    LastSize = SELF.RecordSize(Dir, Pos)
    IF LastSize = 0 THEN EXIT.
    LastPos = Pos
    Pos += LastSize
  END
  IF Pos - 1 <> ZipEnd.DirSize THEN EXIT.
  NameSize = SELF.GetNumber(Dir, LastPos+28, 2)
  IF NameSize = 0 THEN EXIT.

  ! Sizes and position that do not fit in 4 bytes are in the Zip64 extra field, in this order
  DataSize = SELF.GetNumber(Dir, LastPos+20, 4)
  EntryPos = SELF.GetNumber(Dir, LastPos+42, 4)
  FieldPos = LastPos + 46 + NameSize
  LOOP WHILE FieldPos + 3 < LastPos + 46 + NameSize + SELF.GetNumber(Dir, LastPos+30, 2)
    IF SELF.GetNumber(Dir, FieldPos, 2) = 1
      i = FieldPos + 4
      IF SELF.GetNumber(Dir, LastPos+24, 4) = 4294967295 THEN i += 8.
      IF DataSize = 4294967295
        IF i + 7 >= Pos THEN EXIT.
        DataSize = SELF.GetNumber(Dir, i, 8)
        i += 8
      END
      IF EntryPos = 4294967295
        IF i + 7 >= Pos THEN EXIT.
        EntryPos = SELF.GetNumber(Dir, i, 8)
      END
      BREAK
    END
    FieldPos += 4 + SELF.GetNumber(Dir, FieldPos+2, 2)
  END
  EntryPos += ZipEnd.InFront
  IF EntryPos < FirstPos OR EntryPos + 30 + NameSize > ZipEnd.DirPos THEN EXIT.

  ! The entry itself must have the same name, and end where the directory starts
  Header &= NEW STRING(30 + NameSize)
  IF Header &= NULL THEN EXIT.
  IF NOT SELF.ReadAt(hFile, EntryPos, Header) THEN EXIT.
  IF Header[1 : 4] <> 'PK<3,4>' OR SELF.GetNumber(Header, 27, 2) <> NameSize THEN EXIT.
  IF Header[31 : 30+NameSize] <> Dir[LastPos+46 : LastPos+45+NameSize] THEN EXIT.
  IF EntryPos + 30 + NameSize + SELF.GetNumber(Header, 29, 2) + DataSize <> ZipEnd.DirPos THEN EXIT.

  ! Everything is right. Move the end records over the directory record, and correct them
  NewSize = Total - LastSize
  LOOP i = LastPos TO NewSize
    Dir[i] = Dir[i + LastSize]
  END
  Pos = LastPos                                      ! the first end record
  IF ZipEnd.Zip64Pos >= 0
    SELF.PutNumber(Dir, Pos+24, 8, ZipEnd.Entries - 1)
    SELF.PutNumber(Dir, Pos+32, 8, ZipEnd.Entries - 1)
    SELF.PutNumber(Dir, Pos+40, 8, LastPos - 1)
    SELF.PutNumber(Dir, Pos+48, 8, EntryPos - ZipEnd.InFront)
    SELF.PutNumber(Dir, Pos+56+8, 8, EntryPos - ZipEnd.InFront + LastPos - 1)   ! the locator
    Pos += 76
  END
  ! With Zip64 a value that does not fit stays FFFFh or FFFFFFFFh
  IF ZipEnd.Zip64Pos < 0 OR SELF.GetNumber(Dir, Pos+10, 2) <> 65535
    SELF.PutNumber(Dir, Pos+8, 2, ZipEnd.Entries - 1)
    SELF.PutNumber(Dir, Pos+10, 2, ZipEnd.Entries - 1)
  END
  IF ZipEnd.Zip64Pos < 0 OR SELF.GetNumber(Dir, Pos+12, 4) <> 4294967295
    SELF.PutNumber(Dir, Pos+12, 4, LastPos - 1)
  END
  IF ZipEnd.Zip64Pos < 0 OR SELF.GetNumber(Dir, Pos+16, 4) <> 4294967295
    SELF.PutNumber(Dir, Pos+16, 4, EntryPos - ZipEnd.InFront)
  END

  ! If the change fails halfway, what it wrote over is put back: the ZIP can still be read then
  Old &= NEW STRING(NewSize)
  IF Old &= NULL THEN EXIT.
  IF NOT SELF.ReadAt(hFile, EntryPos, Old) THEN EXIT.
  IF SELF.WriteAt(hFile, EntryPos, Dir, NewSize)
    IF SELF.ZipApi.TruncateFile(hFile) THEN Removed = TRUE.
  END
  IF NOT Removed
    IF NOT SELF.WriteAt(hFile, EntryPos, Old, NewSize)
      SELF.Trace('RemoveLastEntry: the original data could not be put back')
    END
  END

!--------------------------------------------------------------------
! ReadEnd - Reads the end record of a ZIP, and the Zip64 one if there is one
!
! Returns:
!   TRUE if they are there and agree with each other
!--------------------------------------------------------------------
ZipWriterClass.ReadEnd PROCEDURE(LONG hFile, *ZipEndType ZipEnd)
FileSize      REAL,AUTO
Tail          &STRING
Rec64         STRING(76),AUTO                        ! Zip64 end record (56 bytes) and its locator (20)
Offset        REAL,AUTO
i             LONG,AUTO
Found         BYTE(FALSE)
  CODE
  CLEAR(ZipEnd)
  ZipEnd.Zip64Pos = -1
  FileSize = SELF.ZipApi.GetFileSize64(hFile)
  IF FileSize < 22 THEN RETURN FALSE.
  Tail &= NEW STRING(CHOOSE(FileSize < 65557, FileSize, 65557))      ! 22 bytes and the longest comment
  IF Tail &= NULL THEN RETURN FALSE.
  IF SELF.ReadAt(hFile, FileSize - SIZE(Tail), Tail)
    LOOP i = SIZE(Tail) - 21 TO 1 BY -1
      IF Tail[i] <> 'P' THEN CYCLE.
      IF Tail[i : i+3] <> 'PK<5,6>' THEN CYCLE.
      ZipEnd.EndSize = 22 + SELF.GetNumber(Tail, i+20, 2)
      IF i + ZipEnd.EndSize - 1 > SIZE(Tail) THEN CYCLE.
      Found = TRUE
      BREAK
    END
  END
  IF Found
    ZipEnd.EndPos  = FileSize - SIZE(Tail) + i - 1
    ZipEnd.Entries = SELF.GetNumber(Tail, i+10, 2)
    ZipEnd.DirSize = SELF.GetNumber(Tail, i+12, 4)
    Offset         = SELF.GetNumber(Tail, i+16, 4)
  END
  DISPOSE(Tail)
  IF NOT Found THEN RETURN FALSE.

  ZipEnd.DirPos = ZipEnd.EndPos - ZipEnd.DirSize
  IF ZipEnd.EndPos >= 76
    IF NOT SELF.ReadAt(hFile, ZipEnd.EndPos - 76, Rec64) THEN RETURN FALSE.
    IF Rec64[57 : 60] = 'PK<6,7>'
      ! minizip writes a record of 56 bytes; other programs can write a longer one
      IF Rec64[1 : 4] <> 'PK<6,6>' OR SELF.GetNumber(Rec64, 5, 8) <> 44 THEN RETURN FALSE.
      ZipEnd.Zip64Pos = ZipEnd.EndPos - 76
      ZipEnd.Entries  = SELF.GetNumber(Rec64, 33, 8)
      ZipEnd.DirSize  = SELF.GetNumber(Rec64, 41, 8)
      Offset          = SELF.GetNumber(Rec64, 49, 8)
      ZipEnd.DirPos   = ZipEnd.Zip64Pos - ZipEnd.DirSize
      IF SELF.GetNumber(Rec64, 65, 8) <> Offset + ZipEnd.DirSize THEN RETURN FALSE.
    END
  END
  ZipEnd.InFront = ZipEnd.DirPos - Offset
  RETURN CHOOSE(ZipEnd.InFront >= 0 AND ZipEnd.DirPos >= 0, TRUE, FALSE)

! Fills Buf from a position in the file. TRUE if everything was read
ZipWriterClass.ReadAt PROCEDURE(LONG hFile, REAL Position, *STRING Buf)
Got           ULONG
  CODE
  IF NOT SELF.ZipApi.SeekFile(hFile, Position) THEN RETURN FALSE.
  IF SELF.ZipApi.ReadFile(hFile, Buf, SIZE(Buf), Got, CZ_NULL) = 0 THEN RETURN FALSE.
  RETURN CHOOSE(Got = SIZE(Buf), TRUE, FALSE)

! Writes the first Size bytes of Buf at a position in the file. TRUE if everything was written
ZipWriterClass.WriteAt PROCEDURE(LONG hFile, REAL Position, *STRING Buf, LONG Size)
Written       ULONG
  CODE
  IF NOT SELF.ZipApi.SeekFile(hFile, Position) THEN RETURN FALSE.
  IF NOT SELF.ZipApi.WriteFile(hFile, Buf, Size, Written) THEN RETURN FALSE.
  RETURN CHOOSE(Written = Size, TRUE, FALSE)

! Reads a number of 2, 4 or 8 bytes, lowest byte first. A REAL holds every file position exactly
ZipWriterClass.GetNumber PROCEDURE(*STRING Buf, LONG Pos, LONG Bytes)
Value         REAL
i             LONG,AUTO
  CODE
  LOOP i = Pos + Bytes - 1 TO Pos BY -1
    Value = Value * 256 + VAL(Buf[i])
  END
  RETURN Value

ZipWriterClass.PutNumber PROCEDURE(*STRING Buf, LONG Pos, LONG Bytes, REAL Value)
Rest          REAL,AUTO
i             LONG,AUTO
  CODE
  LOOP i = Pos TO Pos + Bytes - 1
    Rest  = INT(Value / 256)
    Buf[i] = CHR(Value - Rest * 256)
    Value = Rest
  END

!--------------------------------------------------------------------
! WritePrecompressedToZip - Writes data that is already compressed to a ZIP file
!
! For the result of CompressFileToBuffer, or with UseStoreMethod for a file as it is,
! such as the result of ReadFileToBuffer. The data goes into the ZIP unchanged.
!
! Parameters:
!   ZipHandle - Handle to the ZIP file
!   ZipEntryName - Name of the entry in the ZIP file
!   zipfi - File info structure
!   pCompBuf - Address of the data
!   CompSize - Size of the data
!   UncSize - Size of the original file. The same as CompSize if UseStoreMethod is TRUE
!   Crc - CRC32 checksum of the original file
!   ZipMutex - Mutex for thread synchronization
!   UseStoreMethod - FALSE if the data is raw deflate data, TRUE if it is not compressed
!   OriginalFilePath - Not used
!
! Returns:
!   0 on success, error code on failure. CZ_ZIP_ERR_INVALID_PARAMETER if the sizes
!   differ with UseStoreMethod, or if the password has only spaces
!--------------------------------------------------------------------
ZipWriterClass.WritePrecompressedToZip PROCEDURE( |
  LONG ZipHandle, *CSTRING ZipEntryName, zip_fileinfo_s zipfi, |
  LONG pCompBuf, ULONG CompSize, ULONG UncSize, ULONG Crc, *IMutex ZipMutex, BYTE UseStoreMethod, <*CSTRING OriginalFilePath>)

Result        LONG,AUTO
CNull         CSTRING(2)
MethodToUse   LONG
HasPassword   BYTE
  CODE
  IF SELF.IsBlankPassword() THEN RETURN CZ_ZIP_ERR_INVALID_PARAMETER.
  IF UseStoreMethod AND CompSize <> UncSize
    Self.Errors.SetError('WritePrecompressedToZip: data to store is not the original file, Entry=' & CLIP(ZipEntryName), CZ_ZIP_ERR_INVALID_PARAMETER)
    RETURN CZ_ZIP_ERR_INVALID_PARAMETER
  END

  ! Normalize entry name (forward slashes only) using StringUtils
  ! First normalize to backslashes
  ZipEntryName = SELF.StringUtils.NormalizePath(ZipEntryName)
  
  ! Then convert all backslashes to forward slashes for ZIP format
  SELF.StringUtils.Start()
  SELF.StringUtils.SetValue(ZipEntryName)
  SELF.StringUtils.ReplaceAll('\', '/')
  ZipEntryName = SELF.StringUtils.GetValue()

  ! Decide method: 0 = STORE, 8 = DEFLATED. Even an empty file has some deflate data, so
  ! without any data, for example for a folder, the entry must be a stored one
  IF UseStoreMethod OR (CompSize = 0 AND UncSize = 0)
    MethodToUse = 0
  ELSE
    MethodToUse = CZ_Z_DEFLATED
  END

  ! Test for a non-empty password explicitly. CHOOSE can treat its first
  ! argument as an arithmetic expression, so passing the raw string is
  ! ambiguous; 'Password <> ''' yields a clean logical result. No CLIP needed -
  ! comparing a string to '' already ignores trailing blanks.
  HasPassword = CHOOSE(Self.Options.Password <> '', TRUE, FALSE)
  ! Folders and empty files have no data to encrypt
  IF UncSize = 0 THEN HasPassword = FALSE.

  !===============================================================
  ! Open file in ZIP - with or without password. The last parameter
  ! tells the DLL not to compress the data again
  !===============================================================
  ! Acquire mutex for ZIP file operations
  IF NOT ZipMutex &= NULL
    ZipMutex.Wait()
  END
  
  ! CompressionLevel is set by ProcessFilesThread for each file
  IF HasPassword
    Result = SELF.ZipApi.zipOpenNewEntry(ZipHandle, ZipEntryName, zipfi, MethodToUse, SELF.CompressionLevel, Self.Options.Password, CRC, 0, 1)
  ELSE
    Result = SELF.ZipApi.zipOpenNewEntry(ZipHandle, ZipEntryName, zipfi, MethodToUse, SELF.CompressionLevel, CNull, 0, 0, 1)    ! No password
  END

  IF Result <> CZ_ZIP_OK
    Self.Errors.SetError('WritePrecompressedToZip: open failed, Entry=' & CLIP(ZipEntryName), Result)
    IF NOT ZipMutex &= NULL
      ZipMutex.Release()
    END
    RETURN CZ_ZIP_ERR_ADD_FILE
  END

  !===============================================================
  ! Write file data from the buffer that was already read
  !===============================================================
  ! Use the buffer that was already read and passed to this method
  ! instead of reading the file again
  
  Result = SELF.ZipApi.zipWriteInFileInZip(ZipHandle, pCompBuf, CompSize)
  IF Result <> CZ_ZIP_OK
    Self.Errors.SetError('WritePrecompressedToZip: zipWriteInFileInZip failed, Entry=' & CLIP(ZipEntryName) & ' Size=' & CompSize, Result)
    SELF.ZipApi.zipCloseFileInZipRaw(ZipHandle, UncSize, Crc)
    IF NOT ZipMutex &= NULL
      ZipMutex.Release()
    END
    RETURN CZ_ZIP_ERR_FILE_WRITE
  END

  !===============================================================
  ! Close file in ZIP, with the size and CRC of the original file
  !===============================================================
  Result = SELF.ZipApi.zipCloseFileInZipRaw(ZipHandle, UncSize, Crc)
  IF Result <> CZ_ZIP_OK
    Self.Errors.SetError('WritePrecompressedToZip: close failed, Result=' & Result & ' Entry=' & CLIP(ZipEntryName), Result)
    IF NOT ZipMutex &= NULL
      ZipMutex.Release()
    END
    RETURN CZ_ZIP_ERR_FILE_CLOSE
  END

  ! Release mutex
  IF NOT ZipMutex &= NULL
    ZipMutex.Release()
  END

  RETURN 0

  
!--------------------------------------------------------------------
! CompressFileToBuffer - Reads a file and compresses it to the internal buffer using raw deflate
!
! Parameters:
!   FileName - Name of the file to compress
!   OutUncSize - Output parameter for uncompressed size
!   OutCrc - Output parameter for CRC32 checksum
!   OutCompSize - Output parameter for compressed size
!
! Returns:
!   0 on success, error code on failure
!--------------------------------------------------------------------
ZipWriterClass.CompressFileToBuffer    PROCEDURE(*CSTRING FileName, *ULONG OutUncSize, *ULONG OutCrc, *ULONG OutCompSize)
FileHandle                          LONG,AUTO
zs                                  LIKE(z_stream_s_type)
Result                              LONG,AUTO
ReadBuf                             STRING(1048576),AUTO     ! 1MB read buffer
BytesRead                           ULONG,AUTO
FlushMode                           LONG,AUTO
ZlibVersion                         CSTRING(CZ_ZLIB_VERSION)
NewBuf                              &STRING   ! temporary pointer for resized buffer
NewCap                              ULONG     ! new capacity

  CODE

  ! Init outputs
  OutUncSize = 0
  OutCrc     = 0
  OutCompSize = 0

  ! Ensure compression buffer exists
  IF Self.ZipCompBuf &= NULL OR Self.ZipCompCap = 0
    Self.ZipCompBuf &= NEW STRING(1048576)  ! 1MB starting capacity
    Self.ZipCompCap = 1048576
    IF Self.ZipCompBuf &= NULL
      Self.Errors.SetError('CompressFileToBuffer: Initial buffer allocation failed (1MB) for ' & CLIP(FileName), CZ_ZIP_ERR_ALLOC)
      RETURN CZ_ZIP_ERR_ALLOC
    END
  END

  ! Open file
  FileHandle = SELF.ZipApi.CreateFile(FileName, CZ_GENERIC_READ, CZ_FILE_SHARE_READ,,CZ_OPEN_EXISTING, 0, CZ_NULL)
  IF FileHandle = CZ_INVALID_HANDLE_VALUE
    Self.Errors.SetError('CompressFileToBuffer: CreateFile failed for ' & CLIP(FileName), CZ_ZIP_ERR_FILE_OPEN)
    RETURN CZ_ZIP_ERR_FILE_OPEN
  END

  ! Init zlib deflate (raw mode)
  ! Use default compression level (adaptive compression is handled in ProcessFilesThread)
  CLEAR(zs)
  Result = SELF.ZipApi.deflateInit2_(zs, CZ_Z_DEFAULT_LEVEL, CZ_Z_DEFLATED, -CZ_Z_WINDOW_BITS, CZ_Z_MEM_LEVEL, CZ_Z_DEFAULT_STRATEGY, ZlibVersion, SIZE(zs))
  IF Result <> CZ_Z_OK
    Self.Errors.SetError('CompressFileToBuffer: deflateInit2_ failed', Result)
    SELF.ZipApi.CloseFile(FileHandle)
    RETURN Result
  END

  LOOP
    ! Read from file
    IF SELF.ZipApi.ReadFile(FileHandle, ReadBuf, SIZE(ReadBuf), BytesRead, CZ_NULL) = 0
      Self.Errors.SetError('CompressFileToBuffer: ReadFile failed file=' & CLIP(FileName) , CZ_ZIP_ERR_FILE_READ)
      SELF.ZipApi.deflateEnd(zs)
      SELF.ZipApi.CloseFile(FileHandle)
      RETURN CZ_ZIP_ERR_FILE_READ
    END

    IF BytesRead = 0
      FlushMode = CZ_Z_FINISH
    ELSE
      OutUncSize += BytesRead
      OutCrc = SELF.ZipApi.crc32(OutCrc, ReadBuf, BytesRead)
      FlushMode = CZ_Z_NO_FLUSH
    END

    zs.next_in  = ADDRESS(ReadBuf)
    zs.avail_in = BytesRead

    LOOP
      IF OutCompSize + 65536 > Self.ZipCompCap
        NewCap = Self.ZipCompCap * 2
        NewBuf &= NEW STRING(NewCap)
        IF NewBuf &= NULL
          Self.Errors.SetError('CompressFileToBuffer: Buffer resize failed, Requested=' & NewCap & ' File=' & CLIP(FileName), CZ_ZIP_ERR_ALLOC)
          SELF.ZipApi.deflateEnd(zs)
          SELF.ZipApi.CloseFile(FileHandle)
          RETURN CZ_ZIP_ERR_ALLOC
        END

        ! Copy existing compressed data to the new buffer
        Self.ZipApi.MemCpy(NewBuf, Self.ZipCompBuf, OutCompSize)

        ! Free old buffer and re-point
        DISPOSE(Self.ZipCompBuf)
        Self.ZipCompBuf &= NewBuf
        Self.ZipCompCap  = NewCap

        SELF.Trace('CompressFileToBuffer: Buffer resized to ' & NewCap & ' bytes for ' & CLIP(FileName))
      END

      zs.next_out  = ADDRESS(Self.ZipCompBuf) + OutCompSize
      zs.avail_out = Self.ZipCompCap - OutCompSize

      Result = SELF.ZipApi.deflate(ADDRESS(zs), FlushMode)
      OutCompSize += (Self.ZipCompCap - OutCompSize) - zs.avail_out

      IF Result < 0
        Self.Errors.SetError('CompressFileToBuffer: deflate failed File = ' & CLIP(FileName),  Result)
        SELF.ZipApi.deflateEnd(zs)
        SELF.ZipApi.CloseFile(FileHandle)
        RETURN Result
      END

      IF zs.avail_out > 0 AND zs.avail_in = 0
        BREAK
      END
    END

    IF BytesRead = 0
      BREAK
    END
  END

  SELF.ZipApi.deflateEnd(zs)
  SELF.ZipApi.CloseFile(FileHandle)
  RETURN 0

ZipWriterClass.ReadFileToBuffer PROCEDURE(STRING FileName, *STRING BufRef, ULONG MaxSize, *ULONG OutSize, *ULONG OutCrc)
FileHandle  LONG
BytesRead   ULONG,AUTO
czFileName  CSTRING(FILE:MaxFilePath+1)
crc         ULONG
pos         ULONG
  CODE
  OutSize = 0
  OutCrc  = 0
  crc     = 0
  czFileName = FileName

  FileHandle = SELF.ZipApi.CreateFile(czFileName, CZ_GENERIC_READ, CZ_FILE_SHARE_READ,,CZ_OPEN_EXISTING, 0, CZ_NULL)
  IF FileHandle = CZ_INVALID_HANDLE_VALUE
    Self.Errors.SetError('ReadFileToBuffer: Invalid Handle on CreateFile', CZ_ZIP_ERR_FILE_OPEN)
    RETURN CZ_ZIP_ERR_FILE_OPEN
  END

  pos = 1
  LOOP
    IF SELF.ZipApi.ReadFile(FileHandle, BufRef[pos], MaxSize - OutSize, BytesRead, CZ_NULL) = 0
      SELF.ZipApi.CloseFile(FileHandle)
      Self.Errors.SetError('ReadFileToBuffer: ReadFile Failed', CZ_ZIP_ERR_FILE_READ)
      RETURN CZ_ZIP_ERR_FILE_READ
    END
    IF BytesRead = 0
      BREAK
    END

    crc     = SELF.ZipApi.crc32(crc, BufRef[pos], BytesRead)
    OutSize += BytesRead
    pos     += BytesRead
    IF OutSize >= MaxSize
      BREAK
    END
  END

  SELF.ZipApi.CloseFile(FileHandle)

  OutCrc  = crc
  Self.Errors.SetError('', CZ_Z_OK)
  RETURN 0


ZipWriterClass.DumpHex  PROCEDURE(LONG pBuffer, LONG pLen)
HexStr      STRING(48)
ByteVal     BYTE,AUTO
HiNibble    BYTE,AUTO
LoNibble    BYTE,AUTO
i           LONG,AUTO
  CODE
  HexStr = ''
  LOOP i = 0 TO CHOOSE(pLen > 16, 15, pLen - 1)
    PEEK(pBuffer + i, ByteVal)  ! read 1 byte
    HiNibble = BAND(BSHIFT(ByteVal, -4), 0Fh)
    LoNibble = BAND(ByteVal, 0Fh)
    HexStr   = CLIP(HexStr) & CHOOSE(HiNibble < 10, CHR(48 + HiNibble), CHR(55 + HiNibble))
    HexStr   = CLIP(HexStr) & CHOOSE(LoNibble < 10, CHR(48 + LoNibble), CHR(55 + LoNibble))
    IF i < pLen - 1
      HexStr = CLIP(HexStr) & ' '
    END
  END
  RETURN HexStr



ZipWriterClass.Trace   PROCEDURE(STRING pmsg)
cmsg                CSTRING(LEN(CLIP(pmsg)) + 1)
  CODE
  ! Only log if debug mode is on
  COMPILE('TraceOn',CZ_TRACEON=1)
  CMsg = pmsg
  SELF.ZipApi.ODS(CMsg)
  !TraceOn
