/*
 * File:   PWM16bit.c
 * Author: NightMoth
 *
 * Created on 21 May 2025, 22:21
 * Finished on 11 June 2025, 09:06
 *
 * Copilot comment: Timer1 supplies the PWM period and CCP1 supplies the high-time compare.
 */

#include <xc.h>
#include "PWM16bit_02.h"

// Initialise TMR
void PWM_TMR1_Init(void)
{
    // Timer Mode
    
    // Switch OFF Timer1 Module
    // T1CON<0>
    TMR1ON = 0; 
    
    // Clock source (timer mode)
    // T1CON<1>
    // 0 = Internal clock (FOSC/4)
    TMR1CS = 0;     
    
    // Prescaler ratio
    // T1CON<5:4>
    // 00 = 1:1 Prescale value
    T1CKPS0 = 0;    
    T1CKPS1 = 0;

    // Interrupts for Timer1
    TMR1IE = 1; // PIE1<0>. Timer1 Interrupt Enable Bit
    TMR1IF = 0; // PIR1<0>. Clear The Interrupt Flag Bit
    PEIE = 1;   // NTCON<6>. Peripherals Interrupts Enable Bit
    GIE = 1;    // NTCON<7>. Global Interrupts Enable Bit 
    
    // Preload Timer1
    // (leave as many timer ticks as necessary 
    // for the PWM time period length)
    TMR1 = PWM_TMR_PRELOAD;
    
    // Switch ON Timer1 Module
    // T1CON<0>
    TMR1ON = 1;
    
    return;
}

// Initialise CCP module
void PWM_CCP_COMP_Init(void)
{
    
    // CCP1CON<3:0>
    //  - 1001 = Compare mode, clear output on match (CCPxIF bit is set)
    // CCP1CON<5:4>
    //  - Compare mode - Unused
    // CCP1CON<7:6> 
    //  - Unused
    CCP1CON = 0b00001001; // Set Compare Mode & Clear CCP Pin On Match
    
    // Interrupts Configurations
    CCP1IE = 0; // PIE1<2>
    
    // CCP/PWM pin is output pin
    PWM_PIN_TRIS = 0;
    
    // Preload CCPR1 (actually CCPR1L and CCPR1H)
    // with timer "zero" (preloaded) value
    // Match by default
    CCPR1 = PWM_TMR_PRELOAD;
    
    return;
}

// ISR for TMR1 overflow
void PWM_TMRIF_ISR(void)
{
    
    // Reset CCP1 module
    // CCP1CON<3:0>
    //  - 0000 = resets CCPx module
    // CCP1CON<5:4>
    //  - Compare mode - Unused
    // CCP1CON<7:6> - Unused
    CCP1CON = 0b00000000;         // resets CCP1 module
    

    // CCP1CON<3:0>
    //  - 1001 = Compare mode, clear output on match (CCPxIF bit is set)
    // CCP1CON<5:4>
    //  - Compare mode - Unused
    // CCP1CON<7:6> - Unused
    CCP1CON = 0b00001001; // Set Compare Mode & Clear CCP Pin On Match
    
    
    // Drive CCPx Pin HIGH
    // (Start PWM pulse)
    PWM_PIN = 1;            
    
    // PreLoad Timer1
    TMR1 = PWM_TMR_PRELOAD; // Timer1 Preloading
    
    // Clear TMR1IF
    TMR1IF = 0; 
    
    return;
}

void PWM_setHighTicks(unsigned int ticksNum)
{
    if((ticksNum >= PWM_HTICKS_MIN) && (ticksNum <= PWM_HTICKS_MAX))
    {
        CCP1CON = 0x00;         // resets CCPx module
        CCP1CON = 0x09;         // Set Compare Mode & Clear CCP Pin On Match
        
        // Set CCPR1
        // This value is compared with the value in TMR1.
        CCPR1 = PWM_TMR_PRELOAD + ticksNum;
    }
    else
    {
        // do nothing
    }
}

unsigned int PWM_getHighTicks(void)
{
    // See [1]
    return (unsigned int)(CCPR1 - PWM_TMR_PRELOAD);
}


// Set PWM duty cycle (in percent)
void PWM_setDutyCycle(float dutyCycle)
{
    if((dutyCycle>=(float)PWM_DTYCCL_MIN) && (dutyCycle<=(float)PWM_DTYCCL_MAX))
    {
        // If duty cycle between allowed boundaries

        // Calsulate PWM High length in timer ticks (instruction cycles)
        // !!! This calculation utilises 50% data and 50% program words
        // in PIC16F73 MCU !!!
        unsigned int pwmHighTicks = (unsigned int)(dutyCycle*PWM_PER_TICKS/100);
        PWM_setHighTicks(pwmHighTicks);
    }
    else
    {
        // do nothing
    }
    
    return;
}

void PWM_init(void)
{
    // Initialise CCP module
    PWM_CCP_COMP_Init();   
    // Initialise TMR
    PWM_TMR1_Init();
    // default PWM
    PWM_setHighTicks(PWM_HTICKS_DEFAULT);
}
