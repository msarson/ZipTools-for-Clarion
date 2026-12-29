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
              cz_zipWriteInFileInZip(LONG zipHandle, LONG pBuf, ULONG len),LONG,PASCAL,RAW,DLL(_fp_)
              cz_zipCloseFileInZipRaw(LONG zipFile, LONG uncompressed_size, ULONG crc32),LONG,PASCAL,RAW,DLL(_fp_)
              cz_zipCloseFileInZip(LONG zipFile),LONG,PROC,PASCAL,RAW,DLL(_fp_)
              cz_zipClose(LONG zipFile, LONG lpglobal_comment),LONG,PASCAL,RAW,PROC,DLL(_fp_)
              cz_zipOpenNewFileInZip(LONG zipFile, LONG lpfilename, LONG zipfi, LONG lpextrafield_local, ULONG size_extrafield_local, LONG lpextrafield_global, ULONG size_extrafield_global, LONG lpcomment, LONG method, LONG level),LONG,PROC,PASCAL,RAW,DLL(_fp_)
              cz_zipOpenNewFileInZip2(LONG zipFile, LONG lpfilename, LONG zipfi, LONG lpextrafield_local, ULONG size_extrafield_local, LONG lpextrafield_global, ULONG size_extrafield_global, LONG lpcomment, LONG method, LONG level, LONG raw, LONG windowBits, LONG memLevel, LONG strategy),LONG,PASCAL,RAW,DLL(_fp_)
              cz_zipOpenNewFileInZip3(LONG zipFile, LONG lpfilename, LONG zipfi, LONG lpextralield_local, LONG size_extrafield_local, LONG lpextrafield_global, LONG size_extrafield_global, LONG lpcomment, LONG method, LONG level, LONG raw, LONG windowBits, LONG memLevel, LONG strategy, LONG lppassword, ULONG crcForCrypting),LONG,PASCAL,RAW,DLL(_fp_)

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

!================================================================
! ZLIB CORE COMPRESSION API
!================================================================
              cz_deflateInit2_(LONG strm, LONG level, LONG method, LONG windowBits, LONG memLevel, LONG strategy, *CSTRING version, LONG stream_size),LONG,PASCAL,RAW,DLL(_fp_)
              cz_deflate(LONG strm, LONG flush),LONG,PASCAL,RAW,DLL(_fp_)
              cz_deflateEnd(LONG strm),LONG,PROC,PASCAL,RAW,DLL(_fp_)
              cz_crc32(ULONG crc, LONG buf, ULONG len),ULONG,PASCAL,RAW,DLL(_fp_)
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
              cz_GetFileAttributes(*CSTRING lpFileName),LONG,PASCAL,RAW,NAME('GetFileAttributesA')
              cz_ReplaceFile(*CSTRING lpReplacedFileName, *CSTRING lpReplacementFileName, *CSTRING lpBackupFileName, ULONG dwReplaceFlags, LONG lpExclude, LONG lpReserved),BOOL,PASCAL,RAW,NAME('ReplaceFileA')
              cz_MoveFileEx(*CSTRING lpExistingFileName, *CSTRING lpNewFileName, ULONG dwFlags),BOOL,PASCAL,RAW,NAME('MoveFileExA')
              cz_GetFullPathName(*CSTRING lpFileName, ULONG nBufferLength, *CSTRING lpBuffer, LONG lpFilePart),ULONG,PASCAL,RAW,NAME('GetFullPathNameA')
              cz_GetCurrentDirectory(ULONG nBufferLength, *CSTRING lpBuffer),ULONG,PROC,PASCAL,RAW,NAME('GetCurrentDirectoryA')
              cz_ODS(*CSTRING lpOutputString),RAW,PASCAL,NAME('OutputDebugStringA')
              cz_WaitForThread(LONG hHandle, LONG dwMilliseconds),LONG,PROC,PASCAL,NAME('WaitForSingleObject')
              cz_Sleep(ULONG dwMilliseconds),PASCAL,RAW,NAME('Sleep')
              cz_GetFileSize(*LONG hFile),ULONG,PASCAL,RAW,NAME('GetFileSize')
              cz_FlushFileBuffers(LONG hFile),BOOL,PROC,PASCAL,RAW,NAME('FlushFileBuffers')
              cz_memcpy(LONG lpDest,LONG lpSource,LONG nCount),LONG,PROC,NAME('_memcpy')
              cz_GetFileSize(LONG hFile, LONG lpFileSizeHigh),ULONG,PASCAL,RAW,NAME('GetFileSize')
              cz_LoadLibrary(*cstring lpLibFileName), long, pascal, raw, name('LoadLibraryA'), dll(1)
              cz_GetProcAddress(ulong hModule, *cstring lpProcName), ulong, pascal, raw, name('GetProcAddress'), dll(1)
            END
            
          END

  INCLUDE('ZipApiWrapper.inc'),ONCE

