//==============================================================================================
// Copilot comment: This file implements the RobotBasic side of the UART command protocol.
//==============================================================================================
// Communication protocol "COMP" for UART
// Author: NightMoth
// Created on 01 JUNE 2025, 23:46
// Finished on 10 JUNE 2025, 13:38
// 
// Idea based on [1].
//
// Data packet (command packet) - string to be sent/received via UART -  has this form:
// '[', commStr, ']'
// '[' and ']' - start/end packet symbols
// commStr - command string - has this form: 
// cmdLbl, cmdType, cmdArg[2...16]
// where:
// cmdLbl - one-char label that specifies command or parameter to be set or get
// cmdType - '?' or '=', command string command type: '?' - get parameter, '=' - set parameter
// cmdArg - command string argument: value for the parameter to set or the value returned.
//          numerical values encoded in two bits (two char string)
//
// Max length of data packet to send and receive via UART = 20 
// Min length of data packet to send and receive via UART = 6
// Max length of command string to send and receive via UART = 18 
// Min length of command string to send and receive via UART = 4
// Max length of command string argument to send and receive via UART = 16 
// Min length of command string string to send and receive via UART = 2
//
// 16 chars - enough for 16-digit LCD
// 2-bit integers - to save space/traffic, enough for MCU two bit timer.
// 
// Commands and arguments
// (Use functions COMP_setValue() and COMP_requestValue() to send commands and request data via UART.)
// 1) Turn servo motor left/right
//    cmdLbl: COMP_LBL_TRN = 'T'
//    cmdType: '=' (set)
//    cmdArg: 'r' (step right), 'l' (step left), 'R' (all way right), 'L' (all way left), 'C' (center)
//    (function COMP_setValue will automatically add spacebar to make two-char cmdArg)
//    cmdStr example: "T=r "
//    cmdPck example: "[T=r ]"
// 2) Get/set the number of timer ticks for the PWM pulse high time (PWM width in timer ticks).
//    - When setting value of ticks, first need to encode two-byte integer (number of ticks) into two-byte string
//    using COMP_tbInt2str() and send this string as command argument
//    - When getting value of ticks, need to decode received two-byte string into two-byte integer
//    using COMP_str2tbInt()
//    cmdLbl: COMP_LBL_HTICKS = 'H'
//    cmdType: '?' (get) or '=' (set)
//    cmdArg: two-byte value in a form of two char string. first char encodes MSB, 
//    second char encodes LSB
//    cmdStr examples: "H?  ", "H=$â"  ("$â" encodes decimal 9442: bits are 00100100 11100010 = 9442)
//    cmdPck examples: "[H?  ]", "[H=$â]"
// 3) Get distance in mm detected by distance sensor
//    - When getting distance, need to decode received two-byte string into two-byte integer
//    using COMP_str2tbInt()
//    cmdLbl: COMP_LBL_DST = 'D'
//    cmdType: '?'
//    cmdArg: two-byte value in a for of two char string. first char encodes MSB,
//    second char encodes LSB
//    cmdStr examples "D?  ", "D= -" (" -" encodes 150: bits are 00000000 10010110 = 150)
//    cmdPck examples "[D?  ]", "[D= -]"
// 4) Send text message
//    cmdLbl: COMP_LBL_MSG = 'M'
//    cmdType: '='
//    cmdArg: string up to 16 chars
//    cmdStr examples: "M=OK"
//    cmdPck examples: "[M=OK]"
//
// !!!
// THESE GLOBAL FLAGS AND VARS MUST BE DECLARED IN MAIN PROGRAMM:
// UART related:
//
//******************
//* Same as in MCU *
//******************
// UART_BAUD_RATE = br9600     // UART baud rate
// COMP_PCK_LMAX = 20          // max length of data packet
// COMP_PCK_LMIN = 6           // min length of data packet
// COMP_CS_LMAX = 18           // max length of command string
// COMP_CS_LMIN = 4            // min length of command string
// COMP_ARG_LMAX = 16          // max length of command string
// COMP_ARG_LMIN = 2           // min length of command string
// COMP_PCK_FST = "["          // first symbol of data packet
// COMP_PCK_LST = "]"          // last symbol of data packet
// COMP_TYPE_GET = "?"         // command type GET (Request value)
// COMP_TYPE_SET = "="         // command type SET (Set value)
// COMP_LBL_HTICKS = "H"       // label for PWM T_high timer ticks command
// COMP_LBL_DIST = "D"         // label for distance-detection command
// COMP_LBL_DISTSTR = "S"      // label for distance-detection command that returns a string
// COMP_LBL_MSG = "M"          // label for text message command
// COMP_LBL_TRN = "T"          // label for servo motor turn command
// COMP_ARG_SR = "r"           // command argument "Step right"
// COMP_ARG_SL = "l"           // command argument "Step left"
// COMP_ARG_FR = "R"           // command argument "Full right"
// COMP_ARG_FL = "L"           // command argument "Full left"
// COMP_ARG_C = "C"            // command argument "Center"
//*****************
// COMP_ARG_AKN = "OK"         // Acknowledgment message, *COMP_PCK_AKN on the MCU side
// COMP_ARG_NAK = COMP_ARG_NAK // Negative acknowledgment message, *COMP_PCK_NAK on the MCU side
//*****************
// UART_COM_PORT_DEF = 4       // Default COM port
// UART_FLAG_CONNECTED = 0     // Flag, indicates UART connection
// UART_WAIT_FLAG = 0          // Flag, waiting for message via UART
// UART_RX_WAIT_TIME = 100     // mS, one time wait for RX
// UART_RX_MAX_WAIT_TIME = 150 // max wait for RX in milliseconds
// COMP_RAW_OUT = ""           // stores last raw data sent out by UART
// COMP_RAW_IN = ""            // stores last raw data received by UART
// COMP_DATA_HTICKS = 0        // ticks, Stores actual pwm pulse width PWM T_high received from MCU
// COMP_DATA_DIST = 0          // mm, Stores actual detected distance received from sensor
//
// Refs:
// [1] adnbr, "Parsing simple USART commands," adnbr.co.uk. Accessed: Jun. 10, 2025. [Online]. 
// Available: https://adnbr.co.uk/articles/parsing-simple-usart-commands
//
//==============================================================================================
// Call LOG_write(string) (optional) can be defined in main program
//
//==============================================================================================
Sub UART_receive(clearBuf)

    // Created 2025-06-09, 17:41
    // Last updated
    //
    // This function tries to receive data via UART
    // after waiting some defined time for data
    // arriving
    //
    // Mechanics:
    // - wait some time for data to arrive
    // - return UART buffer
    //
    // Arguments:
    // - clearBuf - 1 - clear uart buffer before receiving
    //   0 - don't clear
    //
    // Returns
    // - rawStr - string received via UART
    //
    // Global flags/variables:
    // - UART_RX_WAIT_TIME
    
    Call LOG_write("FSTART: UART_receive(clearBuf)")
    Call LOG_write("Argument: clearBuf = " + ToString(clearBuf))

         // clear input serial buffer
         if clearBuf == 1
            ClearSerBuffer 1
         endif
    
         // received string initialisation
         rawStr = ""
    
         // number of received bytes in buffer initialisation
         n = 0
    
         // timer initialisation
         tmrRX = Timer()
    
    Call LOG_write("wait " + ToString(_UART_RX_WAIT_TIME) + " ms")
    
         // wait UART_RX_WAIT_TIME milliseconds
         while Timer() - tmrRX < _UART_RX_WAIT_TIME
               // do nothing
         wend
    
    Call LOG_write("End wait")
    
         // check how many bytes in buffer received
         CheckSerBuffer n
    
    Call LOG_write("Bytes in serial buffer: " + ToString(n))
    
         // read content of serial buffer into rawStr
         if n>0
            SerIn rawStr 
         endif
    
    Call LOG_write("raw string in serial buffer rawStr= " + rawStr)
    Call LOG_write("FRETURN: " + ToString(rawStr))
    Call LOG_write("FEND: UART_receive(clearBuf)")

