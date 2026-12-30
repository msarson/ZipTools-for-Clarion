!---------------------------------------------------------
! ZipApiWrapper.clw
!
! Implementation of the ZipApiWrapper class for zlibwapi.dll
! Provides DLL bindings for ZIP operations
!
! Last revision: 15-9-2025
!---------------------------------------------------------
          MEMBER
  INCLUDE('CWSYNCHM.INC'),ONCE
          MAP            
            MODULE('zlibwapi dynamic')
!================================================================
! ZIP API (minizip-style functions from zlib)
!================================================================
              cz_zipOpen(CONST *CSTRING ZipFileName, LONG appendmode),LONG,PASCAL,RAW,DLL(_fp_)
              cz_zipOpen64(CONST *CSTRING ZipFileName, LONG appendmode),LONG,PASCAL,RAW,DLL(_fp_)
              cz_zipWriteInFileInZip(LONG zipHandle, LONG pBuf, ULONG len),LONG,PASCAL,RAW,DLL(_fp_)
              cz_zipCloseFileInZipRaw(LONG zipFile, LONG uncompressed_size, ULONG crc32),LONG,PASCAL,RAW,DLL(_fp_)
              cz_zipCloseFileInZipRaw64(LONG zipFile, ULONG uncompressed_size_low, ULONG uncompressed_size_high, ULONG crc32),LONG,PASCAL,RAW,DLL(_fp_)
              cz_zipCloseFileInZip(LONG zipFile),LONG,PROC,PASCAL,RAW,DLL(_fp_)
              cz_zipClose(LONG zipFile, LONG lpglobal_comment),LONG,PASCAL,RAW,PROC,DLL(_fp_)
              cz_zipOpenNewFileInZip(LONG zipFile, LONG lpfilename, LONG zipfi, LONG lpextrafield_local, ULONG size_extrafield_local, LONG lpextrafield_global, ULONG size_extrafield_global, LONG lpcomment, LONG method, LONG level),LONG,PROC,PASCAL,RAW,DLL(_fp_)
              cz_zipOpenNewFileInZip2(LONG zipFile, LONG lpfilename, LONG zipfi, LONG lpextrafield_local, ULONG size_extrafield_local, LONG lpextrafield_global, ULONG size_extrafield_global, LONG lpcomment, LONG method, LONG level, LONG raw, LONG windowBits, LONG memLevel, LONG strategy),LONG,PASCAL,RAW,DLL(_fp_)
              cz_zipOpenNewFileInZip3(LONG zipFile, LONG lpfilename, LONG zipfi, LONG lpextralield_local, LONG size_extrafield_local, LONG lpextrafield_global, LONG size_extrafield_global, LONG lpcomment, LONG method, LONG level, LONG raw, LONG windowBits, LONG memLevel, LONG strategy, LONG lppassword, ULONG crcForCrypting),LONG,PASCAL,RAW,DLL(_fp_)
              cz_zipOpenNewFileInZip4(LONG zipFile, LONG lpfilename, LONG zipfi, LONG lpextrafield_local, LONG size_extrafield_local, LONG lpextrafield_global, LONG size_extrafield_global, LONG lpcomment, LONG method, LONG level, LONG raw, LONG windowBits, LONG memLevel, LONG strategy, LONG lppassword, ULONG crcForCrypting, ULONG versionMadeBy, ULONG flagBase),LONG,PASCAL,RAW,DLL(_fp_)
              cz_zipOpenNewFileInZip4_64(LONG zipFile, LONG lpfilename, LONG zipfi, LONG lpextrafield_local, LONG size_extrafield_local, LONG lpextrafield_global, LONG size_extrafield_global, LONG lpcomment, LONG method, LONG level, LONG raw, LONG windowBits, LONG memLevel, LONG strategy, LONG lppassword, ULONG crcForCrypting, ULONG versionMadeBy, ULONG flagBase, LONG zip64),LONG,PASCAL,RAW,DLL(_fp_)

!================================================================
! UNZIP API
!================================================================
              cz_unzOpen(CONST *CSTRING ZipFileName),LONG,PASCAL,RAW,DLL(_fp_)
              cz_unzClose(LONG unzFile),LONG,PROC,PASCAL,RAW,DLL(_fp_)
              cz_unzGetGlobalInfo(LONG unzFile, LONG pglobal_info),LONG,PASCAL,RAW,DLL(_fp_)
              cz_unzGoToFirstFile(LONG unzFile),LONG,PASCAL,RAW,DLL(_fp_)
              cz_unzGoToNextFile(LONG unzFile),LONG,PASCAL,RAW,DLL(_fp_)
              cz_unzOpenCurrentFilePassword(LONG unzFile, LONG password),LONG,PROC,PASCAL,RAW,DLL(_fp_)
              cz_unzGetCurrentFileInfo(LONG unzFile, LONG pfile_info, LONG filename, ULONG filenameBufferSize, LONG extraField, ULONG extraFieldBufferSize, LONG comment, ULONG commentBufferSize),LONG,PASCAL,RAW,DLL(_fp_)
              cz_unzGetCurrentFileInfo64(LONG unzFile, LONG pfile_info, LONG filename, ULONG filenameBufferSize, LONG extraField, ULONG extraFieldBufferSize, LONG comment, ULONG commentBufferSize),LONG,PASCAL,RAW,DLL(_fp_)
              cz_unzOpenCurrentFile(LONG unzFile),LONG,PROC,PASCAL,RAW,DLL(_fp_)
              cz_unzReadCurrentFile(LONG unzFile, *STRING buf, ULONG len),LONG,PASCAL,RAW,DLL(_fp_)
              cz_unzCloseCurrentFile(LONG unzFile),LONG,PROC,PASCAL,RAW,DLL(_fp_)
              cz_unzGetLocalExtrafield(LONG unzFile, LONG buf, ULONG len),LONG,PASCAL,RAW,DLL(_fp_)
              cz_unzGetFilePos64(LONG unzFile, LONG file_pos),LONG,PASCAL,RAW,DLL(_fp_)

!================================================================
! ZLIB CORE COMPRESSION API
!================================================================
              cz_deflateInit2_(LONG strm, LONG level, LONG method, LONG windowBits, LONG memLevel, LONG strategy, *CSTRING version, LONG stream_size),LONG,PASCAL,RAW,DLL(_fp_)
              cz_deflate(LONG strm, LONG flush),LONG,PASCAL,RAW,DLL(_fp_)
              cz_deflateEnd(LONG strm),LONG,PROC,PASCAL,RAW,DLL(_fp_)
              cz_inflateInit2_(LONG strm, LONG windowBits, *CSTRING version, LONG stream_size),LONG,PASCAL,RAW,DLL(_fp_)
              cz_inflate(LONG strm, LONG flush),LONG,PASCAL,RAW,DLL(_fp_)
              cz_inflateEnd(LONG strm),LONG,PASCAL,RAW,DLL(_fp_)
              cz_crc32(ULONG crc, LONG buf, ULONG len),ULONG,PASCAL,RAW,DLL(_fp_)
              cz_NormalizeString(LONG NormForm, LONG lpSrcString, LONG cwSrcLength, LONG lpDstString, LONG cwDstLength),LONG,PASCAL,RAW,DLL(_fp_)
  COMPILE('**u**',_USTRING_)
!================================================================
! To open a ZIP with a UTF-8 name: file functions of Windows (ucrtbase.dll), and
! the functions of the ZIP DLL that take them
!================================================================
              cz_zipOpen2_64(LONG pathname, LONG appendmode, LONG globalcomment, LONG filefuncs),LONG,PASCAL,RAW,DLL(_fp_)
              cz_unzOpen2_64(LONG pathname, LONG filefuncs),LONG,PASCAL,RAW,DLL(_fp_)
              cz_wfopen(LONG filename, LONG mode),LONG,C,RAW,DLL(_fp_)
              cz_fread(LONG buffer, LONG itemsize, LONG itemcount, LONG stream),LONG,C,RAW,DLL(_fp_)
              cz_fwrite(LONG buffer, LONG itemsize, LONG itemcount, LONG stream),LONG,C,RAW,DLL(_fp_)
              cz_fseeki64(LONG stream, LONG offsetlow, LONG offsethigh, LONG origin),LONG,C,RAW,DLL(_fp_)
  **u**
            END


            MODULE('c functions')
!================================================================
! WINDOWS API CALLS
!================================================================
              cz_CreateFile(*CSTRING lpFileName, ULONG dwDesiredAccess, ULONG dwShareMode, <*?>, ULONG dwCreationDisposition, ULONG dwFlagsAndAttributes, UNSIGNED hTemplateFile),LONG,PASCAL,RAW,NAME('CreateFileA')
              cz_WriteFile(UNSIGNED hFile, *STRING lpBuffer, ULONG nNumberOfBytesToWrite, *ULONG lpNumberOfBytesWritten, <*?>),PROC,BOOL,PASCAL,RAW,NAME('WriteFile')
              cz_ReadFile(UNSIGNED hFile, LONG lpBuffer, ULONG nNumberOfBytesToRead, *ULONG lpNumberOfBytesRead, LONG lpOverlapped),BOOL,PASCAL,RAW,NAME('ReadFile')
              
              cz_CloseFile(UNSIGNED hObject),BOOL,PASCAL,RAW,PROC,NAME('CloseHandle')
              cz_GetLastError(),ULONG,PASCAL,RAW,NAME('GetLastError')
              cz_CreateDirectory(LONG lpPathName, LONG lpSecurityAttributes),BOOL,PASCAL,RAW,NAME('CreateDirectoryA')
              cz_DeleteFile(*CSTRING lpFileName),BOOL,PROC,PASCAL,RAW,NAME('DeleteFileA')
              cz_DosDateTimeToFileTime(USHORT wFatDate, USHORT wFatTime, LONG lpFileTime),BOOL,PASCAL,RAW,NAME('DosDateTimeToFileTime')
              cz_FileTimeToSystemTime(LONG lpFileTime, LONG lpSystemTime),BOOL,PASCAL,RAW,NAME('FileTimeToSystemTime')
              cz_TzSpecificLocalTimeToSystemTime(LONG lpTimeZone, LONG lpLocalTime, LONG lpUniversalTime),BOOL,PASCAL,RAW,NAME('TzSpecificLocalTimeToSystemTime')
              cz_SystemTimeToFileTime(LONG lpSystemTime, LONG lpFileTime),BOOL,PASCAL,RAW,NAME('SystemTimeToFileTime')
              cz_SetFileTime(LONG hFile, LONG lpCreationTime, LONG lpLastAccessTime, LONG lpLastWriteTime),BOOL,PASCAL,RAW,NAME('SetFileTime')
              cz_GetFileSizeEx(LONG hFile, LONG lpFileSize),BOOL,PASCAL,RAW,NAME('GetFileSizeEx')
              cz_SetFilePointer(LONG hFile, LONG lDistance, LONG lpDistanceHigh, ULONG dwMoveMethod),LONG,PASCAL,RAW,NAME('SetFilePointer')
              cz_SetFilePointerEx(LONG hFile, ULONG lDistanceLow, LONG lDistanceHigh, LONG lpNewPosition, ULONG dwMoveMethod),BOOL,PASCAL,RAW,NAME('SetFilePointerEx')
              cz_SetEndOfFile(LONG hFile),BOOL,PASCAL,RAW,NAME('SetEndOfFile')
              cz_GetFileInformationByHandle(LONG hFile, LONG lpFileInformation),BOOL,PASCAL,RAW,NAME('GetFileInformationByHandle')
              cz_GetFileTime(LONG hFile, LONG lpCreationTime, LONG lpLastAccessTime, LONG lpLastWriteTime),BOOL,PASCAL,RAW,NAME('GetFileTime')
              cz_SystemTimeToTzSpecificLocalTime(LONG lpTimeZone, LONG lpUniversalTime, LONG lpLocalTime),BOOL,PASCAL,RAW,NAME('SystemTimeToTzSpecificLocalTime')
              cz_GetFileAttributes(*CSTRING lpFileName),LONG,PASCAL,RAW,NAME('GetFileAttributesA')
              cz_ReplaceFile(*CSTRING lpReplacedFileName, *CSTRING lpReplacementFileName, *CSTRING lpBackupFileName, ULONG dwReplaceFlags, LONG lpExclude, LONG lpReserved),BOOL,PASCAL,RAW,NAME('ReplaceFileA')
              cz_MoveFileEx(*CSTRING lpExistingFileName, *CSTRING lpNewFileName, ULONG dwFlags),BOOL,PASCAL,RAW,NAME('MoveFileExA')
              cz_GetFullPathName(*CSTRING lpFileName, ULONG nBufferLength, *CSTRING lpBuffer, LONG lpFilePart),ULONG,PASCAL,RAW,NAME('GetFullPathNameA')
              cz_CharUpperBuff(LONG lpsz, ULONG cchLength),ULONG,PROC,PASCAL,RAW,NAME('CharUpperBuffW')
              cz_GetCurrentDirectory(ULONG nBufferLength, *CSTRING lpBuffer),ULONG,PROC,PASCAL,RAW,NAME('GetCurrentDirectoryA')
              cz_ODS(*CSTRING lpOutputString),RAW,PASCAL,NAME('OutputDebugStringA')
              cz_WaitForThread(LONG hHandle, LONG dwMilliseconds),LONG,PROC,PASCAL,NAME('WaitForSingleObject')
              cz_Sleep(ULONG dwMilliseconds),PASCAL,RAW,NAME('Sleep')
              cz_GetFileSize(*LONG hFile),ULONG,PASCAL,RAW,NAME('GetFileSize')
              cz_FlushFileBuffers(LONG hFile),BOOL,PROC,PASCAL,RAW,NAME('FlushFileBuffers')
              cz_memcpy(LONG lpDest,LONG lpSource,LONG nCount),LONG,PROC,NAME('_memcpy')
              cz_GetFileSize(LONG hFile, LONG lpFileSizeHigh),ULONG,PASCAL,RAW,NAME('GetFileSize')
              cz_MultiByteToWideChar(ULONG CodePage, ULONG dwFlags, LONG lpMultiByteStr, LONG cbMultiByte, LONG lpWideCharStr, LONG cchWideChar),LONG,PASCAL,RAW,NAME('MultiByteToWideChar')
              cz_WideCharToMultiByte(ULONG CodePage, ULONG dwFlags, LONG lpWideCharStr, LONG cchWideChar, LONG lpMultiByteStr, LONG cbMultiByte, LONG lpDefaultChar, LONG lpUsedDefaultChar),LONG,PASCAL,RAW,NAME('WideCharToMultiByte')
              cz_GetACP(),ULONG,PASCAL,RAW,NAME('GetACP')
              cz_IsDBCSLeadByte(LONG TestChar),BOOL,PASCAL,RAW,NAME('IsDBCSLeadByte')
              cz_GetCPInfo(ULONG CodePage, LONG lpCPInfo),BOOL,PASCAL,RAW,NAME('GetCPInfo')
              cz_LoadLibraryW(LONG lpLibFileName),UNSIGNED,PASCAL,RAW,NAME('LoadLibraryW')
              cz_LoadLibraryExW(LONG lpLibFileName, LONG hFile, ULONG dwFlags),UNSIGNED,PASCAL,RAW,NAME('LoadLibraryExW')
              cz_LoadLibraryEx(*CSTRING lpLibFileName, LONG hFile, ULONG dwFlags),UNSIGNED,PASCAL,RAW,NAME('LoadLibraryExA')
              cz_GetModuleHandle(*CSTRING lpModuleName),UNSIGNED,PASCAL,RAW,NAME('GetModuleHandleA')
              cz_GetModuleHandleEx(ULONG dwFlags, *CSTRING lpModuleName, *UNSIGNED phModule),BOOL,PASCAL,RAW,NAME('GetModuleHandleExA')
              cz_GetModuleFileNameW(UNSIGNED hModule, LONG lpFilename, ULONG nSize),ULONG,PASCAL,RAW,NAME('GetModuleFileNameW')
              cz_GetDllDirectoryW(ULONG nBufferLength, LONG lpBuffer),ULONG,PASCAL,RAW,NAME('GetDllDirectoryW')
              cz_GetSystemDirectoryW(LONG lpBuffer, ULONG uSize),ULONG,PASCAL,RAW,NAME('GetSystemDirectoryW')
              cz_GetSystemWindowsDirectoryW(LONG lpBuffer, ULONG uSize),ULONG,PASCAL,RAW,NAME('GetSystemWindowsDirectoryW')
              cz_GetEnvironmentVariableW(LONG lpName, LONG lpBuffer, ULONG nSize),ULONG,PASCAL,RAW,NAME('GetEnvironmentVariableW')
              cz_FreeLibrary(unsigned hModule), bool, proc, pascal, raw, name('FreeLibrary'), dll(1)
              cz_GetProcAddress(ulong hModule, *cstring lpProcName), ulong, pascal, raw, name('GetProcAddress'), dll(1)
  COMPILE('**u**',_USTRING_)
              cz_CreateFileW(LONG lpFileName, ULONG dwDesiredAccess, ULONG dwShareMode, <*?>, ULONG dwCreationDisposition, ULONG dwFlagsAndAttributes, UNSIGNED hTemplateFile),LONG,PASCAL,RAW,NAME('CreateFileW')
              cz_CreateDirectoryW(LONG lpPathName, LONG lpSecurityAttributes),BOOL,PASCAL,RAW,NAME('CreateDirectoryW')
              cz_DeleteFileW(LONG lpFileName),BOOL,PASCAL,RAW,NAME('DeleteFileW')
              cz_GetFileAttributesW(LONG lpFileName),LONG,PASCAL,RAW,NAME('GetFileAttributesW')
              cz_ReplaceFileW(LONG lpReplacedFileName, LONG lpReplacementFileName, LONG lpBackupFileName, ULONG dwReplaceFlags, LONG lpExclude, LONG lpReserved),BOOL,PASCAL,RAW,NAME('ReplaceFileW')
              cz_MoveFileExW(LONG lpExistingFileName, LONG lpNewFileName, ULONG dwFlags),BOOL,PASCAL,RAW,NAME('MoveFileExW')
              cz_GetFullPathNameW(LONG lpFileName, ULONG nBufferLength, LONG lpBuffer, LONG lpFilePart),ULONG,PASCAL,RAW,NAME('GetFullPathNameW')
              cz_GetCurrentDirectoryW(ULONG nBufferLength, LONG lpBuffer),ULONG,PASCAL,RAW,NAME('GetCurrentDirectoryW')
              cz_OutputDebugStringW(LONG lpOutputString),PASCAL,RAW,NAME('OutputDebugStringW')
              cz_CharLowerBuff(LONG lpsz, ULONG cchLength),ULONG,PROC,PASCAL,RAW,NAME('CharLowerBuffW')
  **u**
            END
            cz_LoadSystemDll(STRING DllName),UNSIGNED
            cz_LoadFrom(*STRING Folders, LONG First, LONG Last, STRING DllName),UNSIGNED
            cz_HasSearchFlags(),BYTE
            cz_NeedsZlib1(LONG PathPtr),BYTE
  COMPILE('**u**',_USTRING_)
            cz_ToWide(*CSTRING Utf8Name, *STRING WideName),BYTE
            cz_FromWide(*STRING WideName, *CSTRING Utf8Name),BYTE
            cz_Utf8CharLen(*CSTRING AnyText, LONG Pos),LONG
            cz_Utf8UpperCase(*CSTRING AnyName)
            cz_OpenByName(*CSTRING ZipFileName, LONG appendmode, BYTE reading),LONG
            cz_cbOpen(LONG opaque, LONG filename, LONG mode),LONG,C,NAME('cz_cbOpen')
            cz_cbRead(LONG opaque, LONG stream, LONG buffer, LONG size),LONG,C,NAME('cz_cbRead')
            cz_cbWrite(LONG opaque, LONG stream, LONG buffer, LONG size),LONG,C,NAME('cz_cbWrite')
            cz_cbSeek(LONG opaque, LONG stream, LONG offsetlow, LONG offsethigh, LONG origin),LONG,C,NAME('cz_cbSeek')
  **u**

          END

  INCLUDE('ZipApiWrapper.inc'),ONCE

