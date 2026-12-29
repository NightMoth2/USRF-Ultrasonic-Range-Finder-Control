/*
 * File:   PWM16bit_02.h
 * Author: NightMoth
 *
 * Created on 21 May 2025, 22:21
 * Finished on 11 June 2025, 09:03
 * 
 * Library for High-Resolution (16-Bits) PWM (using CCP Compare with Timer1)
 * Idea from this site:
 * https://deepbluembedded.com/high-resolution-pwm-using-ccp-compare-and-timer-module/
 * 
 *     
 * TMR1 is in timer mode, CCP1 is in compare mode (set Clear CCP Pin On Match)
 *
 *           ___________                      _____
 *          |           |                    |
 *          |           |                    |   
 * _________|           |____________________|
 *          A           B                    C
 *
 * - A: Preload TMR1 with such value that rest of available ticks 
 *      from A to C corresponds to PWM period. 
 *      CCPR1 preloaded with same value + quantity of ticks that corresponds
 *      to PWM pulse width (Thigh) (between A and B)
 * - B: At this point TMR1 value became the same as the value preloaded in CCPR1.
 *      the CCP1 module clears the CCP pin (because it is configured to clear the pin on match)
 * - C: TMR1 timer overflow. In ISR for TMR1 need to reset CCP module, 
 *      set CCP Pin high and preload TMR1 and CCPR1 the same as in Step A.
 *      Cycle repeats.
 * 
 * Version 02
 * - added function PWM_setHighTicks(unsigned int ticksNum)
 * - added constants PWM_HIGH_TICKS_MIN, PWM_HIGH_TICKS_MAX, PWM_STEP_DTYCCL, PWM_STEP_TICKS
 *   PWM_HIGH_TICKS_DEFAULT, PWM_DTYCCL_DEFAULT
 * - changed the values of PWM_DTYCCL_MIN and PWM_DTYCCL_MAX
 *
 * USAGE INSTRUCTION:
 * 1) initialize with the PWM_init() function in the main program
 * 2) Put PWM_TMRIF_ISR() in the Timer1 interrupt branch (TMR1IF == 1)
 * 
 * Example:
 * 
 * void __interrupt() ISR (void);
 * 
 * void main(void) { 
 *      PWM_init();     
 *      while(1) 
 *          // do something
 *      }
 * return;
 * }
 * 
 * void __interrupt() ISR (void) {
 *      if (TMR1IF == 1) {
 *          PWM_TMRIF_ISR();
 *          TMR1IF = 0;
 *      }
 * return
 * }
 * 
 * Refs:
 * [1] K. Magdy, "High-Resolution PWM Using CCP Compare And Timer Module," Deepblue Embedded. 
 * Accessed: May 16, 2025. [Online]. 
 * Available: https://deepbluembedded.com/high-resolution-pwm-using-ccp-compare-and-timer-module/
 * 
 */

#ifndef PWM16bit_02_H
#define PWM16bit_02_H

    #include <xc.h>
    #include "Hardware.h"             //crystal frequency there

    // Formula to calculate TMR_PRELOAD:
    // F_pwm = Fosc/(4*Prescale*(65535 - TMR_PRELOAD))
    // where:
    // - F_pwm - frequency of PWM need.  
    // - Fosc - oscillator frequency.
    // - 4 - four oscillator cycles per one instruction cycle
    // - Prescale - timer prescaling factor (see TnCON register).
    // - 65535 - 16-bit timer resolution (maximum value before the timer overflows)
    // - TMR_PRELOAD - value to preload in a timer to obtain desired F_pwm.
    // Resolution = log2(65535 - TMR_PRELOAD)
    // Value for
    // - Fpwm = 50Hz for SG90 9g servo motor;
    // - Fosc = 4096000Hz
    // - Prescale = 1
    // - TMR_PRELOAD = 45055
    // - Resolution ~= 14.5bit
    #define PWM_TMR_RES         0xFFFF   // 65535, 16-bit timer resolution   
    #define PWM_TMR_PRELOAD     0xAFFF   // 45055, necessary timer preload value

    // PWM Period in timer ticks (instruction cycles)
    #define PWM_PER_TICKS       0x5000   // 20480, (PWM_TMR_RES - PWM_TMR_PRELOAD)

    // Below parameters depends on servo motor/application
    #define PWM_DTYCCL_MIN 1.6              // %, servo RIGHT (0 deg)
    #define PWM_DTYCCL_MAX 11.3             // %, servo LEFT (180 deg)
    #define PWM_DTYCCL_DEFAULT 6.3          // %, servo CENTER (90 deg)
    #define PWM_DTYCCL_STEP 0.0539          // %, servo 1deg
    #define PWM_HTICKS_MIN 0x0148           // minimum 328 timer ticks of PWM T_high, servo RIGHT (0 deg)
    #define PWM_HTICKS_MAX 0x090A           // maximum 2314 timer ticks of PWM T_high, servo LEFT (180 deg) 
    #define PWM_HTICKS_DEFAULT 0x050A       // center 1290 timer ticks of PWM T_high, servo CENTER (90 deg)
    #define PWM_HTICKS_STEP 0x000B          // 11 timer ticks (1deg) as minimum step when change duty cycle

    // Define CCP pin for PWM
    #define PWM_PIN RC2
    #define PWM_PIN_TRIS TRISC2
    
    // Function definitions

    // Initialise TMR
    void PWM_TMR1_Init(void);
    
    // Initialise CCP module
    void PWM_CCP_COMP_Init(void);
    
    // ISR for TMR1 overflow
    void PWM_TMRIF_ISR(void);
    
    // Set PWM duty cycle (in percent)
    void PWM_setDutyCycle(float dutyCycle);
    
    // Set PWM duty cycle (in timer ticks number)
    void PWM_setHighTicks(unsigned int ticksNum);
    
    // Get actual PWM pulse width in timer ticks
    unsigned int PWM_getHighTicks(void);
    
    // PWM initialisation
    void PWM_init(void);

#endif