Return rawStr
//==============================================================================================
Sub UART_sendStr(strToSend)

    Call LOG_write("FSTART: UART_sendStr(strToSend)")
    Call LOG_write("Argument: strToSend = " + ToString(strToSend))

         // Clear output serial buffer
         ClearSerBuffer 2
    
         // Send str
         SerOut strToSend
         _COMP_RAW_OUT = strToSend
    
    Call LOG_write("FEND: UART_sendStr(strToSend)")

Return
//==============================================================================================
Sub UART_receiveRawStr()

    // This function tries to receive data via UART
    // before the end of max allowed waiting time

    // Mechanics:
    // - use UART_receive() until the allowed maximum
    // wait time ends or a string is received.

    // Arguments:
    // - NONE

    // Returns
    // - rawStr - string received via UART

    // Global flags/variables:
    // - UART_RX_MAX_WAIT_TIME
    
    Call LOG_write("FSTART: UART_receiveRawStr()")
    
         // timer initialisation
         tmrMaxWT = Timer()
    
         // received string initialisation
         rawStr = ""
    
    Call LOG_write("Starting attempts to receive, max wait time = " + _UART_RX_MAX_WAIT_TIME)
         
         // Repeat until the maximum UART_RX_MAX_WAIT_TIME is exceeded.
         Repeat    
                   // Try to receive string from serial buffer
                   Call UART_receive(False)
                   rawStr = UART_receive__Result
      
                   Call LOG_write("rawStr = " + ToString(rawStr))
       
                   // break loop if received
                   if length(rawStr) > 0
                      break
                   endif                                              
         Until Timer() - tmrMaxWT > _UART_RX_MAX_WAIT_TIME
    
    Call LOG_write("Finishing attempts to receive")
    
         _COMP_RAW_IN = rawStr
   
    Call LOG_write("FRETURN: " + ToString(rawStr)) 
    Call LOG_write("FEND: UART_receiveRawStr()")

