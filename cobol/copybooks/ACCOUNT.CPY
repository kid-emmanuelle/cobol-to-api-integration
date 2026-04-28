      *================================================================*
      * ACCOUNT.CPY - Copybook de la structure de compte bancaire      *
      *================================================================*
       01 ACCOUNT-RECORD.
          05 ACCT-ID            PIC X(10).
          05 ACCT-OWNER         PIC X(40).
          05 ACCT-TYPE          PIC X(02).
             88 ACCT-CHECKING   VALUE 'CH'.
             88 ACCT-SAVINGS    VALUE 'SA'.
             88 ACCT-BUSINESS   VALUE 'BU'.
          05 ACCT-BALANCE       PIC S9(13)V99 COMP-3.
          05 ACCT-OVERDRAFT-LIM PIC S9(09)V99 COMP-3.
          05 ACCT-STATUS        PIC X(01).
             88 ACCT-ACTIVE     VALUE 'A'.
             88 ACCT-FROZEN     VALUE 'F'.
             88 ACCT-CLOSED     VALUE 'C'.
          05 ACCT-OPEN-DATE     PIC X(08).
          05 ACCT-LAST-TXN-DATE PIC X(08).
          05 ACCT-FILLER        PIC X(18).