!================================================================
! Function pointer definitions for zlibwapi dynamic loading
!================================================================
hZlibWapi     unsigned
hZlib1    unsigned
fp_zipOpen    UNSIGNED,NAME('cz_zipOpen')
fp_zipOpen64  UNSIGNED,NAME('cz_zipOpen64')
fp_zipWriteInFileInZip    UNSIGNED,NAME('cz_zipWriteInFileInZip')
fp_zipCloseFileInZipRaw   UNSIGNED,NAME('cz_zipCloseFileInZipRaw')
fp_zipCloseFileInZip  UNSIGNED,NAME('cz_zipCloseFileInZip')
fp_zipClose   UNSIGNED,NAME('cz_zipClose')
fp_zipOpenNewFileInZip    UNSIGNED,NAME('cz_zipOpenNewFileInZip')
fp_zipOpenNewFileInZip2   UNSIGNED,NAME('cz_zipOpenNewFileInZip2')
fp_zipOpenNewFileInZip3   UNSIGNED,NAME('cz_zipOpenNewFileInZip3')
fp_zipOpenNewFileInZip4   UNSIGNED,NAME('cz_zipOpenNewFileInZip4')
fp_zipOpenNewFileInZip4_64    UNSIGNED,NAME('cz_zipOpenNewFileInZip4_64')

fp_unzOpen    UNSIGNED,NAME('cz_unzOpen')
fp_unzClose   UNSIGNED,NAME('cz_unzClose')
fp_unzGetGlobalInfo   UNSIGNED,NAME('cz_unzGetGlobalInfo')
fp_unzGoToFirstFile   UNSIGNED,NAME('cz_unzGoToFirstFile')
fp_unzGoToNextFile    UNSIGNED,NAME('cz_unzGoToNextFile')
fp_unzOpenCurrentFilePassword UNSIGNED,NAME('cz_unzOpenCurrentFilePassword')
fp_unzGetCurrentFileInfo  UNSIGNED,NAME('cz_unzGetCurrentFileInfo')
fp_unzGetCurrentFileInfo64  UNSIGNED,NAME('cz_unzGetCurrentFileInfo64')
fp_unzOpenCurrentFile UNSIGNED,NAME('cz_unzOpenCurrentFile')
fp_unzReadCurrentFile UNSIGNED,NAME('cz_unzReadCurrentFile')
fp_unzCloseCurrentFile    UNSIGNED,NAME('cz_unzCloseCurrentFile')

fp_deflateInit2_  UNSIGNED,NAME('cz_deflateInit2_')
fp_deflate    UNSIGNED,NAME('cz_deflate')
fp_deflateEnd UNSIGNED,NAME('cz_deflateEnd')
fp_crc32  UNSIGNED,NAME('cz_crc32')

! Only for entries with AES. 0 if the DLLs do not have them: everything else still works
fp_zipCloseFileInZipRaw64 UNSIGNED,NAME('cz_zipCloseFileInZipRaw64')
fp_unzGetLocalExtrafield  UNSIGNED,NAME('cz_unzGetLocalExtrafield')
fp_unzGetFilePos64        UNSIGNED,NAME('cz_unzGetFilePos64')
fp_inflateInit2_  UNSIGNED,NAME('cz_inflateInit2_')
fp_inflate    UNSIGNED,NAME('cz_inflate')
fp_inflateEnd UNSIGNED,NAME('cz_inflateEnd')

hNormaliz     unsigned
fp_NormalizeString    UNSIGNED,NAME('cz_NormalizeString')

  COMPILE('**u**',_USTRING_)
hUcrt         unsigned
fp_zipOpen2_64    UNSIGNED,NAME('cz_zipOpen2_64')
fp_unzOpen2_64    UNSIGNED,NAME('cz_unzOpen2_64')
fp_wfopen     UNSIGNED,NAME('cz_wfopen')
fp_fread      UNSIGNED,NAME('cz_fread')
fp_fwrite     UNSIGNED,NAME('cz_fwrite')
fp_fseeki64   UNSIGNED,NAME('cz_fseeki64')
fp_ftelli64   UNSIGNED                       ! These three are only passed on to the ZIP DLL
fp_fclose     UNSIGNED
fp_ferror     UNSIGNED
Utf8Bound     BYTE                           ! TRUE if all of these were found
  **u**

!================================================================
! Binding guard. The handles and pointers above are shared by every thread in
! the process, so they are bound once, under BindLock, and never cleared after
! that. Until LibsBound is set nothing may call through them: every method that
! uses the DLLs calls LoadLibs first.
! BindLockInit creates the lock at program start, before any thread is started.
! It is deliberately never destroyed: a global ZipToolsClass may outlive it.
!================================================================
LibsBound     BYTE
BindLock      &ICriticalSection
BindLockInit  CLASS
Construct       PROCEDURE()
              END

BindLockInit.Construct    PROCEDURE()
  CODE
  IF BindLock &= NULL
    BindLock &= NewCriticalSection()
  END

!--------------------------------------------------------------------
! Constructor - Class constructor
!--------------------------------------------------------------------
ZipApiWrapper.Construct   PROCEDURE()
  CODE
  ! A failure is not fatal here: each operation tries again and reports it
  Self.LoadLibs()

!--------------------------------------------------------------------
! Destructor - Class destructor
!--------------------------------------------------------------------
ZipApiWrapper.Destruct    PROCEDURE()
  CODE
  ! Nothing to clean up

!--------------------------------------------------------------------
! LoadLibs - Loads the DLLs and binds their functions, once per process
!
! zlib1.dll is optional: some versions of zlibwapi.dll, such as the one that
! comes with StringTheory, have the core functions too. The one shipped with
! this library does not, and needs zlib1.dll.
!
! After a failure nothing stays loaded, so the next call starts again.
!
! Returns:
!   LEVEL:Benign if everything is ready. Otherwise LEVEL:Notify, and the error
!   code is CZ_ZIP_ERR_DLL
!--------------------------------------------------------------------
ZipApiWrapper.LoadLibs PROCEDURE()!,LONG
Result    LONG
CoreResult    LONG,AUTO
hInflate  UNSIGNED,AUTO

  CODE
  COMPILE('**u**',_USTRING_)
  IF LibsBound THEN DO CheckUtf8.
  **u**
  IF LibsBound THEN RETURN LEVEL:Benign.

  ! Still NULL only when a global object is constructed before BindLockInit;
  ! that happens during program start, when there is just one thread.
  IF BindLock &= NULL
    BindLock &= NewCriticalSection()
  END
  BindLock.Wait()
  IF LibsBound                           ! another thread bound them while we waited
    BindLock.Release()
    COMPILE('**u**',_USTRING_)
    DO CheckUtf8
    **u**
    RETURN LEVEL:Benign
  END

  ! In this order: the zlibwapi.dll that comes with this library needs zlib1.dll, and
  ! Windows then takes the one that is loaded already. Otherwise Windows would search for
  ! it: with the flags in cz_LoadFrom not in PATH, and without them also in the current folder
  hZlib1    = Self.LoadOneLib('zlib1.dll')
  hZlibWapi = Self.LoadOneLib('zlibwapi.dll')
  Result = CHOOSE(hZlibWapi <> 0, LEVEL:Benign, LEVEL:Notify)
  IF Result = LEVEL:Benign
    DO BindAll
  END

  IF Result = LEVEL:Benign
    LibsBound = TRUE                     ! only after every pointer is set
  ELSE
    IF hZlibWapi THEN cz_FreeLibrary(hZlibWapi).
    IF hZlib1 THEN cz_FreeLibrary(hZlib1).
    hZlibWapi = 0
    hZlib1 = 0
    Self.SetError('LoadLibs: zlibwapi.dll or a zlib function is missing', CZ_ZIP_ERR_DLL)
  END
  BindLock.Release()
  COMPILE('**u**',_USTRING_)
  IF Result = LEVEL:Benign THEN DO CheckUtf8.
  **u**
  RETURN Result

  COMPILE('**u**',_USTRING_)
! Only names in UTF-8 need these functions: without them ZipToolsClass still works
CheckUtf8 ROUTINE
  IF Self.Utf8Names AND NOT Utf8Bound
    Self.SetError('LoadLibs: a function for UTF-8 names is missing', CZ_ZIP_ERR_DLL)
    RETURN LEVEL:Notify
  END