Return rawStr
//==============================================================================================
Sub COMP_str2tbInt(strData)

    n = length(strData)
    lsb = 0%00000000
    msb = 0%00000000
    
    if n == 1    
       lsb = GetStrByte(strData,n)
       msb = 0%00000000    
    elseif n > 1
       lsb = GetStrByte(strData,n)
       msb = GetStrByte(strData,n-1)
    else
       // do nothing
    endif
    
    tbInt = BinToInt((msb << 8) | lsb)

Return tbInt
//==============================================================================================
Sub COMP_tbInt2str(tbInt)

    if tbInt <= 255
        strData = ToString(ToByte(tbInt))
    else
        scndChar = ToString(ToByte(tbInt))
        fstChar = ToString(ToByte(tbInt >> 8))
        strData = fstChar + scndChar
    endif
    
Return strData
//==============================================================================================
Sub COMP_extComStr(rawStr)
    // This function extracts command string from
    // raw string or command packed received
    //
    // NOTE: string index in RB starts with 1 !!!
    //
    // Mechanics:
    // - only characters between the "[" and "]" start/end symbols count as
    //  command string
    // - command string starts from last start symbol "[" found
    // - "]" symbol found before minimal command string length 
    //  not counts as end symbol. Only end symbol with index >=
    //  minimal command string length counts as end symbol.
    // - if there is no "]" end symbol before or at the end of maximum
    //  string length, retur empty string.
    //
    // Arguments:
    // - rawStr - raw string to extract command string from it
    //
    // Returns
    // - commStr - extracted command string
    // 
    // Global flags/variables:
    // - COMP_PCK_LMAX
    // - COMP_PCK_LMIN
    
    Call LOG_write("FSTART: COMP_extComStr(rawStr)")
    Call LOG_write("Argument: rawStr = " + ToString(rawStr))
    
         // commStr initialisation
         commStr = ""
    
         // flag extraction started
         extractionStartedFlag = 0
    
         // string index initialisation (in RB starts from 1)
         n = 1
    
         // extract commStr from rawStr
         While n <= length(rawStr)
    
               if n > length(rawStr)
                  Call LOG_write("FRETURN: empty string") 
                  Call LOG_write("FEND: COMP_extComStr(rawStr)")
                  Return ""
               endif 
    
               if extractionStartedFlag == 1
                  if Substring(rawStr,n,1) == _COMP_PCK_LST AND length(commStr) >= _COMP_CS_LMIN
                     Break
                  else 
                     commStr = commStr + Substring(rawStr,n,1)
                     n++
                     continue
                  endif
               else
                  if (Substring(rawStr,n,1) == _COMP_PCK_FST) AND ((Substring(rawStr,n+2,1) == _COMP_TYPE_SET) OR (Substring(rawStr,n+2,1) == _COMP_TYPE_GET))
                     commStr = ""
                     extractionStartedFlag = 1
               endif
               
               n++
               continue

         wend
    
    Call LOG_write("commStr = " + ToString(commStr))
    Call LOG_write("FRETURN: " + ToString(commStr))
    Call LOG_write("FEND: COMP_extComStr(rawStr)")
    
