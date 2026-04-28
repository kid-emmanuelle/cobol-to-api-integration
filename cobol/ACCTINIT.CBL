      *================================================================*
      * ACCTINIT.CBL - Initialisation des données de test VSAM         *
      * Compile: cobc -x -free ACCTINIT.CBL -o acctinit               *
      *================================================================*
       IDENTIFICATION DIVISION.
       PROGRAM-ID. ACCTINIT.
       AUTHOR. COBOL-API-INTEGRATION.

       ENVIRONMENT DIVISION.
       INPUT-OUTPUT SECTION.
       FILE-CONTROL.
           SELECT ACCOUNT-FILE ASSIGN TO "data/ACCOUNTS.DAT"
               ORGANIZATION IS INDEXED
               ACCESS MODE IS SEQUENTIAL
               RECORD KEY IS ACCT-ID
               ALTERNATE RECORD KEY IS ACCT-OWNER WITH DUPLICATES
               FILE STATUS IS WS-STATUS.

       DATA DIVISION.
       FILE SECTION.
       FD  ACCOUNT-FILE.
       COPY "copybooks/ACCOUNT.CPY".

       WORKING-STORAGE SECTION.
       01 WS-STATUS              PIC XX.
       01 WS-COUNT               PIC 9(03) VALUE 0.

       PROCEDURE DIVISION.
       0000-MAIN.
           OPEN OUTPUT ACCOUNT-FILE

           *> Compte courant - Jean Dupont
           MOVE "ACC0000001" TO ACCT-ID
           MOVE "Jean Dupont" TO ACCT-OWNER
           MOVE "CH" TO ACCT-TYPE
           MOVE 15000.00 TO ACCT-BALANCE
           MOVE 2000.00 TO ACCT-OVERDRAFT-LIM
           MOVE "A" TO ACCT-STATUS
           MOVE "20250101" TO ACCT-OPEN-DATE
           MOVE SPACES TO ACCT-LAST-TXN-DATE
           MOVE SPACES TO ACCT-FILLER
           WRITE ACCOUNT-RECORD
           ADD 1 TO WS-COUNT

           *> Compte épargne - Marie Martin
           MOVE "ACC0000002" TO ACCT-ID
           MOVE "Marie Martin" TO ACCT-OWNER
           MOVE "SA" TO ACCT-TYPE
           MOVE 75000.00 TO ACCT-BALANCE
           MOVE 0.00 TO ACCT-OVERDRAFT-LIM
           MOVE "A" TO ACCT-STATUS
           MOVE "20240601" TO ACCT-OPEN-DATE
           MOVE SPACES TO ACCT-LAST-TXN-DATE
           MOVE SPACES TO ACCT-FILLER
           WRITE ACCOUNT-RECORD
           ADD 1 TO WS-COUNT

           *> Compte professionnel - SARL TechCorp
           MOVE "ACC0000003" TO ACCT-ID
           MOVE "SARL TechCorp" TO ACCT-OWNER
           MOVE "BU" TO ACCT-TYPE
           MOVE 250000.00 TO ACCT-BALANCE
           MOVE 10000.00 TO ACCT-OVERDRAFT-LIM
           MOVE "A" TO ACCT-STATUS
           MOVE "20230315" TO ACCT-OPEN-DATE
           MOVE SPACES TO ACCT-LAST-TXN-DATE
           MOVE SPACES TO ACCT-FILLER
           WRITE ACCOUNT-RECORD
           ADD 1 TO WS-COUNT

           *> Compte bloqué - Pierre Leclerc
           MOVE "ACC0000004" TO ACCT-ID
           MOVE "Pierre Leclerc" TO ACCT-OWNER
           MOVE "CH" TO ACCT-TYPE
           MOVE 500.00 TO ACCT-BALANCE
           MOVE 0.00 TO ACCT-OVERDRAFT-LIM
           MOVE "F" TO ACCT-STATUS
           MOVE "20220901" TO ACCT-OPEN-DATE
           MOVE SPACES TO ACCT-LAST-TXN-DATE
           MOVE SPACES TO ACCT-FILLER
           WRITE ACCOUNT-RECORD
           ADD 1 TO WS-COUNT

           CLOSE ACCOUNT-FILE
           DISPLAY "Initialisation terminee: " WS-COUNT " comptes crees"
           STOP RUN.
