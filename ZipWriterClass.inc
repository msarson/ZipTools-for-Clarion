!=============================================================
! ZipWriterClass - Class for ZIP writing and compression operations
!
! This class handles all ZIP writing and compression operations,
! providing a clean separation of concerns from reading operations.
! It implements efficient compression algorithms with adaptive
! compression levels based on file types.
!
! Last revision: 23-9-2025
!=============================================================
    INCLUDE('ZipEquates.inc'),ONCE
    INCLUDE('ZipAPIWrapper.inc'),ONCE
    INCLUDE('ZipTypes.inc'),ONCE
    INCLUDE('ZipErrorClass.inc'),ONCE
    INCLUDE('ZipStringUtilsClass.inc'),ONCE

!*************************************************************************
! ZipWriterClass - Class for ZIP writing and compression operations
!*************************************************************************
ZipWriterClass   CLASS,TYPE,THREAD,MODULE('ZipWriterClass.clw'),LINK('ZipWriterClass.clw',_ZIPLinkMode_),DLL(_ZIPDllMode_)
ZipApi           &ZipAPIWrapper  ! Reference to the ZIP API wrapper
Errors           &ZipErrorClass  ! Reference to the error handling class
StringUtils      &ZipStringUtilsClass  ! Reference to the string utilities class
ZipCompBuf       &STRING         ! Result of CompressFileToBuffer, which allocates it and makes it larger when needed
ZipCompCap       ULONG           ! Capacity of ZipCompBuf
PieceCompBuf     &STRING,PRIVATE ! Compressed data of AddFileToZip, allocated when it is first needed
Options          LIKE(ZipOptionsType)
CompressionLevel LONG            ! Deflate level (1-9) for the next entry; not used when the entry is stored
CancelFlag       &LONG           ! AddFileToZip stops when this is not 0. NULL if it cannot be cancelled
EntryCut         BYTE            ! Set by AddFileToZip if it stopped halfway an entry, which is then in the ZIP
WriteFailed      BYTE            ! Set by AddFileToZip if the ZIP could not be written, for example because the disk is full

! Constructor and Destructor
Construct        PROCEDURE()
Destruct         PROCEDURE()

! Core compression and writing methods
! Core file operations
CompressFileToBuffer    PROCEDURE(*CSTRING FileName, *ULONG OutUncSize, *ULONG OutCrc, *ULONG OutCompSize),LONG,VIRTUAL
ReadFileToBuffer        PROCEDURE(STRING FileName, *STRING BufRef, ULONG MaxSize, *ULONG OutSize, *ULONG OutCrc),LONG,VIRTUAL

! ZIP entry operations
AddFileToZip            PROCEDURE(LONG ZipHandle, *CSTRING ZipEntryName, *zip_fileinfo_s zipfi, LONG hFile, REAL FileSize, *STRING ReadBuf, *IMutex ZipMutex, BYTE UseStoreMethod),LONG,VIRTUAL
ReadPiece               PROCEDURE(LONG hFile, *STRING ReadBuf, REAL Wanted, *ULONG BytesRead),LONG,PRIVATE
CompressPiece           PROCEDURE(*STRING ReadBuf, ULONG Size, *BYTE IsText),ULONG,PRIVATE
WritePiece              PROCEDURE(LONG ZipHandle, LONG pBuf, ULONG Size),LONG,PRIVATE
Stopping                PROCEDURE(),BYTE,PRIVATE
IsBlankPassword         PROCEDURE(),BYTE,PRIVATE

! Changing the directory at the end of a ZIP that is not open
FindDirectory           PROCEDURE(*CSTRING ZipPath),REAL
RemoveLastEntry         PROCEDURE(*CSTRING ZipPath, REAL FirstPos),BYTE
CheckDirectory          PROCEDURE(*CSTRING ZipPath),BYTE
RecordSize              PROCEDURE(*STRING Buf, LONG Pos),LONG,PRIVATE
ReadEnd                 PROCEDURE(LONG hFile, *ZipEndType ZipEnd),BYTE,PRIVATE
ReadAt                  PROCEDURE(LONG hFile, REAL Position, *STRING Buf),BYTE,PRIVATE
WriteAt                 PROCEDURE(LONG hFile, REAL Position, *STRING Buf, LONG Size),BYTE,PRIVATE
GetNumber               PROCEDURE(*STRING Buf, LONG Pos, LONG Bytes),REAL,PRIVATE
PutNumber               PROCEDURE(*STRING Buf, LONG Pos, LONG Bytes, REAL Value),PRIVATE
WritePrecompressedToZip PROCEDURE(LONG ZipHandle, *CSTRING ZipEntryName, zip_fileinfo_s zipfi, LONG pCompBuf, ULONG CompSize, ULONG UncSize, ULONG Crc, *IMutex ZipMutex, BYTE UseStoreMethod, <*CSTRING OriginalFilePath>),LONG,VIRTUAL

! Utility methods
DumpHex  PROCEDURE(LONG pBuffer, LONG pLen),STRING
! Debug and error handling
Trace            PROCEDURE(STRING Message)
                END