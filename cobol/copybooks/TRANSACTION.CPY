      *================================================================*
      * TRANSACTION.CPY - Copybook de la structure de transaction      *
      *================================================================*
       01 TRANSACTION-RECORD.
          05 TXN-ID             PIC X(16).
          05 TXN-ACCOUNT-ID     PIC X(10).
          05 TXN-TYPE           PIC X(02).
             88 TXN-DEPOSIT     VALUE 'DP'.
             88 TXN-WITHDRAWAL  VALUE 'WD'.
             88 TXN-TRANSFER    VALUE 'TR'.
             88 TXN-INQUIRY     VALUE 'IQ'.
          05 TXN-AMOUNT         PIC S9(11)V99 COMP-3.
          05 TXN-DATE           PIC X(08).
          05 TXN-TIME           PIC X(06).
          05 TXN-DESCRIPTION    PIC X(50).
          05 TXN-STATUS         PIC X(02).
             88 TXN-PENDING     VALUE 'PE'.
             88 TXN-APPROVED    VALUE 'OK'.
             88 TXN-REJECTED    VALUE 'KO'.
          05 TXN-REJECT-CODE    PIC X(04).
          05 TXN-BALANCE-AFTER  PIC S9(13)V99 COMP-3.
          05 TXN-FILLER         PIC X(05).
