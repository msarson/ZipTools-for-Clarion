!---------------------------------------------------------
! ZipAesClass.clw
!
! Implementation of the ZipAesClass: AES encryption with bcrypt.dll of Windows
!---------------------------------------------------------
          MEMBER
  INCLUDE('CWSYNCHM.INC'),ONCE
          MAP
            MODULE('bcrypt dynamic')
              ca_OpenProvider(LONG phAlgorithm, LONG pszAlgId, LONG pszImplementation, LONG dwFlags),LONG,PASCAL,RAW,DLL(_fp_)
              ca_SetProperty(LONG hObject, LONG pszProperty, LONG pbInput, LONG cbInput, LONG dwFlags),LONG,PASCAL,RAW,DLL(_fp_)
              ca_GenerateKey(LONG hAlgorithm, LONG phKey, LONG pbKeyObject, LONG cbKeyObject, LONG pbSecret, LONG cbSecret, LONG dwFlags),LONG,PASCAL,RAW,DLL(_fp_)
              ca_Encrypt(LONG hKey, LONG pbInput, LONG cbInput, LONG pPaddingInfo, LONG pbIV, LONG cbIV, LONG pbOutput, LONG cbOutput, LONG pcbResult, LONG dwFlags),LONG,PASCAL,RAW,DLL(_fp_)
              ca_DestroyKey(LONG hKey),LONG,PASCAL,RAW,PROC,DLL(_fp_)
              ca_CreateHash(LONG hAlgorithm, LONG phHash, LONG pbHashObject, LONG cbHashObject, LONG pbSecret, LONG cbSecret, LONG dwFlags),LONG,PASCAL,RAW,DLL(_fp_)
              ca_HashData(LONG hHash, LONG pbInput, LONG cbInput, LONG dwFlags),LONG,PASCAL,RAW,DLL(_fp_)
              ca_FinishHash(LONG hHash, LONG pbOutput, LONG cbOutput, LONG dwFlags),LONG,PASCAL,RAW,DLL(_fp_)
              ca_DestroyHash(LONG hHash),LONG,PASCAL,RAW,PROC,DLL(_fp_)
              ca_DeriveKeyPBKDF2(LONG hPrf, LONG pbPassword, LONG cbPassword, LONG pbSalt, LONG cbSalt, LONG IterationsLow, LONG IterationsHigh, LONG pbDerivedKey, LONG cbDerivedKey, LONG dwFlags),LONG,PASCAL,RAW,DLL(_fp_)
              ca_GenRandom(LONG hAlgorithm, LONG pbBuffer, LONG cbBuffer, LONG dwFlags),LONG,PASCAL,RAW,DLL(_fp_)
            END
            MODULE('aes windows')
              ca_GetSystemDirectory(*CSTRING lpBuffer, ULONG uSize),ULONG,PASCAL,RAW,NAME('GetSystemDirectoryA')
              ca_LoadLibraryEx(*CSTRING lpLibFileName, LONG hFile, ULONG dwFlags),UNSIGNED,PASCAL,RAW,NAME('LoadLibraryExA')
              ca_GetProcAddress(ULONG hModule, *CSTRING lpProcName),ULONG,PASCAL,RAW,NAME('GetProcAddress')
            END
            ca_Bind(),LONG
            ca_BindAll(),LONG
            ca_BindFunc(*UNSIGNED fp, UNSIGNED hDll, STRING FuncName),BYTE
            ca_Wide(STRING AnyText, *STRING WideText)
          END
  INCLUDE('ZipAesClass.inc'),ONCE

CA_ROUNDS     EQUATE(1000)                   ! Of PBKDF2: fixed by the format

fp_OpenProvider   UNSIGNED,NAME('ca_OpenProvider')
fp_SetProperty    UNSIGNED,NAME('ca_SetProperty')
fp_GenerateKey    UNSIGNED,NAME('ca_GenerateKey')
fp_Encrypt        UNSIGNED,NAME('ca_Encrypt')
fp_DestroyKey     UNSIGNED,NAME('ca_DestroyKey')
fp_CreateHash     UNSIGNED,NAME('ca_CreateHash')
fp_HashData       UNSIGNED,NAME('ca_HashData')
fp_FinishHash     UNSIGNED,NAME('ca_FinishHash')
fp_DestroyHash    UNSIGNED,NAME('ca_DestroyHash')
fp_DeriveKey      UNSIGNED,NAME('ca_DeriveKeyPBKDF2')
fp_GenRandom      UNSIGNED,NAME('ca_GenRandom')

