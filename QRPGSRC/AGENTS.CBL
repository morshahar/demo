       IDENTIFICATION DIVISION.
       PROGRAM-ID. AGENTS-CRUD.

       ENVIRONMENT DIVISION.
       INPUT-OUTPUT SECTION.
       FILE-CONTROL.
           SELECT AGENTS-FILE ASSIGN TO AGENTS
               ORGANIZATION IS INDEXED
               ACCESS MODE IS DYNAMIC
               RECORD KEY IS AGENT-NO OF AGENTS-REC
               FILE STATUS IS FILE-STATUS-CODE.

           SELECT DISPLAY-FILE ASSIGN TO DISPLAY
               ORGANIZATION IS LINE SEQUENTIAL.

       DATA DIVISION.
       FILE SECTION.
       FD  AGENTS-FILE.
       01  AGENTS-REC.
           05  AGENT-NO               PIC 9(9) COMP.
           05  AGENT-NAME             PIC X(64).
           05  AGENT-PASSWORD         PIC X(64).

       FD  DISPLAY-FILE.
       01  DISPLAY-REC               PIC X(80).

       WORKING-STORAGE SECTION.

      * File status and control variables
       01  FILE-STATUS-CODE          PIC XX VALUE "00".
       01  FILE-OP-STATUS            PIC XX.
       01  WS-EOF-FLAG               PIC X VALUE "N".
       01  WS-CONTINUE               PIC X VALUE "Y".

      * Screen and subfile management
       01  WS-SUBFILE-REC-COUNT      PIC 999 VALUE 0.
       01  WS-SUBFILE-RRN            PIC 999 VALUE 0.
       01  WS-MAX-RECORDS            PIC 999 VALUE 100.
       01  WS-REC-IDX                PIC 999 VALUE 0.

      * Input/output variables
       01  WS-USER-INPUT             PIC X(80).
       01  WS-OPTION                 PIC X VALUE SPACE.
       01  WS-EXIT-FLAG              PIC X VALUE "N".
       01  WS-CANCEL-FLAG            PIC X VALUE "N".

      * Working record variables
       01  WS-AGENT-NO               PIC 9(9) COMP VALUE 0.
       01  WS-AGENT-NAME             PIC X(64) VALUE SPACES.
       01  WS-AGENT-PASSWORD         PIC X(64) VALUE SPACES.
       01  WS-FIND-AGENT-NO          PIC 9(9) COMP VALUE 0.
       01  WS-FOUND-FLAG             PIC X VALUE "N".

      * Error and message handling
       01  WS-ERROR-MESSAGE          PIC X(52) VALUE SPACES.
       01  WS-MSG-LENGTH             PIC 999 VALUE 0.
       01  WS-MSG-CODE               PIC 9 VALUE 0.

      * Data structure for subfile records (array)
       01  SUBFILE-TABLE.
           05  SUBFILE-RECORD OCCURS 100 TIMES.
               10  SF-AGENT-NO       PIC 9(9) COMP.
               10  SF-AGENT-NAME     PIC X(64).
               10  SF-AGENT-PASSWORD PIC X(64).

      * Validation variables
       01  WS-VALIDATION-FLAG        PIC X VALUE "N".
       01  WS-ERROR-FIELD            PIC X(20) VALUE SPACES.

      * Report/Display variables
       01  WS-DISPLAY-LINE           PIC X(80) VALUE SPACES.
       01  WS-LINE-NUM               PIC 999 VALUE 0.
       01  WS-COL-POS                PIC 999 VALUE 0.

      * Date and time
       01  WS-CURRENT-DATE           PIC 9(8) VALUE 0.
       01  WS-CURRENT-TIME           PIC 9(6) VALUE 0.

      * Counters and indexes
       01  WS-LOOP-IDX               PIC 999 VALUE 0.
       01  WS-FIELD-LENGTH           PIC 999 VALUE 0.

       PROCEDURE DIVISION.
       MAIN-PROCEDURE.
      * Initialize program
           PERFORM INITIALIZE-PROGRAM.

      * Open files
           PERFORM OPEN-FILES.

      * Load subfile with existing records
           PERFORM LOAD-SUBFILE.

      * Display main menu and process
           PERFORM UNTIL WS-CONTINUE = "N"
               PERFORM DISPLAY-MAIN-MENU
               PERFORM GET-USER-INPUT

               IF WS-EXIT-FLAG = "N"
                   PERFORM PROCESS-MENU-OPTION
                   IF WS-SUBFILE-REC-COUNT > 0
                       PERFORM REFRESH-SUBFILE
                   END-IF
               END-IF
           END-PERFORM.

      * Close files and exit
           PERFORM CLOSE-FILES.
           STOP RUN.

       INITIALIZE-PROGRAM.
           MOVE "Y" TO WS-CONTINUE.
           MOVE "N" TO WS-EXIT-FLAG.
           MOVE "N" TO WS-EOF-FLAG.
           MOVE 0 TO WS-SUBFILE-REC-COUNT.
           MOVE 0 TO WS-SUBFILE-RRN.
           MOVE 100 TO WS-MAX-RECORDS.
           MOVE SPACES TO WS-ERROR-MESSAGE.

       OPEN-FILES.
           OPEN I-O AGENTS-FILE.
           IF FILE-STATUS-CODE NOT = "00"
               DISPLAY "ERROR: Cannot open AGENTS file"
               DISPLAY "File Status: " FILE-STATUS-CODE
               MOVE "N" TO WS-CONTINUE
               STOP RUN
           END-IF.

       LOAD-SUBFILE.
           MOVE 0 TO WS-SUBFILE-REC-COUNT.
           MOVE 0 TO WS-SUBFILE-RRN.

      * Start from beginning of file
           START AGENTS-FILE KEY IS = AGENT-NO OF AGENTS-REC.

      * Read all records into subfile table
           PERFORM UNTIL WS-EOF-FLAG = "Y"
               OR WS-SUBFILE-REC-COUNT >= WS-MAX-RECORDS

               READ AGENTS-FILE INTO AGENTS-REC
                   AT END
                       MOVE "Y" TO WS-EOF-FLAG
                   NOT AT END
                       ADD 1 TO WS-SUBFILE-REC-COUNT
                       MOVE WS-SUBFILE-REC-COUNT TO WS-REC-IDX
                       MOVE AGENT-NO OF AGENTS-REC
                           TO SF-AGENT-NO(WS-REC-IDX)
                       MOVE AGENT-NAME OF AGENTS-REC
                           TO SF-AGENT-NAME(WS-REC-IDX)
                       MOVE AGENT-PASSWORD OF AGENTS-REC
                           TO SF-AGENT-PASSWORD(WS-REC-IDX)
               END-READ
           END-PERFORM.

           MOVE "N" TO WS-EOF-FLAG.

           IF WS-SUBFILE-REC-COUNT = 0
               MOVE "No Agent records found" TO WS-ERROR-MESSAGE
               PERFORM DISPLAY-MESSAGE
           END-IF.

       DISPLAY-MAIN-MENU.
           MOVE 1 TO WS-LINE-NUM.
           DISPLAY "=================================="
               " AGENT MAINTENANCE ".
           DISPLAY "=================================="
               " ".
           DISPLAY " ".
           DISPLAY "Option | Agent #   | Agent Name"
               " | Password".
           DISPLAY "--------|-----------|"
               "--------|----------".

      * Display subfile records
           PERFORM VARYING WS-REC-IDX FROM 1 BY 1
               UNTIL WS-REC-IDX > WS-SUBFILE-REC-COUNT

               MOVE SPACE TO WS-DISPLAY-LINE
               STRING
                   "   " DELIMITED BY SIZE
                   " | " DELIMITED BY SIZE
                   SF-AGENT-NO(WS-REC-IDX) DELIMITED BY SIZE
                   " | " DELIMITED BY SIZE
                   SF-AGENT-NAME(WS-REC-IDX) DELIMITED BY "  "
                   " | " DELIMITED BY SIZE
                   SF-AGENT-PASSWORD(WS-REC-IDX) DELIMITED BY "  "
                   INTO WS-DISPLAY-LINE
               END-STRING
               DISPLAY WS-DISPLAY-LINE
           END-PERFORM.

           DISPLAY " ".
           DISPLAY "=================================="
               " Actions ".
           DISPLAY "=================================="
               " ".
           DISPLAY " 1 = Create new agent".
           DISPLAY " 2 = Read agent details".
           DISPLAY " 3 = Update agent".
           DISPLAY " 4 = Delete agent".
           DISPLAY " ".
           DISPLAY "Press 'Q' or 'X' to exit, "
               "or select an action (1-4):".

       GET-USER-INPUT.
           MOVE SPACES TO WS-USER-INPUT.
           ACCEPT WS-OPTION.

           EVALUATE WS-OPTION
               WHEN "Q"
               WHEN "X"
               WHEN "q"
               WHEN "x"
                   MOVE "Y" TO WS-EXIT-FLAG
                   MOVE "N" TO WS-CONTINUE
               WHEN OTHER
                   MOVE "N" TO WS-EXIT-FLAG
           END-EVALUATE.

       PROCESS-MENU-OPTION.
           EVALUATE WS-OPTION
               WHEN "1"
                   PERFORM CREATE-RECORD
               WHEN "2"
                   PERFORM READ-RECORD
               WHEN "3"
                   PERFORM UPDATE-RECORD
               WHEN "4"
                   PERFORM DELETE-RECORD
               WHEN OTHER
                   MOVE "Invalid option. Please select 1-4"
                       TO WS-ERROR-MESSAGE
                   PERFORM DISPLAY-MESSAGE
           END-EVALUATE.

       CREATE-RECORD.
           DISPLAY " ".
           DISPLAY "=================================="
               " CREATE NEW AGENT ".
           DISPLAY "=================================="
               " ".

      * Input validation loop
           PERFORM UNTIL WS-VALIDATION-FLAG = "Y"
               DISPLAY "Enter Agent Number (1-999999999): "
                   NO ADVANCING.
               ACCEPT WS-AGENT-NO.

               IF WS-AGENT-NO = 0
                   MOVE "Agent Number is required"
                       TO WS-ERROR-MESSAGE
                   PERFORM DISPLAY-MESSAGE
               ELSE
                   MOVE "Y" TO WS-VALIDATION-FLAG
               END-IF
           END-PERFORM.

           MOVE "N" TO WS-VALIDATION-FLAG.

      * Check if record already exists
           MOVE WS-AGENT-NO TO AGENT-NO OF AGENTS-REC.
           READ AGENTS-FILE INTO AGENTS-REC
               KEY IS AGENT-NO OF AGENTS-REC
               AT END
                   MOVE "N" TO WS-FOUND-FLAG
               NOT AT END
                   MOVE "Y" TO WS-FOUND-FLAG
           END-READ.

           IF WS-FOUND-FLAG = "Y"
               MOVE "ERROR: Agent Number already exists"
                   TO WS-ERROR-MESSAGE
               PERFORM DISPLAY-MESSAGE
               EXIT PARAGRAPH
           END-IF.

      * Input agent name
           PERFORM UNTIL WS-VALIDATION-FLAG = "Y"
               DISPLAY "Enter Agent Name (up to 64 chars): "
                   NO ADVANCING.
               ACCEPT WS-AGENT-NAME.

               IF WS-AGENT-NAME = SPACES
                   MOVE "Agent Name is required"
                       TO WS-ERROR-MESSAGE
                   PERFORM DISPLAY-MESSAGE
               ELSE
                   MOVE "Y" TO WS-VALIDATION-FLAG
               END-IF
           END-PERFORM.

           MOVE "N" TO WS-VALIDATION-FLAG.

      * Input password
           DISPLAY "Enter Password (up to 64 chars, optional): "
               NO ADVANCING.
           ACCEPT WS-AGENT-PASSWORD.

      * Write record to file
           MOVE WS-AGENT-NO TO AGENT-NO OF AGENTS-REC.
           MOVE WS-AGENT-NAME TO AGENT-NAME OF AGENTS-REC.
           MOVE WS-AGENT-PASSWORD TO AGENT-PASSWORD OF AGENTS-REC.

           WRITE AGENTS-REC
               INVALID KEY
                   MOVE "ERROR creating record"
                       TO WS-ERROR-MESSAGE
               NOT INVALID KEY
                   MOVE "Record created successfully"
                       TO WS-ERROR-MESSAGE
           END-WRITE.

           PERFORM DISPLAY-MESSAGE.
           PERFORM LOAD-SUBFILE.

       READ-RECORD.
           DISPLAY " ".
           DISPLAY "Enter Agent Number to read: " NO ADVANCING.
           ACCEPT WS-FIND-AGENT-NO.

           MOVE WS-FIND-AGENT-NO TO AGENT-NO OF AGENTS-REC.

           READ AGENTS-FILE INTO AGENTS-REC
               KEY IS AGENT-NO OF AGENTS-REC
               AT END
                   MOVE "Agent record not found"
                       TO WS-ERROR-MESSAGE
                   PERFORM DISPLAY-MESSAGE
               NOT AT END
                   PERFORM DISPLAY-DETAIL-SCREEN
           END-READ.

       UPDATE-RECORD.
           DISPLAY " ".
           DISPLAY "Enter Agent Number to update: " NO ADVANCING.
           ACCEPT WS-FIND-AGENT-NO.

           MOVE WS-FIND-AGENT-NO TO AGENT-NO OF AGENTS-REC.

           READ AGENTS-FILE INTO AGENTS-REC
               KEY IS AGENT-NO OF AGENTS-REC
               AT END
                   MOVE "Agent record not found"
                       TO WS-ERROR-MESSAGE
                   PERFORM DISPLAY-MESSAGE
               NOT AT END
                   PERFORM DISPLAY-DETAIL-EDIT-SCREEN

                   IF WS-CANCEL-FLAG = "N"
                       PERFORM PERFORM-UPDATE-OPERATION
                   END-IF
           END-READ.

       PERFORM-UPDATE-OPERATION.
           MOVE WS-FIND-AGENT-NO TO AGENT-NO OF AGENTS-REC.
           MOVE WS-AGENT-NAME TO AGENT-NAME OF AGENTS-REC.
           MOVE WS-AGENT-PASSWORD TO AGENT-PASSWORD OF AGENTS-REC.

           REWRITE AGENTS-REC
               INVALID KEY
                   MOVE "ERROR updating record"
                       TO WS-ERROR-MESSAGE
               NOT INVALID KEY
                   MOVE "Record updated successfully"
                       TO WS-ERROR-MESSAGE
           END-REWRITE.

           PERFORM DISPLAY-MESSAGE.
           PERFORM LOAD-SUBFILE.

       DELETE-RECORD.
           DISPLAY " ".
           DISPLAY "Enter Agent Number to delete: " NO ADVANCING.
           ACCEPT WS-FIND-AGENT-NO.

           MOVE WS-FIND-AGENT-NO TO AGENT-NO OF AGENTS-REC.

           READ AGENTS-FILE INTO AGENTS-REC
               KEY IS AGENT-NO OF AGENTS-REC
               AT END
                   MOVE "Agent record not found"
                       TO WS-ERROR-MESSAGE
                   PERFORM DISPLAY-MESSAGE
               NOT AT END
                   DISPLAY " "
                   DISPLAY "Confirm delete? (Y/N): " NO ADVANCING
                   ACCEPT WS-CANCEL-FLAG

                   IF WS-CANCEL-FLAG = "Y"
                       OR WS-CANCEL-FLAG = "y"
                       PERFORM PERFORM-DELETE-OPERATION
                   ELSE
                       MOVE "Delete cancelled"
                           TO WS-ERROR-MESSAGE
                       PERFORM DISPLAY-MESSAGE
                   END-IF
           END-READ.

       PERFORM-DELETE-OPERATION.
           DELETE AGENTS-FILE
               RECORD
               INVALID KEY
                   MOVE "ERROR deleting record"
                       TO WS-ERROR-MESSAGE
               NOT INVALID KEY
                   MOVE "Record deleted successfully"
                       TO WS-ERROR-MESSAGE
           END-DELETE.

           PERFORM DISPLAY-MESSAGE.
           PERFORM LOAD-SUBFILE.

       DISPLAY-DETAIL-SCREEN.
           DISPLAY " ".
           DISPLAY "=================================="
               " AGENT DETAILS (READ-ONLY) ".
           DISPLAY "=================================="
               " ".
           DISPLAY "Agent Number: " AGENT-NO OF AGENTS-REC.
           DISPLAY "Agent Name  : " AGENT-NAME OF AGENTS-REC.
           DISPLAY "Password    : " AGENT-PASSWORD OF AGENTS-REC.
           DISPLAY " ".
           DISPLAY "Press ENTER to continue...".
           ACCEPT WS-USER-INPUT.

       DISPLAY-DETAIL-EDIT-SCREEN.
           MOVE "N" TO WS-CANCEL-FLAG.
           MOVE AGENT-NAME OF AGENTS-REC TO WS-AGENT-NAME.
           MOVE AGENT-PASSWORD OF AGENTS-REC
               TO WS-AGENT-PASSWORD.

           DISPLAY " ".
           DISPLAY "=================================="
               " EDIT AGENT ".
           DISPLAY "=================================="
               " ".
           DISPLAY "Agent Number: " AGENT-NO OF AGENTS-REC.
           DISPLAY " ".
           DISPLAY "Current Agent Name: " AGENT-NAME OF AGENTS-REC.
           DISPLAY "Enter new Agent Name (or press ENTER to keep): "
               NO ADVANCING.
           ACCEPT WS-AGENT-NAME.

           DISPLAY " ".
           DISPLAY "Current Password  : " AGENT-PASSWORD OF AGENTS-REC.
           DISPLAY "Enter new Password (or press ENTER to keep): "
               NO ADVANCING.
           ACCEPT WS-AGENT-PASSWORD.

           DISPLAY " ".
           DISPLAY "Save changes? (Y/N): " NO ADVANCING.
           ACCEPT WS-CANCEL-FLAG.

           IF WS-CANCEL-FLAG NOT = "Y"
               AND WS-CANCEL-FLAG NOT = "y"
               MOVE "Y" TO WS-CANCEL-FLAG
           ELSE
               MOVE "N" TO WS-CANCEL-FLAG
           END-IF.

       DISPLAY-MESSAGE.
           DISPLAY " ".
           DISPLAY "=================================="
               "==================================".
           DISPLAY WS-ERROR-MESSAGE.
           DISPLAY "=================================="
               "==================================".
           DISPLAY " ".
           DISPLAY "Press ENTER to continue...".
           ACCEPT WS-USER-INPUT.

       REFRESH-SUBFILE.
           PERFORM LOAD-SUBFILE.

       CLOSE-FILES.
           CLOSE AGENTS-FILE.
           IF FILE-STATUS-CODE NOT = "00"
               DISPLAY "WARNING: Error closing AGENTS file"
               DISPLAY "File Status: " FILE-STATUS-CODE
           END-IF.

       END PROGRAM AGENTS-CRUD.