!================================================================
! Function pointer definitions for zlibwapi dynamic loading
!================================================================
hZlibWapi     unsigned
hZlib1    unsigned
fp_zipOpen    UNSIGNED,NAME('cz_zipOpen')
fp_zipWriteInFileInZip    UNSIGNED,NAME('cz_zipWriteInFileInZip')
fp_zipCloseFileInZipRaw   UNSIGNED,NAME('cz_zipCloseFileInZipRaw')
fp_zipCloseFileInZip  UNSIGNED,NAME('cz_zipCloseFileInZip')
fp_zipClose   UNSIGNED,NAME('cz_zipClose')
fp_zipOpenNewFileInZip    UNSIGNED,NAME('cz_zipOpenNewFileInZip')
fp_zipOpenNewFileInZip2   UNSIGNED,NAME('cz_zipOpenNewFileInZip2')
fp_zipOpenNewFileInZip3   UNSIGNED,NAME('cz_zipOpenNewFileInZip3')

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

!================================================================
! Binding guard. The handles and pointers above are shared by every thread in
! the process, so they are bound once, under BindLock, and never cleared.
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
  IF Self.LoadLibs() <> LEVEL:BENIGN
    HALT(0,'ZipApiWrapper: Failed to load zlibwapi.dll')
  END
  ! Nothing to initialize

!--------------------------------------------------------------------
! Destructor - Class destructor
!--------------------------------------------------------------------
ZipApiWrapper.Destruct    PROCEDURE()
  CODE
  ! Nothing to clean up

ZipApiWrapper.LoadLibs PROCEDURE()!,LONG
cName     CSTRING(64)
Result    LONG

  CODE
  IF LibsBound THEN RETURN LEVEL:Benign.

  ! Still NULL only when a global object is constructed before BindLockInit;
  ! that happens during program start, when there is just one thread.
  IF BindLock &= NULL
    BindLock &= NewCriticalSection()
  END
  BindLock.Wait()
  IF LibsBound                           ! another thread bound them while we waited
    BindLock.Release()
    RETURN LEVEL:Benign
  END

  IF hZlibWapi = 0
    cName = 'zlibwapi.dll'
    hZlibWapi = cz_LoadLibrary(cName)
    IF hZlibWapi = 0
      Self.Trace('LoadLibs: Failed to load ' & CLIP(cName))
      BindLock.Release()
      RETURN LEVEL:Notify
    END
  END

  IF hZlib1 = 0
    cName = 'zlib1.dll'
    hZlib1 = cz_LoadLibrary(cName)
    ! may still be 0 on older ST installs
  END

  Result = LEVEL:Benign

  ! ---------------- ZIP API (minizip functions, always in zlibwapi.dll)
  Result = Self.BindFunc(fp_zipOpen,                  hZlibWapi, 'zipOpen', Result)
  Result = Self.BindFunc(fp_zipWriteInFileInZip,      hZlibWapi, 'zipWriteInFileInZip', Result)
  Result = Self.BindFunc(fp_zipCloseFileInZipRaw,     hZlibWapi, 'zipCloseFileInZipRaw', Result)
  Result = Self.BindFunc(fp_zipCloseFileInZip,        hZlibWapi, 'zipCloseFileInZip', Result)
  Result = Self.BindFunc(fp_zipClose,                 hZlibWapi, 'zipClose', Result)
  Result = Self.BindFunc(fp_zipOpenNewFileInZip,      hZlibWapi, 'zipOpenNewFileInZip', Result)
  Result = Self.BindFunc(fp_zipOpenNewFileInZip2,     hZlibWapi, 'zipOpenNewFileInZip2', Result)
  Result = Self.BindFunc(fp_zipOpenNewFileInZip3,     hZlibWapi, 'zipOpenNewFileInZip3', Result)

  ! ---------------- UNZIP API (minizip functions, always in zlibwapi.dll)
  Result = Self.BindFunc(fp_unzOpen,                  hZlibWapi, 'unzOpen', Result)
  Result = Self.BindFunc(fp_unzClose,                 hZlibWapi, 'unzClose', Result)
  Result = Self.BindFunc(fp_unzGetGlobalInfo,         hZlibWapi, 'unzGetGlobalInfo', Result)
  Result = Self.BindFunc(fp_unzGoToFirstFile,         hZlibWapi, 'unzGoToFirstFile', Result)
  Result = Self.BindFunc(fp_unzGoToNextFile,          hZlibWapi, 'unzGoToNextFile', Result)
  Result = Self.BindFunc(fp_unzOpenCurrentFilePassword,hZlibWapi,'unzOpenCurrentFilePassword', Result)
  Result = Self.BindFunc(fp_unzGetCurrentFileInfo,    hZlibWapi, 'unzGetCurrentFileInfo', Result)
  Self.BindFunc(fp_unzGetCurrentFileInfo64,           hZlibWapi, 'unzGetCurrentFileInfo64', Result)   ! Optional: older DLLs do not have it
  Result = Self.BindFunc(fp_unzOpenCurrentFile,       hZlibWapi, 'unzOpenCurrentFile', Result)
  Result = Self.BindFunc(fp_unzReadCurrentFile,       hZlibWapi, 'unzReadCurrentFile', Result)
  Result = Self.BindFunc(fp_unzCloseCurrentFile,      hZlibWapi, 'unzCloseCurrentFile', Result)

  ! ---------------- CORE ZLIB API (prefer zlib1.dll, fallback to zlibwapi.dll)
  Result = Self.BindCoreFunc(fp_deflateInit2_, hZlib1, hZlibWapi, 'deflateInit2_', Result)
  Result = Self.BindCoreFunc(fp_deflate,       hZlib1, hZlibWapi, 'deflate',       Result)
  Result = Self.BindCoreFunc(fp_deflateEnd,    hZlib1, hZlibWapi, 'deflateEnd',    Result)
  Result = Self.BindCoreFunc(fp_crc32,         hZlib1, hZlibWapi, 'crc32',         Result)

  IF Result = LEVEL:Benign
    LibsBound = TRUE                     ! only after every pointer is set
  END
  BindLock.Release()
  RETURN Result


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
  RETURN cz_zipOpen(ZipFileName, appendmode)