BindUtf8 ROUTINE
  IF hUcrt = 0
    hUcrt = cz_LoadSystemDll('ucrtbase.dll')         ! msvcrt.dll does not have _ftelli64
  END
  CoreResult = CHOOSE(hUcrt <> 0, LEVEL:Benign, LEVEL:Notify)
  IF CoreResult = LEVEL:Benign
    CoreResult = Self.BindFunc(fp_wfopen,      hUcrt, '_wfopen', CoreResult)
    CoreResult = Self.BindFunc(fp_fread,       hUcrt, 'fread', CoreResult)
    CoreResult = Self.BindFunc(fp_fwrite,      hUcrt, 'fwrite', CoreResult)
    CoreResult = Self.BindFunc(fp_fseeki64,    hUcrt, '_fseeki64', CoreResult)
    CoreResult = Self.BindFunc(fp_ftelli64,    hUcrt, '_ftelli64', CoreResult)
    CoreResult = Self.BindFunc(fp_fclose,      hUcrt, 'fclose', CoreResult)
    CoreResult = Self.BindFunc(fp_ferror,      hUcrt, 'ferror', CoreResult)
    CoreResult = Self.BindFunc(fp_zipOpen2_64, hZlibWapi, 'zipOpen2_64', CoreResult)
    CoreResult = Self.BindFunc(fp_unzOpen2_64, hZlibWapi, 'unzOpen2_64', CoreResult)
  END
  Utf8Bound = CHOOSE(CoreResult = LEVEL:Benign, TRUE, FALSE)
  **u**

BindAll ROUTINE
  ! ---------------- ZIP API (minizip functions, always in zlibwapi.dll)
  Result = Self.BindFunc(fp_zipOpen,                  hZlibWapi, 'zipOpen', Result)
  Result = Self.BindFunc(fp_zipWriteInFileInZip,      hZlibWapi, 'zipWriteInFileInZip', Result)
  Result = Self.BindFunc(fp_zipCloseFileInZipRaw,     hZlibWapi, 'zipCloseFileInZipRaw', Result)
  Result = Self.BindFunc(fp_zipCloseFileInZip,        hZlibWapi, 'zipCloseFileInZip', Result)
  Result = Self.BindFunc(fp_zipClose,                 hZlibWapi, 'zipClose', Result)
  Result = Self.BindFunc(fp_zipOpenNewFileInZip,      hZlibWapi, 'zipOpenNewFileInZip', Result)
  Result = Self.BindFunc(fp_zipOpenNewFileInZip2,     hZlibWapi, 'zipOpenNewFileInZip2', Result)
  Result = Self.BindFunc(fp_zipOpenNewFileInZip3,     hZlibWapi, 'zipOpenNewFileInZip3', Result)
  fp_zipOpen64 = 0                       ! optional; may be left from an earlier attempt
  Self.BindFunc(fp_zipOpen64,                         hZlibWapi, 'zipOpen64', Result)
  fp_zipOpenNewFileInZip4 = 0            ! optional; may be left from an earlier attempt
  Self.BindFunc(fp_zipOpenNewFileInZip4,              hZlibWapi, 'zipOpenNewFileInZip4', Result)
  fp_zipOpenNewFileInZip4_64 = 0         ! optional, as above
  Self.BindFunc(fp_zipOpenNewFileInZip4_64,           hZlibWapi, 'zipOpenNewFileInZip4_64', Result)

  ! ---------------- UNZIP API (minizip functions, always in zlibwapi.dll)
  Result = Self.BindFunc(fp_unzOpen,                  hZlibWapi, 'unzOpen', Result)
  Result = Self.BindFunc(fp_unzClose,                 hZlibWapi, 'unzClose', Result)
  fp_unzGetGlobalInfo = 0                ! optional; may be left from an earlier attempt
  Self.BindFunc(fp_unzGetGlobalInfo,                  hZlibWapi, 'unzGetGlobalInfo', Result)
  Result = Self.BindFunc(fp_unzGoToFirstFile,         hZlibWapi, 'unzGoToFirstFile', Result)
  Result = Self.BindFunc(fp_unzGoToNextFile,          hZlibWapi, 'unzGoToNextFile', Result)
  Result = Self.BindFunc(fp_unzOpenCurrentFilePassword,hZlibWapi,'unzOpenCurrentFilePassword', Result)
  Result = Self.BindFunc(fp_unzGetCurrentFileInfo,    hZlibWapi, 'unzGetCurrentFileInfo', Result)
  fp_unzGetCurrentFileInfo64 = 0         ! optional, as above: older DLLs do not have it
  Self.BindFunc(fp_unzGetCurrentFileInfo64,           hZlibWapi, 'unzGetCurrentFileInfo64', Result)
  Result = Self.BindFunc(fp_unzOpenCurrentFile,       hZlibWapi, 'unzOpenCurrentFile', Result)
  Result = Self.BindFunc(fp_unzReadCurrentFile,       hZlibWapi, 'unzReadCurrentFile', Result)
  Result = Self.BindFunc(fp_unzCloseCurrentFile,      hZlibWapi, 'unzCloseCurrentFile', Result)

  ! ---------------- CORE ZLIB API (prefer zlib1.dll, fallback to zlibwapi.dll)
  ! All from the same DLL: a stream made by one must not be used by the other
  IF hZlib1 <> 0
    CoreResult = LEVEL:Benign
    CoreResult = Self.BindFunc(fp_deflateInit2_, hZlib1, 'deflateInit2_', CoreResult)
    CoreResult = Self.BindFunc(fp_deflate,       hZlib1, 'deflate',       CoreResult)
    CoreResult = Self.BindFunc(fp_deflateEnd,    hZlib1, 'deflateEnd',    CoreResult)
    CoreResult = Self.BindFunc(fp_crc32,         hZlib1, 'crc32',         CoreResult)
    IF CoreResult <> LEVEL:Benign
      cz_FreeLibrary(hZlib1)
      hZlib1 = 0
    END
  END
  Result = Self.BindCoreFunc(fp_deflateInit2_, hZlib1, hZlibWapi, 'deflateInit2_', Result)
  Result = Self.BindCoreFunc(fp_deflate,       hZlib1, hZlibWapi, 'deflate',       Result)
  Result = Self.BindCoreFunc(fp_deflateEnd,    hZlib1, hZlibWapi, 'deflateEnd',    Result)
  Result = Self.BindCoreFunc(fp_crc32,         hZlib1, hZlibWapi, 'crc32',         Result)

  ! ---------------- For entries with AES; optional, as above. The three inflate functions must come from one DLL
  fp_zipCloseFileInZipRaw64 = 0
  Self.BindFunc(fp_zipCloseFileInZipRaw64,            hZlibWapi, 'zipCloseFileInZipRaw64', Result)
  fp_unzGetLocalExtrafield = 0
  Self.BindFunc(fp_unzGetLocalExtrafield,             hZlibWapi, 'unzGetLocalExtrafield', Result)
  fp_unzGetFilePos64 = 0
  Self.BindFunc(fp_unzGetFilePos64,                   hZlibWapi, 'unzGetFilePos64', Result)
  CoreResult = LEVEL:Notify
  hInflate = hZlib1
  IF hInflate <> 0 THEN DO BindInflate.
  IF CoreResult <> LEVEL:Benign
    hInflate = hZlibWapi
    DO BindInflate
  END
  IF CoreResult <> LEVEL:Benign THEN fp_inflateInit2_ = 0.

  ! ---------------- Windows function for file names; optional
  IF hNormaliz = 0
    hNormaliz = cz_LoadSystemDll('normaliz.dll')
  END
  IF hNormaliz <> 0
    Self.BindFunc(fp_NormalizeString, hNormaliz, 'NormalizeString', Result)
  END
  COMPILE('**u**',_USTRING_)
  DO BindUtf8
  **u**

BindInflate ROUTINE
  CoreResult = LEVEL:Benign
  CoreResult = Self.BindFunc(fp_inflateInit2_, hInflate, 'inflateInit2_', CoreResult)
  CoreResult = Self.BindFunc(fp_inflate,       hInflate, 'inflate',       CoreResult)
  CoreResult = Self.BindFunc(fp_inflateEnd,    hInflate, 'inflateEnd',    CoreResult)


!--------------------------------------------------------------------
! LoadOneLib - Finds and loads a ZIP DLL
!
! The folders are those of the normal Windows search, in the same order, but
! without the current folder: anyone can have put a file there. So a DLL is loaded
! with its full path, except in step 5. A file that cannot be loaded is skipped.
!   1. The program's folder
!   2. A DLL with this name that the process has loaded already, from any folder
!   3. The folder that the program gave to SetDllDirectory, if it is a full path
!   4. The system folder of Windows, then the Windows folder itself
!   5. The folders that the program gave to AddDllDirectory. They cannot be listed, so
!      Windows searches them itself, by name. That never includes the current folder
!   6. The folders in PATH. Blank and relative parts, such as a dot, are skipped.
!      Windows cannot tell if the program left out PATH with SetDefaultDllDirectories,
!      so step 5 comes first: such a program gets the DLLs from its own folders
! No setting of the process is changed: other threads load DLLs too.
!
! Returns:
!   The handle, or 0 if the DLL is not found or cannot be loaded
!--------------------------------------------------------------------
ZipApiWrapper.LoadOneLib  PROCEDURE(STRING DllName)!,UNSIGNED
MaxChars  EQUATE(32768)                          ! The longest path, and the longest variable
Name      CSTRING(20)
PathName  STRING('P<0>A<0>T<0>H<0><0><0>')       ! UTF-16
WideText  &STRING                                  ! UTF-16. Not on the stack: it is large
TextLen   LONG,AUTO                              ! In characters
First     LONG,AUTO
Last      LONG,AUTO
hLoaded   UNSIGNED
hDll      UNSIGNED
  CODE
  Name = CLIP(DllName)
  WideText &= NEW STRING(MaxChars * 2)
  DO Search
  DISPOSE(WideText)
  IF hDll = 0
    Self.Trace('LoadLibs: Failed to load ' & Name)
  END
  RETURN hDll

Search ROUTINE
  TextLen = cz_GetModuleFileNameW(0, ADDRESS(WideText), MaxChars)
  IF TextLen > 0 AND TextLen < MaxChars
    LOOP Last = TextLen TO 1 BY -1
      IF WideText[Last*2-1 : Last*2] = '\<0>' THEN BREAK.
    END
    hDll = cz_LoadFrom(WideText, 1, Last, Name)
    IF hDll THEN EXIT.
  END

  IF cz_GetModuleHandleEx(0, Name, hLoaded)
    ! Loaded again with its own path, because another thread can still be starting it
    TextLen = cz_GetModuleFileNameW(hLoaded, ADDRESS(WideText), MaxChars)
    IF TextLen > 0 AND TextLen < MaxChars THEN hDll = cz_LoadLibraryW(ADDRESS(WideText)).
    cz_FreeLibrary(hLoaded)
    IF hDll THEN EXIT.
  END

  TextLen = cz_GetDllDirectoryW(MaxChars, ADDRESS(WideText))
  DO OneFolder
  IF hDll THEN EXIT.

  hDll = cz_LoadSystemDll(Name)
  IF hDll THEN EXIT.
  TextLen = cz_GetSystemWindowsDirectoryW(ADDRESS(WideText), MaxChars)
  DO OneFolder
  IF hDll THEN EXIT.

  IF cz_HasSearchFlags()
    hDll = cz_LoadLibraryEx(Name, 0, 1000h)      ! LOAD_LIBRARY_SEARCH_DEFAULT_DIRS
    IF hDll THEN EXIT.
  END

  TextLen = cz_GetEnvironmentVariableW(ADDRESS(PathName), ADDRESS(WideText), MaxChars)
  IF TextLen < MaxChars
    First = 1
    LOOP Last = 1 TO TextLen + 1
      IF Last <= TextLen
        IF WideText[Last*2-1 : Last*2] <> ';<0>' THEN CYCLE.
      END
      hDll = cz_LoadFrom(WideText, First, Last - 1, Name)
      IF hDll THEN EXIT.
      First = Last + 1
    END
  END

OneFolder ROUTINE
  IF TextLen > 0 AND TextLen < MaxChars
    hDll = cz_LoadFrom(WideText, 1, TextLen, Name)
  END


!-------------------------------
! Helper: load a DLL of Windows, only from its system folder
!-------------------------------
cz_LoadSystemDll  PROCEDURE(STRING DllName)
Folder    STRING(1024),AUTO                      ! UTF-16
FolderLen LONG,AUTO
  CODE
  FolderLen = cz_GetSystemDirectoryW(ADDRESS(Folder), SIZE(Folder) / 2)
  IF FolderLen = 0 OR FolderLen >= SIZE(Folder) / 2 THEN RETURN 0.
  RETURN cz_LoadFrom(Folder, 1, FolderLen, DllName)


!-------------------------------
! Helper: load a DLL from the folder in Folders (UTF-16), from character First to
! Last. Returns 0 if that is not a full path, or if the DLL cannot be loaded.
! The DLLs that it needs do not come from the current folder either. On Windows 7
! without update KB2533623 that is only certain for zlib1.dll: others still can.
!-------------------------------
cz_LoadFrom   PROCEDURE(*STRING Folders, LONG First, LONG Last, STRING DllName)
FullName  STRING((Last - First + LEN(DllName) + 4) * 2),AUTO
NameLen   LONG,AUTO                              ! In characters
i         LONG,AUTO
  CODE
  NameLen = Last - First + 1
  IF NameLen < 3 THEN RETURN 0.
  FullName = Folders[First*2-1 : Last*2]
  LOOP i = 1 TO NameLen
    IF FullName[i*2-1 : i*2] = '/<0>' THEN FullName[i*2-1] = '\'.
  END
  ! C:\ or \\server. Anything else depends on the current folder or drive
  IF FullName[3 : 6] <> ':<0>\<0>' AND FullName[1 : 4] <> '\<0>\<0>' THEN RETURN 0.
  IF FullName[NameLen*2-1 : NameLen*2] <> '\<0>'
    NameLen += 1
    FullName[NameLen*2-1 : NameLen*2] = '\<0>'
  END
  LOOP i = 1 TO LEN(CLIP(DllName))
    NameLen += 1
    FullName[NameLen*2-1 : NameLen*2] = DllName[i] & '<0>'
  END
  NameLen += 1
  FullName[NameLen*2-1 : NameLen*2] = '<0,0>'

  IF cz_HasSearchFlags()
    ! 1100h = LOAD_LIBRARY_SEARCH_DLL_LOAD_DIR + LOAD_LIBRARY_SEARCH_DEFAULT_DIRS: Windows
    ! takes what the DLL needs from its own folder, the program's or the system folder
    RETURN cz_LoadLibraryExW(ADDRESS(FullName), 0, 1100h)
  END
  IF DllName = 'zlibwapi.dll' AND hZlib1 = 0
    IF cz_NeedsZlib1(ADDRESS(FullName)) THEN RETURN 0.
  END
  RETURN cz_LoadLibraryW(ADDRESS(FullName))


