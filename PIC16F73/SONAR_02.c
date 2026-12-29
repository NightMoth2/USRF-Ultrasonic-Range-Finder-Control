/*
 * File:   SONAR_02.c
 * Author: NightMoth
 *
 * Created on 4 June 2025, 15:36
 * Finished on 11 June 2025, 09:10
 *
 * Copilot comment: This implementation uses Timer2 to time the HC-SR04 echo pulse.
 */
#include <xc.h>
#include "SONAR_02.h"

void SNR_init(void)
{
    // Set trigger and echo pins to control HC-SR04 sensor
    SNR_TRIG_PIN_TRIS = 0;     // trigger pin is an output pin
    SNR_ECHO_PIN_TRIS = 1;     // echo pin is is an input pin
    
    // Resetting TMR2
    TMR2 = 0;           // Clear Timer2
    T2CKPS0 = 0;        // For Timer2 prescaler ratio x16
    T2CKPS1 = 1;        // For Timer2 prescaler ratio x16    
    TMR2ON = 0;         // Ensure Timer2 is OFF

}

unsigned int SNR_ping_mm(void)
{
  /* 
  * Make one time ping and calculate detected distance:
  * -send 10uS trigger to an ultrasonic module;
  * -wait for echo;
  * -start timer at the beginning of the echo;
  * -stop the timer at the end of the echo;
  * -calculate and return detected distance based on timer's value
  *  (assumed timer's Prescale factor = 1)
  */
    
  // do not handle any interrupt during execution of this function
  GIE = 0; 
  
  // do not handle interrupts, but working with TMR2IF flag
  TMR2IF = 0;
   
  unsigned int dist_mm = 0;       // distance in millimeters
  
  // Ensure the trigger pin is low for one measurement cycle before pulsing.
  if(SNR_TRIG_PIN)
  {
    SNR_TRIG_PIN = 0;
    __delay_ms(SNR_MCCL_MS); 
  }
  
  /* 
  * Send chain of trigger pulses until receive echo
  * (!)Comment:
  * Not a single pulse as in [1] but a chain of pulses
  * By some reason real HC-SR04 setup doesn't react to one pulse.
  * Maybe the sensor is too slow or the breadboard is slowing down the reaction time.
  */
  do {
      TMR2 = 0;                         // clear Timer2 value
      TMR2ON = 0;                       // ensure Timer2 is OFF 
      SNR_TRIG_PIN = 1;                 // pulse start
      __delay_us(SNR_PLSW_US);          // wait
      SNR_TRIG_PIN = 0;                 // pulse end
      TMR2ON = 1;                       // start timer
      __delay_us(SNR_PLSW_US);          // wait before next pulse in a chain
  } while (!(SNR_ECHO_PIN || TMR2IF));  // repeat while there is no echo signal
                                        // or while Timer2 has not overflowed
    
  // Wait until echo pulse ends
  while(SNR_ECHO_PIN)
  {
    // do nothing
  }      
  
  // Then:
  // Turn OFF Timer2
  TMR2ON = 0;
  
  /*
  * Calculate distance
  * (!)Assuming Timer's Prescale factor = 16
  * Formula derivation:
  *    dist = 0.5*speedOfSound*t
  *    t = TicksNum*TickDuration
  *    TicksNum = TMR2
  *    TickDuration = Prescaler*1/(_XTAL_FREQ/4) = 4*Prescaler/_XTAL_FREQ
  * (!)Comment: need ensure float type, so using "(float)" statement, 
  * otherwise it
  * will be trimmed to int => to zero.
  */
  
  // if Timer2 has overflowed
  if(TMR2IF)
  {
    dist_mm = 0;
  }
  else
  {
    //float tmp = (32*TMR2*SNR_VSND_MMS)/_XTAL_FREQ;
    //dist_mm = (unsigned int)tmp;
      dist_mm = (32*TMR2*SNR_VSND_MMS)/_XTAL_FREQ;
  }
  
  // do not handle interrupts, but working with TMR2IF flag
  TMR2IF = 0;
  
  // allow interruption handling again
  GIE = 1; 

  return dist_mm;
}