ZipApiWrapper.zipWriteInFileInZip PROCEDURE(LONG zipHandle, LONG pBuf, ULONG len)
RetValue                            LONG
  CODE

  RetValue = cz_zipWriteInFileInZip(zipHandle, pBuf, len)
  IF RetValue < 0
    Self.SetError('ZipApiWrapper: zipWriteInFileInZip Buffer Pointer ' & pBuf & ' Len ' & len, RetValue)
  END
  RETURN RetValue


ZipApiWrapper.zipCloseFileInZipRaw    PROCEDURE(LONG zipFile, LONG uncompressed_size, ULONG crc32)
RetValue                                LONG
  CODE
  RetValue = cz_zipCloseFileInZipRaw(zipFile, uncompressed_size, crc32)
  IF RetValue < 0
    Self.SetError('ZipApiWrapper: zipCloseFileInZipRaw', RetValue)
  END
  RETURN RetValue

ZipApiWrapper.zipCloseFileInZip   PROCEDURE(LONG zipFile)
RetValue                            LONG
  CODE
  RetValue = cz_zipCloseFileInZip(zipFile)
  IF RetValue < 0
    SELF.SetError('ZipApiWrapper: zipCloseFileInZip', RetValue)
  END
  RETURN RetValue

ZipApiWrapper.zipClose    PROCEDURE(LONG zipFile, *CSTRING global_comment)
RetValue                    LONG
  CODE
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
! UNZIP API wrapper methods
!--------------------------------------------------------------------
ZipApiWrapper.unzOpen PROCEDURE(*CSTRING ZipFileName)
  CODE
  RETURN cz_unzOpen(ZipFileName)

ZipApiWrapper.unzClose    PROCEDURE(LONG unzFile)
RetValue                    LONG
  CODE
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
  RetValue = cz_unzGoToFirstFile(unzFile)
  ! The DLL reports an archive without entries as damaged
  IF RetValue = CZ_ZIP_BADZIPFILE
    IF cz_unzGetGlobalInfo(unzFile, ADDRESS(GlobalInfo)) = CZ_Z_OK AND GlobalInfo.number_entry = 0
      RetValue = CZ_END_OF_LIST
    END
  END
  RETURN RetValue

ZipApiWrapper.unzGoToNextFile PROCEDURE(LONG unzFile)
  CODE
  RETURN cz_unzGoToNextFile(unzFile)

ZipApiWrapper.unzOpenCurrentFilePassword  PROCEDURE(LONG unzFile, *CSTRING password)
pwdPtr                                      LONG
RetValue                                    LONG
  CODE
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

! Gets the uncompressed size of the current entry, also above 4 GB (Zip64)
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
  UncompressedSize = 0
  IF fp_unzGetCurrentFileInfo64 = 0
    RetValue = SELF.unzGetCurrentFileInfo(unzFile, Info, NoName, 0, CZ_NULL, 0, CZ_NULL, 0)
    IF RetValue = 0 THEN UncompressedSize = Info.uncompressed_size.
  ELSE
    RetValue = cz_unzGetCurrentFileInfo64(unzFile, ADDRESS(Info64), CZ_NULL, 0, CZ_NULL, 0, CZ_NULL, 0)
    IF RetValue = 0 THEN UncompressedSize = Info64.SizeHigh * 4294967296.0 + Info64.SizeLow.
  END
  RETURN RetValue

