/*
 * File:   UART_COMP_01.c
 * Author: NightMoth
 *
 * Created on 3 June 2025, 23:11
 * FInished on 11 June 2025, 8:25
 *
 * Copilot comment: This module parses bracket-delimited command packets and executes them.
 */

#include <xc.h>
#include "UART_COMP_01.h"

    // Initialisation of variables from header file
    volatile unsigned char COMP_CS[COMP_CS_LMAX] = "";  // to store command string
    volatile unsigned char COMP_tbStr[2] = "";          // two-byte string to encode two-byte integer
    volatile unsigned char COMP_CSStarted = 0;          // flag, start of command string found
    volatile unsigned char COMP_CSCompleted = 0;        // flag, end of command string found
    volatile unsigned char COMP_WaitForCommEx = 0;      // flag, wait for command execution  
    volatile unsigned int COMP_DATA_hTicks = 0;         // to store high ticks number
    volatile unsigned int COMP_DATA_dist = 0;           // to store high ticks number
    
    
    // Convert two-byte string into two-byte integer
    void COMP_tbInt2tbStr(unsigned int tbInt)
    { 
        char lowByte,highByte;
        lowByte = tbInt & 0x00FF;           // mask the lower byte
        highByte = (tbInt & 0xFF00)>>8;     // mask the upper byte and shift it
        COMP_tbStr[0] = highByte;           // MSB
        COMP_tbStr[1] = lowByte;            // LSB
    }
    
    // Convert two-byte integer into two-byte string
    unsigned int COMP_tbStr2tbInt(void)
    {
        unsigned int tmp = 0;
        // MSB
        tmp = tmp | (unsigned int)COMP_tbStr[0];
        tmp = (tmp << 8);
        // LSB
        tmp = tmp | (unsigned int)COMP_tbStr[1];
        
        return tmp;        
    }
    
    // Check bytes received via UART and construct command string (CS)
    void COMP_RX2CS(void)
    {

        // static index. 
        // static variables declared once r'etaining their value between 
        // multiple function calls
        static int idx = 0;

        // Clear stringCompleted flag
        COMP_CSCompleted = 0;

        if(idx < COMP_CS_LMAX)
        {
            // read char from UART buffer
            if (OERR)  
            {  
                // if there is overrun error
                // clear overrun error bit
                CREN = 0;
                CREN = 1;
            }
            unsigned char rxBuf = RCREG;

            // if CS already started
            if(COMP_CSStarted == 1)
            {
                if(rxBuf == COMP_PCK_LST && idx >= COMP_CS_LMIN)
                {
                    // Clear stringStarted flag
                    COMP_CSStarted = 0;

                    // Set stringCompleted flag
                    COMP_CSCompleted = 1;

                    // this and remaining elements of the string are EOL symbols
                    for(int n = idx;n < COMP_CS_LMAX; n++)
                    {
                        COMP_CS[n] = '\0';
                    }

                    // Sed idx = 0
                    idx = 0;

                    // set waiting for last command execution flag
                    COMP_WaitForCommEx = 1;
                }
                else
                {
                    COMP_CS[idx] = rxBuf;
                    idx++;
                }
            }
            else
            {
                // !!!!!!!!!!!!!!!!!!!!!!
                if(rxBuf == COMP_PCK_FST)
                {
                    // Set stringStarted flag
                    COMP_CSStarted = 1;

                }
                else
                {
                    // do nothing
                }

            }
        }
        else
        {
            // restart indexing
            // (fill CS from beginning)
            idx = 0;

            // Clear stringStarted flag
            COMP_CSStarted = 0;
        }
    }
    
    // Execute CS
    void COMP_exCS(void)
    {
        if(COMP_CS[1]==COMP_TYPE_GET)
        {
            // If command received is "GET" type
            // (need to send out requested data)
            
            if(COMP_CS[0]==COMP_LBL_HTICKS)
            {
                // If need to send out HTICKS number
                
                // Get the hTicks value from the PWM module
                COMP_DATA_hTicks = PWM_getHighTicks();
                
                // convert this value to two-byte string and
                // save to COMP_tbStr two-char array
                COMP_tbInt2tbStr(COMP_DATA_hTicks);
                
                // Construct data packet to send
                char strToSend[6] = "";
                strToSend[0] = COMP_PCK_FST;
                strToSend[1] = COMP_LBL_HTICKS;
                strToSend[2] = COMP_TYPE_SET;
                strToSend[3] = COMP_tbStr[0];
                strToSend[4] = COMP_tbStr[1];
                strToSend[5] = COMP_PCK_LST;
                
                // Send data packet via UART
                UART_Write_FixedString(strToSend, 6);
            
            }
            else if(COMP_CS[0]==COMP_LBL_DIST)
            {
                // If need to send out detected distance
                
                // Perform distance measure
                COMP_DATA_dist = SNR_ping_mm();
                
                // convert this value to two-byte string and
                // save to COMP_tbStr[2] char array
                COMP_tbInt2tbStr(COMP_DATA_dist);
                
                // Construct data packet to send
                char strToSend[6] = "";
                strToSend[0] = COMP_PCK_FST;
                strToSend[1] = COMP_LBL_DIST;
                strToSend[2] = COMP_TYPE_SET;
                strToSend[3] = COMP_tbStr[0];
                strToSend[4] = COMP_tbStr[1];
                strToSend[5] = COMP_PCK_LST;
                
                // Send data packet via UART
                UART_Write_FixedString(strToSend, 6);
            }
            else if(COMP_CS[0]==COMP_LBL_DISTSTR)
            {
                // If need to send out detected distance
                // in a form of string (not as numerical value encoded
                // in two-byte string)
                // (!)NOT as a data packet(!)
                
                // Perform distance measure
                COMP_DATA_dist = SNR_ping_mm();
                
                // string to store converted numerical value
                char strToSend[16];
                
                // Convert the numerical value (distance) to a string
                // EOF '\0' will be added by COMP_intToStr
                COMP_intToStr(COMP_DATA_dist, strToSend);
                
                // Send out string packet via UART
                UART_Write_String(strToSend);
            }
            else if(COMP_CS[0]==COMP_LBL_MSG)
            {
                // If need to send out some message
                // not implemented
            }
            else
            {
                // If some other command label received
                // Send this message
                UART_Write_String("[M=UNKN_LBL]\0");
            }
            
        }    
        else if(COMP_CS[1]==COMP_TYPE_SET)
        {
            // If command received is "SET" type
            // (need to set some parameter value
            // according to received command)
            
            if(COMP_CS[0]==COMP_LBL_HTICKS)
            {
                // If need to set out HTICKS
                // (change PWM duty cycle to cotrol servo)
                
                // Copy two-char string with encoded two-byte value
                COMP_tbStr[0] = COMP_CS[2];
                COMP_tbStr[1] = COMP_CS[3];
                
                // Convert encoded string to integer
                COMP_DATA_hTicks = COMP_tbStr2tbInt();
                
                // Set value of HTICKS
                PWM_setHighTicks(COMP_DATA_hTicks);
                
                // Send out AKN message
                UART_Write_String(COMP_PCK_AKN);
                
            }
            else if(COMP_CS[0]==COMP_LBL_MSG)
            {
                // If some message received

                // not implemented yet
            }
            else if(COMP_CS[0]==COMP_LBL_TRN)
            {
                // If received command is to turn servo
                
                // Execute servo turn command
                COMP_servoTurn();
            }
            else
            {
                // If some other command label received
                // Send this message
                UART_Write_String("[M=UNKN_LBL]\0");
            }
            
        }    
        else
        {
            // If some other command type received
            // Send this message
            UART_Write_String("[M=UNKN_TYPE]\0");
        }
    }
    
    // Execute servo turn command
    void COMP_servoTurn(void)
    {
        if(COMP_CS[2]==COMP_ARG_SR)
        {
            // If command argument "Step right"
            
            // Reduce the current number of high ticks by the precalculated step
            COMP_DATA_hTicks = COMP_DATA_hTicks - PWM_HTICKS_STEP;
            PWM_setHighTicks(COMP_DATA_hTicks);
            // Send out AKN message
            UART_Write_String(COMP_PCK_AKN);
        }
        else if(COMP_CS[2]==COMP_ARG_SL)
        {
            // If command argument "Step left"
            
            // Increase the current number of high ticks by the precalculated step
            COMP_DATA_hTicks = COMP_DATA_hTicks + PWM_HTICKS_STEP;
            PWM_setHighTicks(COMP_DATA_hTicks);
            // Send out AKN message
            UART_Write_String(COMP_PCK_AKN);
        }
        else if(COMP_CS[2]==COMP_ARG_FR)
        {
            // If command argument "Full right"
            
            // Set the minimum number of high ticks
            COMP_DATA_hTicks = PWM_HTICKS_MIN;
            PWM_setHighTicks(COMP_DATA_hTicks);
            // Send out AKN message
            UART_Write_String(COMP_PCK_AKN);
        }
        else if(COMP_CS[2]==COMP_ARG_FL)
        {
            // If command argument "Full left"
            
            // Set the maximum number of high ticks
            COMP_DATA_hTicks = PWM_HTICKS_MAX;
            PWM_setHighTicks(COMP_DATA_hTicks);
            // Send out AKN message
            UART_Write_String(COMP_PCK_AKN);
        }
        else if(COMP_CS[2]==COMP_ARG_C)
        {
            // If command argument "Center"
            
            // Set the default number of high ticks
            COMP_DATA_hTicks = PWM_HTICKS_DEFAULT;
            PWM_setHighTicks(COMP_DATA_hTicks);
            // Send out AKN message
            UART_Write_String(COMP_PCK_AKN);
        }
        else
        {
            // If another argument for turn command found
            
            // Unknown turn command
            UART_Write_String("[M=UNKN_TRNCMD]\0");
        }
    }
    
// Convert integer to string (from [2])
void COMP_intToStr(int N, char *str) {
    // Copilot comment: N == 0 produces an empty digit loop, so the resulting string would only contain '\0'.
    int i = 0;
  
    // Save the copy of the number for sign
    int sign = N;

    // If the number is negative, make it positive
    if (N < 0)
        N = -N;

    // Extract digits from the number and add them to the
    // string
    while (N > 0) {
      
        // Convert integer digit to character and store
      	// it in the str
        str[i++] = N % 10 + '0';
      	N /= 10;
    } 

    // If the number was negative, add a minus sign to the
    // string
    if (sign < 0) {
        str[i++] = '-';
    }

    // Null-terminate the string
    str[i] = '\0';

    // Reverse the string to get the correct order
    for (int j = 0, k = i - 1; j < k; j++, k--) {
        char temp = str[j];
        str[j] = str[k];
        str[k] = temp;
    }
}

