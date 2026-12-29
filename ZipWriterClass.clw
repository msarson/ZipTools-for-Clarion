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
!   the ZIP has no data of the file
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
  Result = SELF.ZipApi.zipOpenNewEntry(ZipHandle, ZipEntryName, EntryInfo, |
    CHOOSE(UseStoreMethod = TRUE, CZ_Z_STORE, CZ_Z_DEFLATED), SELF.CompressionLevel, Password, Crc, Zip64, CHOOSE(CompSize > 0, 1, 0))
  IF Result <> CZ_ZIP_OK
    SELF.Trace('AddFileToZip: open failed, Result=' & Result & ' Entry=' & ZipEntryName)
    IF Result = CZ_ZIP_ERR_DLL AND Zip64
      Result = CZ_ZIP_ERR_FILE_TOO_LARGE
    ELSIF Result <> CZ_ZIP_ERR_NAME
      Result = CZ_ZIP_ERR_ADD_FILE
    END
  ELSE
    Done = 0
    IF CompSize > 0
      Result = SELF.ZipApi.zipWriteInFileInZip(ZipHandle, ADDRESS(SELF.PieceCompBuf), CompSize)
    ELSE
      LOOP WHILE Done < FileSize
        Result = SELF.ZipApi.zipWriteInFileInZip(ZipHandle, BufAddress, BytesRead)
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
      Result = CZ_ZIP_ERR_INCOMPLETE
    END
    IF CompSize > 0
      ! The whole file was read at once, so BytesRead is still FileSize
      CloseResult = SELF.ZipApi.zipCloseFileInZipRaw(ZipHandle, BytesRead, Crc)
    ELSE
      CloseResult = SELF.ZipApi.zipCloseFileInZip(ZipHandle)
    END
    IF CloseResult <> CZ_ZIP_OK AND Result = 0
      Result = CZ_ZIP_ERR_INCOMPLETE
    END
  END
  IF NOT ZipMutex &= NULL THEN ZipMutex.Release().
  RETURN Result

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
!   because there is no memory: the caller can still let the DLL do it
!--------------------------------------------------------------------
ZipWriterClass.CompressPiece PROCEDURE(*STRING ReadBuf, ULONG Size, *BYTE IsText)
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
  zs.avail_in  = Size
  zs.next_out  = ADDRESS(SELF.PieceCompBuf)
  zs.avail_out = SIZE(SELF.PieceCompBuf)
  Result = SELF.ZipApi.deflate(ADDRESS(zs), CZ_Z_FINISH)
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
!   0 if everything was read, otherwise CZ_ZIP_ERR_FILE_READ: also when the
!   file ends too early
!--------------------------------------------------------------------
ZipWriterClass.ReadPiece PROCEDURE(LONG hFile, *STRING ReadBuf, REAL Wanted, *ULONG BytesRead)
Size          ULONG,AUTO
Got           ULONG,AUTO
  CODE
  BytesRead = 0
  Size = CHOOSE(Wanted > SIZE(ReadBuf), SIZE(ReadBuf), Wanted)
  LOOP WHILE BytesRead < Size
    Got = 0
    IF SELF.ZipApi.ReadFile(hFile, ReadBuf[BytesRead + 1], Size - BytesRead, Got, CZ_NULL) = 0 OR Got = 0
      RETURN CZ_ZIP_ERR_FILE_READ
    END
    BytesRead += Got
  END
  RETURN 0

!--------------------------------------------------------------------
! WritePrecompressedToZip - Writes precompressed data to a ZIP file
!
! Parameters:
!   ZipHandle - Handle to the ZIP file
!   ZipEntryName - Name of the entry in the ZIP file
!   zipfi - File info structure
!   pCompBuf - Buffer containing compressed data
!   CompSize - Size of compressed data
!   UncSize - Uncompressed size
!   Crc - CRC32 checksum
!   ZipMutex - Mutex for thread synchronization
!   UseStoreMethod - TRUE to store without compression, FALSE to use deflate
!
! Returns:
!   0 on success, error code on failure
!--------------------------------------------------------------------
ZipWriterClass.WritePrecompressedToZip PROCEDURE( |
  LONG ZipHandle, *CSTRING ZipEntryName, zip_fileinfo_s zipfi, |
  LONG pCompBuf, ULONG CompSize, ULONG UncSize, ULONG Crc, *IMutex ZipMutex, BYTE UseStoreMethod, <*CSTRING OriginalFilePath>)

Result        LONG,AUTO
CNull         CSTRING(2)
MethodToUse   LONG
HasPassword   BYTE
FileHandle    LONG
ReadBuf       STRING(1048576),AUTO   ! 1MB read buffer
BytesRead     ULONG,AUTO
PasswordPtr   LONG
TotalWritten  ULONG
  CODE
  ! Normalize entry name (forward slashes only) using StringUtils
  ! First normalize to backslashes
  ZipEntryName = SELF.StringUtils.NormalizePath(ZipEntryName)
  
  ! Then convert all backslashes to forward slashes for ZIP format
  SELF.StringUtils.Start()
  SELF.StringUtils.SetValue(ZipEntryName)
  SELF.StringUtils.ReplaceAll('\', '/')
  ZipEntryName = SELF.StringUtils.GetValue()

  ! Decide method: 0 = STORE, 8 = DEFLATED
  IF UseStoreMethod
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
  ! Original file path is no longer required since we're using the buffer directly
  !===============================================================

  !===============================================================
  ! Open file in ZIP - with or without password
  !===============================================================
  ! Acquire mutex for ZIP file operations
  IF NOT ZipMutex &= NULL
    ZipMutex.Wait()
  END
  
  ! CompressionLevel is set by ProcessFilesThread for each file
  IF HasPassword
    Result = SELF.ZipApi.zipOpenNewEntry(ZipHandle, ZipEntryName, zipfi, MethodToUse, SELF.CompressionLevel, Self.Options.Password, CRC, 0)
  ELSE
    Result = SELF.ZipApi.zipOpenNewEntry(ZipHandle, ZipEntryName, zipfi, MethodToUse, SELF.CompressionLevel, CNull, 0, 0)    ! No password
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
    SELF.ZipApi.zipCloseFileInZip(ZipHandle)
    IF NOT ZipMutex &= NULL
      ZipMutex.Release()
    END
    RETURN CZ_ZIP_ERR_FILE_WRITE
  END

  !===============================================================
  ! Close file in ZIP
  !===============================================================
  Result = SELF.ZipApi.zipCloseFileInZip(ZipHandle)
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