!-------------------------------
! Helper: FALSE on Windows 7 without update KB2533623. LoadLibraryEx does not know
! the LOAD_LIBRARY_SEARCH flags there. Microsoft gives this function as the way to test it
!-------------------------------
cz_HasSearchFlags PROCEDURE()
Kernel    CSTRING('kernel32.dll')
FuncName  CSTRING('AddDllDirectory')
  CODE
  RETURN CHOOSE(cz_GetProcAddress(cz_GetModuleHandle(Kernel), FuncName) <> 0, TRUE, FALSE)


!-------------------------------
! Helper, only for Windows without those flags: TRUE if a DLL file needs zlib1.dll,
! or if that cannot be read. Windows would then search for it in the current folder too.
! The file is not loaded as a program, so nothing in it runs.
!-------------------------------
cz_NeedsZlib1 PROCEDURE(LONG PathPtr)
hImage    UNSIGNED,AUTO
Base      LONG,AUTO
Header    LONG,AUTO
Magic     USHORT,AUTO
ImageSize LONG,AUTO
Import    LONG,AUTO                              ! Offset of an IMAGE_IMPORT_DESCRIPTOR
NamePos   LONG,AUTO
Name      STRING(10),AUTO
Needed    BYTE(TRUE)
  CODE
  ! 22h = LOAD_LIBRARY_AS_DATAFILE + LOAD_LIBRARY_AS_IMAGE_RESOURCE
  hImage = cz_LoadLibraryExW(PathPtr, 0, 22h)
  IF hImage = 0 THEN RETURN TRUE.
  Base = BAND(hImage, 0FFFFFFFCh)                ! The lowest bits only mark the kind of handle
  PEEK(Base + 60, Header)
  PEEK(Base + Header + 24, Magic)
  IF Magic = 10Bh                                ! 32-bit
    PEEK(Base + Header + 80, ImageSize)
    PEEK(Base + Header + 128, Import)
    IF Import = 0 THEN Needed = FALSE.
    LOOP WHILE Import > 0 AND Import <= ImageSize - 20
      PEEK(Base + Import + 12, NamePos)
      IF NamePos = 0                             ! After the last one
        Needed = FALSE
        BREAK
      END
      IF NamePos < 0 OR NamePos > ImageSize - SIZE(Name) THEN BREAK.
      PEEK(Base + NamePos, Name)
      IF UPPER(Name) = 'ZLIB1.DLL<0>' THEN BREAK.
      Import += 20
    END
  END
  cz_FreeLibrary(hImage)
  RETURN Needed


!-------------------------------
! Helper: bind function from one DLL
!-------------------------------
ZipApiWrapper.BindFunc    PROCEDURE(*LONG fp, LONG hDll, STRING funcName, LONG curResult)!,LONG
fnName CSTRING(LEN(CLIP(funcName))+1)
ProcAddr LONG
  CODE 
  fnName = funcName  
  ProcAddr = cz_GetProcAddress(hDll, fnName)
  IF ProcAddr = 0
    Self.Trace('Failed ' & CLIP(funcName))
    RETURN LEVEL:Notify
  END
  fp = ProcAddr
  RETURN curResult


!-------------------------------
! Helper: bind core zlib function (zlib1 first, then fallback to zlibwapi)
!-------------------------------
ZipApiWrapper.BindCoreFunc    PROCEDURE(*LONG fp, LONG phZlib1, LONG phZlibWapi, STRING funcName, LONG curResult)!,LONG
fnName CSTRING(LEN(CLIP(funcName))+1)
ProcAddr LONG
  CODE
  fnName = funcName  
  IF hZlib1 <> 0
    ProcAddr = cz_GetProcAddress(phZlib1, fnName)
    IF ProcAddr <> 0
      Self.Trace('Loaded ' & CLIP(funcName) & ' from zlib1.dll')
    END
  END
  IF ProcAddr = 0 AND hZlibWapi <> 0
    ProcAddr = cz_GetProcAddress(phZlibWapi, fnName)
    IF ProcAddr <> 0
      Self.Trace('Loaded ' & CLIP(funcName) & ' from zlibwapi.dll (fallback)')
    END
  END
  IF ProcAddr = 0
    Self.Trace('Failed ' & CLIP(funcName))
    RETURN LEVEL:Notify
  END
  fp = ProcAddr
  RETURN curResult

ZipApiWrapper.zipOpen PROCEDURE(*CSTRING ZipFileName, LONG appendmode)
  CODE
  IF Self.LoadLibs() <> LEVEL:Benign THEN RETURN 0.
  COMPILE('**u**',_USTRING_)
  IF Self.Utf8Names THEN RETURN cz_OpenByName(ZipFileName, appendmode, FALSE).
  **u**
  IF fp_zipOpen64 <> 0 THEN RETURN cz_zipOpen64(ZipFileName, appendmode).    ! for archives over 4 GB
  RETURN cz_zipOpen(ZipFileName, appendmode)

ZipApiWrapper.zipWriteInFileInZip PROCEDURE(LONG zipHandle, LONG pBuf, ULONG len)
RetValue                            LONG
  CODE
  IF Self.LoadLibs() <> LEVEL:Benign THEN RETURN CZ_ZIP_ERR_DLL.

  RetValue = cz_zipWriteInFileInZip(zipHandle, pBuf, len)
  IF RetValue < 0
    Self.SetError('ZipApiWrapper: zipWriteInFileInZip Buffer Pointer ' & pBuf & ' Len ' & len, RetValue)
  END
  RETURN RetValue


ZipApiWrapper.zipCloseFileInZipRaw    PROCEDURE(LONG zipFile, LONG uncompressed_size, ULONG crc32)
RetValue                                LONG
  CODE
  IF Self.LoadLibs() <> LEVEL:Benign THEN RETURN CZ_ZIP_ERR_DLL.
  RetValue = cz_zipCloseFileInZipRaw(zipFile, uncompressed_size, crc32)
  IF RetValue < 0
    Self.SetError('ZipApiWrapper: zipCloseFileInZipRaw', RetValue)
  END
  RETURN RetValue

! The same for an entry of any size. For entries with AES: see CanUseAes
ZipApiWrapper.zipCloseFileInZipRaw64  PROCEDURE(LONG zipFile, REAL uncompressed_size, ULONG crc32)
SizeHigh                                ULONG,AUTO
SizeLow                                 ULONG,AUTO
RetValue                                LONG,AUTO
  CODE
  IF Self.LoadLibs() <> LEVEL:Benign OR fp_zipCloseFileInZipRaw64 = 0 THEN RETURN CZ_ZIP_ERR_DLL.
  SizeHigh = INT(uncompressed_size / 4294967296.0)
  SizeLow  = uncompressed_size - SizeHigh * 4294967296.0
  RetValue = cz_zipCloseFileInZipRaw64(zipFile, SizeLow, SizeHigh, crc32)
  IF RetValue < 0
    Self.SetError('ZipApiWrapper: zipCloseFileInZipRaw64', RetValue)
  END
  RETURN RetValue

! The zlibwapi.dll that comes with this library has these functions, with zlib1.dll. An older one can lack them
ZipApiWrapper.CanUseAes   PROCEDURE(BYTE Reading)
  CODE
  IF Self.LoadLibs() <> LEVEL:Benign THEN RETURN FALSE.
  IF Reading THEN RETURN CHOOSE(fp_inflateInit2_ <> 0 AND fp_unzGetFilePos64 <> 0, TRUE, FALSE).
  RETURN CHOOSE(fp_zipCloseFileInZipRaw64 <> 0 AND fp_zipOpenNewFileInZip4_64 <> 0, TRUE, FALSE)

ZipApiWrapper.zipCloseFileInZip   PROCEDURE(LONG zipFile)
RetValue                            LONG
  CODE
  IF Self.LoadLibs() <> LEVEL:Benign THEN RETURN CZ_ZIP_ERR_DLL.
  RetValue = cz_zipCloseFileInZip(zipFile)
  IF RetValue < 0
    SELF.SetError('ZipApiWrapper: zipCloseFileInZip', RetValue)
  END
  RETURN RetValue

ZipApiWrapper.zipClose    PROCEDURE(LONG zipFile, *CSTRING global_comment)
RetValue                    LONG
  CODE
  IF Self.LoadLibs() <> LEVEL:Benign THEN RETURN CZ_ZIP_ERR_DLL.
  ! NULL keeps the comment of an archive opened for append; '' would erase it
  RetValue = cz_zipClose(zipFile, CHOOSE(global_comment = '', CZ_NULL, ADDRESS(global_comment)))
  IF RetValue < 0
    SELF.SetError('ZipApiWrapper: zipClose', RetValue)
  END
  RETURN RetValue

ZipApiWrapper.zipOpenNewFileInZip PROCEDURE(LONG zipFile, *CSTRING filename, *zip_fileinfo_s zipfi, *CSTRING extrafield_local, LONG size_extrafield_local, *CSTRING extrafield_global, LONG size_extrafield_global, *CSTRING comment, LONG method, LONG level)
fnPtr                               LONG
zfPtr                               LONG
locPtr                              LONG
globPtr                             LONG
cmtPtr                              LONG
RetValue                            LONG
  CODE
  IF Self.LoadLibs() <> LEVEL:Benign THEN RETURN CZ_ZIP_ERR_DLL.
  fnPtr  = CHOOSE(LEN(CLIP(filename))=0, CZ_NULL, ADDRESS(filename))
  zfPtr  = ADDRESS(zipfi)
  locPtr = CHOOSE(LEN(CLIP(extrafield_local))=0, CZ_NULL, ADDRESS(extrafield_local))
  globPtr= CHOOSE(LEN(CLIP(extrafield_global))=0, CZ_NULL, ADDRESS(extrafield_global))
  cmtPtr = CHOOSE(LEN(CLIP(comment))=0, CZ_NULL, ADDRESS(comment))
  
  RetValue = cz_zipOpenNewFileInZip(zipFile, fnPtr, zfPtr, locPtr, size_extrafield_local, globPtr, size_extrafield_global, cmtPtr, method, level)
  
  IF RetValue < 0
    DO TracezipOpenNewFileInZipError
  END
  RETURN RetValue
TracezipOpenNewFileInZipError Routine
  SELF.Trace('ZipApiWrapper: zipOpenNewFileInZip called for ' & CLIP(filename))
  Self.Trace('  Method: ' & method & ', Level: ' & level)
  Self.Trace('   Size of zipfi: ' & SIZE(zipfi))
  Self.Trace('   zipfi.tmz_date.tm_year: ' & zipfi.tmz_date.tm_year & ', tm_mon: ' & zipfi.tmz_date.tm_mon & ', tm_mday: ' & zipfi.tmz_date.tm_mday)
  Self.Trace('   zipfi.tmz_date.tm_hour: ' & zipfi.tmz_date.tm_hour & ', tm_min: ' & zipfi.tmz_date.tm_min & ', tm_sec: ' & zipfi.tmz_date.tm_sec)
  Self.Trace('   zipfi.dosDate: ' & zipfi.dosDate &  ', zipfi.internal_fa: ' & zipfi.internal_fa & ', zipfi.external_fa: ' & zipfi.external_fa)
  Self.Trace('  Pointers - fnPtr: ' & fnPtr & ', zfPtr: ' & zfPtr & ', locPtr: ' & locPtr)
  Self.Trace('             globPtr: ' & globPtr & ', cmtPtr: ' & cmtPtr)

ZipApiWrapper.zipOpenNewFileInZip2    PROCEDURE( |
                                        LONG zipFile, *CSTRING filename, *zip_fileinfo_s zipfi, |
                                        *CSTRING extrafield_local, ULONG size_extrafield_local, |
                                        *CSTRING extrafield_global, ULONG size_extrafield_global, |
                                        *CSTRING comment, LONG method, LONG level, LONG raw, |
                                        LONG windowBits, LONG memLevel, LONG strategy)

fnPtr                                   LONG
zfPtr                                   LONG
locPtr                                  LONG
globPtr                                 LONG
cmtPtr                                  LONG
RetValue                                LONG
  CODE
  IF Self.LoadLibs() <> LEVEL:Benign THEN RETURN CZ_ZIP_ERR_DLL.
  fnPtr  = CHOOSE(LEN(CLIP(filename))=0, CZ_NULL, ADDRESS(filename))
  zfPtr  = ADDRESS(zipfi)
  locPtr = CHOOSE(LEN(CLIP(extrafield_local))=0, CZ_NULL, ADDRESS(extrafield_local))
  globPtr= CHOOSE(LEN(CLIP(extrafield_global))=0, CZ_NULL, ADDRESS(extrafield_global))
  cmtPtr = CHOOSE(LEN(CLIP(comment))=0, CZ_NULL, ADDRESS(comment))
  
  RetValue = cz_zipOpenNewFileInZip2( |
    zipFile, fnPtr, zfPtr, |
    locPtr, size_extrafield_local, |
    globPtr, size_extrafield_global, |
    cmtPtr, method, level, raw, windowBits, memLevel, strategy)

  IF RetValue < 0
    DO TracezipOpenNewFileInZip2Error
  END
  RETURN RetValue

TracezipOpenNewFileInZip2Error    Routine
  SELF.Trace('ZipApiWrapper: zipOpenNewFileInZip2 called for ' & CLIP(filename))
  Self.Trace('  Method: ' & method & ', Level: ' & level & ', Raw: ' & raw)
  Self.Trace('  WindowBits: ' & windowBits & ', MemLevel: ' & memLevel & ', Strategy: ' & strategy)
  Self.Trace('   Size of zipfi: ' & SIZE(zipfi))
  Self.Trace('   zipfi.tmz_date.tm_year: ' & zipfi.tmz_date.tm_year & ', tm_mon: ' & zipfi.tmz_date.tm_mon & ', tm_mday: ' & zipfi.tmz_date.tm_mday)
  Self.Trace('   zipfi.tmz_date.tm_hour: ' & zipfi.tmz_date.tm_hour & ', tm_min: ' & zipfi.tmz_date.tm_min & ', tm_sec: ' & zipfi.tmz_date.tm_sec)
  Self.Trace('   zipfi.dosDate: ' & zipfi.dosDate &  ', zipfi.internal_fa: ' & zipfi.internal_fa & ', zipfi.external_fa: ' & zipfi.external_fa)
  Self.Trace('  Pointers - fnPtr: ' & fnPtr & ', zfPtr: ' & zfPtr & ', locPtr: ' & locPtr)
  Self.Trace('             globPtr: ' & globPtr & ', cmtPtr: ' & cmtPtr)

ZipApiWrapper.zipOpenNewFileInZip3    PROCEDURE( |
                                        LONG zipFile, *CSTRING filename, *zip_fileinfo_s zipfi, |
                                        *CSTRING extrafield_local, LONG size_extrafield_local, |
                                        *CSTRING extrafield_global, LONG size_extrafield_global, |
                                        *CSTRING comment, LONG method, LONG level, LONG raw, |
                                        LONG windowBits, LONG memLevel, LONG strategy, |
                                        *CSTRING password, ULONG crcForCrypting)

