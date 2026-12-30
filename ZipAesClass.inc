!=============================================================
! ZipAesClass - AES encryption of one entry in a ZIP
!
! For the library itself: ZipWriterClass and ZipReaderClass use it. It only does the
! encryption. What is where in the ZIP is their work.
!
! The key is made from the password and a salt with PBKDF2 (HMAC-SHA1, 1000 rounds). The
! data is encrypted with AES in counter mode, and the encrypted data gets a code of 10
! bytes (HMAC-SHA1) that shows if it was changed. Windows does this: bcrypt.dll.
!
! Order of the calls: NewSalt (only when writing), Start, Encrypt or Decrypt for each
! part of the data, Finish. Stop ends it early.
!=============================================================
    INCLUDE('ZipEquates.inc'),ONCE
    INCLUDE('ZipTypes.inc'),ONCE

ZipAesClass      CLASS,TYPE,MODULE('ZipAesClass.clw'),LINK('ZipAesClass.clw',_ZIPLinkMode_),DLL(_ZIPDllMode_)
Verifier         STRING(2)               ! After Start: two bytes that show if the password can be right
hKey             LONG,PRIVATE            ! AES key, or 0
hHash            LONG,PRIVATE            ! HMAC-SHA1, or 0
CounterLow       LONG,PRIVATE            ! Number of the next block of 16 bytes
CounterHigh      LONG,PRIVATE
Spare            LONG,PRIVATE            ! Bytes at the end of a block in KeyStream that are not used yet
SparePos         LONG,PRIVATE            ! Where they are, from 0
Counters         STRING(16384),PRIVATE   ! The numbers of the blocks. Not on the stack: workers have little of it
KeyStream        STRING(16384),PRIVATE   ! The same, encrypted: this is what the data is mixed with

Construct        PROCEDURE()
Destruct         PROCEDURE()
NewSalt          PROCEDURE(*STRING Salt),LONG                                        ! Fills all of Salt with random bytes
Start            PROCEDURE(*CSTRING Password, LONG pSalt, LONG Strength),LONG        ! Strength: 1, 2 or 3 for AES-128, 192 or 256
Encrypt          PROCEDURE(LONG pData, LONG Size),LONG                               ! Changes the data itself
Decrypt          PROCEDURE(LONG pData, LONG Size),LONG
Finish           PROCEDURE(*STRING Code),LONG,PROC                                   ! Gives the code of 10 bytes, and stops
Stop             PROCEDURE()
Mix              PROCEDURE(LONG pData, LONG Size),LONG,PRIVATE
                 END