ZipApiWrapper.unzOpenCurrentFile  PROCEDURE(LONG unzFile)
  CODE
  RETURN cz_unzOpenCurrentFile(unzFile)

ZipApiWrapper.unzReadCurrentFile  PROCEDURE(LONG unzFile, *STRING buf, ULONG len)
  CODE
  RETURN cz_unzReadCurrentFile(unzFile, buf, len)

ZipApiWrapper.unzCloseCurrentFile PROCEDURE(LONG unzFile)
RetValue                            LONG
  CODE
  RetValue = cz_unzCloseCurrentFile(unzFile)
  IF RetValue < 0
    SELF.SetError('ZipApiWrapper: unzCloseCurrentFile error:', RetValue)
  END
  RETURN RetValue

!--------------------------------------------------------------------
! ZLIB CORE COMPRESSION API wrapper methods
!--------------------------------------------------------------------
ZipApiWrapper.deflateInit2_   PROCEDURE(*STRING strm, LONG level, LONG method, LONG windowBits, LONG memLevel, LONG strategy, *CSTRING version, LONG stream_size)
  CODE
  RETURN cz_deflateInit2_(ADDRESS(strm), level, method, windowBits, memLevel, strategy, version, stream_size)

ZipApiWrapper.deflate PROCEDURE(LONG strm, LONG flush)
  CODE
  RETURN cz_deflate(strm, flush)

ZipApiWrapper.deflateEnd  PROCEDURE(*STRING strm)
RetValue                    LONG
  CODE
  RetValue = cz_deflateEnd(ADDRESS(strm))
  IF RetValue < 0
    SELF.SetError('ZipApiWrapper: deflateEnd error:', RetValue)
  END
  RETURN RetValue

ZipApiWrapper.crc32   PROCEDURE(ULONG crc, *STRING buf, ULONG len)
  CODE
  RETURN cz_crc32(crc, ADDRESS(buf), len)

!--------------------------------------------------------------------
! WINDOWS API wrapper methods
!--------------------------------------------------------------------
ZipApiWrapper.CreateFile  PROCEDURE(*CSTRING lpFileName, ULONG dwDesiredAccess, ULONG dwShareMode, <*? lpSecurityAttributes>, ULONG dwCreationDisposition, ULONG dwFlagsAndAttributes, UNSIGNED hTemplateFile)
  CODE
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
  CODE
  RETURN cz_CreateDirectory(ADDRESS(lpPathName), CZ_NULL)

ZipApiWrapper.DeleteFile  PROCEDURE(*CSTRING lpFileName)
  CODE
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

! Returns the file attributes, or -1 if the file does not exist
ZipApiWrapper.GetFileAttributes   PROCEDURE(*CSTRING lpFileName)
  CODE
  RETURN cz_GetFileAttributes(lpFileName)

ZipApiWrapper.ReplaceFile PROCEDURE(*CSTRING lpReplacedFileName, *CSTRING lpReplacementFileName, *CSTRING lpBackupFileName, ULONG dwReplaceFlags)
  CODE
  RETURN cz_ReplaceFile(lpReplacedFileName, lpReplacementFileName, lpBackupFileName, dwReplaceFlags, CZ_NULL, CZ_NULL)

ZipApiWrapper.MoveFileEx  PROCEDURE(*CSTRING lpExistingFileName, *CSTRING lpNewFileName, ULONG dwFlags)
  CODE
  RETURN cz_MoveFileEx(lpExistingFileName, lpNewFileName, dwFlags)

! Returns the full path length; 0 or a value >= SIZE(lpBuffer) means failure
ZipApiWrapper.GetFullPathName PROCEDURE(*CSTRING lpFileName, *CSTRING lpBuffer)
  CODE
  RETURN cz_GetFullPathName(lpFileName, SIZE(lpBuffer), lpBuffer, CZ_NULL)

ZipApiWrapper.GetCurrentDirectory PROCEDURE(ULONG nBufferLength, *CSTRING lpBuffer)
RetValue                            ULONG
  CODE
  RetValue = cz_GetCurrentDirectory(nBufferLength, lpBuffer)
  IF RetValue = 0  !Is this an error?
    SELF.Trace('ZipApiWrapper: GetCurrentDirectory error')
  END
  RETURN RetValue

ZipApiWrapper.ODS PROCEDURE(*CSTRING lpOutputString)
  CODE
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