!================================================================
! Shared by every thread. Bound once, at the first entry with AES, and never released.
! Nothing may use them until AesBound is set: Start and NewSalt call ca_Bind first
!================================================================
hBcrypt       UNSIGNED
hAes          LONG                           ! Provider for AES, one block at a time
hHmac         LONG                           ! Provider for HMAC-SHA1
AesBound      BYTE
AesLock       &ICriticalSection
AesLockInit   CLASS                          ! Makes the lock at program start, before any thread
Construct       PROCEDURE()
              END

AesLockInit.Construct PROCEDURE()
  CODE
  IF AesLock &= NULL THEN AesLock &= NewCriticalSection().

! Loads bcrypt.dll and makes the providers. 0, CZ_ZIP_ERR_DLL if Windows does not have a
! function (before Windows 7), or CZ_ZIP_ERR_INTERNAL if one failed. The next call tries again
ca_Bind PROCEDURE()
Result        LONG
  CODE
  IF AesBound THEN RETURN 0.
  IF AesLock &= NULL THEN AesLock &= NewCriticalSection().       ! Only during program start: one thread
  AesLock.Wait()
  IF NOT AesBound
    Result = ca_BindAll()
    IF Result = 0 THEN AesBound = TRUE.                          ! Only after everything is ready
  END
  AesLock.Release()
  RETURN Result

ca_BindAll PROCEDURE()
DllName       CSTRING(300)
Size          ULONG,AUTO
AlgText       STRING(40)                                         ! UTF-16
ModeText      STRING(32)                                         ! UTF-16
  CODE
  IF hBcrypt = 0
    ! With the full path of the system folder, so never from the current folder
    Size = ca_GetSystemDirectory(DllName, 260)
    IF Size = 0 OR Size >= 260 THEN RETURN CZ_ZIP_ERR_DLL.
    DllName = DllName & '\bcrypt.dll'
    hBcrypt = ca_LoadLibraryEx(DllName, 0, 8)                    ! 8 = LOAD_WITH_ALTERED_SEARCH_PATH
    IF hBcrypt = 0 THEN RETURN CZ_ZIP_ERR_DLL.
  END
  IF NOT ca_BindFunc(fp_OpenProvider, hBcrypt, 'BCryptOpenAlgorithmProvider') THEN RETURN CZ_ZIP_ERR_DLL.
  IF NOT ca_BindFunc(fp_SetProperty,  hBcrypt, 'BCryptSetProperty')           THEN RETURN CZ_ZIP_ERR_DLL.
  IF NOT ca_BindFunc(fp_GenerateKey,  hBcrypt, 'BCryptGenerateSymmetricKey')  THEN RETURN CZ_ZIP_ERR_DLL.
  IF NOT ca_BindFunc(fp_Encrypt,      hBcrypt, 'BCryptEncrypt')               THEN RETURN CZ_ZIP_ERR_DLL.
  IF NOT ca_BindFunc(fp_DestroyKey,   hBcrypt, 'BCryptDestroyKey')            THEN RETURN CZ_ZIP_ERR_DLL.
  IF NOT ca_BindFunc(fp_CreateHash,   hBcrypt, 'BCryptCreateHash')            THEN RETURN CZ_ZIP_ERR_DLL.
  IF NOT ca_BindFunc(fp_HashData,     hBcrypt, 'BCryptHashData')              THEN RETURN CZ_ZIP_ERR_DLL.
  IF NOT ca_BindFunc(fp_FinishHash,   hBcrypt, 'BCryptFinishHash')            THEN RETURN CZ_ZIP_ERR_DLL.
  IF NOT ca_BindFunc(fp_DestroyHash,  hBcrypt, 'BCryptDestroyHash')           THEN RETURN CZ_ZIP_ERR_DLL.
  IF NOT ca_BindFunc(fp_DeriveKey,    hBcrypt, 'BCryptDeriveKeyPBKDF2')       THEN RETURN CZ_ZIP_ERR_DLL.
  IF NOT ca_BindFunc(fp_GenRandom,    hBcrypt, 'BCryptGenRandom')             THEN RETURN CZ_ZIP_ERR_DLL.

  IF hAes = 0
    ca_Wide('AES', AlgText)
    IF ca_OpenProvider(ADDRESS(hAes), ADDRESS(AlgText), 0, 0) <> 0
      hAes = 0
      RETURN CZ_ZIP_ERR_INTERNAL
    END
  END
  ca_Wide('ChainingMode', AlgText)
  ca_Wide('ChainingModeECB', ModeText)                               ! The counters make every block different
  IF ca_SetProperty(hAes, ADDRESS(AlgText), ADDRESS(ModeText), SIZE(ModeText), 0) <> 0 THEN RETURN CZ_ZIP_ERR_INTERNAL.
  IF hHmac = 0
    ca_Wide('SHA1', AlgText)
    IF ca_OpenProvider(ADDRESS(hHmac), ADDRESS(AlgText), 0, 8) <> 0  ! 8 = BCRYPT_ALG_HANDLE_HMAC_FLAG
      hHmac = 0
      RETURN CZ_ZIP_ERR_INTERNAL
    END
  END
  RETURN 0

