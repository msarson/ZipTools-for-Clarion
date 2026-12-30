!*************************************************************************
! Standard zLib Error Codes
!*************************************************************************
CZ_ZIP_OK             EQUATE(0)       ! No error
CZ_ZIP_EOF            EQUATE(0)       ! End of file
CZ_ZIP_ERRNO          EQUATE(-1)      ! Error number from operating system
CZ_ZIP_PARAMERROR     EQUATE(-102)    ! Parameter error
CZ_ZIP_BADZIPFILE     EQUATE(-103)    ! Bad zip file
CZ_ZIP_INTERNALERROR  EQUATE(-104)    ! Internal error

!*************************************************************************
! Append Status Modes
!*************************************************************************
CZ_ZIP_APPEND_STATUS_CREATE        EQUATE(0)  ! Create a new zip file
CZ_ZIP_APPEND_STATUS_CREATEAFTER   EQUATE(1)  ! Add to existing zip file
CZ_ZIP_APPEND_STATUS_ADDINZIP      EQUATE(2)  ! Add to existing zip entry

!*************************************************************************
! Compression Levels
!*************************************************************************
CZ_Z_NO_COMPRESSION     EQUATE(0)   ! No compression
CZ_Z_BEST_SPEED         EQUATE(1)   ! Best speed
CZ_Z_DEFAULT_LEVEL      EQUATE(6)   ! Default compression level
CZ_Z_BEST_COMPRESSION   EQUATE(9)   ! Best compression

!*************************************************************************
! Compression Methods
!*************************************************************************
CZ_Z_DEFLATED   EQUATE(8)   ! Deflate compression method
CZ_Z_STORE      EQUATE(0)   ! Store files without compression

!*************************************************************************
! Flush Modes
!*************************************************************************
CZ_Z_NO_FLUSH    EQUATE(0)   ! No flush
CZ_Z_SYNC_FLUSH  EQUATE(2)   ! Sync flush
CZ_Z_FULL_FLUSH  EQUATE(3)   ! Full flush
CZ_Z_FINISH      EQUATE(4)   ! Finish flush
CZ_Z_BLOCK       EQUATE(5)   ! Block flush

!*************************************************************************
! Return Codes
!*************************************************************************
CZ_Z_OK             EQUATE(0)    ! Success
CZ_Z_STREAM_END     EQUATE(1)    ! End of stream
CZ_Z_NEED_DICT      EQUATE(2)    ! Dictionary needed
CZ_Z_ERRNO          EQUATE(-1)   ! System error
CZ_Z_STREAM_ERROR   EQUATE(-2)   ! Stream error
CZ_Z_DATA_ERROR     EQUATE(-3)   ! Data error
CZ_Z_MEM_ERROR      EQUATE(-4)   ! Memory error
CZ_Z_BUF_ERROR      EQUATE(-5)   ! Buffer error
CZ_Z_VERSION_ERROR  EQUATE(-6)   ! Version error
CZ_ZIP_ERR_ALLOC    EQUATE(-7)

!*************************************************************************
! Compression Strategies
!*************************************************************************
CZ_Z_FILTERED          EQUATE(1)   ! Filtered
CZ_Z_HUFFMAN_ONLY      EQUATE(2)   ! Huffman only
CZ_Z_RLE               EQUATE(3)   ! RLE
CZ_Z_DEFAULT_STRATEGY  EQUATE(0)   ! Default strategy

!*************************************************************************
! Deflate settings: the same for data compressed by the DLL and by ZipWriterClass
!*************************************************************************
CZ_Z_WINDOW_BITS  EQUATE(15)        ! 32 KB window. deflateInit2_ needs it negative for data in a ZIP
CZ_Z_MEM_LEVEL    EQUATE(8)         ! zlib default
CZ_ZLIB_VERSION   EQUATE('1.2.11')  ! For deflateInit2_: zlib only compares the first character

!*************************************************************************
! Data Types
!*************************************************************************
CZ_Z_BINARY   EQUATE(0)   ! Binary data
CZ_Z_ASCII    EQUATE(1)   ! ASCII data
CZ_Z_UNKNOWN  EQUATE(2)   ! Unknown data type

