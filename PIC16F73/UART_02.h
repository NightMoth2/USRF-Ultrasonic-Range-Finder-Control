/*
 * File:   UART_01.h
 * Author: NightMoth
 *
 * Created on 22 May 2025, 22:03
 * Finished on 11 June 2025, 09:11
 * 
 * Version 02:
 * - UART_Write_FixedString() added
 * 
 * Library for USB->TTL, UART/STC Module (CP2102)
 * with PIC16F73
 * Asynchronous mode with high baud rate.
 * 
 * Not implemented here, but also possible to send and receive data via USART 
 * by redefining putch() and getch() functions [4],[5]. 
 * Example for handling of received strings with commands is in [5].
 * For ASCII special characters (end of string, carriage return, new line, etc.)
 * see [6].
 * For assembler implementation see [7]. Aslo USART terminal for PC [8] mentioned
 * here.
 * 
 * Refs:
 * [1] Microchip Technology Inc., "Data Sheet PIC16F7X (28/40-pin, 8-bit CMOS 
 * FLASH Microcontrollers)." 2002. Accessed: Apr. 15, 2025. [Online]. 
 * Available: https://ww1.microchip.com/downloads/aemDocuments/documents/MCU08/ProductDocuments/DataSheets/30325b.pdf
 * [2] K. Magdy, "UART | Serial Communication With PIC Microcontrollers Tutorial,"
 * Deepblue Embedded. Accessed: May 10, 2025. [Online]. 
 * Available: https://deepbluembedded.com/uart-pic-microcontroller-tutorial/
 * [3] K. Magdy, "USB-TTL Converter Tutorial | PC Control For PIC Microcontrollers," 
 * Deepblue Embedded. Accessed: May 10, 2025. [Online]. 
 * Available: https://deepbluembedded.com/usb-ttl-converter-tutorial-pc-control-for-microcontrollers/
 * [4] A. Niculae, "1.8 Getting Started with UART from Writing C-Code for PIC® 
 * MCUs: Block Diagram Navigation to Peripheral Tech Briefs (PIC18F47Q10),"
 * Microchip. Accessed: May 10, 2025. [Online]. 
 * Available: https://onlinedocs.microchip.com/oxy/GUID-76576783-C495-405D-B106-CD04836134D0-en-US-2/GUID-5FA2C84E-8D5D-4532-A63B-8A8A9D5E3354.html#GUID-9C0D2C82-9A27-4AA2-9A8C-7DBE4700DC8D
 * [5] singularengineer, "Programming PIC 18 using XC8 (MPLAB X)": USART (PIC18F 
 * Serial),? singularengineer. Accessed: May 10, 2025. [Online]. 
 * Available: https://singularengineer.com/2013/05/15/programming-pic-18-using-xc8-mplab-x-usart-pic18f-serial/
 * [6] D. Koshovyi, "ASCII character #0. Char NUL - Null character," Online ASCII Table. 
 * Accessed: May 10, 2025. [Online]. 
 * Available: https://www.asciihex.com/character/control/0/0x00/nul-null-character
 * [7] S. Sokol, "Communicating with a PC using UART - Part 11 Microcontroller Basics 
 * (PIC10F200)," CircuitBread. Accessed: May 10, 2025. [Online]. 
 * Available: https://www.circuitbread.com/tutorials/communicating-with-a-pc-using-uart---part-11-microcontroller-basics-pic10f200
 * [8] Termite: a simple RS232 terminal. (2017). CompuPhase, EU. [Windows]. 
 * Available: https://www.compuphase.com/software_termite.htm
 *
 * Copilot comment: This header declares the blocking USART helper API.
 */

#ifndef UART_01_H
#define	UART_01_H

    #include <xc.h>

    #define UART_BAUD_RATE 9600

    // Calc SPBRG
    int UART_calcSPBRG(void);

    // Transmitter initialisation
    void UART_TX_Init(void);
    
    // Write byte
    void UART_Write(char data);
    
    // Check the output (transmitter) buffer emptiness
    char UART_TX_Empty(void);
    
    // Write string
    void UART_Write_String(char *);
    
    // Write string of fixed length
    void UART_Write_FixedString(char *, int length);
    
    // Receiver initialisation
    void UART_RX_Init(void);
    
    // Read RCREG (polling)
    char UART_Read(void);
    
    // Read string (polling)
    void UART_Read_String(char *, int length);
    
    // UART transmitter and receiver initialisation
    void UART_Init(void);

#endif