ca_BindFunc PROCEDURE(*UNSIGNED fp, UNSIGNED hDll, STRING FuncName)
Name          CSTRING(41)
Found         ULONG,AUTO
  CODE
  Name = CLIP(FuncName)
  Found = ca_GetProcAddress(hDll, Name)
  IF Found = 0 THEN RETURN FALSE.
  fp = Found
  RETURN TRUE

! ASCII to UTF-16, with zeros after it
ca_Wide PROCEDURE(STRING AnyText, *STRING WideText)
i             LONG,AUTO
  CODE
  LOOP i = 1 TO SIZE(WideText)
    WideText[i] = '<0>'
  END
  LOOP i = 1 TO LEN(CLIP(AnyText))
    WideText[i*2-1] = AnyText[i]
  END

!--------------------------------------------------------------------
! ZipAesClass methods
!--------------------------------------------------------------------
ZipAesClass.Construct PROCEDURE()
  CODE
  SELF.Counters = ALL('<0>', SIZE(SELF.Counters))    ! Bytes 9 to 16 of every block stay 0

ZipAesClass.Destruct PROCEDURE()
  CODE
  SELF.Stop()

! Returns 0, or an error: then nothing may be encrypted. There is no other source of salt
ZipAesClass.NewSalt PROCEDURE(*STRING Salt)
Result        LONG,AUTO
  CODE
  Result = ca_Bind()
  IF Result <> 0 THEN RETURN Result.
  ! 2 = BCRYPT_USE_SYSTEM_PREFERRED_RNG
  IF ca_GenRandom(0, ADDRESS(Salt), SIZE(Salt), 2) <> 0 THEN RETURN CZ_ZIP_ERR_INTERNAL.
  RETURN 0

!--------------------------------------------------------------------
! Start - Makes the keys for one entry
!
! Parameters:
!   Password - The password, exactly these bytes
!   pSalt    - Address of the salt: 8, 12 or 16 bytes for Strength 1, 2 or 3
!   Strength - 1, 2 or 3
!
! Returns:
!   0 on success, otherwise CZ_ZIP_ERR_DLL or CZ_ZIP_ERR_INTERNAL
!--------------------------------------------------------------------
ZipAesClass.Start PROCEDURE(*CSTRING Password, LONG pSalt, LONG Strength)
Keys          STRING(66)                             ! AES key, key of the code, Verifier
KeySize       LONG,AUTO
Result        LONG,AUTO
  CODE
  SELF.Stop()
  IF Strength < 1 OR Strength > 3 THEN RETURN CZ_ZIP_ERR_INTERNAL.
  Result = ca_Bind()
  IF Result <> 0 THEN RETURN Result.
  KeySize = 8 + Strength * 8
  Result = ca_DeriveKeyPBKDF2(hHmac, ADDRESS(Password), LEN(Password), pSalt, KeySize / 2, CA_ROUNDS, 0, ADDRESS(Keys), KeySize * 2 + 2, 0)
  IF Result = 0
    Result = ca_GenerateKey(hAes, ADDRESS(SELF.hKey), 0, 0, ADDRESS(Keys), KeySize, 0)
    IF Result <> 0 THEN SELF.hKey = 0.
  END
  IF Result = 0
    Result = ca_CreateHash(hHmac, ADDRESS(SELF.hHash), 0, 0, ADDRESS(Keys) + KeySize, KeySize, 0)
    IF Result <> 0 THEN SELF.hHash = 0.
  END
  IF Result = 0 THEN SELF.Verifier = Keys[KeySize*2 + 1 : KeySize*2 + 2].
  CLEAR(Keys)
  IF Result <> 0
    SELF.Stop()
    RETURN CZ_ZIP_ERR_INTERNAL
  END
  SELF.CounterLow = 1
  SELF.CounterHigh = 0
  SELF.Spare = 0
  RETURN 0