Return commStr
//==============================================================================================
Sub COMP_parseCommArg(commStr)
    // This function parses the command string and returns the command argument.
    // NOTE: this version only parses "set" command strings (type "=").
    // NOTE: string index in RB starts with 1 !!!
    //
    // Mechanics:
    // - Checks for command label and "=" symbol. If not found,
    //  returns COMP_ARG_NAK
    // - for numerical arguments returns only two chars (two bytes)
    // - for "turn" command returns only one char
    //
    // Arguments:
    // - commStr - command string
    //
    // Returns
    // - strReply - string with command argument
    //
    // Global flags/variables:
    // - COMP_LBL_HTICKS
    // - COMP_LBL_DIST
    // - COMP_LBL_MSG
    // - COMP_LBL_TRN
    
    Call LOG_write("FSTART: COMP_parseCommArg(commStr)")
    Call LOG_write("Argument: commStr = " + ToString(commStr))
    
         strReply = ""
    
         if Substring(commStr,1,1) == _COMP_LBL_TRN
            if Substring(commStr,2,1) == _COMP_TYPE_SET
               strReply = Substring(commStr,3,1)
            else
               Call LOG_write("Wrong format: Wrong command type")
               Call LOG_write("FRETURN:FAIL")
               Call LOG_write("FEND: COMP_parseCommArg(commStr)")
               Return _COMP_ARG_NAK
            endif
         elseif Substring(commStr,1,1) == _COMP_LBL_HTICKS OR Substring(commStr,1,1) == _COMP_LBL_DIST
            if Substring(commStr,2,1) == _COMP_TYPE_SET
               strReply = Substring(commStr,3,2)
            else
               Call LOG_write("Wrong format: Wrong command type")
               Call LOG_write("FRETURN:FAIL")
               Call LOG_write("FEND: COMP_parseCommArg(commStr)")
               Return _COMP_ARG_NAK
            endif
         elseif Substring(commStr,1,1) == _COMP_LBL_MSG
            if Substring(commStr,2,1) == _COMP_TYPE_SET
               strLength = length(commStr)
               strReply = Substring(commStr,3,strLength - 2)
            else
               Call LOG_write("Wrong format: Wrong command type")
               Call LOG_write("FRETURN:FAIL")
               Call LOG_write("FEND: COMP_parseCommArg(commStr)")
               Return _COMP_ARG_NAK
            endif
         else
               Call LOG_write("Wrong format: Wrong command label")
               Call LOG_write("FRETURN:FAIL")
               Call LOG_write("FEND: COMP_parseCommArg(commStr)")
               Return _COMP_ARG_NAK
         endif
    
    Call LOG_write("strReply = " + ToString(strReply))
    Call LOG_write("FRETURN: " + ToString(strReply))
    Call LOG_write("FEND: COMP_parseCommArg(commStr)")

Return strReply
//==============================================================================================
Sub COMP_doConversation(cmdPck)
    // This function sends command packet to and returns reply (in a form
    // of string) from connected device, or string COMP_ARG_NAK
    // if not success.
    // Reply is according to request coded in a command string
    // argument. It can be text message or encoded  two-byte
    // numeric value.
    // Numeric values supposed to be returned as two-byte
    // integers in a form of two-char string.
    // First char - MSB, Second char - LSB
    //
    // Mechanics:
    // - prepare for UART sending/receiving.
    // - use UART_sendStr() to send command packet via UART
    // - use UART_receiveRawStr() to receive raw string via UART
    // - use COMP_extractCommStr() function to extract command string
    //   from received raw string.
    // - use COMP_parseCommArg() to parse the reply from the received
    //   command string
    //
    // Arguments:
    // - cmdStr - command string to be send to connected device
    //
    // Return:
    // - strReply - string that represents the requested value
    //
    // Global flags/variables:
    // UART_WAIT_FLAG
    
    Call LOG_write("FSTART: COMP_doConversation(cmdPck)")
    Call LOG_write("cmdPck = " + ToString(cmdPck))
    Call LOG_write("UART_WAIT_FLAG = " + ToString( _UART_WAIT_FLAG))
    
         // If UART is busy return FAIL
         if _UART_WAIT_FLAG == 1
            Call LOG_write("UART is busy (UART_WAIT_FLAG)")
            Call LOG_write("FRETURN:FAIL")
            Call LOG_write("FEND: COMP_doConversation(cmdPck)")
            Return _COMP_ARG_NAK
         endif
    

         // disable interrupts
         AllowEvents OFF

         // raw string received from via UART initialisation
         rawStr = ""

         // Clear input serial buffer
         ClearSerBuffer 1

         // Send packet via UART
         Call UART_sendStr(cmdPck)

         // Set UART wait flag
         _UART_WAIT_FLAG = 1

         // receive reply raw str
         Call UART_receiveRawStr()
         rawStr = UART_receiveRawStr__Result

         // Clear UART wait flag
         _UART_WAIT_FLAG = 0

         // Extract command string from raw string
         Call COMP_extComStr(rawStr)
         commStr = COMP_extComStr__Result
 
         // If command string not extracted
         if length(commStr) == 0
            Call LOG_write("No command string extracted")
            Call LOG_write("FRETURN:FAIL")
            Call LOG_write("FEND: COMP_doConversation(cmdPck)")
            AllowEvents ON
            Return _COMP_ARG_NAK
         endif

         // Parce comm str to get reply
         Call COMP_parseCommArg(commStr)
         strReply = COMP_parseCommArg__Result

         // enable interrupts
         AllowEvents ON
    
    Call LOG_write("strReply = " + ToString(strReply))
    Call LOG_write("FRETURN: " + ToString(strReply))
    Call LOG_write("FEND: COMP_doConversation(cmdPck)")

