/*
 * File:   UART_01.c
 * Author: NightMoth
 *
 * Created on 8 May 2025, 13:37
 * Finished on 10 May 2025, 16:58
 *
 * Copilot comment: This module configures the PIC16F73 USART and provides blocking byte/string I/O.
 * 
 * Refs:
 * See header file UART_01.h
 */

#include <xc.h>
#include "UART_02.h"    // Necessary baud rate UART_BAUD_RATE defined there
#include "Hardware.h"   // Crystal frequency _XTAL_FREQ defined there


    // Calc SPBRG
    int UART_calcSPBRG(void)
    {
        // Calculates value for SPBRG register (USART baud rate setting)
        // Formula for asynchronous high speed mode.
        // (See table 10.1 in PIC16F73 datasheet [1])
        // _XTAL_FREQ and UART_BAUD_RATE must be defined
        
        int X = (unsigned long)_XTAL_FREQ/(16*(unsigned long)UART_BAUD_RATE) - 1;
        return X;
        
        // OR see comment above formula and set it manually, say
        // return 25;
    }


    // Transmitter initialisation
    void UART_TX_Init(void)
    {
        
        // Prepare USART module for 8-bit asynchronous 
        // high-speed transmission
        
        // Configure pins RC6/TX/CK and RC7/RX/DT as the USART
        // (See PIC16F73 datasheet page 69 [1])
        TRISC6 = 1;
        TRISC7 = 1;
        
        // Next steps: See PIC16F73 datasheet page 74 [1]:
         
        // 1. Initialize the SPBRG register for the appropriate
        // baud rate. If a high speed baud rate is desired,
        // set bit BRGH (Section 10.1).
        BRGH = 1;       // TXSTA<2>, 1 = High speed
        SPBRG = (unsigned char)UART_calcSPBRG();
        
        // 2. Enable the asynchronous serial port by clearing
        // bit SYNC and setting bit SPEN.
        SYNC = 0;       // TXSTA<4>, 0 = Asynchronous mode
        SPEN = 1;       // RCSTA<7>, 1 = Serial port enabled
        
        // 3. If interrupts are desired, then set enable bit TXIE.
        TXIE = 1;       // PIE1<4>
        
        // 4. If 9-bit transmission is desired, then set transmit bit TX9.
        TX9 = 0;    // TXSTA<6>, 0 = Selects 8-bit transmission
        
        // 5. Enable the transmission by setting bit TXEN,
        // which will also set bit TXIF.
        TXEN = 1;   // TXSTA<5>
        
        // 8. If using interrupts, ensure that GIE and PEIE in
        // the INTCON register are set
        PEIE = 1;       // INTCON<6> Peripherals Interrupt Enable Bit
        GIE = 1;        // INTCON<7> Global Interrupt Enable Bit
              
    }
    
    // Write
    void UART_Write(char data)
    {
        // Asynchronous Transmission (See datasheet page 74 [1])
        // 6. If 9-bit transmission is selected, the ninth bit
        // should be loaded in bit TX9D.
        // 7. Load data to the TXREG register (starts
        // transmission).
        
        // TRMT is TXSTA<1>.
        // Transmit Shift Register Status bit
        // 1 = TSR empty
        // 0 = TSR full
        while(!TRMT);   // Wait until the TSR is empty
        TXREG = data;   // then load data to TXREG (it starts transmission)
    }
    
    
   // Check the output (transmitter) buffer emptiness
    char UART_TX_Empty(void)
    {
        // TRMT is TXSTA<1>.
        // Transmit Shift Register Status bit
        // 1 = TSR empty
        // 0 = TSR full
        return TRMT;
    }
    
    // Write string
    void UART_Write_String(char *text)
    {
        int i;
        for(i=0;text[i]!='\0';i++)
        {
            UART_Write(text[i]);
        }
    }
    
    // Write a string of fixed length
    void UART_Write_FixedString(char *text, int length)
    {
        int i;
        for(i=0;i<length;i++)
        {
            UART_Write(text[i]);
        }
    }
    
      
    // Receiver initialisation
    void UART_RX_Init(void)
    {
        
        RCREG = 0;
        RX9D = 0;
        
        // Prepare USART module for 8-bit asynchronous 
        // high-speed transmission
        
        // Configure pins RC6/TX/CK and RC7/RX/DT as the USART
        // (See PIC16F73 datasheet page 69 [1])
        TRISC6 = 1;
        TRISC7 = 1;
        
        // Next steps: See PIC16F73 datasheet page 76 [1]:
        
        // 1. Initialize the SPBRG register for the appropriate
        // baud rate. If a high speed baud rate is desired,
        // set bit BRGH (Section 10.1).
        BRGH = 1;                   // TXSTA<2>, 1 = High speed
        SPBRG = (unsigned char)UART_calcSPBRG();
        
        // 2. Enable the asynchronous serial port by clearing
        // bit SYNC and setting bit SPEN.
        SYNC = 0;       // TXSTA<4>, 0 = Asynchronous mode
        SPEN = 1;       // RCSTA<7>, 1 = Serial port enabled
        
        // 3. If interrupts are desired, then set enable bit RCIE.
        // (Also enabling necessary interrupr bits)
        RCIE = 1;       // PIE1<5>
        
        // 10. If using interrupts, ensure that GIE and PEIE in
        // the INTCON register are set.
        PEIE = 1;       // INTCON<6> Peripherals Interrupt Enable Bit
        GIE = 1;        // INTCON<7> Global Interrupt Enable Bit
        
        // 4. If 9-bit reception is desired, then set bit RX9.
        RX9 = 0;    // RCSTA<6>, 0 = Selects 8-bit reception
        
        // 5. Enable the reception by setting bit CREN.
        CREN = 1;   // RCSTA<4>
        
    }
    
    // Read RCREG (polling)
    char UART_Read(void)
    {
        // Comment from [2]
        
        /*
         * poll the RXREG buffer register within your main code. Almost in 
         * every situation, you?ll be missing most of the received data using 
         * this way! But, for limited applications where data received via 
         * UART is coming at a very low rate (maybe 10-Bytes/second or 
         * whatever), then you might be using the following simple UART_Read() 
         * function and calling it from your main routine.
         */
        
        
        
        // RCIF is PIR1<5>.
        // USART Receive Interrupt Flag bit
        // 1 = The USART receive buffer is full
        // 0 = The USART receive buffer is empty
        while(!RCIF);   // wait until the buffer is full
        if (OERR)  // if there is overrun error
        {  // clear overrun error bit
            CREN = 0;
            CREN = 1;
        }
        
        unsigned char temp = RCREG;
        RCREG = 0;
        
        return temp;   // then return content of RCREG
    }
    
    // Read String (polling)
    void UART_Read_String(char *Input, int length)
    {
        int i;
        for(int i=0;i<length;i++)
        {
            Input[i] = UART_Read();
        }
    }
    
    // UART transmitter and receiver initialisation
    void UART_Init(void)
    {
        
        // Prepare USART module for 8-bit asynchronous 
        // high-speed transmission and reception
        
        // Clear USART data
        TXREG = 0;
        TX9D = 0;       // 9th bit/parity
        RCREG = 0;
        RX9D = 0;       // 9th bit/parity
        
        
        // Configure pins RC6/TX/CK and RC7/RX/DT as the USART
        // (See PIC16F73 datasheet page 69 [1])
        TRISC6 = 1;
        TRISC7 = 1;
        
        // Next steps: See PIC16F73 datasheet page 74 and 76 [1]:
        
        // 1. Initialize the SPBRG register for the appropriate
        // baud rate. If a high speed baud rate is desired,
        // set bit BRGH (Section 10.1).
        BRGH = 1;       // TXSTA<2>, 1 = High speed
        SPBRG = (unsigned char)UART_calcSPBRG();
        
        // 2. Enable the asynchronous serial port by clearing
        // bit SYNC and setting bit SPEN.
        SYNC = 0;       // TXSTA<4>, 0 = Asynchronous mode
        SPEN = 1;       // RCSTA<7>, 1 = Serial port enabled
        
        // 3. If interrupts are desired, then set enable bit TXIE.
        // 3. If interrupts are desired, then set enable bit RCIE.
        // (Also enabling necessary interrupr bits)
        // (!!!)
        // For some reason if both TXIE and RCIE set, it produces
        // some king of infinite interrupt loop, and RX doesn't happen
        TXIE = 0;       // PIE1<4> (!!!)
        RCIE = 1;       // PIE1<5>
        
        // 4. If 9-bit transmission is desired, then set transmit bit TX9.
        // 4. If 9-bit reception is desired, then set bit RX9.
        TX9 = 0;    // TXSTA<6>, 0 = Selects 8-bit transmission
        RX9 = 0;    // RCSTA<6>, 0 = Selects 8-bit reception
        
        // 5. Enable the transmission by setting bit TXEN,
        // which will also set bit TXIF.
        // 5. Enable the reception by setting bit CREN.
        TXEN = 1;   // TXSTA<5>
        CREN = 1;   // RCSTA<4>
        
        // 8/10. If using interrupts, ensure that GIE and PEIE in
        // the INTCON register are set
        PEIE = 1;       // INTCON<6> Peripherals Interrupt Enable Bit
        GIE = 1;        // INTCON<7> Global Interrupt Enable Bit
        
    }
    
    