! The code is over the encrypted data, so it comes after the encryption
ZipAesClass.Encrypt PROCEDURE(LONG pData, LONG Size)
  CODE
  IF SELF.hHash = 0 THEN RETURN CZ_ZIP_ERR_INTERNAL.
  IF Size <= 0 THEN RETURN 0.
  IF SELF.Mix(pData, Size) <> 0 THEN RETURN CZ_ZIP_ERR_INTERNAL.
  IF ca_HashData(SELF.hHash, pData, Size, 0) <> 0 THEN RETURN CZ_ZIP_ERR_INTERNAL.
  RETURN 0

ZipAesClass.Decrypt PROCEDURE(LONG pData, LONG Size)
  CODE
  IF SELF.hHash = 0 THEN RETURN CZ_ZIP_ERR_INTERNAL.
  IF Size <= 0 THEN RETURN 0.
  IF ca_HashData(SELF.hHash, pData, Size, 0) <> 0 THEN RETURN CZ_ZIP_ERR_INTERNAL.
  RETURN SELF.Mix(pData, Size)

! Mixes the data with the encrypted counters: the same for both directions, and for parts of any size.
! With PEEK and POKE: setting a reference takes over 100 times as long
ZipAesClass.Mix PROCEDURE(LONG pData, LONG Size)
pCounters     LONG,AUTO
pStream       LONG,AUTO
Part          LONG,AUTO
Low           LONG,AUTO
High          LONG,AUTO
Got           LONG
i             LONG,AUTO
DataWord      LONG,AUTO
KeyWord       LONG,AUTO
DataByte      BYTE,AUTO
KeyByte       BYTE,AUTO
  CODE
  pCounters = ADDRESS(SELF.Counters)
  pStream = ADDRESS(SELF.KeyStream)
  LOOP WHILE Size > 0 AND SELF.Spare > 0             ! The rest of the last block
    PEEK(pData, DataByte)
    PEEK(pStream + SELF.SparePos, KeyByte)
    DataByte = BXOR(DataByte, KeyByte)
    POKE(pData, DataByte)
    pData += 1
    Size -= 1
    SELF.SparePos += 1
    SELF.Spare -= 1
  END
  Low = SELF.CounterLow
  High = SELF.CounterHigh
  LOOP WHILE Size > 0
    Part = CHOOSE(Size > SIZE(SELF.Counters), SIZE(SELF.Counters), Size)
    LOOP i = 0 TO Part - 1 BY 16
      POKE(pCounters + i, Low)
      POKE(pCounters + i + 4, High)
      Low += 1
      IF Low = 0 THEN High += 1.
    END
    IF ca_Encrypt(SELF.hKey, pCounters, BAND(Part + 15, -16), 0, 0, 0, pStream, SIZE(SELF.KeyStream), ADDRESS(Got), 0) <> 0
      RETURN CZ_ZIP_ERR_INTERNAL
    END
    LOOP i = 0 TO Part - 4 BY 4
      PEEK(pData + i, DataWord)
      PEEK(pStream + i, KeyWord)
      DataWord = BXOR(DataWord, KeyWord)
      POKE(pData + i, DataWord)
    END
    LOOP i = BAND(Part, -4) TO Part - 1
      PEEK(pData + i, DataByte)
      PEEK(pStream + i, KeyByte)
      DataByte = BXOR(DataByte, KeyByte)
      POKE(pData + i, DataByte)
    END
    pData += Part
    Size -= Part
    SELF.SparePos = Part
    SELF.Spare = BAND(Part + 15, -16) - Part
  END
  SELF.CounterLow = Low
  SELF.CounterHigh = High
  RETURN 0

ZipAesClass.Finish PROCEDURE(*STRING Code)
Hash          STRING(20)
Result        LONG,AUTO
i             LONG,AUTO
  CODE
  IF SELF.hHash = 0 THEN RETURN CZ_ZIP_ERR_INTERNAL.
  Result = ca_FinishHash(SELF.hHash, ADDRESS(Hash), SIZE(Hash), 0)
  LOOP i = 1 TO CZ_AES_CODE_SIZE
    Code[i] = Hash[i]
  END
  SELF.Stop()
  RETURN CHOOSE(Result = 0, 0, CZ_ZIP_ERR_INTERNAL)

! Releases the keys, and clears what was made with them
ZipAesClass.Stop PROCEDURE()
  CODE
  IF SELF.hKey <> 0
    ca_DestroyKey(SELF.hKey)
    CLEAR(SELF.KeyStream)
  END
  IF SELF.hHash <> 0 THEN ca_DestroyHash(SELF.hHash).
  SELF.hKey = 0
  SELF.hHash = 0
  SELF.Spare = 0
  CLEAR(SELF.Verifier)
