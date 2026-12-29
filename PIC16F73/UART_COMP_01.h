/*
 * File:   UART_COMP_01.h
 * Author: NightMoth
 *
 * Created on 3 June 2025, 23:11
 * Finished on 11 June 2025, 9:03
 * 
 * Communication protocol "COMP" for UART
 * This version specifies commands to control
 * ultrasonic sensor and servo motor
 * 
 * Idea of how protocol data packet looks like found in [1].
 * "Data packets" are strings that look like this: "[T=r ]" (turn one step right),
 * "[M=OK]" (AKN message),"[D?  ]" (inquiry for detected detected by sensor),...etc
 * 
 * HOW IT WORKS, USAGE INSTRUCTION:
 * 1) Put COMP_RX2CS() into ISR - USART Receive Interrupt branch (RCIF == 1).
 * Function COMP_RX2CS() checks received bytes in UART buffer, and construct
 * a command string (COMP_CS) from these bytes if they are valid.
 * After command string is complete, it sets the COMP_WaitForCommEx flag
 * (it means "waiting for command string execution").
 * Do not update the command string before the COMP_WaitForCommEx flag is cleared
 * (before last command has been executed).
 * 2) Check COMP_WaitForCommEx flag in main loop. If the flag is set, 
 * execute COMP_exCS() function, then clear the flag.
 * 
 * Example:
 * 
 * void __interrupt() ISR (void);
 * 
 * void main(void) {
 *      UART_Init();    // PIC mcu UART initialisation
 *      SNR_init();     // Ultrasonic sensor initialization
 *      PWM_init();     // PWM related modules initialisation
 *      while(1) {
 *          if(COMP_WaitForCommEx) {
 *              COMP_exCS();
 *              COMP_WaitForCommEx = 0;
 *          }
 *      }
 * return;
 * }
 * 
 * void __interrupt() ISR (void) {
 *      if (RCIF == 1) {
 *          if(!COMP_WaitForCommEx) {
 *              COMP_RX2CS();
 *          }
 *          RCIF = 0;
 *      }
 * return
 * }
 *
 * "COMP" Data packet (command packet) has this form:
 * '[', char commStr[4...18], ']'
 * commStr (command string) has this form: 
 * char cmdLbl[1], char cmdType[1], char cmdArg[2...16]
 * where:
 * '[' and ']' - data packet start/end symbols
 * cmdLbl - first part of command string:
 *          one-char label that specifies parameter to be set or get
 * cmdType - secong part of command string:
 *          '?' or '=', type of command, '?' - get parameter, '=' - set parameter
 * cmdArg - third part od command string:
 *          command string argument: value for parameter to be set, or value returned.
 *          Maximum two bytes for numerical values to be send in one data packet.
 *          Two-byte integer encoded in two-char string
 *
 * Max length of data packet to send and receive via UART = 20 
 * Min length of data packet to send and receive via UART = 6
 * Max length of command string to send and receive via UART = 18 
 * Min length of command string to send and receive via UART = 4
 * Max length of command string argument to send and receive via UART = 16 
 * Min length of command string string to send and receive via UART = 2
 *
 * 16 chars - enough for 16-digit LCD
 * 2-bit integers - to save space/traffic, enough for MCU's two-bit timer.
 *
 * Commands and arguments supported
 * 1) Turn servo motor left/right
 *   cmdLbl: COMP_LBL_TRN = 'T'
 *   cmdType: '=' (set)
 *   cmdArg: 'r' (step right), 'l' (step left), 'R' (all way right), 'L' (all way left), 'C' (center)
 *   (function COMP_setValue will automatically add spacebar to make two-char cmdArg)
 *   cmdStr example: "T=r "
 *   cmdPck example: "[T=r ]"
 * 2) Get/set PWM T_high in PWM-device timer ticks (control the servo angle)
 *   cmdLbl: COMP_LBL_HTICKS = 'H'
 *   cmdType: '?' (get) or '=' (set)
 *   cmdArg: two-byte value in a form of two char string. first char encodes MSB, 
 *   second char encodes LSB
 *   cmdStr examples: "H?  ", "H=$â"  ("$â" bits are 00100100 11100010 = 9442)
 *   cmdPck examples: "[H?  ]", "[H=$â]"
 * 3) Get distance in mm detected by distance sensor
 *   cmdLbl: COMP_LBL_DST = 'D'
 *   cmdType: '?'
 *   cmdArg: two-byte value in a for of two char string. first char encodes MSB,
 *   second char encodes LSB
 *   cmdStr examples "D?  ", "D= -" (" -" bits are 00000000 10010110 = 150)
 *   cmdPck examples "[D?  ]", "[D = -]"
 * 4) Send text message
 *   cmdLbl: COMP_LBL_MSG = 'M'
 *   cmdType: '='
 *   cmdArg: string up to 16 chars
 *   cmdStr examples: "M=OK"
 *   cmdPck examples: "[M=OK]"
 * 
 * Refs:
 * [1] adnbr, "Parsing simple USART commands," adnbr.co.uk. Accessed: Jun. 10, 2025. [Online]. 
 * Available: https://adnbr.co.uk/articles/parsing-simple-usart-commands
 * [2] "How to Convert an Integer to a String in C?," GeeksForGeeks. 
 * Accessed: Jun. 10, 2025. [Online]. 
 * Available: https://www.geeksforgeeks.org/how-to-convert-an-integer-to-a-string-in-c/
 */

