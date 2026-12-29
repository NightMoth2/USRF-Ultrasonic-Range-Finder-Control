/*
 * File:   SONAR_02.h
 * Author: NightMoth
 *
 * Created on 04 June 2025, 15:30
 * Finished on 11 June 2025, 09:08
 * 
 * Library for Ultrasonic sensor HCSR04
 * Version 2
 * - TMR2 instead of TMR1 used
 * - no more proximity-level calculations
 * Copilot comment: The HC-SR04 interface is implemented in SONAR_02.c.
 * 
 * Refs:
 * [1] K. Magdy, "Ultrasonic Sensor HC-SR04 With PIC Microcontrollers Tutorial," 
 * Deepblu Embedded. Accessed: Mar. 28, 2025. [Online]. 
 * Available: https://deepbluembedded.com/ultrasonic-sensor-hc-sr04-pic-microcontrollers-tutorial/
 * [2] ElecFreaks, "Datasheet HCSR04 Ultrasonic Ranging Module."
 * Accessed: Mar. 18, 2025. [Online]. 
 * Available: https://cdn.sparkfun.com/datasheets/Sensors/Proximity/HCSR04.pdf
 * [3] G. Ligo, "Interfacing HC-SR04 Ultrasonic Sensor with PIC Microcontroller,"
 * ElectroSome. Accessed: Mar. 28, 2025. [Online]. 
 * Available: https://electrosome.com/hc-sr04-ultrasonic-sensor-pic
 */

#ifndef SONAR_02_H
#define SONAR_02_H

    #include <xc.h>
    #include "Hardware.h"             //crystal frequency

    // Define pins to interface with the sensor
    #define SNR_TRIG_PIN RB0             // name for pin used to send trigger signal
    #define SNR_TRIG_PIN_TRIS TRISB0     // TRIS of pin used to send trigger signal
    #define SNR_ECHO_PIN RB1             // name for pin used to receive echo
    #define SNR_ECHO_PIN_TRIS TRISB1     // TRIS of pin used to receive echo

    // Define Ultrasonic sensor related constants
    #define SNR_RNG_MIN 20           // mm, min range for sensor in mm           
    #define SNR_RNG_MAX 450          // mm, max range for sensor in mm   
    #define SNR_PLSW_US 10           // uS, trigger pulse width        
    #define SNR_MCCL_MS 60           // ms, measurement cycle interval between pings
    #define SNR_VSND_MMS 343000      // mm/s, speed of sound    

    //function declarations

    // Initialisation: Set state of Trigger and Echo pins, reset timer
    void SNR_init(void);

    // Ping - detect distance to obstacle (in mm)
    unsigned int SNR_ping_mm(void);

#endif