!*************************************************************************
! Windows API Equates
!*************************************************************************
CZ_INVALID_HANDLE_VALUE     EQUATE(-1)
CZ_GENERIC_READ             EQUATE(80000000h)   ! 0x80000000
CZ_GENERIC_WRITE            EQUATE(40000000h)   ! 0x40000000
CZ_DELETE_ACCESS            EQUATE(10000h)      ! Access right: delete, rename or replace the file
CZ_FILE_SHARE_READ          EQUATE(1h)          ! 0x00000001
CZ_CREATE_ALWAYS            EQUATE(2h)          ! Always create new, overwrite existing
CZ_OPEN_EXISTING            EQUATE(3h)          ! Open only if file exists
CZ_FILE_ATTRIBUTE_NORMAL     EQUATE(80h)        ! 0x00000080
CZ_FILE_ATTRIBUTE_DIRECTORY  EQUATE(10h)        ! 0x00000010
CZ_FILE_ATTRIBUTE_REPARSE_POINT EQUATE(400h)    ! Symbolic link, for example
CZ_FILE_READ_ATTRIBUTES      EQUATE(80h)        ! Access right: read dates and attributes only
CZ_FILE_SHARE_READ_WRITE     EQUATE(3h)         ! Share for reading and writing, not for deleting
CZ_FILE_SHARE_ALL            EQUATE(7h)         ! Share for reading, writing and deleting
CZ_FILE_FLAG_BACKUP_SEMANTICS EQUATE(2000000h)  ! Needed to open a folder
UZ_MOVEFILE_REPLACE          EQUATE(1)          ! MoveFileEx: replace an existing file

!*************************************************************************
! Limits used when files are added
!*************************************************************************
CZ_ZIP_PIECE_SIZE   EQUATE(4194304)     ! Bytes read at a time: the buffer of each worker
CZ_ZIP_READ_STEP    EQUATE(1048576)     ! Bytes read, and compressed or written, before looking whether the
CZ_ZIP_WORK_STEP    EQUATE(262144)      ! operation is cancelled. They do not change the result
CZ_ZIP64_FROM       EQUATE(4000000000)  ! File size from which an entry is written as Zip64

!*************************************************************************
! ZipFileManager Error Codes
!*************************************************************************
CZ_ZIP_ERR_CREATE        EQUATE(-1001)  ! Failed to create ZIP
CZ_ZIP_ERR_FILE_EXISTS   EQUATE(-1002)  ! File already exists
CZ_ZIP_ERR_ADD_FILE      EQUATE(-1003)  ! Failed while adding file to ZIP
CZ_ZIP_ERR_FILE_OPEN     EQUATE(-1004)  ! Failed to open file
CZ_ZIP_ERR_FILE_CLOSE    EQUATE(-1005)  ! Failed to close file
CZ_ZIP_ERR_FILE_READ     EQUATE(-1006)  ! Failed to read file
CZ_ZIP_ERR_FILE_WRITE    EQUATE(-1007)  ! Failed to write file
CZ_ZIP_ERR_DUPLICATE     EQUATE(-1008)  ! Another file in the same call has the same name in the ZIP
CZ_ZIP_ERR_FILE_TOO_LARGE EQUATE(-1009) ! File of about 4 GB or more, and zlibwapi.dll is too old for it
CZ_ZIP_ERR_INCOMPLETE    EQUATE(-1010)  ! Failed halfway a file: its entry in the ZIP is not complete

!*************************************************************************
! Extended Clarion-zLib Error Codes
!*************************************************************************
CZ_ZIP_ERR_FILE_OPEN2          EQUATE(-201)   ! Error opening file
CZ_ZIP_ERR_FILE_READ2          EQUATE(-202)   ! Error reading file
CZ_ZIP_ERR_FILE_WRITE2         EQUATE(-203)   ! Error writing file
CZ_ZIP_ERR_FILE_CLOSE2         EQUATE(-204)   ! Error closing file
CZ_ZIP_ERR_MEMORY              EQUATE(-205)   ! Memory allocation error
CZ_ZIP_ERR_EXTRACT             EQUATE(-206)   ! Error during extraction
CZ_ZIP_ERR_CREATE2             EQUATE(-207)   ! Error creating zip
CZ_ZIP_ERR_ADD_FILE2           EQUATE(-208)   ! Error adding file to zip
CZ_ZIP_ERR_INVALID_PARAMETER   EQUATE(-209)   ! Invalid parameter
CZ_ZIP_ERR_FILE_EXISTS2        EQUATE(-210)   ! File exists and user chose not to overwrite
CZ_ZIP_ERR_INTERNAL            EQUATE(-211)   ! Internal error in compression process
CZ_ZIP_ERR_TOO_LARGE           EQUATE(-212)   ! Size does not fit in the return value
CZ_ZIP_ERR_DLL                 EQUATE(-213)   ! zlibwapi.dll cannot be used, or a function is in neither zlib DLL. With ZipToolsWClass also: no ucrtbase.dll in Windows
CZ_ZIP_ERR_NAME                EQUATE(-214)   ! File name cannot be converted between code pages, or is too long
CZ_ZIP_ERR_CANCELLED           EQUATE(-215)   ! Stopped by the Cancel button, Esc or ZipToolsClass.Cancel
CZ_ZIP_ERR_NOT_FOUND           EQUATE(-216)   ! A file or pattern given to ExtractFiles is not in the ZIP
CZ_ZIP_ERR_PASSWORD            EQUATE(-217)   ! Wrong password for a file with AES encryption

