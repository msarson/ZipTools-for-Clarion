!*************************************************************************
! Zip Format Structures
!*************************************************************************
tm_zip_s   GROUP,TYPE
tm_sec      LONG    ! int (32-bit signed)
tm_min      LONG
tm_hour     LONG
tm_mday     LONG
tm_mon      LONG
tm_year     LONG
           END

zip_fileinfo_s GROUP,TYPE
tmz_date       LIKE(tm_zip_s)
dosDate        ULONG
internal_fa    ULONG
external_fa    ULONG
              END




! z_stream structure for zlib compression
z_stream_s_type  GROUP,TYPE
next_in           LONG        ! Pointer to next input byte
avail_in          ULONG       ! Number of bytes available at next_in
total_in          ULONG       ! Total number of input bytes read so far

next_out          LONG        ! Pointer to next output byte
avail_out         ULONG       ! Remaining free space at next_out
total_out         ULONG       ! Total number of bytes output so far

msg               LONG        ! Last error message
state             LONG        ! Internal state
zalloc            LONG        ! Allocation function
zfree             LONG        ! Free function
opaque            LONG        ! Private data object
data_type         LONG        ! Best guess about the data type
adler             ULONG       ! Adler-32 checksum
reserved          ULONG       ! Reserved for future use
               END

!*************************************************************************
! Data Structures
!*************************************************************************
! Size of a field with a file name or path. Clarion 12 with USTRING has room for a UTF-8
! name of the longest path there: ZipToolsWClass needs that. ZipToolsClass has the same limits in both.
! Variables have FILE:MaxFilePath * (1 + 2 * Utf8Names) instead, so Utf8Names must be exactly 0 or 1
  OMIT('**u**',_USTRING_)
CZ_NAME_SIZE         EQUATE(FILE:MaxFilePath + 1)
  **u**
  COMPILE('**u**',_USTRING_)
CZ_NAME_SIZE         EQUATE(FILE:MaxFilePath * 3 + 1)
  **u**

ZipQueueType         QUEUE,TYPE
ZipFileName             CSTRING(CZ_NAME_SIZE)          ! Full path to the file
version                 ULONG                          ! Version
version_needed          ULONG                          ! Version needed to extract
flag                    ULONG                          ! General purpose bit flag
compression_method      ULONG                          ! Compression method
crc                     STRING(8)                      ! CRC-32 checksum, 8 hex digits
compressed_size         ULONG                          ! Compressed size
uncompressed_size       ULONG                          ! Uncompressed size
ZipFileDate             LONG                           ! File date
ZipFileTime             LONG                           ! File time
IsFolder               BYTE                           ! 1 = folder, anything else = file
BaseFolder              CSTRING(CZ_NAME_SIZE)          ! Path to strip from ZipFileName; blank, or the file is not in it = use ZipToolsClass.BaseFolder
                    END

! Where the directory of a ZIP is. Positions count from 0 at the start of the file
ZipEndType      GROUP,TYPE
DirPos        REAL       ! Start of the directory
DirSize       REAL
Entries       REAL       ! Number of entries in the directory
InFront       REAL       ! Bytes in front of the ZIP, such as a program that extracts it
Zip64Pos      REAL       ! Zip64 end record, or -1 if there is none
EndPos        REAL       ! End record
EndSize       LONG       ! Its size, with the comment
                END

ZipOptionsType  GROUP,TYPE
ZipName       CSTRING(CZ_NAME_SIZE)
Threads       LONG       ! 1 to 8; 0 means 1
Password      CSTRING(256)
Overwrite     BYTE       ! 0=Ask to Overwrite, 1=Fail if exists, 2=Overwrite silently, 3=Append
ShowProgress  BYTE       ! TRUE = show progress window, FALSE = run silent
Comment       CSTRING(512)
Encryption    BYTE       ! With a password: 0=ZipCrypto, 1=AES-256. See the CZ_ZIP_ENCRYPT equates
             END

UnzipOptionsType GROUP,TYPE
ZipName        CSTRING(CZ_NAME_SIZE)        ! input zip
OutputFolder   CSTRING(CZ_NAME_SIZE)        ! destination folder
Threads        LONG                         ! Not used: extraction uses one thread
Password       CSTRING(256)                 ! optional, blank = no password
Overwrite      BYTE                         ! 0=Ask, 1=Fail if exists, 2=Overwrite silently
ShowProgress   BYTE                         ! TRUE=show progress window, FALSE=quiet
              END

! The same for ZipToolsWClass, with names in Unicode. Only in Clarion 12 with USTRING
  COMPILE('**u**',_USTRING_)
ZipQueueWType        QUEUE,TYPE
ZipFileName             USTRING(FILE:MaxFilePath + 1)  ! Full path to the file
version                 ULONG                          ! Version
version_needed          ULONG                          ! Version needed to extract
flag                    ULONG                          ! General purpose bit flag
compression_method      ULONG                          ! Compression method
crc                     STRING(8)                      ! CRC-32 checksum, 8 hex digits
compressed_size         ULONG                          ! Compressed size
uncompressed_size       ULONG                          ! Uncompressed size
ZipFileDate             LONG                           ! File date
ZipFileTime             LONG                           ! File time
IsFolder                BYTE                           ! 1 = folder, anything else = file
BaseFolder              USTRING(FILE:MaxFilePath + 1)  ! Path to strip from ZipFileName; blank, or the file is not in it = use ZipToolsWClass.BaseFolderW
                    END

ZipOptionsWType GROUP,TYPE
ZipName       USTRING(FILE:MaxFilePath+1)
Threads       LONG       ! 1 to 8; 0 means 1
Password      CSTRING(256)
Overwrite     BYTE       ! 0=Ask to Overwrite, 1=Fail if exists, 2=Overwrite silently, 3=Append
ShowProgress  BYTE       ! TRUE = show progress window, FALSE = run silent
Comment       CSTRING(512)
Encryption    BYTE       ! With a password: 0=ZipCrypto, 1=AES-256. See the CZ_ZIP_ENCRYPT equates
             END

UnzipOptionsWType GROUP,TYPE
ZipName        USTRING(FILE:MaxFilePath+1)  ! input zip
OutputFolder   USTRING(FILE:MaxFilePath+1)  ! destination folder
Threads        LONG                         ! Not used: extraction uses one thread
Password       CSTRING(256)                 ! optional, blank = no password
Overwrite      BYTE                         ! 0=Ask, 1=Fail if exists, 2=Overwrite silently
ShowProgress   BYTE                         ! TRUE=show progress window, FALSE=quiet
              END
  **u**

UnzipFileInfoType GROUP,TYPE
version             ULONG
version_needed      ULONG
flag                ULONG
compression_method  ULONG
dosDate             ULONG
crc                 ULONG
compressed_size     ULONG
uncompressed_size   ULONG
size_filename       ULONG
size_file_extra     ULONG
size_file_comment   ULONG
disk_num_start      ULONG
internal_fa         ULONG
external_fa         ULONG
tmu_date            ULONG,DIM(6)   ! [0]=sec, [1]=min, [2]=hour, [3]=day, [4]=month, [5]=year
                END
