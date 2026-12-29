// Determination of servo motor idle time between ticks
// - Servo allowed range is 0...180deg
// - Servo motor speed is 60deg/0.12s or 0.5deg/ms.
// - for 5deg step servo need 10mS
// - for 10deg step ervo need 20mS
// - for 180deg step ervo need 360mS
// - Servo motor PWM frequency is 50Hz (or 20mS period)
// - During one PWM period servo motor can make 10deg step
// Main idea:
// Turn servo motor using 5-10deg steps and try different idle times between steps.
// Find minumum idle time servo motor moves smoothly
// 200ms (10 pulses)
// 180ms (9 pulses)
// ...
// 20mS (1 pulse)

#include "UART_COMP_01.BAS" // uart communication protocol functions

SERVO_180TRN_MS = 500       // ms, time to make turn 180deg. 360 according to datasheet
WAIT_TIME_MS = 42           // [INPUT] ms, time between changing of PWM duty cycle
PWM_HTICKS_MIN = 328        // ticks, Min PWM T_hight in timer ticks
PWM_HTICKS_MAX = 2314       // ticks, Max PWM T_hight in timer ticks
PWM_HTICKS_DEFAULT = 1290   // ticks, Center positiom
PWM_TICKS_PER_ANG =  11     // ticks/deg, Width of PWM pulse that corresponds to cange in one deg.
ANG_STEP_DEG = 10           // [INPUT] deg, step

// Main program
MainProg:

    // Connect to UART
    setcommport 4,br9600,8,pNone,sbOne,fcNone
    ClearSerBuffer 2
    
    // Delay (it is possible that servo moving to default position after restart)
    Delay(SERVO_180TRN_MS)
    
    // Turn servo full right (min ticks, 0 deg)
    currHTicks_int = PWM_HTICKS_MIN
    Call COMP_tbInt2str(currHTicks_int)
    currHTicks_str = COMP_tbInt2str__Result
    dataPacket = "[H=" + currHTicks_str + "]" 
    SerOut dataPacket
    
    // Delay
    Delay(SERVO_180TRN_MS)
    
    // Starting sweep
    
    // number of steps
    stepNum = 180/ANG_STEP_DEG
    
    for n = 1 to stepNum
    
       currHTicks_int = currHTicks_int + ANG_STEP_DEG*PWM_TICKS_PER_ANG 
       Call COMP_tbInt2str(currHTicks_int)
       currHTicks_str = COMP_tbInt2str__Result
       dataPacket = "[H=" + currHTicks_str + "]" 
       SerOut dataPacket
       Delay(WAIT_TIME_MS)
    
    next
    
    // Go to central position
    dataPacket = "[T=C  ]"
    SerOut dataPacket
    
    // delay
    Delay(SERVO_180TRN_MS)

End
