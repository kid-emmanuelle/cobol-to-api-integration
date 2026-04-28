      *================================================================*
      * BANKENGN.CBL - Moteur principal de transactions bancaires      *
      * Compile: cobc -x -free BANKENGN.CBL -o bankengn               *
      *================================================================*
       IDENTIFICATION DIVISION.
       PROGRAM-ID. BANKENGN.
       AUTHOR. COBOL-API-INTEGRATION.
       DATE-WRITTEN. 2026-04-28.

       ENVIRONMENT DIVISION.
       CONFIGURATION SECTION.
       INPUT-OUTPUT SECTION.
       FILE-CONTROL.
           SELECT ACCOUNT-FILE ASSIGN TO "data/ACCOUNTS.DAT"
               ORGANIZATION IS INDEXED
               ACCESS MODE IS DYNAMIC
               RECORD KEY IS ACCT-ID
               ALTERNATE RECORD KEY IS ACCT-OWNER WITH DUPLICATES
               FILE STATUS IS WS-ACCT-STATUS.

           SELECT TRANSACTION-FILE ASSIGN TO "data/TRANSACTIONS.DAT"
               ORGANIZATION IS INDEXED
               ACCESS MODE IS DYNAMIC
               RECORD KEY IS TXN-ID
               ALTERNATE RECORD KEY IS TXN-ACCOUNT-ID
                   WITH DUPLICATES
               FILE STATUS IS WS-TXN-STATUS.

           SELECT REQUEST-FILE ASSIGN TO "data/REQUEST.TMP"
               ORGANIZATION IS SEQUENTIAL
               ACCESS MODE IS SEQUENTIAL
               FILE STATUS IS WS-REQ-STATUS.

           SELECT RESPONSE-FILE ASSIGN TO "data/RESPONSE.TMP"
               ORGANIZATION IS SEQUENTIAL
               ACCESS MODE IS SEQUENTIAL
               FILE STATUS IS WS-RES-STATUS.

       DATA DIVISION.
       FILE SECTION.
       FD  ACCOUNT-FILE.
       COPY "copybooks/ACCOUNT.CPY".

       FD  TRANSACTION-FILE.
       COPY "copybooks/TRANSACTION.CPY".

       FD  REQUEST-FILE.
       01  REQUEST-BUFFER        PIC X(512).

       FD  RESPONSE-FILE.
       01  RESPONSE-BUFFER       PIC X(512).

       WORKING-STORAGE SECTION.
       COPY "copybooks/APIMSG.CPY".

       01 WS-FILE-STATUS.
          05 WS-ACCT-STATUS     PIC XX.
          05 WS-TXN-STATUS      PIC XX.
          05 WS-REQ-STATUS      PIC XX.
          05 WS-RES-STATUS      PIC XX.

       01 WS-WORK-AREA.
          05 WS-CURRENT-DATE.
             10 WS-DATE         PIC X(08).
          05 WS-CURRENT-TIME.
             10 WS-TIME         PIC X(06).
          05 WS-TXN-COUNTER     PIC 9(08) VALUE 0.
          05 WS-PROC-FLAG       PIC X(01) VALUE 'N'.
          05 WS-TEMP-BALANCE    PIC S9(13)V99 COMP-3.
          05 WS-TEMP-AMOUNT     PIC S9(11)V99 COMP-3.
          05 WS-ACCT-COPY.
             COPY "copybooks/ACCOUNT.CPY" REPLACING
                  ACCOUNT-RECORD BY WS-ACCOUNT.

       01 WS-FORMATTED.
          05 WS-BAL-DISPLAY     PIC -9(13).99.
          05 WS-AMT-DISPLAY     PIC -9(11).99.
          05 WS-JSON-BUFFER      PIC X(512).

       01 WS-DAILY-LIMIT        PIC S9(09)V99 COMP-3 VALUE 50000.00.
       01 WS-MAX-OVERDRAFT      PIC S9(07)V99 COMP-3 VALUE 5000.00.

       PROCEDURE DIVISION.
       0000-MAIN.
           PERFORM 1000-INIT
           PERFORM 2000-PROCESS-REQUEST
           PERFORM 9000-TERMINATE
           STOP RUN.

       1000-INIT.
           OPEN I-O ACCOUNT-FILE
           IF WS-ACCT-STATUS = '35'
               OPEN OUTPUT ACCOUNT-FILE
               CLOSE ACCOUNT-FILE
               OPEN I-O ACCOUNT-FILE
           END-IF
           OPEN I-O TRANSACTION-FILE
           IF WS-TXN-STATUS = '35'
               OPEN OUTPUT TRANSACTION-FILE
               CLOSE TRANSACTION-FILE
               OPEN I-O TRANSACTION-FILE
           END-IF
           OPEN INPUT REQUEST-FILE
           OPEN OUTPUT RESPONSE-FILE
           MOVE FUNCTION CURRENT-DATE(1:8) TO WS-DATE
           MOVE FUNCTION CURRENT-DATE(9:6) TO WS-TIME.

       2000-PROCESS-REQUEST.
           READ REQUEST-FILE INTO REQUEST-BUFFER
           IF WS-REQ-STATUS NOT = '00'
               MOVE 9999 TO RES-RETURN-CODE
               MOVE "ERREUR: Impossible de lire la requete"
                   TO RES-MESSAGE
               PERFORM 8000-WRITE-RESPONSE
               EXIT PARAGRAPH
           END-IF
           PERFORM 2100-PARSE-REQUEST
           EVALUATE TRUE
               WHEN REQ-DEPOSIT
                   PERFORM 3000-PROCESS-DEPOSIT
               WHEN REQ-WITHDRAW
                   PERFORM 4000-PROCESS-WITHDRAWAL
               WHEN REQ-TRANSFER
                   PERFORM 5000-PROCESS-TRANSFER
               WHEN REQ-BALANCE
                   PERFORM 6000-PROCESS-BALANCE
               WHEN REQ-CREATE-ACCT
                   PERFORM 7000-PROCESS-CREATE-ACCOUNT
               WHEN OTHER
                   MOVE 9999 TO RES-RETURN-CODE
                   MOVE "ERREUR: Operation inconnue"
                       TO RES-MESSAGE
           END-EVALUATE
           PERFORM 8000-WRITE-RESPONSE.

       2100-PARSE-REQUEST.
           UNSTRING REQUEST-BUFFER DELIMITED BY '|'
               INTO REQ-OPERATION
                    REQ-ACCOUNT-ID
                    WS-AMT-DISPLAY
                    REQ-DESCRIPTION
                    REQ-OWNER
                    REQ-ACCT-TYPE
                    REQ-TARGET-ACCT
           END-UNSTRING
           MOVE FUNCTION NUMVAL(WS-AMT-DISPLAY) TO REQ-AMOUNT.

       3000-PROCESS-DEPOSIT.
           MOVE REQ-ACCOUNT-ID TO ACCT-ID
           READ ACCOUNT-FILE
           IF WS-ACCT-STATUS NOT = '00'
               MOVE 0001 TO RES-RETURN-CODE
               MOVE "ERREUR: Compte introuvable" TO RES-MESSAGE
               EXIT PARAGRAPH
           END-IF
           IF ACCT-FROZEN
               MOVE 0003 TO RES-RETURN-CODE
               MOVE "ERREUR: Compte bloque" TO RES-MESSAGE
               EXIT PARAGRAPH
           END-IF
           IF ACCT-CLOSED
               MOVE 0004 TO RES-RETURN-CODE
               MOVE "ERREUR: Compte ferme" TO RES-MESSAGE
               EXIT PARAGRAPH
           END-IF
           IF REQ-AMOUNT <= 0
               MOVE 0005 TO RES-RETURN-CODE
               MOVE "ERREUR: Montant invalide (doit etre positif)"
                   TO RES-MESSAGE
               EXIT PARAGRAPH
           END-IF
           ADD REQ-AMOUNT TO ACCT-BALANCE
           MOVE WS-DATE TO ACCT-LAST-TXN-DATE
           REWRITE ACCOUNT-RECORD
           PERFORM 9100-GENERATE-TXN-ID
           MOVE REQ-ACCOUNT-ID TO TXN-ACCOUNT-ID
           MOVE 'DP' TO TXN-TYPE
           MOVE REQ-AMOUNT TO TXN-AMOUNT
           MOVE WS-DATE TO TXN-DATE
           MOVE WS-TIME TO TXN-TIME
           MOVE REQ-DESCRIPTION TO TXN-DESCRIPTION
           MOVE 'OK' TO TXN-STATUS
           MOVE ACCT-BALANCE TO TXN-BALANCE-AFTER
           WRITE TRANSACTION-RECORD
           MOVE 0000 TO RES-RETURN-CODE
           MOVE "Depot effectue avec succes" TO RES-MESSAGE
           MOVE ACCT-ID TO RES-ACCOUNT-ID
           MOVE ACCT-BALANCE TO RES-BALANCE
           MOVE TXN-ID TO RES-TXN-ID
           MOVE WS-DATE TO RES-DATE
           MOVE WS-TIME TO RES-TIME.

       4000-PROCESS-WITHDRAWAL.
           MOVE REQ-ACCOUNT-ID TO ACCT-ID
           READ ACCOUNT-FILE
           IF WS-ACCT-STATUS NOT = '00'
               MOVE 0001 TO RES-RETURN-CODE
               MOVE "ERREUR: Compte introuvable" TO RES-MESSAGE
               EXIT PARAGRAPH
           END-IF
           IF ACCT-FROZEN
               MOVE 0003 TO RES-RETURN-CODE
               MOVE "ERREUR: Compte bloque" TO RES-MESSAGE
               EXIT PARAGRAPH
           END-IF
           IF ACCT-CLOSED
               MOVE 0004 TO RES-RETURN-CODE
               MOVE "ERREUR: Compte ferme" TO RES-MESSAGE
               EXIT PARAGRAPH
           END-IF
           IF REQ-AMOUNT <= 0
               MOVE 0005 TO RES-RETURN-CODE
               MOVE "ERREUR: Montant invalide (doit etre positif)"
                   TO RES-MESSAGE
               EXIT PARAGRAPH
           END-IF
           IF REQ-AMOUNT > WS-DAILY-LIMIT
               MOVE 0005 TO RES-RETURN-CODE
               MOVE "ERREUR: Depassement limite journaliere 50000"
                   TO RES-MESSAGE
               EXIT PARAGRAPH
           END-IF
           COMPUTE WS-TEMP-BALANCE =
               ACCT-BALANCE - REQ-AMOUNT
           IF WS-TEMP-BALANCE < (ACCT-OVERDRAFT-LIM * -1)
               MOVE 0002 TO RES-RETURN-CODE
               MOVE "ERREUR: Fonds insuffisants / decouverts"
                   TO RES-MESSAGE
               EXIT PARAGRAPH
           END-IF
           SUBTRACT REQ-AMOUNT FROM ACCT-BALANCE
           MOVE WS-DATE TO ACCT-LAST-TXN-DATE
           REWRITE ACCOUNT-RECORD
           PERFORM 9100-GENERATE-TXN-ID
           MOVE REQ-ACCOUNT-ID TO TXN-ACCOUNT-ID
           MOVE 'WD' TO TXN-TYPE
           MOVE REQ-AMOUNT TO TXN-AMOUNT
           MOVE WS-DATE TO TXN-DATE
           MOVE WS-TIME TO TXN-TIME
           MOVE REQ-DESCRIPTION TO TXN-DESCRIPTION
           MOVE 'OK' TO TXN-STATUS
           MOVE ACCT-BALANCE TO TXN-BALANCE-AFTER
           WRITE TRANSACTION-RECORD
           MOVE 0000 TO RES-RETURN-CODE
           MOVE "Retrait effectue avec succes" TO RES-MESSAGE
           MOVE ACCT-ID TO RES-ACCOUNT-ID
           MOVE ACCT-BALANCE TO RES-BALANCE
           MOVE TXN-ID TO RES-TXN-ID
           MOVE WS-DATE TO RES-DATE
           MOVE WS-TIME TO RES-TIME.

       5000-PROCESS-TRANSFER.
           MOVE REQ-ACCOUNT-ID TO ACCT-ID
           READ ACCOUNT-FILE
           IF WS-ACCT-STATUS NOT = '00'
               MOVE 0001 TO RES-RETURN-CODE
               MOVE "ERREUR: Compte source introuvable" TO RES-MESSAGE
               EXIT PARAGRAPH
           END-IF
           IF NOT ACCT-ACTIVE
               MOVE 0003 TO RES-RETURN-CODE
               MOVE "ERREUR: Compte source inactif" TO RES-MESSAGE
               EXIT PARAGRAPH
           END-IF
           COMPUTE WS-TEMP-BALANCE = ACCT-BALANCE - REQ-AMOUNT
           IF WS-TEMP-BALANCE < (ACCT-OVERDRAFT-LIM * -1)
               MOVE 0002 TO RES-RETURN-CODE
               MOVE "ERREUR: Fonds insuffisants pour le virement"
                   TO RES-MESSAGE
               EXIT PARAGRAPH
           END-IF
           MOVE ACCOUNT-RECORD TO WS-ACCOUNT
           MOVE REQ-TARGET-ACCT TO ACCT-ID
           READ ACCOUNT-FILE
           IF WS-ACCT-STATUS NOT = '00'
               MOVE 0001 TO RES-RETURN-CODE
               MOVE "ERREUR: Compte destinataire introuvable"
                   TO RES-MESSAGE
               EXIT PARAGRAPH
           END-IF
           IF NOT ACCT-ACTIVE
               MOVE 0003 TO RES-RETURN-CODE
               MOVE "ERREUR: Compte destinataire inactif"
                   TO RES-MESSAGE
               EXIT PARAGRAPH
           END-IF
           SUBTRACT REQ-AMOUNT FROM WS-ACCOUNT.ACCT-BALANCE
           MOVE WS-DATE TO WS-ACCOUNT.ACCT-LAST-TXN-DATE
           MOVE WS-ACCOUNT TO ACCOUNT-RECORD
           MOVE REQ-ACCOUNT-ID TO ACCT-ID
           REWRITE ACCOUNT-RECORD
           ADD REQ-AMOUNT TO ACCT-BALANCE
           MOVE WS-DATE TO ACCT-LAST-TXN-DATE
           MOVE REQ-TARGET-ACCT TO ACCT-ID
           REWRITE ACCOUNT-RECORD
           PERFORM 9100-GENERATE-TXN-ID
           MOVE REQ-ACCOUNT-ID TO TXN-ACCOUNT-ID
           MOVE 'TR' TO TXN-TYPE
           MOVE REQ-AMOUNT TO TXN-AMOUNT
           MOVE WS-DATE TO TXN-DATE
           MOVE WS-TIME TO TXN-TIME
           MOVE REQ-DESCRIPTION TO TXN-DESCRIPTION
           MOVE 'OK' TO TXN-STATUS
           MOVE WS-ACCOUNT.ACCT-BALANCE TO TXN-BALANCE-AFTER
           WRITE TRANSACTION-RECORD
           MOVE 0000 TO RES-RETURN-CODE
           MOVE "Virement effectue avec succes" TO RES-MESSAGE
           MOVE REQ-ACCOUNT-ID TO RES-ACCOUNT-ID
           MOVE WS-ACCOUNT.ACCT-BALANCE TO RES-BALANCE
           MOVE TXN-ID TO RES-TXN-ID
           MOVE WS-DATE TO RES-DATE
           MOVE WS-TIME TO RES-TIME.

       6000-PROCESS-BALANCE.
           MOVE REQ-ACCOUNT-ID TO ACCT-ID
           READ ACCOUNT-FILE
           IF WS-ACCT-STATUS NOT = '00'
               MOVE 0001 TO RES-RETURN-CODE
               MOVE "ERREUR: Compte introuvable" TO RES-MESSAGE
               EXIT PARAGRAPH
           END-IF
           MOVE 0000 TO RES-RETURN-CODE
           MOVE "Consultation solde effectuee" TO RES-MESSAGE
           MOVE ACCT-ID TO RES-ACCOUNT-ID
           MOVE ACCT-BALANCE TO RES-BALANCE
           MOVE SPACES TO RES-TXN-ID
           MOVE WS-DATE TO RES-DATE
           MOVE WS-TIME TO RES-TIME.

       7000-PROCESS-CREATE-ACCOUNT.
           MOVE REQ-ACCOUNT-ID TO ACCT-ID
           READ ACCOUNT-FILE
           IF WS-ACCT-STATUS = '00'
               MOVE 0005 TO RES-RETURN-CODE
               MOVE "ERREUR: Ce numero de compte existe deja"
                   TO RES-MESSAGE
               EXIT PARAGRAPH
           END-IF
           MOVE REQ-ACCOUNT-ID TO ACCT-ID
           MOVE REQ-OWNER TO ACCT-OWNER
           MOVE REQ-ACCT-TYPE TO ACCT-TYPE
           MOVE 0 TO ACCT-BALANCE
           MOVE WS-MAX-OVERDRAFT TO ACCT-OVERDRAFT-LIM
           MOVE 'A' TO ACCT-STATUS
           MOVE WS-DATE TO ACCT-OPEN-DATE
           MOVE SPACES TO ACCT-LAST-TXN-DATE
           WRITE ACCOUNT-RECORD
           IF WS-ACCT-STATUS NOT = '00'
               MOVE 9999 TO RES-RETURN-CODE
               MOVE "ERREUR: Impossible de creer le compte"
                   TO RES-MESSAGE
               EXIT PARAGRAPH
           END-IF
           MOVE 0000 TO RES-RETURN-CODE
           MOVE "Compte cree avec succes" TO RES-MESSAGE
           MOVE ACCT-ID TO RES-ACCOUNT-ID
           MOVE 0 TO RES-BALANCE
           MOVE WS-DATE TO RES-DATE
           MOVE WS-TIME TO RES-TIME.

       8000-WRITE-RESPONSE.
           MOVE SPACES TO WS-JSON-BUFFER
           MOVE RES-RETURN-CODE TO WS-BAL-DISPLAY(14:4)
           MOVE RES-BALANCE TO WS-TEMP-BALANCE
           MOVE WS-TEMP-BALANCE TO WS-BAL-DISPLAY
           STRING
               FUNCTION TRIM(RES-RETURN-CODE(1:4)) DELIMITED SIZE
               '|' DELIMITED SIZE
               FUNCTION TRIM(RES-MESSAGE) DELIMITED SIZE
               '|' DELIMITED SIZE
               FUNCTION TRIM(RES-ACCOUNT-ID) DELIMITED SIZE
               '|' DELIMITED SIZE
               WS-BAL-DISPLAY DELIMITED SIZE
               '|' DELIMITED SIZE
               FUNCTION TRIM(RES-TXN-ID) DELIMITED SIZE
               '|' DELIMITED SIZE
               FUNCTION TRIM(RES-DATE) DELIMITED SIZE
               '|' DELIMITED SIZE
               FUNCTION TRIM(RES-TIME) DELIMITED SIZE
               INTO WS-JSON-BUFFER
           END-STRING
           MOVE WS-JSON-BUFFER TO RESPONSE-BUFFER
           WRITE RESPONSE-BUFFER.

       9000-TERMINATE.
           CLOSE ACCOUNT-FILE
           CLOSE TRANSACTION-FILE
           CLOSE REQUEST-FILE
           CLOSE RESPONSE-FILE.

       9100-GENERATE-TXN-ID.
           ADD 1 TO WS-TXN-COUNTER
           STRING
               WS-DATE DELIMITED SIZE
               WS-TIME DELIMITED SIZE
               WS-TXN-COUNTER DELIMITED SIZE
               INTO TXN-ID
           END-STRING.