!*************************************************************************
! Thread Notification Codes
! No longer sent or used: CreateZipFile reads the results from its workers.
! Kept so that existing code still compiles.
!*************************************************************************
CZ_ZIP_NOTIFY:ThreadComplete    EQUATE(1001)  ! Thread has completed processing
CZ_ZIP_NOTIFY:ThreadProgress    EQUATE(1002)  ! Thread has processed a file
CZ_ZIP_NOTIFY:ThreadError       EQUATE(1003)  ! Thread has encountered an error
CZ_ZIP_NOTIFY:ThreadInitFailed  EQUATE(4)     ! Thread failed to initialize properly

!*************************************************************************
! Legacy Error Codes (Backward Compatibility)
!*************************************************************************
CZ_InputFileError     EQUATE(1001)
CZ_OutputFileError    EQUATE(1002)
CZ_OutOfMemoryError   EQUATE(1003)

!*************************************************************************
! Compression Levels
!*************************************************************************
CZ_Z_COMPRESSION_NONE        EQUATE(0)   ! No compression (STORE)
CZ_Z_COMPRESSION_SPEED       EQUATE(1)   ! Best speed
CZ_Z_COMPRESSION_DEFAULT     EQUATE(6)   ! Balanced default (zlib default)
CZ_Z_COMPRESSION_BEST        EQUATE(9)   ! Best compression ratio

!*************************************************************************
! Overwrite handling options
!*************************************************************************
CZ_ZIP_OVERWRITE_ASK        EQUATE(0)  ! Ask user before overwriting
CZ_ZIP_OVERWRITE_FAIL       EQUATE(1)  ! Fail if file exists
CZ_ZIP_OVERWRITE_SILENT     EQUATE(2)  ! Overwrite silently
CZ_ZIP_OVERWRITE_APPEND     EQUATE(3)  ! Append to existing zip (created if it does not exist)

!====================================
! Unzip Overwrite behaviour
!====================================
UZ_OVERWRITE_ASK         EQUATE(0)  ! Prompt user if file exists
UZ_OVERWRITE_FAIL        EQUATE(1)  ! Keep existing files, extract the rest, return -1002
UZ_OVERWRITE_SILENT      EQUATE(2)  ! Overwrite existing files without asking

!====================================
! ZipOptionsType.Encryption: used when there is a password. For extraction nothing
! has to be set: each entry says how it is encrypted
!====================================
CZ_ZIP_ENCRYPT_ZIPCRYPTO EQUATE(0)      ! The old ZIP encryption: every ZIP program can read it, but it is weak
CZ_ZIP_ENCRYPT_AES256    EQUATE(1)      ! AES-256: strong, but not every ZIP program can read it

!====================================
! Entries with AES (the AE-1 and AE-2 format)
!====================================
CZ_AES_METHOD            EQUATE(99)     ! Compression method in the headers; the real one is in the extra field
CZ_AES_FIELD             EQUATE(9901h)  ! Number of that extra field
CZ_AES_VERIFIER_SIZE     EQUATE(2)      ! Bytes after the salt that tell if the password can be right
CZ_AES_CODE_SIZE         EQUATE(10)     ! Bytes after the data that tell if it was changed

CZ_END_OF_LIST  EQUATE(-100)

!====================================
! Code pages of entry names
!====================================
CZ_CP_ACP                EQUATE(0)      ! Windows code page of this PC
CZ_CP_OEM                EQUATE(1)      ! OEM code page of this PC
CZ_CP_UTF8               EQUATE(65001)
CZ_ZIP_FLAG_UTF8         EQUATE(800h)   ! General purpose bit 11: name and comment are UTF-8

CZ_NULL       EQUATE(0)
CZ_TRACEON    EQUATE(0)  ! Set to 1 to send trace messages to OutputDebugString