fnPtr                                   LONG
zfPtr                                   LONG
locPtr                                  LONG
globPtr                                 LONG
cmtPtr                                  LONG
pwdPtr                                  LONG
RetValue                                LONG
  CODE
  IF Self.LoadLibs() <> LEVEL:Benign THEN RETURN CZ_ZIP_ERR_DLL.
  IF password <> ''
    WindowBits = 15
    MemLevel  = 8
    Strategy  = 0
  END
  
  
  fnPtr  = CHOOSE(LEN(CLIP(filename))=0, CZ_NULL, ADDRESS(filename))
  zfPtr  = ADDRESS(zipfi)

  locPtr = CHOOSE(LEN(CLIP(extrafield_local))=0, CZ_NULL, ADDRESS(extrafield_local))
  globPtr= CHOOSE(LEN(CLIP(extrafield_global))=0, CZ_NULL, ADDRESS(extrafield_global))
  cmtPtr = CHOOSE(LEN(CLIP(comment))=0, CZ_NULL, ADDRESS(comment))
  pwdPtr = CHOOSE(LEN(CLIP(password))=0, CZ_NULL, ADDRESS(password))
  
  RetValue = cz_zipOpenNewFileInZip3(zipFile, fnPtr, zfPtr, |
    locPtr, size_extrafield_local, globPtr, size_extrafield_global, |
    cmtPtr, method, level, raw, windowBits, memLevel, strategy, |
    pwdPtr, crcForCrypting)

  IF RetValue < 0 
    DO TracezipOpenNewFileInZip3Error
  END
  RETURN RetValue
TracezipOpenNewFileInZip3Error    Routine
  SELF.Trace('ZipApiWrapper: zipOpenNewFileInZip3 called for ' & CLIP(filename))
  Self.Trace('  Method: ' & method & ', Level: ' & level & ', Raw: ' & raw)
  Self.Trace('  WindowBits: ' & windowBits & ', MemLevel: ' & memLevel & ', Strategy: ' & strategy)
  Self.Trace('  Password: ' & CHOOSE(LEN(CLIP(password))=0, '<none>', '<provided>') & ', CRC for crypting: ' & crcForCrypting)  
  self.Trace('   Size of zipfi' & SIZE(zipfi ))
  Self.Trace('   zipfi.tmz_date.tm_year: ' & zipfi.tmz_date.tm_year & ', tm_mon: ' & zipfi.tmz_date.tm_mon & ', tm_mday: ' & zipfi.tmz_date.tm_mday)
  Self.Trace('   zipfi.tmz_date.tm_hour: ' & zipfi.tmz_date.tm_hour & ', tm_min: ' & zipfi.tmz_date.tm_min & ', tm_sec: ' & zipfi.tmz_date.tm_sec)
  Self.Trace('   zipfi.dosDate: ' & zipfi.dosDate &  ', zipfi.internal_fa: ' & zipfi.internal_fa & ', zipfi.external_fa: ' & zipfi.external_fa)
  Self.Trace('  Pointers - fnPtr: ' & fnPtr & ', zfPtr: ' & zfPtr & ', locPtr: ' & locPtr)
  Self.Trace('             globPtr: ' & globPtr & ', cmtPtr: ' & cmtPtr & ', pwdPtr: ' & pwdPtr)

!--------------------------------------------------------------------
! zipOpenNewEntry - Opens a new entry in an archive
!
! A name that is not pure ASCII is stored as UTF-8, with the flag that says so.
! ASCII names are stored as they are, without the flag. The entry comment stays
! empty (the flag would apply to it too).
!
! Parameters:
!   zipFile        - Handle from zipOpen
!   filename       - Entry name in the Windows code page, or in UTF-8 if Utf8Names is set
!   zipfi          - Date and attributes
!   method, level  - Compression method and level
!   password       - Blank for no encryption
!   crcForCrypting - CRC of the uncompressed data, needed with a password
!   zip64          - 1 if the entry can be 4 GB or larger, otherwise 0
!   raw            - 1 if the caller writes data that is already compressed with
!                    method and level, and closes with zipCloseFileInZipRaw. The
!                    DLL still encrypts it if there is a password
!   aes            - 1 if the caller has encrypted the data with AES-256, version AE-2.
!                    The entry gets the extra field for that. The DLL refuses method 99,
!                    so ZipWriterClass.FinishAes changes the method after zipClose
!
! Returns:
!   0 on success. CZ_ZIP_ERR_NAME if the name cannot be stored correctly, and
!   CZ_ZIP_ERR_DLL if the DLL is not loaded or too old for zip64 or aes
!--------------------------------------------------------------------
ZipApiWrapper.zipOpenNewEntry PROCEDURE(LONG zipFile, *CSTRING filename, *zip_fileinfo_s zipfi, LONG method, LONG level, *CSTRING password, ULONG crcForCrypting, LONG zip64, LONG raw=0, LONG aes=0)
StoredName                      CSTRING(SIZE(filename) * 3 + 1)     ! UTF-8 needs up to 3 bytes for one
AesField                        STRING('<1,99h,7,0,2,0>AE<3,0,0>')  ! Number and size, version 2, AE, 3 = AES-256, method
NamePtr                         LONG,AUTO
PasswordPtr                     LONG,AUTO
Flags                           ULONG
RetValue                        LONG,AUTO
  CODE
  IF Self.LoadLibs() <> LEVEL:Benign THEN RETURN CZ_ZIP_ERR_DLL.
  IF zip64 AND fp_zipOpenNewFileInZip4_64 = 0 THEN RETURN CZ_ZIP_ERR_DLL.
  OMIT('**u**',_USTRING_)
  IF NOT SELF.ConvertName(CZ_CP_ACP, CZ_CP_UTF8, filename, StoredName) THEN RETURN CZ_ZIP_ERR_NAME.
  **u**
  COMPILE('**u**',_USTRING_)
  IF NOT SELF.ConvertName(CHOOSE(SELF.Utf8Names = TRUE, CZ_CP_UTF8, CZ_CP_ACP), CZ_CP_UTF8, filename, StoredName) THEN RETURN CZ_ZIP_ERR_NAME.
  **u**
  IF NOT SELF.IsAscii(StoredName)
    ! Without the flag the name would be read as something else
    IF fp_zipOpenNewFileInZip4 = 0 AND fp_zipOpenNewFileInZip4_64 = 0 THEN RETURN CZ_ZIP_ERR_NAME.
    Flags = CZ_ZIP_FLAG_UTF8
  END

  NamePtr     = CHOOSE(LEN(StoredName) = 0, CZ_NULL, ADDRESS(StoredName))
  PasswordPtr = CHOOSE(LEN(CLIP(password)) = 0, CZ_NULL, ADDRESS(password))
  IF aes
    IF NOT SELF.CanUseAes(FALSE) THEN RETURN CZ_ZIP_ERR_DLL.
    AesField[10] = CHR(method)
    ! Without a password the DLL does not set the flag for encrypted data
    RetValue = cz_zipOpenNewFileInZip4_64(zipFile, NamePtr, ADDRESS(zipfi), ADDRESS(AesField), SIZE(AesField), ADDRESS(AesField), SIZE(AesField), CZ_NULL, |
      method, level, 1, CZ_Z_WINDOW_BITS, CZ_Z_MEM_LEVEL, CZ_Z_DEFAULT_STRATEGY, CZ_NULL, 0, 0, BOR(Flags, 1), zip64)
  ELSIF fp_zipOpenNewFileInZip4_64 <> 0
    RetValue = cz_zipOpenNewFileInZip4_64(zipFile, NamePtr, ADDRESS(zipfi), CZ_NULL, 0, CZ_NULL, 0, CZ_NULL, |
      method, level, raw, CZ_Z_WINDOW_BITS, CZ_Z_MEM_LEVEL, CZ_Z_DEFAULT_STRATEGY, PasswordPtr, crcForCrypting, 0, Flags, zip64)
  ELSIF fp_zipOpenNewFileInZip4 <> 0
    RetValue = cz_zipOpenNewFileInZip4(zipFile, NamePtr, ADDRESS(zipfi), CZ_NULL, 0, CZ_NULL, 0, CZ_NULL, |
      method, level, raw, CZ_Z_WINDOW_BITS, CZ_Z_MEM_LEVEL, CZ_Z_DEFAULT_STRATEGY, PasswordPtr, crcForCrypting, 0, Flags)
  ELSE
    RetValue = cz_zipOpenNewFileInZip3(zipFile, NamePtr, ADDRESS(zipfi), CZ_NULL, 0, CZ_NULL, 0, CZ_NULL, |
      method, level, raw, CZ_Z_WINDOW_BITS, CZ_Z_MEM_LEVEL, CZ_Z_DEFAULT_STRATEGY, PasswordPtr, crcForCrypting)
  END
  RETURN RetValue

!--------------------------------------------------------------------
! ConvertName - Converts a file name from one code page to another
!
! UTF-8 can store an accent as a separate character, as macOS often does. Such a
! name is first changed to the usual form with one character. If that form does
! not exist in ToCodePage the name is tried as it is: the Vietnamese code page
! has separate accents too.
!
! Parameters:
!   FromCodePage, ToCodePage - CZ_CP_ACP, CZ_CP_OEM, CZ_CP_UTF8 or the number of
!                              any other Windows code page, such as 1252
!   Source - The name to convert
!   Dest   - Receives the converted name
!
! Returns:
!   TRUE if Dest is exactly the same name. FALSE if it is not: Source is not
!   valid, or Dest has "?" for characters that ToCodePage does not have, or
!   Dest is blank because the name does not fit. Such a name is for display only
!--------------------------------------------------------------------
ZipApiWrapper.ConvertName PROCEDURE(ULONG FromCodePage, ULONG ToCodePage, *CSTRING Source, *CSTRING Dest)
Wide                        STRING(LEN(Source) * 2 + 2),AUTO        ! UTF-16
WideLen                     LONG,AUTO
Composed                    STRING(LEN(Source) * 2 + 2),AUTO        ! UTF-16
ComposedLen                 LONG,AUTO
IsExact                     BYTE(TRUE)
  CODE
  Dest = ''
  OMIT('**u**',_USTRING_)
  IF FromCodePage = ToCodePage OR SELF.IsAscii(Source)
  **u**
  COMPILE('**u**',_USTRING_)
  ! Between UTF-8 and UTF-8 the name is still checked, and changed to the usual form
  IF (FromCodePage = ToCodePage AND NOT (SELF.Utf8Names AND ToCodePage = CZ_CP_UTF8)) OR SELF.IsAscii(Source)
  **u**
    IF LEN(Source) >= SIZE(Dest) THEN RETURN FALSE.
    Dest = Source
    RETURN TRUE
  END

  ! 8 = MB_ERR_INVALID_CHARS
  WideLen = cz_MultiByteToWideChar(FromCodePage, 8, ADDRESS(Source), LEN(Source), ADDRESS(Wide), LEN(Source))
  IF WideLen = 0
    IsExact = FALSE
    WideLen = cz_MultiByteToWideChar(FromCodePage, 0, ADDRESS(Source), LEN(Source), ADDRESS(Wide), LEN(Source))
    IF WideLen = 0 THEN RETURN FALSE.
  END

  IF IsExact AND FromCodePage = CZ_CP_UTF8 AND fp_NormalizeString <> 0
    ! 1 = NormalizationC. If it fails, go on without it
    ComposedLen = cz_NormalizeString(1, ADDRESS(Wide), WideLen, ADDRESS(Composed), LEN(Source))
    IF ComposedLen > 0 AND SELF.WideToName(ToCodePage, ADDRESS(Composed), ComposedLen, Dest) THEN RETURN TRUE.
  END
  IF NOT SELF.WideToName(ToCodePage, ADDRESS(Wide), WideLen, Dest) THEN IsExact = FALSE.
  RETURN IsExact

! Part of ConvertName and UpperCase: UTF-16 to ToCodePage. TRUE if Dest is exactly the same text
ZipApiWrapper.WideToName PROCEDURE(ULONG ToCodePage, LONG WidePtr, LONG WideLen, *CSTRING Dest)
DestLen                     LONG,AUTO
UsedDefault                 LONG                                    ! Set if a character was replaced
  CODE
  IF ToCodePage = CZ_CP_UTF8 OR (ToCodePage = CZ_CP_ACP AND cz_GetACP() = CZ_CP_UTF8)
    ! UTF-8 has every character, and Windows does not accept the options below
    DestLen = cz_WideCharToMultiByte(ToCodePage, 0, WidePtr, WideLen, ADDRESS(Dest), SIZE(Dest) - 1, CZ_NULL, CZ_NULL)
  ELSE
    ! 400h = WC_NO_BEST_FIT_CHARS: never use a similar character instead
    DestLen = cz_WideCharToMultiByte(ToCodePage, 400h, WidePtr, WideLen, ADDRESS(Dest), SIZE(Dest) - 1, CZ_NULL, ADDRESS(UsedDefault))
  END
  IF DestLen = 0
    Dest = ''
    RETURN FALSE
  END
  Dest[DestLen + 1] = '<0>'
  RETURN CHOOSE(UsedDefault = 0, TRUE, FALSE)

! TRUE if the bytes of Source are valid UTF-8, which includes pure ASCII
ZipApiWrapper.IsUtf8  PROCEDURE(*CSTRING Source)
  CODE
  IF Source = '' THEN RETURN TRUE.
  ! 8 = MB_ERR_INVALID_CHARS
  RETURN CHOOSE(cz_MultiByteToWideChar(CZ_CP_UTF8, 8, ADDRESS(Source), LEN(Source), CZ_NULL, 0) > 0, TRUE, FALSE)

ZipApiWrapper.IsAscii PROCEDURE(*CSTRING Name)
i                       LONG,AUTO
  CODE
  LOOP i = 1 TO LEN(Name)
    IF VAL(Name[i]) > 127 THEN RETURN FALSE.
  END
  RETURN TRUE

!--------------------------------------------------------------------
! UNZIP API wrapper methods
!--------------------------------------------------------------------
ZipApiWrapper.unzOpen PROCEDURE(*CSTRING ZipFileName)
  CODE
  IF Self.LoadLibs() <> LEVEL:Benign THEN RETURN 0.
  COMPILE('**u**',_USTRING_)
  IF Self.Utf8Names THEN RETURN cz_OpenByName(ZipFileName, 0, TRUE).
  **u**
  RETURN cz_unzOpen(ZipFileName)

