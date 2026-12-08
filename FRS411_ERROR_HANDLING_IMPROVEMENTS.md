# FRS411.RPG - Error Handling Improvements

## Current State Analysis

**Current Issues:**
1. ❌ No error handling on CALL to 'QCMDEXC'
2. ❌ No validation of input parameters
3. ❌ No program status monitoring
4. ❌ No message file defined for error messages
5. ❌ No file I/O error handling
6. ❌ No validation of DLYTIM value
7. ❌ No monitor blocks (MONMSG)
8. ❌ No diagnostic data for debugging
9. ❌ No cleanup on abnormal termination
10. ❌ No feedback to user on command execution failures

---

## Recommended Improvements

### **1. Add Program Status Data Structure (SDS)**

```RPG
     I*
     I           SDS
     I                                        1  10 @PGM
     I                                       11  150@STAT
     I                                       40  46 @MSGID
     I                                       91 169 @DATA
     I                                      244 253 @JOBNA
     I                                      254 263 @USRNA
     I                                      264 269 @JOBNO
     I                                      424 430 @PROC
```

**Purpose:** Capture runtime errors, job info, and procedure names

---

### **2. Add Message Data Structures**

```RPG
     I            DS
     I I            256                   B   1   40MSGSIZ
     I I            0                     B   5   80MSGLEN
     I I            'FRSMSGF   FLGHT400  '    9  28 MSGF
     I I            '*INFO     '             29  38 MSGTYP
     I I            '    '                   39  42 MSGKEY
     I*
     I            DS
     I I            0                     B   1   40RMVCTR
     I I            '*         '              5  14 RMVMSQ
     I I            '*ALL      '             15  24 RMVCLR
     I I            '    '                   25  28 RMVKEY
     I*
     I            DS
     I I            0                     B   1   40SNDCTR
     I I            80                    B   5   80SNDLEN
     I I            'FRSMSGF   FLGHT400  '    9  28 SNDMSGF
     I I            '*ESCAPE   '             29  38 SNDTYP
```

**Purpose:** Standardize API calls for message handling

---

### **3. Add Command Execution Error Handling**

```RPG
     C           FAXDLY    BEGSR                            * Execute delay command
     C*            Monitor for command execution errors
     C                     Z-ADD18        CMDLEN 155
     C                     CALL 'QCMDEXC'
     C                     PARM           CRTCMD
     C                     PARM           CMDLEN
     C*
     C           *STAT     IFEQ '00000'                     * No error
     C                     SETON                       99   * Success indicator
     C                     ELSE                             * Command failed
     C                     SETON                       98   * Error indicator
     C                     MOVE 'FRS0100' MSGID             * Command error msg
     C                     EXSR @SNDMS                      * Send message
     C                     ENDIF
     C                     ENDSR
```

**Purpose:** Trap command execution failures and notify user

---

### **4. Add Input Validation**

```RPG
     C                     WRITEFKEYS2
     C                     MOVE '2'       DLYTIM           * Move delay value
     C*
     C           DLYTIM    IFEQ '1'                         * Validate 1-9
     C           DLYTIM    OREQ '2'
     C           DLYTIM    OREQ '3'
     C           DLYTIM    OREQ '4'
     C           DLYTIM    OREQ '5'
     C           DLYTIM    OREQ '6'
     C           DLYTIM    OREQ '7'
     C           DLYTIM    OREQ '8'
     C           DLYTIM    OREQ '9'
     C                     EXSR FAXDLY
     C                     ELSE
     C                     MOVE 'FRS0101' MSGID             * Invalid delay
     C                     EXSR @SNDMS
     C                     ENDIF
```

**Purpose:** Prevent invalid delay times from being used

---

### **5. Add File I/O Error Handling**

```RPG
     C                     WRITEFRSWIN
     C                     IF             *IN99 = *ON
     C                     MOVE 'FRS0102' MSGID             * Write error
     C                     EXSR @SNDMS
     C                     GOTO END
     C                     ENDIF
     C*
     C                     EXFMTFKEYS
     C                     IF             *IN99 = *ON
     C                     MOVE 'FRS0103' MSGID             * Format error
     C                     EXSR @SNDMS
     C                     GOTO END
     C                     ENDIF
```

**Purpose:** Detect and handle display file I/O errors

---

### **6. Add MONMSG Exception Handling**

```RPG
     FFRSH411DFCF  E                    WORKSTN      KINFDS WSDS
     C*
     C                     MONMSG     MSGID(CPF0000 MCH0000)
     C                              EXEC(EXSR ERRMSG)
     C*
     C                     WRITEFRSWIN
     C                     EXFMTFKEYS
```

**Purpose:** Catch all unexpected errors at program level

---

### **7. Add Subroutine for Error Messages**

