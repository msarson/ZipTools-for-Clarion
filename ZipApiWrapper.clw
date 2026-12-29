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

!================================================================
! ZLIB CORE COMPRESSION API
!================================================================
              cz_deflateInit2_(LONG strm, LONG level, LONG method, LONG windowBits, LONG memLevel, LONG strategy, *CSTRING version, LONG stream_size),LONG,PASCAL,RAW,DLL(_fp_)
              cz_deflate(LONG strm, LONG flush),LONG,PASCAL,RAW,DLL(_fp_)
              cz_deflateEnd(LONG strm),LONG,PROC,PASCAL,RAW,DLL(_fp_)
              cz_crc32(ULONG crc, LONG buf, ULONG len),ULONG,PASCAL,RAW,DLL(_fp_)
              cz_NormalizeString(LONG NormForm, LONG lpSrcString, LONG cwSrcLength, LONG lpDstString, LONG cwDstLength),LONG,PASCAL,RAW,DLL(_fp_)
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
              cz_LoadLibrary(*cstring lpLibFileName), long, pascal, raw, name('LoadLibraryA'), dll(1)
              cz_FreeLibrary(unsigned hModule), bool, proc, pascal, raw, name('FreeLibrary'), dll(1)
              cz_GetModuleFileName(unsigned hModule, *cstring lpFilename, ulong nSize), ulong, pascal, raw, name('GetModuleFileNameA'), dll(1)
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

hNormaliz     unsigned
fp_NormalizeString    UNSIGNED,NAME('cz_NormalizeString')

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
DllName   CSTRING(20)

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

  hZlibWapi = Self.LoadOneLib('zlibwapi.dll')
  hZlib1    = Self.LoadOneLib('zlib1.dll')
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
  RETURN Result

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

  ! ---------------- Windows function for file names; optional
  IF hNormaliz = 0
    DllName = 'normaliz.dll'
    hNormaliz = cz_LoadLibrary(DllName)
  END
  IF hNormaliz <> 0
    Self.BindFunc(fp_NormalizeString, hNormaliz, 'NormalizeString', Result)
  END


!-------------------------------
! Helper: load a DLL from the program's own folder, or else through the normal
! search. Returns 0 if it is not found or cannot be loaded.
!-------------------------------
ZipApiWrapper.LoadOneLib  PROCEDURE(STRING DllName)!,UNSIGNED
Path      CSTRING(FILE:MaxFilePath+1)
PathLen   LONG,AUTO
hDll      UNSIGNED
  CODE
  PathLen = cz_GetModuleFileName(0, Path, SIZE(Path))
  IF PathLen > 0 AND PathLen < SIZE(Path) - 1
    PathLen = Self.LastBackslash(Path)
    IF PathLen > 0 AND PathLen + LEN(CLIP(DllName)) < SIZE(Path)
      Path = SUB(Path, 1, PathLen) & CLIP(DllName)
      hDll = cz_LoadLibrary(Path)
    END
  END
  IF hDll = 0
    Path = CLIP(DllName)
    hDll = cz_LoadLibrary(Path)
  END
  IF hDll = 0
    Self.Trace('LoadLibs: Failed to load ' & CLIP(DllName))
  END
  RETURN hDll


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
!   filename       - Entry name in the Windows code page
!   zipfi          - Date and attributes
!   method, level  - Compression method and level
!   password       - Blank for no encryption
!   crcForCrypting - CRC of the uncompressed data, needed with a password
!   zip64          - 1 if the entry can be 4 GB or larger, otherwise 0
!   raw            - 1 if the caller writes data that is already compressed with
!                    method and level, and closes with zipCloseFileInZipRaw. The
!                    DLL still encrypts it if there is a password
!
! Returns:
!   0 on success. CZ_ZIP_ERR_NAME if the name cannot be stored correctly, and
!   CZ_ZIP_ERR_DLL if the DLL is not loaded or too old for zip64
!--------------------------------------------------------------------
ZipApiWrapper.zipOpenNewEntry PROCEDURE(LONG zipFile, *CSTRING filename, *zip_fileinfo_s zipfi, LONG method, LONG level, *CSTRING password, ULONG crcForCrypting, LONG zip64, LONG raw=0)
StoredName                      CSTRING(SIZE(filename) * 3 + 1)     ! UTF-8 needs up to 3 bytes for one
NamePtr                         LONG,AUTO
PasswordPtr                     LONG,AUTO
Flags                           ULONG
RetValue                        LONG,AUTO
  CODE
  IF Self.LoadLibs() <> LEVEL:Benign THEN RETURN CZ_ZIP_ERR_DLL.
  IF zip64 AND fp_zipOpenNewFileInZip4_64 = 0 THEN RETURN CZ_ZIP_ERR_DLL.
  IF NOT SELF.ConvertName(CZ_CP_ACP, CZ_CP_UTF8, filename, StoredName) THEN RETURN CZ_ZIP_ERR_NAME.
  IF NOT SELF.IsAscii(StoredName)
    ! Without the flag the name would be read as something else
    IF fp_zipOpenNewFileInZip4 = 0 AND fp_zipOpenNewFileInZip4_64 = 0 THEN RETURN CZ_ZIP_ERR_NAME.
    Flags = CZ_ZIP_FLAG_UTF8
  END

  NamePtr     = CHOOSE(LEN(StoredName) = 0, CZ_NULL, ADDRESS(StoredName))
  PasswordPtr = CHOOSE(LEN(CLIP(password)) = 0, CZ_NULL, ADDRESS(password))
  IF fp_zipOpenNewFileInZip4_64 <> 0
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
  IF FromCodePage = ToCodePage OR SELF.IsAscii(Source)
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

ZipApiWrapper.crc32   PROCEDURE(ULONG crc, *STRING buf, ULONG len)
  CODE
  IF Self.LoadLibs() <> LEVEL:Benign THEN RETURN 0.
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

!--------------------------------------------------------------------
! UpperCase - Makes a name upper case the way Windows compares file names
!
! Unlike UPPER() this includes accented letters. A letter stays as it is when the
! code page does not have its capital. CharUpperBuffA would use a similar letter:
! on the Arabic code page it turns both e-acute and e-grave into E, which would
! make two different files look the same.
!
! The length never changes. Bytes that are not a valid character stay as they are.
!--------------------------------------------------------------------
ZipApiWrapper.UpperCase   PROCEDURE(*CSTRING AnyName)
Wide                        STRING(4),AUTO                          ! One character in UTF-16
Capital                     CSTRING(9)
NameLen                     LONG,AUTO
CharLen                     LONG,AUTO
WideLen                     LONG,AUTO
i                           LONG(1)
  CODE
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