Return strReply
//==============================================================================================
Sub COMP_requestValue(cmdLbl)

    // This function returns value (in a form
    // of string) of some variable/parameter
    // from connected device, or string COMP_ARG_NAK
    // if not success. It can be text message or encoded two-byte
    // numeric value.
    // Numeric values supposed to be returned as two-byte
    // integers in a form of two-char string.
    // First char - MSB, Second char - LSB
    //
    // Mechanics:
    // - make command packet to request value
    // - use COMP_doConversation() function to send request 
    //   command packet and get reply.
    //
    // Arguments:
    // - cmdLbl - Label of variable/parameter need to request value
    // 
    // Return
    // - strReply - string that represents the requested value
    
    Call LOG_write("FSTART: COMP_requestValue(cmdLbl)")
    Call LOG_write("cmdLbl = " + ToString(cmdLbl))
    
         cmdArg = "  "  // two empty chars
         // make command packet string
         cmdPck = _COMP_PCK_FST + cmdLbl + _COMP_TYPE_GET + cmdArg + _COMP_PCK_LST   
    
         // make COMP uart conversation
         CALL COMP_doConversation(cmdPck)
         strReply = COMP_doConversation__Result
    
    Call LOG_write("strReply = " + ToString(strReply))
    Call LOG_write("FRETURN: " + ToString(strReply))
    Call LOG_write("FEND: COMP_requestValue(cmdLbl)")

Return strReply
//==============================================================================================
Sub COMP_setValue(cmdLbl, cmdArg)

    // This function sends a commant (in a form
    // of string) to connected device. Connected device supposed 
    // to send COMP_ARG_AKN if suces or string COMP_ARG_NAKif not success. 
    // 
    // Mechanics:
    // - make command packet to send command value
    // - use COMP_doConversation() function to send
    //  command packet and get reply.
    // 
    // Arguments:
    // - cmdLbl - Label of variable/parameter need to set on connected device
    // - cmdArg - command argument (for example value)
    //
    // Return
    // - strReply - COMP_ARG_AKN or COMP_ARG_NAK
    // 
    // GLobal flags/vars
    // COMP_PCK_LMAX
    
    Call LOG_write("FSTART: COMP_setValue(cmdLbl, cmdArg)")
    Call LOG_write("cmdLbl = " + ToString(cmdLbl))
    Call LOG_write("cmdArg = " + ToString(cmdArg))
    
         if length(cmdArg) == 1
            cmdArg = cmdArg + " "       // add one space
         endif
    
         // make command packet string
         cmdPck = _COMP_PCK_FST + cmdLbl + _COMP_TYPE_SET + cmdArg + _COMP_PCK_LST

         // make COMP uart conversation
         CALL COMP_doConversation(cmdPck)
         strReply = COMP_doConversation__Result 

    Call LOG_write("strReply = " + ToString(strReply))
    Call LOG_write("FRETURN: " + ToString(strReply))
    Call LOG_write("FEND: COMP_setValue(cmdLbl, cmdArg)")

Return strReply