```RPG
     C           @SNDMS    BEGSR                            * Send message
     C*            Call IBM API to send error/info message
     C                     CALL 'QMHSNDPM'
     C                     PARM           MSGID
     C                     PARM           MSGF
     C                     PARM           MSGDTA
     C                     PARM           MSGLEN
     C                     PARM           MSGTYP
     C                     PARM           MSGQUE
     C                     PARM           SNDCTR
     C                     PARM           MSGKEY
     C                     ENDSR
     C*
     C           @RMVMS    BEGSR                            * Remove messages
     C*            Clear previous error messages
     C                     CALL 'QMHRMVPM'
     C                     PARM           RMVMSQ
     C                     PARM           RMVCTR
     C                     PARM           RMVKEY
     C                     PARM           RMVCLR
     C                     ENDSR
     C*
     C           ERRMSG    BEGSR                            * Handle errors
     C*            Unexpected program error
     C                     MOVE @STAT     MSGDTA
     C                     MOVE 'FRS0999' MSGID
     C                     EXSR @SNDMS
     C                     MOVE *ON       *INLR
     C                     ENDSR
```

**Purpose:** Centralized error message handling

---

### **8. Add Command Result Validation**

```RPG
     C           FAXDLY    BEGSR                            * Execute delay
     C                     Z-ADD18        CMDLEN 155
     C*
     C           CRTCMD    IFEQ *BLANKS                     * Validate command
     C                     MOVE 'FRS0104' MSGID
     C                     EXSR @SNDMS
     C                     GOTO FAXDEND
     C                     ENDIF
     C*
     C                     CALL 'QCMDEXC'
     C                     PARM           CRTCMD
     C                     PARM           CMDLEN
     C*
     C           @STAT     IFNE '00000'                     * Check status
     C                     MOVE 'FRS0105' MSGID
     C                     MOVE @STAT     MSGDTA
     C                     EXSR @SNDMS
     C                     ENDIF
     C*
     C           FAXDEND   ENDSR
```

**Purpose:** Verify command construction before execution

---

### **9. Add Function Key Error Handling**

```RPG
     C                     EXFMTFKEYS
     C*
     C           KEY       CABEQ@F03      USERXIT          * F03 pressed
     C           KEY       CABEQ@F12      USERXIT          * F12 pressed
     C           KEY       CABEQ@ENTER    PROCESS          * Enter pressed
     C           KEY       CABEQ@F06      PRINTMODE        * F06 print
     C                     MOVE 'FRS0106' MSGID             * Invalid key
     C                     EXSR @SNDMS
     C                     GOTO PROCESS
```

**Purpose:** Handle unexpected function key presses

---

### **10. Add Cleanup and Recovery**

```RPG
     C           END       TAG
     C*
     C                     EXSR @RMVMS                      * Clear messages
     C                     MOVE *ON       *INLR             * End program
     C*
     C           USERXIT   TAG
     C                     MOVE *ON       *INLR             * End program
     C                     RETURN
```

**Purpose:** Ensure clean program termination

---

## Complete Improved Error Handling Structure

| Error Type | Current | Improvement | Message |
|-----------|---------|-------------|---------|
| **Command Execution** | ❌ None | ✅ Monitor *STAT | FRS0100 |
| **Invalid Input** | ❌ None | ✅ Validate range | FRS0101 |
| **Write Error** | ❌ None | ✅ Monitor *IN99 | FRS0102 |
| **Format Error** | ❌ None | ✅ Monitor *IN99 | FRS0103 |
| **Empty Command** | ❌ None | ✅ Pre-validate | FRS0104 |
| **Execution Failure** | ❌ None | ✅ Check @STAT | FRS0105 |
| **Invalid Key Press** | ❌ Silently ignored | ✅ Message | FRS0106 |
| **Unexpected Error** | ❌ Crashes | ✅ MONMSG trap | FRS0999 |

---

## Implementation Priority

### **Phase 1 (Critical)** - Implement First
- [ ] Add SDS for status monitoring
- [ ] Add MONMSG at program level
- [ ] Monitor QCMDEXC return status
- [ ] Add error message subroutines

### **Phase 2 (Important)** - Implement Next
- [ ] Add input validation for DLYTIM
- [ ] Add file I/O error checks
- [ ] Add command validation
- [ ] Handle function key errors

### **Phase 3 (Enhancement)** - Nice to Have
- [ ] Add detailed error logging
- [ ] Add retry logic for transient errors
- [ ] Add performance monitoring
- [ ] Add audit trail

---

## Error Message IDs to Define

```
FRS0100 - Command execution failed: &1
FRS0101 - Invalid delay time: &1 (valid: 1-9)
FRS0102 - Display write error on format FRSWIN
FRS0103 - Display format error on FKEYS
FRS0104 - Command construction error: empty string
FRS0105 - Delay command failed with status: &1
FRS0106 - Invalid function key pressed: &1
FRS0999 - Unexpected program error: &1
```

---

## Benefits of Improvements

✅ **Reliability:** Catch and handle errors gracefully  
✅ **Debugging:** Know exactly what went wrong  
✅ **User Experience:** Clear error messages  
✅ **Data Integrity:** Validate before execution  
✅ **Maintainability:** Consistent error handling pattern  
✅ **Auditability:** Track all errors for compliance  

