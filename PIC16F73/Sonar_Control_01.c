/*
 * File:   Servo_Control_02_UART.c
 * Author: NightMoth
 *
 * Created on 21 MAY 2025, 14:21
 * Finished on 11 JUNE 2025, 09:49
 *
 * Copilot comment: This is the main application entry point and interrupt dispatcher.
 * 
 * Ultrasonic sensor Sonar
 * 
 * Devices used:
 * - PIC16F73 microcontroller
 * - SG90 9g servo motor
 * - 6N136 optocoupler
 * - 74HC04 Inverter
 * - USB->TTL, UART/STC Module (CP2102)
 * - HC-SR04 ultrasonic sensor
 *
 * Overall setup:
 * Ultrasonic sensor HC-SR04 mounted on servo motor SG90 9g.
 * Sensor and servo controlled by PIC16F73 MCU.
 * MCU communicates with PC using UART protocol via CP2102 USB/SERIAL module.
 * Format of commands and data for UART communication defined in communication protocol "COMP" 
 * 
 * !!!!!!!!!!!!!!!!!!!!!!!!!!!!!!!!!
 * Do not connect the SG90 9g servo motor directly to the MCU. Noise from the servo and
 * power-consumption peaks when the motor moves can restart the MCU.
 * Need to isolate MCU from servo
 * MCU PWM pin -> 74HC04 Inverter -> 6N136 optocoupler -> SG90 9g servo motor
 * 
 * !!!!!!!!!!!!!!!!!!!!!!!!!!!!!!!!!
 * NEED TO SET THESE VALUES BEFORE COMPILATION:
 * - Fuse bits in "Config"
 * - Crystal frequency _XTAL_FREQ in "Hardware.h"
 * - Servo motor PWM parameters in "PWM16bit.h" (PWM period)
 * - UART baud rate in "UART_01.h"
 * - Ultrasonic sensor parameters in "SONAR_02.h"
 * - Communication protocol parameters in "UART_COMP_01.h"
 * 
 * !!!!!!!!!!!!!!!!!!!!!!!!!!!!!!!!!
 * - TMR1IF ISR: PWM_TMRIF_ISR() from "PWM16bit.h". Need for 16bit PWM implementation
 * - RCIF ISR: COMP_RX2CS() anf COMP_WaitForCommEx flag from "UART_COMP_01.h" 
 *   need to proceed UART received data
 */

#include <xc.h>
#include "Config.h"         // Fuse bits
#include "Hardware.h"       // Crystal frequency _XTAL_FREQ
#include "PWM16bit_02.h"    // PWM driver
#include "UART_02.h"        // UART driver
#include "UART_COMP_01.h"   // Communication protocol with PC
#include "SONAR_02.h"       // Ultrasonic sensor driver
#include <stdlib.h>         // for atoi() function
#include <stdio.h>          // for atoi() function


// ISR declaration
void __interrupt() ISR (void);


void main(void) {
    
    // Set all ports as outputs with low output by default
    // (recommendation for not connected ports handling)
    TRISA = 0;
    PORTA = 0;
    TRISB = 0;
    PORTB = 0;
    TRISC = 0;
    PORTC = 0;
    
    // UART transmitter-receiver initialisation
    UART_Init();
    
    // Sonar initialisation
    SNR_init();
    
    // PWM for servo motor initialisation
    PWM_init();
    
    // main loop
    while(1)
    {
        // If "waiting for command execution" flag is set,
        // it means that need to execute command stored in COMP_CS.
        // Command will be executed and "waiting for command execution" cleared
        if(COMP_WaitForCommEx)
        {
            COMP_exCS();
            COMP_WaitForCommEx = 0;
        }
        else
        {
            // do nothing
        }    
    }

    return;
}


// ISR implementation
void __interrupt() ISR (void)
{
    if(TMR1IF)  
    {
        // For PWM
        PWM_TMRIF_ISR();
      
        // Clear TMR1IF
        TMR1IF = 0;
    }
    
    // RCIF: USART Receive Interrupt Flag bit, PIR1<5>
    // 1 = The USART receive buffer is full
    // 0 = The USART receive buffer is empty
    if (RCIF == 1)
    {      
        // If no "waiting for last command execution flag"
        // add RX data to command string
        // If waiting (last command is in process) - do nothing
        if(!COMP_WaitForCommEx)
        {
            COMP_RX2CS();
        }
        else
        {
            // do nothing
        }
    
        // NOTE:
        // Flag bit RCIF is a read only bit which is
        // cleared by the hardware. It is cleared when the RCREG
        // register has been read and is empty
        // See PIC16F73 datasheet page 75 [1]
        RCIF = 0; // Just in case
    }
       
    // TXIF: USART Transmit Interrupt Flag bit, PIR1<4>
    // 1 = The USART transmit buffer is empty
    // 0 = The USART transmit buffer is full
    if (TXIF == 1)
    {        
        // not implemented
        TXIF = 0; // Clear The Interrupt Flag
        return;  
    }
    
    //GIE = 1;
    return;
}