ZipApiWrapper.unzClose    PROCEDURE(LONG unzFile)
RetValue                    LONG
  CODE
  IF Self.LoadLibs() <> LEVEL:Benign THEN RETURN CZ_ZIP_ERR_DLL.
  RetValue = cz_unzClose(unzFile)
  IF RetValue < 0
    SELF.SetError('ZipApiWrapper: unzClose error: ', RetValue)
  END
  RETURN RetValue

ZipApiWrapper.unzGoToFirstFile    PROCEDURE(LONG unzFile)
GlobalInfo                          GROUP           ! unz_global_info
number_entry                          ULONG
size_comment                          ULONG
                                    END
RetValue                            LONG,AUTO
  CODE
  IF Self.LoadLibs() <> LEVEL:Benign THEN RETURN CZ_ZIP_ERR_DLL.
  RetValue = cz_unzGoToFirstFile(unzFile)
  ! The DLL reports an archive without entries as damaged
  IF RetValue = CZ_ZIP_BADZIPFILE AND fp_unzGetGlobalInfo <> 0
    IF cz_unzGetGlobalInfo(unzFile, ADDRESS(GlobalInfo)) = CZ_Z_OK AND GlobalInfo.number_entry = 0
      RetValue = CZ_END_OF_LIST
    END
  END
  SELF.ListHandle = unzFile
  SELF.ListEntry  = 1
  RETURN RetValue

ZipApiWrapper.unzGoToNextFile PROCEDURE(LONG unzFile)
GlobalInfo                      GROUP           ! unz_global_info
number_entry                      ULONG
size_comment                      ULONG
                                END
RetValue                        LONG,AUTO
  CODE
  IF Self.LoadLibs() <> LEVEL:Benign THEN RETURN CZ_ZIP_ERR_DLL.
  RetValue = cz_unzGoToNextFile(unzFile)
  IF SELF.ListHandle <> unzFile THEN RETURN RetValue.
  IF RetValue = CZ_Z_OK
    SELF.ListEntry += 1
  ELSIF RetValue = CZ_ZIP_BADZIPFILE AND SELF.ListEntry = 65535 AND fp_unzGetGlobalInfo <> 0
    ! With exactly 65535 entries the DLL does not trust that number: it reads on after the
    ! last entry, and reports an archive that is good as damaged
    IF cz_unzGetGlobalInfo(unzFile, ADDRESS(GlobalInfo)) = CZ_Z_OK AND GlobalInfo.number_entry = 65535
      RetValue = CZ_END_OF_LIST
    END
  END
  RETURN RetValue

ZipApiWrapper.unzOpenCurrentFilePassword  PROCEDURE(LONG unzFile, *CSTRING password)
pwdPtr                                      LONG
RetValue                                    LONG
  CODE
  IF Self.LoadLibs() <> LEVEL:Benign THEN RETURN CZ_ZIP_ERR_DLL.
  ! Handle password parameter carefully
  SELF.Trace('unzOpenCurrentFilePassword: Password length = ' & LEN(CLIP(password)))
  
  ! Use NULL pointer if password is empty, otherwise use address of password
  pwdPtr = CHOOSE(LEN(CLIP(password))=0, CZ_NULL, ADDRESS(password))
  
  ! Log the password pointer for debugging
  SELF.Trace('unzOpenCurrentFilePassword: Password pointer = ' & pwdPtr)
  
  ! Call the DLL function with the password pointer
  RetValue =  cz_unzOpenCurrentFilePassword(unzFile, pwdPtr)
  IF RetValue < 0
    SELF.SetError('ZipApiWrapper: unzOpenCurrentFilePassword error:', RetValue)
  END
  ! Log the result
  SELF.Trace('unzOpenCurrentFilePassword: Result = ' & RetValue)
  
  RETURN RetValue

ZipApiWrapper.unzGetCurrentFileInfo   PROCEDURE( |
                                        LONG unzFile, *UnzipFileInfoType pfile_info, *CSTRING filename, ULONG filenameBufferSize, |
                                        <LONG extraField>, ULONG extraFieldBufferSize, <LONG comment>, ULONG commentBufferSize)

RetValue                                LONG
  CODE
  IF Self.LoadLibs() <> LEVEL:Benign THEN RETURN CZ_ZIP_ERR_DLL.
  Self.Trace('unzGetCurrentFileInfo: Called with buffer size=' & filenameBufferSize)
  Self.Trace('unzGetCurrentFileInfo: filename addr=' & ADDRESS(filename) & ' extraField=' & extraField & ' comment=' & comment)

  RetValue = cz_unzGetCurrentFileInfo(unzFile, ADDRESS(pfile_info), ADDRESS(filename), |
    filenameBufferSize, extraField, |
    extraFieldBufferSize, comment, commentBufferSize)

  Self.Trace('unzGetCurrentFileInfo: Result=' & RetValue)
  IF RetValue = 0
    Self.Trace('unzGetCurrentFileInfo: Returned filename=[' & CLIP(filename) & ']')
  END

  RETURN RetValue

! Tells if unzGetCurrentFileSize gives the whole size. With an older DLL it can be
! only the low 32 bits
ZipApiWrapper.HasFileSize64   PROCEDURE()
  CODE
  IF Self.LoadLibs() <> LEVEL:Benign THEN RETURN FALSE.
  RETURN CHOOSE(fp_unzGetCurrentFileInfo64 <> 0, TRUE, FALSE)

! Gets the uncompressed size of the current entry, also above 4 GB (Zip64).
! Returns CZ_ZIP_ERR_DLL if the DLL is too old to give a size above 4 GB
ZipApiWrapper.unzGetCurrentFileSize   PROCEDURE(LONG unzFile, *REAL UncompressedSize)
Info                                    LIKE(UnzipFileInfoType)
Info64                                  GROUP           ! unz_file_info64
Fields                                    ULONG,DIM(8)  ! up to and including compressed_size
SizeLow                                   ULONG
SizeHigh                                  ULONG
Rest                                      ULONG,DIM(16)
                                        END
NoName                                  CSTRING(2)
RetValue                                LONG,AUTO
  CODE
  IF Self.LoadLibs() <> LEVEL:Benign THEN RETURN CZ_ZIP_ERR_DLL.
  UncompressedSize = 0
  IF fp_unzGetCurrentFileInfo64 = 0
    RetValue = SELF.unzGetCurrentFileInfo(unzFile, Info, NoName, 0, CZ_NULL, 0, CZ_NULL, 0)
    ! FFFFFFFFh means that the real size is in the Zip64 data. It is written in
    ! decimal because a ULONG is never equal to 0FFFFFFFFh in Clarion
    IF RetValue = 0 AND Info.uncompressed_size = 4294967295 THEN RetValue = CZ_ZIP_ERR_DLL.
    IF RetValue = 0 THEN UncompressedSize = Info.uncompressed_size.
  ELSE
    RetValue = cz_unzGetCurrentFileInfo64(unzFile, ADDRESS(Info64), CZ_NULL, 0, CZ_NULL, 0, CZ_NULL, 0)
    IF RetValue = 0 THEN UncompressedSize = Info64.SizeHigh * 4294967296.0 + Info64.SizeLow.
  END
  RETURN RetValue

ZipApiWrapper.unzOpenCurrentFile  PROCEDURE(LONG unzFile)
  CODE
  IF Self.LoadLibs() <> LEVEL:Benign THEN RETURN CZ_ZIP_ERR_DLL.
  RETURN cz_unzOpenCurrentFile(unzFile)

ZipApiWrapper.unzReadCurrentFile  PROCEDURE(LONG unzFile, *STRING buf, ULONG len)
  CODE
  IF Self.LoadLibs() <> LEVEL:Benign THEN RETURN CZ_ZIP_ERR_DLL.
  RETURN cz_unzReadCurrentFile(unzFile, buf, len)

ZipApiWrapper.unzCloseCurrentFile PROCEDURE(LONG unzFile)
RetValue                            LONG
  CODE
  IF Self.LoadLibs() <> LEVEL:Benign THEN RETURN CZ_ZIP_ERR_DLL.
  RetValue = cz_unzCloseCurrentFile(unzFile)
  IF RetValue < 0
    SELF.SetError('ZipApiWrapper: unzCloseCurrentFile error:', RetValue)
  END
  RETURN RetValue

! With pBuf 0 it returns the size of the extra field in the local header of the open entry
ZipApiWrapper.unzGetLocalExtrafield PROCEDURE(LONG unzFile, LONG pBuf, ULONG len)
  CODE
  IF Self.LoadLibs() <> LEVEL:Benign OR fp_unzGetLocalExtrafield = 0 THEN RETURN CZ_ZIP_ERR_DLL.
  RETURN cz_unzGetLocalExtrafield(unzFile, pBuf, len)

ZipApiWrapper.unzGetRecordPos PROCEDURE(LONG unzFile, *REAL Position)
FilePos                         GROUP           ! unz64_file_pos
PosLow                            ULONG
PosHigh                           ULONG
NumberLow                         ULONG
NumberHigh                        ULONG
                                END
RetValue                        LONG,AUTO
  CODE
  IF Self.LoadLibs() <> LEVEL:Benign OR fp_unzGetFilePos64 = 0 THEN RETURN CZ_ZIP_ERR_DLL.
  RetValue = cz_unzGetFilePos64(unzFile, ADDRESS(FilePos))
  IF RetValue = CZ_Z_OK THEN Position = FilePos.PosHigh * 4294967296.0 + FilePos.PosLow.
  RETURN RetValue

!--------------------------------------------------------------------
! ZLIB CORE COMPRESSION API wrapper methods
!--------------------------------------------------------------------
ZipApiWrapper.deflateInit2_   PROCEDURE(*STRING strm, LONG level, LONG method, LONG windowBits, LONG memLevel, LONG strategy, *CSTRING version, LONG stream_size)
  CODE
  IF Self.LoadLibs() <> LEVEL:Benign THEN RETURN CZ_ZIP_ERR_DLL.
  RETURN cz_deflateInit2_(ADDRESS(strm), level, method, windowBits, memLevel, strategy, version, stream_size)

ZipApiWrapper.deflate PROCEDURE(LONG strm, LONG flush)
  CODE
  IF Self.LoadLibs() <> LEVEL:Benign THEN RETURN CZ_ZIP_ERR_DLL.
  RETURN cz_deflate(strm, flush)

ZipApiWrapper.deflateEnd  PROCEDURE(*STRING strm)
RetValue                    LONG
  CODE
  IF Self.LoadLibs() <> LEVEL:Benign THEN RETURN CZ_ZIP_ERR_DLL.
  RetValue = cz_deflateEnd(ADDRESS(strm))
  IF RetValue < 0
    SELF.SetError('ZipApiWrapper: deflateEnd error:', RetValue)
  END
  RETURN RetValue

! For entries with AES: see CanUseAes
ZipApiWrapper.inflateInit2_   PROCEDURE(*STRING strm, LONG windowBits, *CSTRING version, LONG stream_size)
  CODE
  IF Self.LoadLibs() <> LEVEL:Benign OR fp_inflateInit2_ = 0 THEN RETURN CZ_ZIP_ERR_DLL.
  RETURN cz_inflateInit2_(ADDRESS(strm), windowBits, version, stream_size)

ZipApiWrapper.inflate PROCEDURE(LONG strm, LONG flush)
  CODE
  IF Self.LoadLibs() <> LEVEL:Benign OR fp_inflateInit2_ = 0 THEN RETURN CZ_ZIP_ERR_DLL.
  RETURN cz_inflate(strm, flush)

ZipApiWrapper.inflateEnd  PROCEDURE(*STRING strm)
  CODE
  IF Self.LoadLibs() <> LEVEL:Benign OR fp_inflateInit2_ = 0 THEN RETURN CZ_ZIP_ERR_DLL.
  RETURN cz_inflateEnd(ADDRESS(strm))

ZipApiWrapper.crc32   PROCEDURE(ULONG crc, *STRING buf, ULONG len)
  CODE
  IF Self.LoadLibs() <> LEVEL:Benign THEN RETURN 0.
  RETURN cz_crc32(crc, ADDRESS(buf), len)

!--------------------------------------------------------------------
! WINDOWS API wrapper methods
!--------------------------------------------------------------------
! With Utf8Names set, file names are UTF-8 and the Unicode functions of Windows are used.
! A name that is not valid UTF-8 fails like a file that is not there
ZipApiWrapper.CreateFile  PROCEDURE(*CSTRING lpFileName, ULONG dwDesiredAccess, ULONG dwShareMode, <*? lpSecurityAttributes>, ULONG dwCreationDisposition, ULONG dwFlagsAndAttributes, UNSIGNED hTemplateFile)
  COMPILE('**u**',_USTRING_)
WideName                    STRING(CZ_NAME_SIZE * 2),AUTO
  **u**
  CODE
  COMPILE('**u**',_USTRING_)
  IF SELF.Utf8Names
    IF NOT cz_ToWide(lpFileName, WideName) THEN RETURN CZ_INVALID_HANDLE_VALUE.
    RETURN cz_CreateFileW(ADDRESS(WideName), dwDesiredAccess, dwShareMode, lpSecurityAttributes, dwCreationDisposition, dwFlagsAndAttributes, hTemplateFile)
  END
  **u**
  RETURN cz_CreateFile(lpFileName, dwDesiredAccess, dwShareMode, lpSecurityAttributes, dwCreationDisposition, dwFlagsAndAttributes, hTemplateFile)

ZipApiWrapper.WriteFile   PROCEDURE(UNSIGNED hFile, *STRING lpBuffer, ULONG nNumberOfBytesToWrite, *ULONG lpNumberOfBytesWritten, <*? lpOverlapped>)
RetValue                    BOOL
  CODE
  RetValue = cz_WriteFile(hFile, lpBuffer, nNumberOfBytesToWrite, lpNumberOfBytesWritten, lpOverlapped)
  IF RetValue = FALSE
    SELF.SetError('ZipApiWrapper: WriteFile error', cz_GetLastError())
  END
  RETURN RetValue

ZipApiWrapper.ReadFile    PROCEDURE(UNSIGNED hFile, *STRING lpBuffer, ULONG nNumberOfBytesToRead, *ULONG lpNumberOfBytesRead, LONG lpOverlapped)
  CODE
  RETURN cz_ReadFile(hFile, ADDRESS(lpBuffer), nNumberOfBytesToRead, lpNumberOfBytesRead, lpOverlapped)

ZipApiWrapper.CloseFile   PROCEDURE(UNSIGNED hObject)
RetValue                    BOOL
  CODE
  RetValue = cz_CloseFile(hObject)
  IF RetValue = FALSE
    SELF.SetError('ZipApiWrapper: CloseFile error', cz_GetLastError())
  END
  RETURN RetValue

