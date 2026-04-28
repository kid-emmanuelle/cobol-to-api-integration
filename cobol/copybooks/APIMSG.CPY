      *================================================================*
      * APIMSG.CPY - Copybook pour communication API <-> COBOL         *
      *================================================================*
      * Message entrant (requête de l'API REST)
       01 API-REQUEST.
          05 REQ-OPERATION      PIC X(04).
             88 REQ-DEPOSIT     VALUE 'DEPO'.
             88 REQ-WITHDRAW    VALUE 'WITH'.
             88 REQ-TRANSFER    VALUE 'TRSF'.
             88 REQ-BALANCE     VALUE 'BALQ'.
             88 REQ-HISTORY     VALUE 'HIST'.
             88 REQ-CREATE-ACCT VALUE 'CREA'.
          05 REQ-ACCOUNT-ID     PIC X(10).
          05 REQ-TARGET-ACCT    PIC X(10).
          05 REQ-AMOUNT         PIC S9(11)V99 COMP-3.
          05 REQ-DESCRIPTION    PIC X(50).
          05 REQ-OWNER          PIC X(40).
          05 REQ-ACCT-TYPE      PIC X(02).
          05 REQ-FILLER         PIC X(10).

      * Message sortant (réponse vers l'API REST)
       01 API-RESPONSE.
          05 RES-RETURN-CODE    PIC 9(04).
             88 RES-SUCCESS     VALUE 0000.
             88 RES-NOT-FOUND   VALUE 0001.
             88 RES-INSUF-FUNDS VALUE 0002.
             88 RES-ACCT-FROZEN VALUE 0003.
             88 RES-ACCT-CLOSED VALUE 0004.
             88 RES-LIMIT-EXCEE VALUE 0005.
             88 RES-SYSTEM-ERR  VALUE 9999.
          05 RES-MESSAGE        PIC X(100).
          05 RES-ACCOUNT-ID     PIC X(10).
          05 RES-BALANCE        PIC S9(13)V99 COMP-3.
          05 RES-TXN-ID         PIC X(16).
          05 RES-DATE           PIC X(08).
          05 RES-TIME           PIC X(06).
          05 RES-FILLER         PIC X(10).