#ifndef UART_COMP_01
#define	UART_COMP_01

    #include <xc.h> // include processor files - each processor file is guarded. 
    #include "UART_02.h"        // UART driver 
    #include "PWM16bit_02.h"    // PWM driver (to control setvo motor)
    #include "SONAR_02.h"       // Ultrasonic sensor driver

    #define COMP_PCK_LMAX 20                // max length of data packet
    #define COMP_PCK_LMIN 6                 // min length of data packet
    #define COMP_CS_LMAX 18                 // max length of command string
    #define COMP_CS_LMIN 4                  // min length of command string
    #define COMP_ARG_LMIN 2                 // min length of command agument
    #define COMP_ARG_LMAX 16                // max length of command agument
    #define COMP_PCK_FST 0x5B               // "[" Opening bracket 
    #define COMP_PCK_LST 0x5D               // "]" Closing bracket
    #define COMP_TYPE_GET 0x3F              // "?" request for value
    #define COMP_TYPE_SET 0x3D              // "=" set value
    #define COMP_LBL_HTICKS 0x48            // "H" label for PWM T_high timer ticks command
    #define COMP_LBL_DIST 0x44              // "D" label for distance-detection command
    #define COMP_LBL_DISTSTR 0x53           // "S" label for distance-detection command that returns a string
    #define COMP_LBL_MSG 0x4D               // "M" label for text message command
    #define COMP_LBL_TRN 0x54               // "T" label for servo motor turn command
    #define COMP_ARG_SR 0x72                // "r" step right
    #define COMP_ARG_SL 0x6C                // "l" step left
    #define COMP_ARG_FR 0x52                // "R" full right
    #define COMP_ARG_FL 0x4C                // "L" full left
    #define COMP_ARG_C 0x43                 // "C" center
    #define COMP_PCK_AKN "[M=OK]\0"         // Data packet with acknowledgment message
    #define COMP_PCK_NAk "[M=FAIL]\0"       // Data packet with non-acknowledgment message

    volatile unsigned char COMP_CS[COMP_CS_LMAX];       // to store command string
    volatile unsigned char COMP_tbStr[2];               // two-byte string to encode two-byte integer
    //volatile unsigned char COMP_ARG[COMP_ARG_LMAX];   // to store command string (not used)
    volatile unsigned char COMP_CSStarted;              // flag, start of command string found
    volatile unsigned char COMP_CSCompleted;            // flag, end of command string found
    volatile unsigned char COMP_WaitForCommEx;          // flag, wait for command execution  
    volatile unsigned int COMP_DATA_hTicks;             // to store high ticks number
    volatile unsigned int COMP_DATA_dist;               // to store detected distance
    
    // Check bytes received via UART and construct command string (CS)
    void COMP_RX2CS(void);
    
    // Convert two-byte string into two-byte integer
    unsigned int COMP_tbStr2tbInt(void);
    
    // Convert two-byte integer into two-byte string
    void COMP_tbInt2tbStr(unsigned int tbInt);
    
    // Execute CS
    void COMP_exCS(void);
    
    // Proceed commands related to servo motor
    void COMP_servoTurn(void);
    
    // Convert integer to string (From [2])
    void COMP_intToStr(int N, char *str);

#endif	