ZipApiWrapper.GetLastError    PROCEDURE()
  CODE
  RETURN cz_GetLastError()

ZipApiWrapper.CreateDirectory PROCEDURE(*CSTRING lpPathName)
  COMPILE('**u**',_USTRING_)
WideName                        STRING(CZ_NAME_SIZE * 2),AUTO
  **u**
  CODE
  COMPILE('**u**',_USTRING_)
  IF SELF.Utf8Names
    IF NOT cz_ToWide(lpPathName, WideName) THEN RETURN FALSE.
    RETURN cz_CreateDirectoryW(ADDRESS(WideName), CZ_NULL)
  END
  **u**
  RETURN cz_CreateDirectory(ADDRESS(lpPathName), CZ_NULL)

ZipApiWrapper.DeleteFile  PROCEDURE(*CSTRING lpFileName)
  COMPILE('**u**',_USTRING_)
WideName                    STRING(CZ_NAME_SIZE * 2),AUTO
  **u**
  CODE
  COMPILE('**u**',_USTRING_)
  IF SELF.Utf8Names
    IF NOT cz_ToWide(lpFileName, WideName) THEN RETURN FALSE.
    RETURN cz_DeleteFileW(ADDRESS(WideName))
  END
  **u**
  RETURN cz_DeleteFile(lpFileName)

! Sets the modified date of an open file from a ZIP (DOS) date and time, which
! is local time. The summer time rule of that date is used, not today's.
! Returns FALSE, and changes nothing, if the date is not valid.
ZipApiWrapper.SetFileDosTime  PROCEDURE(LONG hFile, ULONG DosDateTime)
FileTime                        STRING(8)       ! FILETIME
LocalTime                       STRING(16)      ! SYSTEMTIME
UtcTime                         STRING(16)      ! SYSTEMTIME
  CODE
  IF cz_DosDateTimeToFileTime(BAND(BSHIFT(DosDateTime, -16), 0FFFFh), BAND(DosDateTime, 0FFFFh), ADDRESS(FileTime)) = 0 THEN RETURN FALSE.
  IF cz_FileTimeToSystemTime(ADDRESS(FileTime), ADDRESS(LocalTime)) = 0 THEN RETURN FALSE.
  IF cz_TzSpecificLocalTimeToSystemTime(CZ_NULL, ADDRESS(LocalTime), ADDRESS(UtcTime)) = 0 THEN RETURN FALSE.
  IF cz_SystemTimeToFileTime(ADDRESS(UtcTime), ADDRESS(FileTime)) = 0 THEN RETURN FALSE.
  RETURN cz_SetFileTime(hFile, CZ_NULL, CZ_NULL, ADDRESS(FileTime))

! Returns the modified date and time of an open file or folder as ZIP (DOS) local
! time. The summer time rule of that date is used, not today's. ZIP dates run from
! 1980 to 2107: an earlier or later date gives the nearest one. Returns 0 on failure.
ZipApiWrapper.GetFileDosTime  PROCEDURE(LONG hFile)
FileTime                        STRING(8)       ! FILETIME
UtcTime                         STRING(16)      ! SYSTEMTIME
LocalTime                       GROUP           ! SYSTEMTIME
wYear                             USHORT
wMonth                            USHORT
wDayOfWeek                        USHORT
wDay                              USHORT
wHour                             USHORT
wMinute                           USHORT
wSecond                           USHORT
wMilliseconds                     USHORT
                                END
  CODE
  IF cz_GetFileTime(hFile, CZ_NULL, CZ_NULL, ADDRESS(FileTime)) = 0 THEN RETURN 0.
  IF cz_FileTimeToSystemTime(ADDRESS(FileTime), ADDRESS(UtcTime)) = 0 THEN RETURN 0.
  IF cz_SystemTimeToTzSpecificLocalTime(CZ_NULL, ADDRESS(UtcTime), ADDRESS(LocalTime)) = 0 THEN RETURN 0.
  IF LocalTime.wYear < 1980 THEN RETURN 00210000h.        ! 1 January 1980, 00:00:00
  IF LocalTime.wYear > 2107 THEN RETURN 0FF9FBF7Dh.       ! 31 December 2107, 23:59:58
  RETURN BSHIFT(LocalTime.wYear - 1980, 25) + BSHIFT(LocalTime.wMonth, 21) + BSHIFT(LocalTime.wDay, 16) + |
         BSHIFT(LocalTime.wHour, 11) + BSHIFT(LocalTime.wMinute, 5) + BSHIFT(LocalTime.wSecond, -1)

! Returns the file attributes, or -1 if the file does not exist
ZipApiWrapper.GetFileAttributes   PROCEDURE(*CSTRING lpFileName)
  COMPILE('**u**',_USTRING_)
WideName                            STRING(CZ_NAME_SIZE * 2),AUTO
  **u**
  CODE
  COMPILE('**u**',_USTRING_)
  IF SELF.Utf8Names
    IF NOT cz_ToWide(lpFileName, WideName) THEN RETURN -1.
    RETURN cz_GetFileAttributesW(ADDRESS(WideName))
  END
  **u**
  RETURN cz_GetFileAttributes(lpFileName)

ZipApiWrapper.ReplaceFile PROCEDURE(*CSTRING lpReplacedFileName, *CSTRING lpReplacementFileName, *CSTRING lpBackupFileName, ULONG dwReplaceFlags)
  COMPILE('**u**',_USTRING_)
WideReplaced                STRING(CZ_NAME_SIZE * 2),AUTO
WideReplacement             STRING(CZ_NAME_SIZE * 2),AUTO
WideBackup                  STRING(CZ_NAME_SIZE * 2),AUTO
  **u**
  CODE
  COMPILE('**u**',_USTRING_)
  IF SELF.Utf8Names
    IF NOT cz_ToWide(lpReplacedFileName, WideReplaced) THEN RETURN FALSE.
    IF NOT cz_ToWide(lpReplacementFileName, WideReplacement) THEN RETURN FALSE.
    IF NOT cz_ToWide(lpBackupFileName, WideBackup) THEN RETURN FALSE.
    RETURN cz_ReplaceFileW(ADDRESS(WideReplaced), ADDRESS(WideReplacement), ADDRESS(WideBackup), dwReplaceFlags, CZ_NULL, CZ_NULL)
  END
  **u**
  RETURN cz_ReplaceFile(lpReplacedFileName, lpReplacementFileName, lpBackupFileName, dwReplaceFlags, CZ_NULL, CZ_NULL)

ZipApiWrapper.MoveFileEx  PROCEDURE(*CSTRING lpExistingFileName, *CSTRING lpNewFileName, ULONG dwFlags)
  COMPILE('**u**',_USTRING_)
WideExisting                STRING(CZ_NAME_SIZE * 2),AUTO
WideNew                     STRING(CZ_NAME_SIZE * 2),AUTO
  **u**
  CODE
  COMPILE('**u**',_USTRING_)
  IF SELF.Utf8Names
    IF NOT cz_ToWide(lpExistingFileName, WideExisting) THEN RETURN FALSE.
    IF NOT cz_ToWide(lpNewFileName, WideNew) THEN RETURN FALSE.
    RETURN cz_MoveFileExW(ADDRESS(WideExisting), ADDRESS(WideNew), dwFlags)
  END
  **u**
  RETURN cz_MoveFileEx(lpExistingFileName, lpNewFileName, dwFlags)

! Returns the full path length; 0 or a value >= SIZE(lpBuffer) means failure
ZipApiWrapper.GetFullPathName PROCEDURE(*CSTRING lpFileName, *CSTRING lpBuffer)
  COMPILE('**u**',_USTRING_)
WideName                        STRING(CZ_NAME_SIZE * 2),AUTO
WidePath                        STRING(FILE:MaxFilePath * 2 + 2),AUTO
WideLen                         ULONG,AUTO
  **u**
  CODE
  COMPILE('**u**',_USTRING_)
  IF SELF.Utf8Names
    IF NOT cz_ToWide(lpFileName, WideName) THEN RETURN 0.
    WideLen = cz_GetFullPathNameW(ADDRESS(WideName), FILE:MaxFilePath + 1, ADDRESS(WidePath), CZ_NULL)
    IF WideLen = 0 THEN RETURN 0.
    IF WideLen > FILE:MaxFilePath THEN RETURN SIZE(lpBuffer).        ! The path is too long
    IF NOT cz_FromWide(WidePath, lpBuffer) THEN RETURN 0.
    RETURN LEN(lpBuffer)
  END
  **u**
  RETURN cz_GetFullPathName(lpFileName, SIZE(lpBuffer), lpBuffer, CZ_NULL)

!--------------------------------------------------------------------
! UpperCase - Makes a name upper case the way Windows compares file names
!
! Unlike UPPER() this includes accented letters. A letter stays as it is when the
! code page does not have its capital. CharUpperBuffA would use a similar letter:
! on the Arabic code page it turns both e-acute and e-grave into E, which would
! make two different files look the same.
!
! The length never changes, but while names are UTF-8 a few letters make the text shorter:
! see cz_Utf8UpperCase. Bytes that are not a valid character stay as they are.
!--------------------------------------------------------------------
ZipApiWrapper.UpperCase   PROCEDURE(*CSTRING AnyName)
Wide                        STRING(4),AUTO                          ! One character in UTF-16
Capital                     CSTRING(9)
NameLen                     LONG,AUTO
CharLen                     LONG,AUTO
WideLen                     LONG,AUTO
i                           LONG(1)
  CODE
  COMPILE('**u**',_USTRING_)
  IF SELF.Utf8Names
    cz_Utf8UpperCase(AnyName)
    RETURN
  END
  **u**
  NameLen = LEN(AnyName)
  LOOP WHILE i <= NameLen
    CharLen = 1
    CASE VAL(AnyName[i])
    OF 97 TO 122                                                    ! a to z
      AnyName[i] = CHR(VAL(AnyName[i]) - 32)
    OF 128 TO 255
      DO OtherCharacter
    END
    i += CharLen
  END

OtherCharacter ROUTINE
  IF cz_IsDBCSLeadByte(VAL(AnyName[i]))
    CharLen = 2
  ELSIF cz_GetACP() = CZ_CP_UTF8
    CASE VAL(AnyName[i])
    OF 0C2h TO 0DFh
      CharLen = 2
    OF 0E0h TO 0EFh
      CharLen = 3
    OF 0F0h TO 0F4h
      CharLen = 4
    END
  END
  IF i + CharLen - 1 > NameLen
    CharLen = 1
  ELSIF CharLen > 1 AND VAL(AnyName[i+1]) < 40h                     ! Never a second byte
    CharLen = 1
  END
  ! 8 = MB_ERR_INVALID_CHARS
  WideLen = cz_MultiByteToWideChar(CZ_CP_ACP, 8, ADDRESS(AnyName) + i - 1, CharLen, ADDRESS(Wide), 2)
  IF WideLen > 0
    cz_CharUpperBuff(ADDRESS(Wide), WideLen)
    IF SELF.WideToName(CZ_CP_ACP, ADDRESS(Wide), WideLen, Capital) AND LEN(Capital) = CharLen
      AnyName[i : i+CharLen-1] = Capital
    END
  ELSIF NOT cz_IsDBCSLeadByte(VAL(AnyName[i]))
    CharLen = 1                                                     ! UTF-8: the next byte can be a letter
  END

! TRUE if the Windows code page has characters of more than one byte: Japanese, Chinese, Korean or UTF-8
ZipApiWrapper.IsMultiByte PROCEDURE()
CodePageInfo                GROUP                                   ! CPINFO
MaxCharSize                   ULONG
DefaultChar                   STRING(2)
LeadByte                      STRING(12)
Padding                       STRING(2)
                            END
  CODE
  COMPILE('**u**',_USTRING_)
  IF SELF.Utf8Names THEN RETURN TRUE.
  **u**
  IF NOT cz_GetCPInfo(CZ_CP_ACP, ADDRESS(CodePageInfo)) THEN RETURN TRUE.    ! Not known: be strict
  RETURN CHOOSE(CodePageInfo.MaxCharSize > 1, TRUE, FALSE)

!--------------------------------------------------------------------
! IsCharStart - Tells if the byte at a position is the start of a character
!
! On Japanese, Chinese and Korean code pages the second byte of a character can
! have the value of a backslash or a |. Every search for one of those must use
! this method, or FindText, LastBackslash or EndsInBackslash. The second byte is
! never below 40h, so slashes, dots and colons can be searched for in the normal way.
!
! The bytes just before Pos that can be a first byte are counted: whatever comes
! before them ends a character, so they pair up from there, and with an odd
! number the last one belongs with the byte at Pos.
!
! Returns:
!   FALSE for the second byte of a character, otherwise TRUE
!--------------------------------------------------------------------
ZipApiWrapper.IsCharStart PROCEDURE(STRING AnyText, LONG Pos)
i                       LONG,AUTO
  CODE
  IF VAL(AnyText[Pos]) < 40h THEN RETURN TRUE.
  COMPILE('**u**',_USTRING_)
  IF SELF.Utf8Names THEN RETURN CHOOSE(BAND(VAL(AnyText[Pos]), 0C0h) <> 80h, TRUE, FALSE).
  **u**
  i = Pos - 1
  LOOP WHILE i > 0
    IF VAL(AnyText[i]) < 81h THEN BREAK.             ! Never a first byte: no need to ask Windows
    IF NOT cz_IsDBCSLeadByte(VAL(AnyText[i])) THEN BREAK.
    i -= 1
  END
  RETURN CHOOSE((Pos - 1 - i) % 2 = 0, TRUE, FALSE)

! INSTRING for whole characters: position of Find in AnyText from Start on, or 0
ZipApiWrapper.FindText    PROCEDURE(STRING Find, STRING AnyText, LONG Start=1)
Pos                     LONG,AUTO
  CODE
  Pos = Start - 1
  LOOP
    Pos = INSTRING(Find, AnyText, 1, Pos + 1)
    IF Pos = 0 THEN RETURN 0.
    IF NOT SELF.IsCharStart(AnyText, Pos) THEN CYCLE.
    ! The match must not end inside a character either
    IF Pos + LEN(Find) > LEN(AnyText) THEN RETURN Pos.
    IF SELF.IsCharStart(AnyText, Pos + LEN(Find)) THEN RETURN Pos.
  END

! Position of the last backslash in a path, or 0
ZipApiWrapper.LastBackslash PROCEDURE(STRING Path)
i                       LONG,AUTO
  CODE
  LOOP i = LEN(Path) TO 1 BY -1
    IF Path[i] = '\' AND SELF.IsCharStart(Path, i) THEN RETURN i.
  END
  RETURN 0

! TRUE if the last character is a backslash. Trailing spaces count: CLIP a STRING first
ZipApiWrapper.EndsInBackslash PROCEDURE(STRING Path)
  CODE
  IF LEN(Path) = 0 THEN RETURN FALSE.
  IF Path[LEN(Path)] <> '\' THEN RETURN FALSE.
  RETURN SELF.IsCharStart(Path, LEN(Path))

! Position of the character after the one that starts at Pos
ZipApiWrapper.NextChar    PROCEDURE(*CSTRING AnyText, LONG Pos)
First                   LONG,AUTO
CharLen                 LONG(1)
i                       LONG,AUTO
  CODE
  COMPILE('**u**',_USTRING_)
  IF SELF.Utf8Names THEN RETURN Pos + cz_Utf8CharLen(AnyText, Pos).
  **u**
  First = VAL(AnyText[Pos])
  IF First < 80h THEN RETURN Pos + 1.
  IF cz_IsDBCSLeadByte(First)
    IF VAL(AnyText[Pos + 1]) >= 40h THEN CharLen = 2.        ! Otherwise an invalid byte, or the end of the text
  ELSIF First >= 0C2h AND cz_GetACP() = CZ_CP_UTF8
    CharLen = CHOOSE(First < 0E0h, 2, CHOOSE(First < 0F0h, 3, 4))
    LOOP i = 1 TO CharLen - 1
      IF BAND(VAL(AnyText[Pos + i]), 0C0h) <> 80h            ! Not a valid character
        CharLen = 1
        BREAK
      END
    END
  END
  RETURN Pos + CharLen

ZipApiWrapper.GetCurrentDirectory PROCEDURE(ULONG nBufferLength, *CSTRING lpBuffer)
RetValue                            ULONG
  COMPILE('**u**',_USTRING_)
WidePath                            STRING(FILE:MaxFilePath * 2 + 2),AUTO
  **u**
  CODE
  COMPILE('**u**',_USTRING_)
  IF SELF.Utf8Names
    RetValue = cz_GetCurrentDirectoryW(FILE:MaxFilePath + 1, ADDRESS(WidePath))
    IF RetValue = 0 OR RetValue > FILE:MaxFilePath THEN RETURN 0.
    IF NOT cz_FromWide(WidePath, lpBuffer) THEN RETURN 0.
    RETURN LEN(lpBuffer)
  END
  **u**
  RetValue = cz_GetCurrentDirectory(nBufferLength, lpBuffer)
  IF RetValue = 0  !Is this an error?
    SELF.Trace('ZipApiWrapper: GetCurrentDirectory error')
  END
  RETURN RetValue

ZipApiWrapper.ODS PROCEDURE(*CSTRING lpOutputString)
  COMPILE('**u**',_USTRING_)
WideText            STRING(LEN(lpOutputString) * 2 + 2),AUTO
  **u**
  CODE
  COMPILE('**u**',_USTRING_)
  IF SELF.Utf8Names AND cz_ToWide(lpOutputString, WideText)
    cz_OutputDebugStringW(ADDRESS(WideText))
    RETURN
  END
  **u**
  cz_ODS(lpOutputString)

! ThreadID must be a Windows handle, not a Clarion thread number (THREAD()).
! dwMilliseconds defaults to -1 (INFINITE).
! Returns 0 when signalled, 258 on timeout, -1 on failure.
ZipApiWrapper.WaitForThread   PROCEDURE(LONG ThreadID, LONG dwMilliseconds=-1)
  CODE
  RETURN cz_WaitForThread(ThreadID, dwMilliseconds)

ZipApiWrapper.Sleep   PROCEDURE(ULONG dwMilliseconds)
  CODE
  cz_Sleep(dwMilliseconds)

ZipApiWrapper.GetFileSize PROCEDURE(*LONG hFile)
lpFileSizeHigh              LONG
  CODE
  RETURN cz_GetFileSize(hFile, lpFileSizeHigh)

! Returns the exact size of an open file, also above 4 GB, or -1 on failure
ZipApiWrapper.GetFileSize64   PROCEDURE(LONG hFile)
FileSize                        GROUP           ! LARGE_INTEGER
Low                               ULONG
High                              ULONG
                                END
  CODE
  IF cz_GetFileSizeEx(hFile, ADDRESS(FileSize)) = 0 THEN RETURN -1.
  RETURN FileSize.High * 4294967296.0 + FileSize.Low

! Moves back to the start of an open file. Returns FALSE on failure
ZipApiWrapper.RewindFile  PROCEDURE(LONG hFile)
  CODE
  RETURN CHOOSE(cz_SetFilePointer(hFile, 0, CZ_NULL, 0) = 0, TRUE, FALSE)

! Moves to a position in an open file, counted from 0, also above 4 GB. Returns FALSE on failure
ZipApiWrapper.SeekFile    PROCEDURE(LONG hFile, REAL Position)
High                        LONG,AUTO
Low                         ULONG,AUTO
  CODE
  High = INT(Position / 4294967296.0)
  Low  = Position - High * 4294967296.0
  RETURN CHOOSE(cz_SetFilePointerEx(hFile, Low, High, CZ_NULL, 0) <> 0, TRUE, FALSE)

! Ends an open file at the current position. Returns FALSE on failure
ZipApiWrapper.TruncateFile    PROCEDURE(LONG hFile)
  CODE
  RETURN CHOOSE(cz_SetEndOfFile(hFile) <> 0, TRUE, FALSE)

! Returns the number of names (hard links) an open file has, or 0 if that is not known
ZipApiWrapper.GetFileLinks    PROCEDURE(LONG hFile)
Info                            GROUP           ! BY_HANDLE_FILE_INFORMATION
Attributes                        ULONG
FileDates                         ULONG,DIM(6)
VolumeSerial                      ULONG
SizeHigh                          ULONG
SizeLow                           ULONG
Links                             ULONG
IndexHigh                         ULONG
IndexLow                          ULONG
                                END
  CODE
  IF cz_GetFileInformationByHandle(hFile, ADDRESS(Info)) = 0 THEN RETURN 0.
  RETURN Info.Links

ZipApiWrapper.FlushFileBuffers    PROCEDURE(LONG hFile)
  CODE
  RETURN cz_FlushFileBuffers(hFile)
  
ZipApiWrapper.MemCpy  PROCEDURE(*String Dest,*String Source,LONG nCount)
RetValue                LONG
  CODE
  RetValue = cz_memcpy(Address(Dest), Address(Source) ,nCount)
  IF RetValue = 0
    SELF.Trace('ZipApiWrapper: MemCpy error: Memory copy failed')
  END
  RETURN RetValue
  
  
ZipApiWrapper.Trace   PROCEDURE(STRING pmsg)
cmsg                    CSTRING(LEN(CLIP(pmsg)) + 1)
  CODE
  ! Only log if debug mode is on
  COMPILE('TraceOn',CZ_TRACEON=1)
  CMsg = pmsg
  SELF.ODS(CMsg)
  !TraceOn

  COMPILE('**u**',_USTRING_)
!--------------------------------------------------------------------
! Names in UTF-8, for ZipToolsWClass
!--------------------------------------------------------------------
! UTF-8 to UTF-16 with a null at the end. FALSE if the name is not valid or does not fit
cz_ToWide PROCEDURE(*CSTRING Utf8Name, *STRING WideName)
  CODE
  ! 8 = MB_ERR_INVALID_CHARS
  RETURN CHOOSE(cz_MultiByteToWideChar(CZ_CP_UTF8, 8, ADDRESS(Utf8Name), -1, ADDRESS(WideName), SIZE(WideName) / 2) > 0, TRUE, FALSE)

! UTF-16 that ends in a null to UTF-8. FALSE, and a blank name, if it is not valid or does not fit
cz_FromWide PROCEDURE(*STRING WideName, *CSTRING Utf8Name)
  CODE
  ! 80h = WC_ERR_INVALID_CHARS
  IF cz_WideCharToMultiByte(CZ_CP_UTF8, 80h, ADDRESS(WideName), -1, ADDRESS(Utf8Name), SIZE(Utf8Name), CZ_NULL, CZ_NULL) > 0 THEN RETURN TRUE.
  Utf8Name = ''
  RETURN FALSE

! Number of bytes of the character that starts at Pos; 1 for a byte that does not start a valid one
cz_Utf8CharLen PROCEDURE(*CSTRING AnyText, LONG Pos)
First           LONG,AUTO
CharLen         LONG,AUTO
i               LONG,AUTO
  CODE
  First = VAL(AnyText[Pos])
  IF First < 0C2h THEN RETURN 1.
  CharLen = CHOOSE(First < 0E0h, 2, CHOOSE(First < 0F0h, 3, 4))
  LOOP i = 1 TO CharLen - 1                      ! Stops at the end of the text: a null does not match
    IF BAND(VAL(AnyText[Pos + i]), 0C0h) <> 80h THEN RETURN 1.
  END
  RETURN CharLen

! Part of UpperCase. In UTF-8 a few letters have 2 bytes and their capital 3, or the other
! way round. Both become the one of 2 bytes, so the text can get shorter, but never longer:
! use the result only to compare it with another one, not for positions in the name itself
cz_Utf8UpperCase PROCEDURE(*CSTRING AnyName)
Wide            STRING(4),AUTO                   ! One character in UTF-16
Capital         STRING(4),AUTO
NameLen         LONG,AUTO
CharLen         LONG,AUTO
CapitalLen      LONG,AUTO
WideLen         LONG,AUTO
j               LONG,AUTO
i               LONG(1)
  CODE
  NameLen = LEN(AnyName)
  LOOP WHILE i <= NameLen
    CharLen = 1
    CASE VAL(AnyName[i])
    OF 97 TO 122                                 ! a to z
      AnyName[i] = CHR(VAL(AnyName[i]) - 32)
    OF 0C2h TO 0F4h
      CharLen = cz_Utf8CharLen(AnyName, i)
      WideLen = cz_MultiByteToWideChar(CZ_CP_UTF8, 8, ADDRESS(AnyName) + i - 1, CharLen, ADDRESS(Wide), 2)
      IF WideLen > 0
        cz_CharUpperBuff(ADDRESS(Wide), WideLen)
        CapitalLen = cz_WideCharToMultiByte(CZ_CP_UTF8, 0, ADDRESS(Wide), WideLen, ADDRESS(Capital), SIZE(Capital), CZ_NULL, CZ_NULL)
        IF CharLen = 3 AND CapitalLen = 3 AND VAL(Capital[1]) = 0E2h AND VAL(Capital[2]) = 0B1h
          ! U+2C40 to U+2C7F, where the capitals of 3 bytes are whose small letter has 2
          cz_CharLowerBuff(ADDRESS(Wide), WideLen)
          IF cz_WideCharToMultiByte(CZ_CP_UTF8, 0, ADDRESS(Wide), WideLen, CZ_NULL, 0, CZ_NULL, CZ_NULL) = 2
            CapitalLen = cz_WideCharToMultiByte(CZ_CP_UTF8, 0, ADDRESS(Wide), WideLen, ADDRESS(Capital), SIZE(Capital), CZ_NULL, CZ_NULL)
          END
        END
        IF CapitalLen > 0 AND CapitalLen <= CharLen
          AnyName[i : i+CapitalLen-1] = Capital[1 : CapitalLen]
          IF CapitalLen < CharLen
            LOOP j = i + CharLen TO NameLen + 1  ! With the null at the end
              AnyName[j - CharLen + CapitalLen] = AnyName[j]
            END
            NameLen -= CharLen - CapitalLen
            CharLen = CapitalLen
          END
        END
      END
    END
    i += CharLen
  END

! Part of zipOpen and unzOpen: they only take names in the Windows code page. The file
! is opened here, and the ZIP DLL gets functions that read and write it. The DLL closes
! it, also when it cannot use the ZIP. Returns the handle, or 0
cz_OpenByName PROCEDURE(*CSTRING ZipFileName, LONG appendmode, BYTE reading)
WideName        STRING(CZ_NAME_SIZE * 2),AUTO
WideMode        STRING(8),AUTO
FileFuncs       GROUP                            ! zlib_filefunc64_def; the DLL copies it
OpenFunc          LONG
ReadFunc          LONG
WriteFunc         LONG
TellFunc          LONG
SeekFunc          LONG
CloseFunc         LONG
ErrorFunc         LONG
Opaque            LONG
                END
  CODE
  IF NOT cz_ToWide(ZipFileName, WideName) THEN RETURN 0.
  IF reading
    WideMode = 'r<0>b<0><0><0>'
  ELSIF appendmode = CZ_ZIP_APPEND_STATUS_CREATE
    WideMode = 'w<0>b<0><0><0>'
  ELSE
    WideMode = 'r<0>+<0>b<0><0><0>'
  END
  FileFuncs.Opaque = cz_wfopen(ADDRESS(WideName), ADDRESS(WideMode))
  IF FileFuncs.Opaque = 0 THEN RETURN 0.
  FileFuncs.OpenFunc  = ADDRESS(cz_cbOpen)
  FileFuncs.ReadFunc  = ADDRESS(cz_cbRead)
  FileFuncs.WriteFunc = ADDRESS(cz_cbWrite)
  FileFuncs.SeekFunc  = ADDRESS(cz_cbSeek)
  FileFuncs.TellFunc  = fp_ftelli64
  FileFuncs.CloseFunc = fp_fclose
  FileFuncs.ErrorFunc = fp_ferror
  IF reading THEN RETURN cz_unzOpen2_64(ADDRESS(ZipFileName), ADDRESS(FileFuncs)).
  RETURN cz_zipOpen2_64(ADDRESS(ZipFileName), appendmode, CZ_NULL, ADDRESS(FileFuncs))

cz_cbOpen PROCEDURE(LONG opaque, LONG filename, LONG mode)
  CODE
  RETURN opaque                                  ! The file is open already

cz_cbRead PROCEDURE(LONG opaque, LONG stream, LONG buffer, LONG size)
  CODE
  RETURN cz_fread(buffer, 1, size, stream)

cz_cbWrite PROCEDURE(LONG opaque, LONG stream, LONG buffer, LONG size)
  CODE
  RETURN cz_fwrite(buffer, 1, size, stream)

cz_cbSeek PROCEDURE(LONG opaque, LONG stream, LONG offsetlow, LONG offsethigh, LONG origin)
  CODE
  RETURN cz_fseeki64(stream, offsetlow, offsethigh, origin)
  **u**
