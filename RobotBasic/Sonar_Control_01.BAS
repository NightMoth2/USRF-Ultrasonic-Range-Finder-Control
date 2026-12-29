 // File:   Sonar_Control_01.BAS
 // Author: NightMoth
 // Created on 21 MAY 2025, 23:46   (first try)
 // Created on 22 JUNE 2025, 23:46
 // Finished on 25 JUNE 2025, 23:46
  //
  // Copilot comment: This is the main RobotBasic application for sweep control and radar visualisation.
 //
 // "Sonar Control 01" - Ultrasonic sensor sonar sweeper
 // Overall setup:
 // Ultrasonic sensor HC-SR04 mounted on servo motor SG90 9g.
 // Sensor and servo controlled by PIC16F73 MCU.
 // MCU communicates with PC using UART protocol via CP2102 USB/SERIAL module.
 // Format of commands and data for UART  communication defined in communication protocol "COMP" (programmed in MCU and in RobotBasic app)
 // RobotBasic software on PC used to send commands/receive data from MCU via serial connection. 
 // Visualisation of sensor data and data analysis, servo motor control GUI, etc., displayed on RobotBAsic screen terminal.
 //
 // Hardware:
 //  - PIC16F73 MCU
 //  - Servo motor SG90 9g
 //  - Ultrasonic sensor HC-SR04
 //  - CP2102 based USB/Serial module 
 //  - Optocoupler and power-supply circuitry (to isolate the MCU from the servo motor)
 //  - PC with Windows7 and RobotBasic installed
 //
 // 
 //
 // Servo motor arm angle controlled by PWM pulse width.
 // PIC16F73 MCU doesn't have enough program space/memory to make
 // mapping calculations between servo rotational angle 
 // and number of timer ticks that corresponds PWM pulse width, so all necessary 
 // calculations to be performed in RobotBasic.
 //
 // Sonar sweep data will be saved to angle-distance grid SDB_ADG (and to plain text file)
 // and analysed in sonar data table SDB_SDT (also to be saved to plain text file)
 //
 // Therminology:
 //
 // RB - RobotBasic
 //
 // TS - Terminal screen
 //
 // Robot/Sensor - RB robot on RB terminal screen. Orientation (heading) of RB Robot on terminal 
 // screen represents orientation of ultrasonic sensor mounted on servo motor
 //
 // rho - "right-handed" orientation of cartesian coordinates.
 // Servo motor, RB cartesian-polar coordinate-conversion functions based on rho system
 //  y
 //  |
 //  |
 //  |
 //  0------>x
 //
 // lho - "left-handed" orientation of cartesian coordinates
 // RB screen terminal based on lho system
 //  0-------x
 //  |
 //  |
 //  |
 //  y
 //
 // nlho - "north left-handed" orientation of cartesian coordinates
 // RB robot compass based on nlho system
 //  x
 //  |
 //  |
 //  |
 //  0-------y
 //
 // Physical restrictions to concider:
 // 1) UART baud rate is 9600bps or 1200 Bytes/s. Max COMP data packet length is 20 bytes.
 //    So UART wait time to receive data packet must be at least 17mS;
 // 2) In order to trigger ultrasonic sensor, MCU need to send up to 2.5mS train of trigger pulses
 //    to ultrasonic sensor. Max distance for sensor is about 50cm. Need about 3mS to receive echo.
 // 3) Ultrasonic module idle time between measurement cycles is 60 ms.
 //    => make UART wait time between pings at least 60mS + 17mS + 2.5mS + 3ms ~= 80mS or 100mS.
 // 4) Servo motor speed is 60deg/0.12s or 0.5deg/ms. It needs 360mS to make 180deg turn
 //    => min wait time after turn full-right ot full-left commands is 360mS
 // 5) Servo motor Fpwm = 50Hz, or T_pwm = 20mS.
 //    According to experiment with SG90 servo motor (See "TestServoIdleTime.BAS" and [1]), 
 //    min idle time between servo commands is 42mS (two pwm pulses)
 //    Let minimum quantity of pulses in pwm train to be 3-4 or 63-84mS.
 // 6) MCU to RB reply waiting time estimated above in (3) is 100mS, it is enough for 3-4 pwm pulses 
 //    estimated in (5). So idle time between changing-angle commands to servo can be zero.
 // 7) According to log data, RB need about 55mS to send 6byte string via UART
 // Summary:
 //    - COMP wait time abs min 17mS
 //    - Sensor idle time between measurement cycles: absolute minimum 80 ms
 //    - Servo motor idle time between commands abs min 42mS
 //    - Servo motor speed 2ms/deg, or 360ms for 180deg move
 //    - RB need about 55ms to send 6byte data
 //    - RB need about 170ms to record angle-dist pair
 // Ideal (update in next version):
 //    - 55 ms (RB sends command to change angle) + 17 ms (receive acknowledgment) + 55 ms (RB sends command
 //      to ping) + 6ms (ping) + 17ms (receive data) => ideal min time for sweep step is 150mS (about 500mS now)
 //      Record data into simple table and populate grid later.
 //      OK for idle time for servo motor and for sensor.
 //
 // Program performance (based on log file)
 // --------------------------------------
 // Examples:
 // MAIN: connectToUART(): 198mS
 //
 // Turn left full:
 // MAIN: trnLeftFull(): 175mS total, details:
 // - COMP_setValue(): 173mS
 // -- COMP_doConversation(): 171mS
 // --- UART_sendStr(): 53mS (6 byte by serial) *
 // --- UART_receiveRawStr(): 109mS (up to 300mS waiting programmed) *
 // ---- UART_receive(): 107mS (100mS waiting programmed) *
 // --- COMP_extComStr(): 4mS
 // --- COMP_parseCommArg(): 1mS
 //
 // Turn right full:
 // MAIN: trnRightFull(): 180mS total, details:
 // - COMP_setValue(): 178mS
 // -- COMP_doConversation(): 174mS 
 // --- UART_sendStr(): 52mS (6 byte by serial) *
 // --- UART_receiveRawStr(): 114mS (up to 300mS waiting programmed) *
 // ---- UART_receive(): 105mS (100mS waiting programmed) *
 // --- COMP_extComStr(): 5mS
 // --- COMP_parseCommArg(): 2mS
 //
 // Turn right center:
 // MAIN: turnCenter(): 175mS total
 //
 // Sweep:
 // MAIN: rdrSingleSweep(): 78516mS total
 // - trnLeftFull(): 175mS (see above)
 // - rdrSinglePing(): 345mS *
 // -- getDist(): 180mS
 // --- COMP_requestValue(cmdLbl): 177mS
 // ---- COMP_doConversation(): 174mS (see above)
 // -- SDB_getIdxByVal(): ??? *
 // -- SDB_getIdxByVal(): ??? *
 // - trnRightStep(): 183mS
 // -- isNewAngInRange_nlho(): 4mS
 // --- COMP_setValue(): 175mS (see above)
 // - rdrSinglePing(): 296mS
 // -- getDist(): 178mS (see above)
 // -- SDB_getIdxByVal(): ??? *
 // -- SDB_getIdxByVal(): ??? *
 // - trnRightStep(): 182mS
 // -- isNewAngInRange_nlho(): 1mS
 // --- COMP_setValue(): 177mS (see above)
 // - rdrSinglePing(): 318mS
 // -- getDist(): 171mS (see above)
 // -- SDB_getIdxByVal(): ??? *
 // -- SDB_getIdxByVal(): ??? *
 // ...etc
 //
 //
 // [1] Discussed here
 //     https://www.eevblog.com/forum/beginners/minimum-number-of-pwm-pulses-to-set-servo-angle/
 
 
 
//==============================================================================================
#include "LOGGING_01.BAS"   // Logging purposes
#include "GENERAL_01.BAS"   // functions for coordinate system and vector transformations
#include "SONAR_01.BAS"     // functions to draw sonar screen and some graphics
#include "UART_COMP_01.BAS" // uart communication protocol functions
#include "SDB_01.BAS"       // functions storing and analysis of sonar data
//==============================================================================================
// --------------------------
// GLOBAL CONSTANTS/VARIABLES
// -------------------------- 
// For logging purposes
TMR_PROG_START = Timer()    // Log timer
LOG_WRITE_FLAG = 1          // write log flag
LOG_FN = "LOG.txt"          // log file name
LOG_FH = Filecreate(LOG_FN) // log file to be closed befoe exit in OnAbort event handler
// Data backup
SDB_ADG_SAVEONEXIT = 0                              // automatically save SDB_ADG to file on exit
SDB_ALLOWWRITE = 1                                  // Allow to save sonar data in text file
SDB_ADG_FNAME = "SDB_ADG.txt"                       // file name to autosave SDB_ADG
SDB_ADG_FNAME_ONEX = "SDB_ADG_ONEX.txt"             // file name to save SDB_ADG on exit
SDB_SDT_FNAME = "SDB_SDT.txt"                       // file name to autosave SDB_SDT
SDB_SDT_ANALYSED_FNAME = "SDB_SDT_ANALYSED.txt"     // file name to autosave SDB_SDT after analysis
// -----------------------------------------------------------------------------------------------
// Terminal screen parameters
SCR_XW = 800    // pixels, width of terminal screen
SCR_YW = 600    // pixels, height of terminal screen
// -----------------------------------------------------------------------------------------------
// Progress slider
SLIDER_NAME = "ProgressSlider"      // name of progressbar
//==============================================================================================
// Servo motor related parameters and pre-calculations
// And
// PWM to control Servo motor related parameters and pre-calculations
// Must be in accordance with same parameters programmed into MCU (PIC16F73 in current version)
// Maybe in next versions these parameters to be sent from RB to MCU via COMP
//******************
//* Same as in MCU *
//******************
PWM_TMR_RES = 65535             // MCU's 16-bit timer resolution;   
PWM_TMR_PRELOAD = 45055         // MCU's timer preload value;
PWM_PER_TICKS = 20480           // ticks, PWM Period in timer ticks; PWM_PER_TICKS = PWM_TMR_RES - PWM_TMR_PRELOAD
PWM_DTYCCL_MIN = 1.6            // %, PWM duty cycle to turn servo arm right at full (0 deg)
PWM_DTYCCL_MAX = 11.3           // %, PWM duty cycle to turn servo arm left at full (180 deg)
PWM_DTYCCL_DEFAULT = 6.3        // %, PWM duty cycle to move servo arm to center (90 deg)
PWM_HTICKS_MIN = 328            // ticks, minimum PWM high-time in timer ticks. round(PWM_DTYCCL_MIN*PWM_PER_TICKS/100)
PWM_HTICKS_MAX = 2314           // ticks, maximum PWM high-time in timer ticks. round(PWM_DTYCCL_MAX*PWM_PER_TICKS/100)
PWM_HTICKS_DEFAULT = 1290       // ticks, default PWM high-time in timer ticks. round(PWM_DTYCCL_DEFAULT*PWM_PER_TICKS/100)
PWM_HTICKS_STEP = 11            // ticks, corresponds to minimal servo rotation step. round(PWM_STEP_DTYCCL*PWM_PER_TICKS/100) 
//******************
PWM_TICKS_PER_ANG =  11         // ticks/deg, round((PWM_HTICKS_MAX - PWM_HTICKS_MIN)/(SERVO_ANG_MAX - SERVO_ANG_MIN))
PWM_DTYCCL_PER_ANG = 0.05389    // %/deg, (PWM_DTYCCL_MAX - PWM_DTYCCL_MIN)/(SERVO_ANG_MAX - SERVO_ANG_MIN)
PWM_TICKS_PER_DTYCCL = 205      // ticks/% round((PWM_HTICKS_MAX - PWM_HTICKS_MIN)/(PWM_DTYCCL_MAX - PWM_DTYCCL_MIN))
PWM_STEP_DTYCCL = 0.0539        // %, servo rotation step in % duty cycle
SERVO_ANG_MIN = 0               // deg rho, servo min angle
SERVO_ANG_MAX = 180             // deg rho, servo max angle
SERVO_ANG_STEP = PWM_HTICKS_STEP/PWM_TICKS_PER_ANG  // deg, servo rotation minimal step
SERVO_ANG_DEFAULT = 90          // deg rho, servo default angle (rho)
SERVO_SPEED_DGMS = 0.5          // deg/ms, servo motor speed degree/ms
SERVO_MAXTURNTIME_MS = 360      // ms, 360ms for 180 turn 
SERVO_MOVE_WAIT_MS = 1          // ms, idle time between sending move commands to servo CAN BE ZERO (See project descryption above)
//==============================================================================================
// Communication protocol related parameters
// Need for "UART_COMP_01.BAS"
// Must be in accordance with same parameters programmed into MCU
//******************
//* Same as in MCU *
//******************
UART_BAUD_RATE = br9600     // UART baud rate
COMP_PCK_LMAX = 20          // bytes, max length of data packet
COMP_PCK_LMIN = 6           // bytes, min length of data packet
COMP_CS_LMAX = 18           // bytes, max length of command string
COMP_CS_LMIN = 4            // bytes, min length of command string
COMP_ARG_LMAX = 16          // bytes, max length of command argument
COMP_ARG_LMIN = 2           // bytes, min length of command argument
COMP_PCK_FST = "["          // first symbol of data packet
COMP_PCK_LST = "]"          // last symbol of data packet
COMP_TYPE_GET = "?"         // command type GET (Request value)
COMP_TYPE_SET = "="         // command type SET (Set value)
COMP_LBL_HTICKS = "H"       // label for PWM T_high timer ticks commands
COMP_LBL_DIST = "D"         // label for distance-detection command
COMP_LBL_DISTSTR = "S"      // label for distance-detection command that returns a string
COMP_LBL_MSG = "M"          // label for text message command
COMP_LBL_TRN = "T"          // label for servo motor turn commands
COMP_ARG_SR = "r"           // command argument "Step right" for COMP_LBL_TRN
COMP_ARG_SL = "l"           // command argument "Step left"  for COMP_LBL_TRN
COMP_ARG_FR = "R"           // command argument "Full right" for COMP_LBL_TRN
COMP_ARG_FL = "L"           // command argument "Full left"  for COMP_LBL_TRN
COMP_ARG_C = "C"            // command argument "Center" for COMP_LBL_TRN
//*****************
COMP_ARG_AKN = "OK"         // Acknowledgment message; on the MCU side, the packet is COMP_PCK_AKN = "[M=OK]\0"
COMP_ARG_NAK = "FAIL"       // Negative acknowledgment message; on the MCU side, the packet is COMP_PCK_NAK = "[M=FAIL]\0"
//*****************
UART_COM_PORT_DEF = 4       // Default COM port
UART_FLAG_CONNECTED = 0     // Flag, indicates UART connection established
UART_WAIT_FLAG = 0          // Flag, waiting for message via UART
UART_RX_WAIT_TIME = 100     // ms, one time wait for RX
UART_RX_MAX_WAIT_TIME = 300 // ms, max wait for RX
COMP_RAW_OUT = ""           // stores last raw data sent out by UART
COMP_RAW_IN = ""            // stores last raw data received by UART
COMP_DATA_HTICKS = 0        // ticks, Stores actual pwm pulse width PWM T_high received from MCU
COMP_DATA_DIST = 0          // mm, Stores actual detected distance received from sensor
//==============================================================================================
// Sonar related (Ultrasonic sensor and it's representation on terminal screen)
// Sonar appearance on terminal screen:
SNR_POSX_RHO = 400.0                    // px, sensor pos. x on terminal screen in rho system (float to allow float calculations)
SNR_POSY_RHO = 100.0                    // px, sensor pos. y on terminal screen in rho system (float to allow float calculations)
Call GEN_rho2lhoX(SNR_POSX_RHO)         // convert to lho
SNR_POSX = GEN_rho2lhoX__Result         // px, sensor pos x on terminal screen in lho system
Call GEN_rho2lhoY(SNR_POSY_RHO)         // convert to lho
SNR_POSY = GEN_rho2lhoY__Result         // px, sensor pos y on terminal screen in lho system
SNR_STARTANG_NLHO = 0                   // deg nlho, Radar stating heading in nlho system
SNR_SIZE = 15                           // px, 5-50 pixels, 20 pixels default
SNR_COLOR = Red                         // sensor color on terminal screen
// Sensor technical characteristics
SNR_RANGE_MIN_MM = 20                   // mm, min range to display on terminal screen
SNR_RANGE_MAX_MM = 500.0                // mm, max range to display on terminal screen
SNR_RANGE_MAX_PIX = 400.0               // px, max range to display on terminal screen
SNR_PIX_PER_MM = SNR_RANGE_MAX_PIX/SNR_RANGE_MAX_MM   // px/mm, scaling terminal screen pixels to mm
SNR_PING_WAIT_MS = 100                  // ms, idle time between ping comands to ultrasonic sensor
SNR_DEV_ANG = 8                         // deg, sonar detection angle
SNR_ACC_MM = 5                          // mm, sonar distance accuracy
// For analysis of sonar data
SNR_RTXSHIFT_MM = 0                     // mm, for tuning, x distance between sensor center and it's RX/TX modules
SNR_RTYSHIFT_MM = 0                     // mm, for tuning, y distance between sensor center and it's RX/TX modules
SNR_DEVDST_RCOEFMIN = 2                 // coef for tuning right early detections range min dist
SNR_DEVDST_RCOEFMAX = 2                 // coef for tuning right early detections range max dist
SNR_DEVDST_LCOEFMIN = 2                 // coef for tuning left early detections range min dist
SNR_DEVDST_LCOEFMAX = 2                 // coef for tuning left early detections range max dist
SNR_DRAW_ALL = TRUE                     // TRUE - draw all data, FALSE - only draw high confidence data
//==============================================================================================
MainProgramm:
    // Last update: 2025-06-25, 11:34

    Call LOG_write("Main program started!")
    
    // Define Interrupt hanlers
    OnKey kHandler             // keyboard key pressed interrupt
    onbutton bHandler          // GUI button pressed interrupt
    onError errHandler         // Error interrupt
    OnAbort abortHandler       // on abort handler
    OnCheckBox cbHandler       // on checkbox handler
    
    // Place GUI, draw sonar grid, locate sonar, put objects         
    GoSub InitGUI
    Call InitScr()
    Call SCR_putObj()
    
    // Initialise data grid and data table for sonar data
    Call SDB_initADG(SERVO_ANG_MAX + 1,Round(SNR_RANGE_MAX_MM) + 1)
    Call SDB_initSDT(SERVO_ANG_MAX + 1)
    
    
    // Main loop
    Call LOG_write("Starting main loop...") 
    while true
        // Wait for events (interrupts) to be handled (pressing keys)
        // Same time display some actual data on terminal screen              
        Call SCR_displayData() 
    wend        
end
//==============================================================================================
InitGUI:

    // Last update: 2025-06-17, 23:30
    // Subroutine to initialise GUI
    
    Call LOG_write("PROCSTART: InitGUI")
 
    // GUI sonar control
    addbutton "Center",377,540           // Click on this button to turn Servo to center position
    addbutton "~N~",382,565              // Click on this button to turn robot image on the screen to center position (for calibration)
    addbutton "<--",345,540              // Click on this button to turn Servo one step left
    addbutton "<~~",335,565              // Click on this button to turn robot image on the screen one step left (for calibration)
    addbutton "<==",315,540              // Click on this button to turn Servo max. left
    addbutton "<<~",300,565              // Click on this button to turn robot image on the screen max. left (for calibration)
    addbutton "-->",432,540              // Click on this button to turn Servo one step right
    addbutton "~~>",432,565              // Click on this button to turn robot image on the screen one step right (for calibration)
    addbutton "==>",458,540              // Click on this button to turn Servo max. right
    addbutton "~>>",470,565              // Click on this button to turn robot image on the screen max. right (for calibration)
    addbutton "Actual",510,570           // Click on this button to get servo actual heading and update robot heading on the screen
    addbutton "PING",510,520             // Click on this button to command the sonar to ping once
    addbutton "SWEEP",510,545            // Click on this button to command the sonar to make full sweep
    
    AddEdit "set_ang_rho" ,200,540,35    // Input servo heading angle here
    IntegerEdit "set_ang_rho", true      // Only integers allowed
    addbutton "Set ang.",235,540         // Click on this button to set servo heading angle
    
    AddEdit "set_hTickso" ,180,565,55    // Input PWM pulse width in high ticks here
    IntegerEdit "set_hTicks", true       // Only integers allowed
    addbutton "Set ticks",235,565        // Click on this button to set PWM pulse width in high ticks
               
    // GUI UART related
    addbutton "Connect to UART",10,10               // Click on this button to connect to Uart
    SerPorts vs_PortsList                           // List of available COM ports
    addlistbox "COMList", 130,10, 100, vs_PortsList // Select COM port to connect here
               
    // GUI to clear or save the sonar screen
    addbutton "Clear screen", 280,10               // Click on this button to clear all objects from sonar screen
    addbutton "Save screen", 280,35                // Click on this button to save sonar screen as bmp file
               
    // GUI to add real obstacles
    // addCircle
    AddEdit "pvX_mm" ,380,10,30,,-70                // Input x component of position vector from sonar to the circle center (mm, rho)
    IntegerEdit "pvX_mm", true                      // Only integers allowed
               
    AddEdit "pvY_mm" ,380,30,30,,215                // Input y component of position vector from sonar to the circle center (mm, rho)
    IntegerEdit "pvY_mm", true                      // Only integers allowed
               
    AddEdit "circleRad_mm" ,380,50,30,,33           // Input mm circle radius here
    IntegerEdit "circleRad_mm", true                // Only integers allowed
               
    addbutton "Put circle", 380,70                  // Click on this button to place circle on screen
               
    // add line
    AddEdit "pvX1_mm" ,540,10,30,,-36               // Input x component of position vector from sonar to the line start (rho,mm)
    IntegerEdit "pvX1_mm", true                     // Only integers allowed
               
    AddEdit "pvY1_mm" ,670,10,30,,200               // Input y component of position vector from sonar to the line start (rho,mm)
    IntegerEdit "pvY1_mm", true                     // Only integers allowed
                              
    AddEdit "pvX2_mm" ,540,30,30,,36                // Input x component of position vector from sonar to the line end (rho,mm)
    IntegerEdit "pvX2_mm", true                     // Only integers allowed
               
    AddEdit "pvY2_mm" ,670,30,30,,200               // Input y component of position vector from sonar to the line end (rho,mm)
    IntegerEdit "pvY2_mm", true                     // Only integers allowed
                              
    AddEdit "lineWidth_mm" ,540,50,30,,10           // Input mm line width
    IntegerEdit "lineWidth_mm", true                // Only integers allowed
                              
    addbutton "Put line", 540,70                    // Click on this button to place line on screen
    
    // add predefined objects
    addbutton "Put predef." ,670,70
               
    // Analysis 
    
    addbutton "ADG->SDT", 590,520                   // Click on this button to summarise ADG into SDT
    addbutton "AN SDT", 590,545                     // Click on this button to analyse SDT data
    addbutton "Draw SDT", 590,570                   // Click on this button to draw SDT data
    AddCheckBox "Draw All", 660,575,,TRUE,FALSE
    
    addbutton "Save SDT", 680,520                   // Click on this button to save SDT data
    addbutton "Load SDT", 680,545                   // Click on this button to load SDT data
    
    addbutton "Draw ADG", 85,540                   // Click on this button to draw ADG data
    addbutton "Save ADG", 10,540                    // Click on this button to save ADG data
    addbutton "Load ADG", 10,570                    // Click on this button to load ADG data
               
    // indicator
    AddSlider SLIDER_NAME,200,400,400               // Add slider
    HideSliderDial SLIDER_NAME, true                // hide its dial
    ShowSliderBar SLIDER_NAME, true                 // show slider as progress bar
    HideSlider SLIDER_NAME, true                    // hide slider (it will be showed only if necessary)
    
    // Tuning
    // This button is used to start search of optimal tuning parameters
    // for SDT sonar data analysis
    // Brute force method - just check all possible parameters combinations
    // and save pictures with result.
    // Button is hiden y default.  
    addbutton "Auto Test", 280,60
    hidebutton "Auto Test"              
    
    Call LOG_write("PROCEND: InitGUI")
    
return
//==============================================================================================
Sub InitScr()

    // Last update: 2025-06-14, 21:46
    // Subroutine draw sonar screen and text info
    
    Call LOG_write("FSTART: InitScr()")
               
    // Draw sonar grid and arcs
    Call SNR_drawGrid_mm(0,100,100,50,100,50,_SNR_PIX_PER_MM)
    Call SNR_drawRadar(5,100,_SNR_PIX_PER_MM,_SNR_POSX,_SNR_POSY)
    Call SNR_drawArk_mm(_SNR_RANGE_MIN_MM,_SNR_PIX_PER_MM,_SNR_POSX,_SNR_POSY)
               
    // Locate sonar symbol (RB robot) on termina screen
    rLocate _SNR_POSX,_SNR_POSY,_SNR_STARTANG_NLHO,_SNR_SIZE,_SNR_COLOR
                           
    // Display some information
    xyText 570,100,"PWM period, Ticks: "+_PWM_PER_TICKS,,8
    xyText 570,112,"PWM DtyCcl min, %: "+_PWM_DTYCCL_MIN,,8
    xyText 570,124,"PWM DtyCcl max, %: "+_PWM_DTYCCL_MAX,,8
    xyText 570,136,"PWM Pulse width min, Ticks: "+_PWM_HTICKS_MIN,,8
    xyText 570,148,"PWM Pulse width max, Ticks: "+_PWM_HTICKS_MAX,,8
    xyText 570,160,"PWM Ticks/DtyCcl, Ticks/%: "+_PWM_TICKS_PER_DTYCCL,,8
    xyText 570,172,"PWM Ticks/ang, Ticks/deg: "+_PWM_TICKS_PER_ANG,,8 
               
    // Draw labels for putting circle edit boxes
    xyText 420,10,"pv X, mm"
    xyText 420,30,"pv Y, mm"
    xyText 420,50,"radius mm." 
               
    // Draw labels for putting line edit boxes
    xyText 580,10,"pv X1, mm"
    xyText 710,10,"pv Y1, mm"
    xyText 580,30,"pv X2, mm"
    xyText 710,30,"pv Y2, mm"
    xyText 580,50,"width mm."
    
    Call LOG_write("FEND: InitScr()")
    
return
//==============================================================================================
Sub SCR_putObj()

    // Puts pre-defined geometric figures on screen 
    
    Call LOG_write("FSTART: SCR_putObj()")

    // Square 1
    // DC
    // AB
    Ax = -450
    Ay = 150
    Bx = Ax + 158
    By = Ay
    Cx = Bx
    Cy = By + 158
    Dx = Ax
    Dy = Ay + 158
    Call SNR_putLine2(Ax,Ay,Bx,By,5,Brown)
    Call SNR_putLine2(Ax,Ay,Dx,Dy,5,Brown)
    Call SNR_putLine2(Cx,Cy,Bx,By,5,Brown)
    Call SNR_putLine2(Cx,Cy,Dx,Dy,5,Brown)
    
    // Square 2
    // DC
    // AB
    Ax = 0
    Ay = 300
    Bx = Ax + 158
    By = Ay
    Cx = Bx
    Cy = By + 158
    Dx = Ax
    Dy = Ay + 158
    Call SNR_putLine2(Ax,Ay,Bx,By,5,Brown)
    Call SNR_putLine2(Ax,Ay,Dx,Dy,5,Brown)
    Call SNR_putLine2(Cx,Cy,Bx,By,5,Brown)
    Call SNR_putLine2(Cx,Cy,Dx,Dy,5,Brown)
    
    Call SNR_putCircle2(-100,200,33,1,Brown)
    Call SNR_putCircle2(-350,50,33,1,Brown)
    Call SNR_putCircle2(250,150,66,1,Brown)
    
    //
    // Call SNR_putLine2(pvX1_mm,pvY1_mm,pvX2_mm,pvY2_mm,lineWidth_mm,Brown)
    Call LOG_write("FEND: SCR_putObj()")
Return
//==============================================================================================
Sub SCR_displayData()

      // Last update: 2025-06-10, 13:22
      //
      // Display/Refresh data that must be regulary updated on the terminal screen
      //
      // Arguments:
      // - NONE
      // Return:
      // - NONE
      //
      // Calls/depends on these functions/global variables
      // COMP_DATA_HTICKS
      // COMP_DATA_DIST
      // UART_FLAG_CONNECTED
      // COMP_RAW_OUT
      // COMP_RAW_IN
      // "GENERAL_01.BAS": GEN_nlhoAng2rhoAng()

      // Current sensor heading
      ang_nlho = rCompass()
      Call GEN_nlhoAng2rhoAng(ang_nlho)
      ang_rho = GEN_nlhoAng2rhoAng__Result
      
      xystring 10,100,"Actual PWM high ticks: ",_COMP_DATA_HTICKS,"     " 
      xystring 10,115,"Robot heading, deg (nlho): ", ang_nlho, "   "
      xystring 10,130,"Servo heading, deg (rho): ", ang_rho, "   "
      xystring 10,145,"Dist detected, mm: ", _COMP_DATA_DIST, "     "
      
      // INDICATOR - UART connection status        
      if(_UART_FLAG_CONNECTED==0)
         Circle 240,10,260,30,,Red
      else
         Circle 240,10,260,30,,Green
      endif
      
      // Data sent/received via UART
      xystring 10,40,"Last ser out: ",_COMP_RAW_OUT,"                    "
      xystring 10,55,"Last ser in : ",_COMP_RAW_IN,"                    "     

Return
//==============================================================================================
Sub refreshRadar()
    // Last update: 2025-06-14, 21:54
    //
    // Refresh sonar screen
    //
    // Calls/depends on these functions/global variables
    // UART_FLAG_CONNECTED
    
    Call LOG_write("FSTART: refreshRadar()")
    
    // Clear and reinitialise sonar screen
    ClearScr
    Call InitScr()
    
    // Get actual servo heading
    if _UART_FLAG_CONNECTED
        Call rdrUpdActAng()
    endif
    
    Call LOG_write("FEND: refreshRadar()")

Return
//==============================================================================================
Sub connectToUART(portNo,baudRate)
 
    // Last update: 2025-06-10, 13:20
    //
    // Connect to COM port
    //
    // Arguments:
    // - portNo - integer, COM port number
    // - baudRate - baud rate
    // Return:
    // - 0 if not succes, 1 if succes
    //
    // Calls/depends on these functions/global variables
    // UART_FLAG_CONNECTED
    // UART_WAIT_FLAG
    // LOG_write()
    
    Call LOG_write("FSTART: connectToUART(UART_COM_PORT)")
    Call LOG_write("Argument: portNo = " + ToString(portNo))
    Call LOG_write("Argument: baudRate = " + ToString(baudRate))
    
    if IsNumber(portNo)

         if _UART_FLAG_CONNECTED == 0
            setcommport portNo,baudRate,8,pNone,sbOne,fcNone
            ClearSerBuffer 1
            ClearSerBuffer 2
         
            _UART_FLAG_CONNECTED = 1
            _UART_WAIT_FLAG = 0
            SetButtonCaption "Connect to UART", "Disconnect"
            Call LOG_write("Connected to UART")
         else
            setcommport 0
            _UART_FLAG_CONNECTED = 0
            _UART_WAIT_FLAG = 0
            SetButtonCaption "Connect to UART", "Connect to UART"
            Call LOG_write("Disconnected from UART")
         endif
    else
    
        setcommport 0
        _UART_FLAG_CONNECTED = 0
        _UART_WAIT_FLAG = 0
        Call LOG_write("Wrong port number")
        Call LOG_write("FRETURN: 0")
    
    endif
    
    Call LOG_write("FRETURN: 1")            
    Call LOG_write("FEND: connectToUART(UART_COM_PORT)")
    
return 1

//==============================================================================================
Sub isNewAngInRange_nlho(newAng_nlho)

    // Last update: 2025-06-10, 13:04
    //
    // Check wether newAng (nlho) is within allowed range
    //
    // Arguments:
    // - newAng - integer, angle in nlho system
    // Return:
    // - 0 or 1. 0 - not in range; 1 - in range
    //
    // Calls/depends on these functions/global variables
    // SERVO_ANG_MIN
    // SERVO_ANG_MAX
    // "GENERAL_01.BAS": GEN_nlhoAng2rhoAng()
    
    Call LOG_write("FSTART: isNewAngInRange_nlho(newAng_nlho)")
    Call LOG_write("Argument: newAng_nlho = " + ToString(newAng_nlho))

    // Convert from nlho to rho
    Call GEN_nlhoAng2rhoAng(newAng_nlho)
    newAng_rho = GEN_nlhoAng2rhoAng__Result   // new angle in rho (servo) coordinates
         
    // check angle against servo allowed rotation range
    if newAng_rho>=_SERVO_ANG_MIN AND newAng_rho<=_SERVO_ANG_MAX
        Call LOG_write("Angle is in range")
        Call LOG_write("FRETURN: 1")
        Call LOG_write("FEND: isNewAngInRange_nlho(newAng_nlho)")
        Return 1
    else
        Call LOG_write("Angle not in range")
        Call LOG_write("FRETURN: 0")
        Call LOG_write("FEND: isNewAngInRange_nlho(newAng_nlho)")
        return 0
    endif

    Call LOG_write("Angle not in range")
    Call LOG_write("FRETURN: 0")
    Call LOG_write("FEND: isNewAngInRange_nlho(newAng_nlho)")
Return 0
//==============================================================================================
Sub trnCenter()

    // Last update: 2025-06-10, 13:02
    //
    // Turn servo to central position and update sensor position on terminal screen
    //
    // Arguments:
    // - None
    // Return:
    // - 0 if not succes, 1 if succes
    //
    // Calls/depends on these functions/global variables
    // SERVO_ANG_STEP
    // COMP_LBL_TRN
    // COMP_ARG_C
    // COMP_ARG_AKN
    // MAIN: LOG_write()
    // MAIN: isNewAngInRange_nlho()
    // "UART_COMP_01.BAS": COMP_setValue()

    Call LOG_write("FSTART: turnCenter()")
    
    // Send command via COMP communication protocol
    Call COMP_setValue(_COMP_LBL_TRN, _COMP_ARG_C)
    strReply = COMP_setValue__Result
    // If acknowledgment is received, turn the screen robot to the center position.
    if strReply == _COMP_ARG_AKN
        rHeading 0 // nlho
    else
        Call LOG_write("Command has not been confirmed by receiver")
        Call LOG_write("FRETURN: 0")
        Call LOG_write("FEND: turnCenter()")
        Return 0
    endif
    
    Call LOG_write("FRETURN: 1")     
    Call LOG_write("FEND: trnCenter()")

Return 1
//==============================================================================================
Sub calibCenter()

    // Last update: 2025-06-10, 10:57
    //
    // Turn sensor on terminal screen to center
    // No data send/received to/from MCU
    //
    // Arguments: NONE
    //
    // Return: NONE
    //
    // Calls/depends on these functions/global variables
    // MAIN: LOG_write()
    
    Call LOG_write("FSTART: calibCenter()")
    
    rHeading 0  // nlho
         
    Call LOG_write("FEND: calibCenter()")

Return
//==============================================================================================
Sub trnLeftStep()

    // Last update: 2025-06-10, 10:55
    //
    // Turn servo one step left and update sensor position on terminal screen
    //
    // Arguments:
    // - None
    // Return:
    // - 0 if not succes, 1 if succes
    //
    // Calls/depends on these functions/global variables
    // SERVO_ANG_STEP
    // COMP_LBL_TRN
    // COMP_ARG_SL
    // COMP_ARG_AKN
    // MAIN: LOG_write()
    // MAIN: isNewAngInRange_nlho()
    // "UART_COMP_01.BAS": COMP_setValue()
    
    Call LOG_write("FSTART: trnLeftStep()")
    
    // angle after turn (nlho coordinates)
    newAng = rCompass() - _SERVO_ANG_STEP  
    
    // check wether new angle is in allowed range
    Call isNewAngInRange_nlho(newAng)
    newAngInRange = isNewAngInRange_nlho__Result  

    if newAngInRange
        // Send command to turn one step left
        Call COMP_setValue(_COMP_LBL_TRN, _COMP_ARG_SL)
        strReply = COMP_setValue__Result
        // If acknowledgment is received, turn the screen robot one step left.
        if strReply == _COMP_ARG_AKN
            Call LOG_write("Command has been confirmed by the receiver")
            Call LOG_write("Updating servo heading on terminal screen")
            rturn -_SERVO_ANG_STEP
        else
            Call LOG_write("Command has not been confirmed by the receiver")
            Call LOG_write("FRETURN: 0")
            Call LOG_write("FEND: trnLeftStep()")
            Return 0
        endif
    else
        Call LOG_write("new angle is out of range")
        Call LOG_write("FRETURN: 0")
        Call LOG_write("FEND: trnLeftStep()")
        Return 0
    endif
    
    Call LOG_write("FRETURN: 1")     
    Call LOG_write("FEND: trnLeftStep()")
    
Return 1
//==============================================================================================
Sub calibLeftStep()

    // Last update: 2025-06-10, 10:53
    //
    // Turn sensor on terminal screen one step left
    // No data send/received to/from MCU
    //
    // Arguments
    // - None
    // Return
    // - 0 if not succes, 1 if succes
    //
    // Calls/depends on these functions/global variables
    // SERVO_ANG_STEP
    // MAIN: LOG_write()
    // MAIN: isNewAngInRange_nlho()
    
    Call LOG_write("FSTART: calibLeftStep()")
    
    // angle after turn (nlho coordinates)
    newAng = rCompass() - _SERVO_ANG_STEP  
    
    // check wether new angle is in allowed range
    Call isNewAngInRange_nlho(newAng)
    newAngInRange = isNewAngInRange_nlho__Result  

    if newAngInRange
        Call LOG_write("Updating servo heading on terminal screen")
        rturn -_SERVO_ANG_STEP
    else
        Call LOG_write("new angle is out of range")
        Call LOG_write("FRETURN: 0")
        Call LOG_write("FEND: calibLeftStep()")
        Return 0
    endif
     
    Call LOG_write("FRETURN: 1")    
    Call LOG_write("FEND: calibLeftStep()")

Return 1
//==============================================================================================
Sub trnLeftFull()

    // Last update: 2025-06-10, 10:51
    //
    // Turn sensor on terminal screen max angle left
    // and update terminal screen
    //
    // Arguments: NONE
    //
    // Return: 
    //  - 0 if not succes, 1 if succes
    //
    // Calls/depends on these functions/global variables
    // COMP_LBL_TRN
    // COMP_ARG_FL
    // COMP_ARG_AKN
    // MAIN: LOG_write()
    // "UART_COMP_01.BAS": COMP_setValue()
    
    Call LOG_write("FSTART: trnLeftFull()")
    
    Call COMP_setValue(_COMP_LBL_TRN, _COMP_ARG_FL)
    strReply = COMP_setValue__Result
         
    // If acknowledgment is received, turn the screen robot fully left.
    if strReply == _COMP_ARG_AKN
        rHeading 270 // nlho
    else
        Call LOG_write("Command has not been confirmed by receiver")
        Call LOG_write("FRETURN: 0")
        Call LOG_write("FEND: trnLeftFull()")
        Return 0
    endif
    
    Call LOG_write("FRETURN: 1")          
    Call LOG_write("FEND: trnLeftFull()")
Return 1
//==============================================================================================
Sub calibLeftFull()

    // Last update: 2025-06-10, 10:50
    //
    // Turn sensor on terminal screen max angle left
    // No data send/received to/from MCU
    //
    // Arguments: NONE
    //
    // Return: NONE
    //
    // Calls/depends on these functions/global variables
    // MAIN: LOG_write()
    
    Call LOG_write("FSTART: calibLeftFull()")
    
    rHeading 270    // nlho
    
    Call LOG_write("FEND: calibLeftFull()")

Return
//==============================================================================================
Sub trnRightStep()

    // Last update: 2025-06-10, 10:45
    //
    // Turn servo one step right and update sensor position on terminal screen
    //
    // Arguments:
    // - None
    // Return:
    // - 0 if not succes, 1 if succes
    //
    // Calls/depends on these functions/global variables
    // SERVO_ANG_STEP
    // COMP_LBL_TRN
    // COMP_ARG_SR
    // COMP_ARG_AKN
    // MAIN: LOG_write()
    // MAIN: isNewAngInRange_nlho()
    // "UART_COMP_01.BAS": COMP_setValue()
    
    Call LOG_write("FSTART: trnRightStep()")
 
    // angle after turn (nlho coordinates)
    newAng = rCompass() + _SERVO_ANG_STEP  
    
    // check wether new angle is in allowed range
    Call isNewAngInRange_nlho(newAng)
    newAngInRange = isNewAngInRange_nlho__Result  

    if newAngInRange
        // Send command to turn one step left
        Call COMP_setValue(_COMP_LBL_TRN, _COMP_ARG_SR)
        strReply = COMP_setValue__Result
        
        // If acknowledgment is received, turn the screen robot one step left.
        if strReply == _COMP_ARG_AKN
            rturn _SERVO_ANG_STEP
        else
            Call LOG_write("Command has not been confirmed by receiver")
            Call LOG_write("FRETURN: 0")
            Call LOG_write("FEND: trnRightStep()")
            Return 0
        endif
    else
        Call LOG_write("new angle is out of range")
        Call LOG_write("FRETURN: 0")
        Call LOG_write("FEND: trnRightStep()")
        Return 0
    endif
    
    Call LOG_write("FRETURN: 1")          
    Call LOG_write("FEND: trnRightStep()")

Return 1
//==============================================================================================
Sub calibRightStep()

    // Last update: 2025-06-10, 10:42
    //
    // Turn sensor on terminal screen one step right
    // No data send/received to/from MCU
    //
    // Arguments
    // - None
    // Return
    // - 0 if not succes, 1 if succes
    //
    // Calls/depends on these functions/global variables
    // SERVO_ANG_STEP
    // MAIN: LOG_write()
    // MAIN: isNewAngInRange_nlho()
    
    Call LOG_write("FSTART: calibRigthStep()")
    
    // angle after turn (nlho coordinates)
    newAng = rCompass() + _SERVO_ANG_STEP  
    
    // check wether new angle is in allowed range
    Call isNewAngInRange_nlho(newAng)
    newAngInRange = isNewAngInRange_nlho__Result  

    if newAngInRange
        rturn _SERVO_ANG_STEP
    else
        Call LOG_write("new angle is out of range")
        Call LOG_write("FEND: calibRightStep()")
        Call LOG_write("FRETURN: 0")
        Return 0
    endif
    
    Call LOG_write("FRETURN: 1")     
    Call LOG_write("FEND: calibRigthStep()")

Return 1
//==============================================================================================
Sub trnRightFull()

    // Last update: 2025-06-10, 10:38
    //
    // Turn sensor on terminal screen max angle right
    // and update terminal screen
    //
    // Arguments: NONE
    //
    // Return: 
    //  - 0 if not succes, 1 if succes
    //
    // Calls/depends on these functions/global variables
    // COMP_LBL_TRN
    // COMP_ARG_FR
    // COMP_ARG_AKN
    // MAIN: LOG_write()
    // "UART_COMP_01.BAS": COMP_setValue()
    
    Call LOG_write("FSTART: trnRightFull()")
    
    // Send command via COMP protocol
    Call COMP_setValue(_COMP_LBL_TRN, _COMP_ARG_FR)
    strReply = COMP_setValue__Result
    
    // If acknowledgment is received, turn the screen robot fully right.
    if strReply == _COMP_ARG_AKN
        rHeading 90 // nlho
    else
        Call LOG_write("Command has not been confirmed by receiver")
        Call LOG_write("FRETURN: 0")
        Call LOG_write("FEND: trnRightFull()")
        Return 0
    endif
    
    Call LOG_write("FRETURN: 1")     
    Call LOG_write("FEND: trnRightFull()")
Return 1
//==============================================================================================
Sub calibRightFull()

    // Last update: 2025-06-10, 10:35
    //
    // Turn sensor on terminal screen max angle right
    // No data send/received to/from MCU
    //
    // Arguments: NONE
    //
    // Return: NONE
    //
    // Calls/depends on these functions/global variables
    // MAIN: LOG_write()

    Call LOG_write("FSTART: calibRightFull()")
    
    // nhlo
    rHeading 90
    
    Call LOG_write("FEND: calibRightFull()")

Return
//==============================================================================================
Sub getHTicks()

    // Last update: 2025-06-10, 10:22
    //
    // Request from MCU number of timer ticks PWM pulse is high
    // Arguments:
    // - None
    // Return:
    // - intHTicks - two-byte integer, number of high ticks
    //
    // Calls/depends on these functions/global variables
    // COMP_LBL_HTICKS
    // MAIN: LOG_write()
    // "UART_COMP_01.BAS": COMP_requestValue()
    // "UART_COMP_01.BAS": COMP_str2tbInt()
    
    Call LOG_write("FSTART: getHTicks()")

    // Send command to MCU via COMP protocol
    // and get two-byte encrypted string with ticks number
    Call COMP_requestValue(_COMP_LBL_HTICKS)
    encStr = COMP_requestValue__Result
         
    Call LOG_write("encStr = " + ToString(encStr))
    
    if encStr == _COMP_ARG_NAK
        Call LOG_write("Failed to get ticks number")
        Call LOG_write("FRETURN: 0 mm")
        Call LOG_write("FEND:  getHTicks()")
        Return 0
    endif
   
    // Convert two-byte string into two-byte integer  
    Call COMP_str2tbInt(encStr)            // convert to two-byte int
    intHTicks = COMP_str2tbInt__Result     // two byte int, PWM pulse width in MCU timer ticks

    Call LOG_write("intHTicks = " + ToString(intHTicks))
    Call LOG_write("FRETURN: " + intHTicks)
    Call LOG_write("FEND: getHTicks()")
    
Return intHTicks 
//==============================================================================================
Sub getDist()

    // Last update: 2025-06-10, 10:14
    //
    // Requests distance (in mm) detected by ultrasonic sensor from MCU
    // 
    // Arguments:
    // - None
    // Return:
    // - intDist - two byte integer, distance in mm
    //
    // Calls/depends on these functions/global variables
    // COMP_LBL_DIST
    // MAIN: LOG_write()
    // "UART_COMP_01.BAS": COMP_requestValue()
    // "UART_COMP_01.BAS": COMP_str2tbInt()
    
    Call LOG_write("FSTART: getDist()")

    // Send command to MCU via COMP protocol
    // and get two-byte encrypted string with distance data
    Call COMP_requestValue(_COMP_LBL_DIST)
    encStr = COMP_requestValue__Result
         
    Call LOG_write("encStr = " + ToString(encStr))
         
    if encStr == _COMP_ARG_NAK
        Call LOG_write("Failed to get distance")
        Call LOG_write("FRETURN: 0 mm")
        Call LOG_write("FEND:  getDist()")
        Return 0
    endif
     
    // Convert two-byte string into two-byte integer    
    Call COMP_str2tbInt(encStr)            // convert to two-byte int
    intDist = COMP_str2tbInt__Result       // two byte int, PWM pulse width in MCU timer ticks
       
    Call LOG_write("intDist = " + ToString(intDist))
    Call LOG_write("FRETURN: " + intDist)
    Call LOG_write("FEND:  getDist()")
    
Return intDist 
//==============================================================================================  
Sub rdrUpdActAng()

    // Last update: 2025-06-1, 10:10
    //
    // Request from MCU number of timer ticks PWM signal pulse is high
    // then calculates actual servo heading angle and updates sensor heding on the terminal
    // screen
    //
    // Arguments:
    // - None
    // Return:
    // - 0 if not succes, 1 if succes
    //
    // Calls/depends on these functions/global variables
    // PWM_HTICKS_MIN
    // PWM_TICKS_PER_ANG
    // MAIN: LOG_write()
    // MAIN: getHTicks()
    // "GENERAL_01.BAS": GEN_GEN_rhoAng2nlhoAng()

    Call LOG_write("FSTART: rdrUpdActAng()")
            
    Call getHTicks()
    intHTicks = getHTicks__Result
         
    if isNumber(intHTicks)
        // Convert PWM pulse ticks to servo angle (rho)
        ang_rho = round((intHTicks - _PWM_HTICKS_MIN)/_PWM_TICKS_PER_ANG)
        // Convert to nlho
        Call GEN_rhoAng2nlhoAng(ang_rho)
        ang_nlho = GEN_rhoAng2nlhoAng__Result
        // Draw object on terminal screen
        rHeading ang_nlho
        // Update terminal screen text
        _COMP_DATA_HTICKS = intHTicks
        Call SCR_displayData() 
    else
        Call LOG_write("Command has not been confirmed by receiver")
        Call LOG_write("FRETURN: 0")
        Call LOG_write("FEND:rdrUpdActAng()")
        Return 0
    endif
   
    Call LOG_write("FRETURN: 1")        
    Call LOG_write("FEND: rdrUpdActAng()")                                    
Return 1              
//============================================================================================== 
Sub rdrSinglePing()

    // Last update: 2025-06-10, 9:37
    //
    // Request distance detected by ultrasonic sensor from MCU 
    // then update terminal screen sonar
    // Arguments:
    // - None
    // Return:
    // - 0 if not succes, 1 if succes
    //
    // Calls/depends on these functions/global variables
    // SNR_PIX_PER_MM
    // SNR_POSX_RHO
    // SNR_POSY_RHO
    // SNR_ACC_MM
    // MAIN: LOG_write()
    // MAIN: getDist()
    // "GENERAL_01.BAS": GEN_nlhoAng2rhoAng
    // "GENERAL_01.BAS": GEN_rho2lhoX()
    // "GENERAL_01.BAS": GEN_rho2lhoY()
 
    Call LOG_write("FSTART: rdrSinglePing()")
    
    Call getDist()
    dist_mm = getDist__Result

    if isNumber(dist_mm)
         
        if dist_mm == 0
            Call LOG_write("Can't get distance data from sensor")
            Call LOG_write("FRETURN: 0")
            Call LOG_write("FEND: rdrSinglePing()")
            Return 0
         endif
         
         // Save data to array
         // (first convert to RHO)
         Call GEN_nlhoAng2rhoAng(rCompass())
         currAng_rho = Round(GEN_nlhoAng2rhoAng__Result)
         if dist_mm > _SNR_RANGE_MAX_MM OR dist_mm < _SNR_RANGE_MIN_MM  
            Call LOG_write("Detected distance is out of sonar working range")
            Call LOG_write("FRETURN: 0")
            Call LOG_write("FEND: rdrSinglePing()")
            Return 0                
         endif

         // find indexes for angle-distance pair to update ADG
         Call SDB_getIdxByVal(1,currAng_rho)
         angIdx = SDB_getIdxByVal__Result
         
         Call SDB_getIdxByVal(2,dist_mm)
         distIdx = SDB_getIdxByVal__Result
             
         SDB_ADG[angIdx,distIdx]++
         
         // get current ping confidence
         pingConfidence = SDB_ADG[angIdx,distIdx]
         
         //putCircle_nlho_mm(dist_mm,ang_nlho,r_mm,fillCircle,crcCol)
         if pingConfidence == 1
            Call SNR_putCircle_nlho_mm(dist_mm,rCompass(),_SNR_ACC_MM,0,DarkGray)
         elseif pingConfidence == 2
            Call SNR_putCircle_nlho_mm(dist_mm,rCompass(),_SNR_ACC_MM,1,DarkGray)
         elseif pingConfidence > 2
            Call SNR_putCircle_nlho_mm(dist_mm,rCompass(),_SNR_ACC_MM,1,Blue)
         else
            // do nothing
         endif 
                    
         // Update text on terminal screen  
         _COMP_DATA_DIST = dist_mm
         Call SCR_displayData()
           
     else
        Call LOG_write("Can't get distance data from sensor")
        Call LOG_write("FRETURN: 0")
        Call LOG_write("FEND: rdrSinglePing()")
        Return 0
     endif

     Call LOG_write("FRETURN: 1")
     Call LOG_write("FEND: rdrSinglePing()")
Return 1
//==============================================================================================  
Sub calibSinglePing()

    // Last edited: 2025-06-10, 9:29
    //
    // This function performs "virtual" simulated sensor ping.
    // No data sent or received to/from MCU.
    // Screen updated with simulated sensor data
    //
    // Arguments: NONE
    // Return: 
    //  - 1 if succes, 0 if fail
    //
    // Calls/depends on these functions/global variables
    // SNR_RANGE_MIN_MM
    // SNR_RANGE_MAX_MM
    // SNR_PIX_PER_MM
    // SNR_POSX_RHO
    // SNR_POSY_RHO
    // MAIN: LOG_write()
    // "GENERAL_01.BAS": GEN_nlhoAng2rhoAng()
    // "GENERAL_01.BAS": GEN_rho2lhoX()
    // "GENERAL_01.BAS": GEN_rho2lhoY()
    
    Call LOG_write("FSTART: calibSinglePing()")
         
    dist_mm = _SNR_RANGE_MIN_MM + Round(Random(_SNR_RANGE_MAX_MM))

    if isNumber(dist_mm)
        // first calculate rho coordinates
        dist_px = dist_mm*_SNR_PIX_PER_MM
        ang_nlho = rCompass()
        Call GEN_nlhoAng2rhoAng(ang_nlho)
        ang_rho = GEN_nlhoAng2rhoAng__Result
        theta_rho = DtoR(ang_rho)           // in radians 
        X_rho = CartX(dist_px,theta_rho) + _SNR_POSX_RHO
        Y_rho = CartY(dist_px,theta_rho) + _SNR_POSY_RHO
        // transform to lho (RB screen terminal) system
        Call GEN_rho2lhoX(X_rho)
        X = GEN_rho2lhoX__Result
        Call GEN_rho2lhoY(Y_rho)
        Y = GEN_rho2lhoY__Result
        // Draw object on terminal screen
        CircleWH X-5,Y-5,10,10,,Green
        // Update text on terminal screen  
         _COMP_DATA_DIST = dist_mm
         Call SCR_displayData() 
     else
        Call LOG_write("Can't get distance data from sensor")
        Call LOG_write("FRETURN: 0")
        Call LOG_write("FEND: calibSinglePing()")
        Return 0
     endif

     Call LOG_write("FRETURN: 1")
     Call LOG_write("FEND: calibSinglePing()")
Return 1
//============================================================================================== 
Sub rdrSingleSweep(doPing, trnDir, resetOnFinish)

    // Last edited: 2025-06-10, 9:13
    //
    // Sonar one-time sweep.
    //
    // Arguments:
    //  - doPing - Sensor ON/OFF: 0 - no pinging; 1 - ping each step
    //  - trnDir - Sweep direction: 1 - CCW (R to L), 2 - CW (L to R)
    //  - resetOnFinish: 0 - do nothing, 1 - return sensor to center position on finish.
    // Return: 
    //  - 1 if succes, 0 if fail
    //
    // Calls/depends on these functions/global variables
    // SERVO_MAXTURNTIME_MS
    // SERVO_MOVE_WAIT_MS
    // MAIN: LOG_write()
    // MAIN: trnRightFull()
    // MAIN: trnLeftFull()
    // MAIN: trnLeftStep()
    // MAIN: trnRightStep()
    // MAIN: rdrSinglePing()
    // MAIN: trnCenter()
    

    Call LOG_write("FSTART: rdrSingleSweep(doPing, trnDir, resetOnFinish)")
    Call LOG_write("Argument: doPing = " + ToString(doPing))
    Call LOG_write("Argument: trnDir = " + ToString(trnDir))
    Call LOG_write("Argument: resetOnFinish = " + ToString(resetOnFinish))
    
    
    if trnDir == 1
    // Sweep from right to left     
        
        Call LOG_write("Sweep right to left")
    
        // First turn full right
        Call trnRightFull()
        
        // Wait until the servo reaches the destination angle.
        Delay 2*_SERVO_MAXTURNTIME_MS
        
        // Get data from sensor 
        if doPing
            Call LOG_write("and pinging")
            Call rdrSinglePing()
        endif
        
        // Servo idle time between move commands
        Delay _SERVO_MOVE_WAIT_MS
        
        // Starting sweep 
        while true         
            // Servo turn step left
            Call trnLeftStep()
            
            // End sweep if can not turn left
            // (servo angle became out of range)      
            if trnLeftStep__Result == 0
                break
            endif
            
            // Get data from sensor      
            if doPing
                Call rdrSinglePing()
            endif
             
            // Servo idle time between move commands     
            Delay _SERVO_MOVE_WAIT_MS         
        wend
    elseif trnDir == 2
    // Sweep from left to right
             
        Call LOG_write("Sweep left to right")
         
        // First turn full left   
        Call trnLeftFull()
        
        // Wait until the servo reaches the destination angle.
        Delay 2*_SERVO_MAXTURNTIME_MS
        
        // Get data from sensor  
        if doPing
            Call LOG_write("and pinging")
            Call rdrSinglePing()
        endif
        
        // Servo idle time between move commands 
        Delay _SERVO_MOVE_WAIT_MS
       
        // Starting sweep  
        while true    
            // Servo turn step right
            Call trnRightStep()
             
            // End sweep if can not turn right
            // (servo angle became out of range)      
            if trnRightStep__Result == 0
                break
            endif
            
            // Get data from sensor            
            if doPing
                Call rdrSinglePing()
            endif
            
            // Servo idle time between move commands      
            Delay _SERVO_MOVE_WAIT_MS     
        wend
 
     else
     // Wrong sweep dirrection
        Call LOG_write("wrong trnDir")
        Call LOG_write("FRETURN: 0")
        Return 0         
     endif
     
     // Turn servo to central position    
     if resetOnFinish
        Call trnCenter()
        // Wait until the servo reaches the destination angle.
        Delay 2*_SERVO_MAXTURNTIME_MS
     endif
     

     
     Call LOG_write("FRETURN: 1")
     Call LOG_write("FEND: rdrSingleSweep(doPing, trnDir, resetOnFinish)")
Return 1
//============================================================================================== 
Sub calibSingleSweep(doPing, trnDir, resetOnFinish)

    // Last edited: 2025-06-10, 9:00
    //
    // This function performs "virtual" sonar one-time sweep.
    // No data from MCU received, no data to MCU sent.
    // Sensor changes it's heading only on terminal screen.
    // Sensor data is simulated
    //
    // Arguments:
    //  - doPing - Sensor ON/OFF: 0 - no pinging; 1 - ping each step
    //  - trnDir - Sweep direction: 1 - CCW (R to L), 2 - CW (L to R)
    //  - resetOnFinish: 0 - do nothing, 1 - return sensor to center position on finish.
    // Return: 
    //  - 1 if succes, 0 if fail
    //
    // Calls/depends on these functions/global variables
    // SERVO_MAXTURNTIME_MS
    // SERVO_MOVE_WAIT_MS
    // MAIN: LOG_write()
    // MAIN: calibRightFull()
    // MAIN: calibLeftFull()
    // MAIN: calibLeftStep()
    // MAIN: calibRightStep()
    // MAIN: calibSinglePing()
    // MAIN: calibCenter()

    Call LOG_write("FSTART: calibSingleSweep(doPing, trnDir, resetOnFinish)")
    Call LOG_write("doPing = " + ToString(doPing))
    Call LOG_write("trnDir = " + ToString(trnDir))
    Call LOG_write("resetOnFinish = " + ToString(resetOnFinish))
    
    if trnDir == 1
         
        Call LOG_write("Sweep right to left")
    
        Call calibRightFull()
            
        Delay 2*_SERVO_MAXTURNTIME_MS
         
        if doPing
            Call LOG_write("and pinging")
            Call calibSinglePing()
        endif
         
        Delay _SERVO_MOVE_WAIT_MS
         
        while true
         
            Call calibLeftStep()
                  
            if calibLeftStep__Result == 0
                break
            endif
                  
            if doPing
                Call calibSinglePing()
            endif
                  
            Delay _SERVO_MOVE_WAIT_MS
         
        wend
    elseif trnDir == 2
         
        Call LOG_write("Sweep left to right")
            
        Call calibLeftFull()
        Delay 2*_SERVO_MAXTURNTIME_MS
         
        if doPing
            Call LOG_write("and pinging")
            Call calibSinglePing()
        endif
         
        Delay _SERVO_MOVE_WAIT_MS
         
        while true
         
            Call calibRightStep()
                  
            if calibRightStep__Result == 0
                break
            endif
                  
            if doPing
                Call calibSinglePing()
            endif
                  
            Delay _SERVO_MOVE_WAIT_MS
         
        wend
 
    else
        Call LOG_write("wrong trnDir")
        // do nothing 
    endif
         
    if resetOnFinish
        Call calibCenter()    
        Delay 2*_SERVO_MAXTURNTIME_MS
    endif
    
    
    Call LOG_write("FEND: calibSingleSweep(doPing, trnDir, resetOnFinish)")
    
Return
//============================================================================================== 
Sub srvSetTicks(intTicks)

    // Last edited: 2025-06-10, 8:59
    //
    // This function takes number of ticks for PWM pulse width as argument,
    // then sends a command to MCU to set this number of PWM high ticks.
    //
    // Arguments:
    //  - intTicks - number of ticks to set PWM pulse width
    // Return: 
    //  - 1 if succes, 0 if fail
    //
    // Calls/depends on these functions/global variables
    // PWM_HTICKS_MIN
    // PWM_HTICKS_MAX
    // COMP_ARG_AKN
    // MAIN: LOG_write()
    // MAIN: srvSetTicks()
    // "UART_COMP_01.BAS": COMP_tbInt2str()
    // "UART_COMP_01.BAS": COMP_setValue()

    Call LOG_write("FSTART: srvSetTicks(intTicks)")
    Call LOG_write("Argument: intTicks = " + intTicks)

    // check angle against servo allowed rotation range
    if intTicks>=_PWM_HTICKS_MIN AND intTicks <=_PWM_HTICKS_MAX
            
        // encode ticks number it two-bit string
        Call COMP_tbInt2str(intTicks)
        tbTicks = COMP_tbInt2str__Result
            
        // Send command to MCU
        Call COMP_setValue(_COMP_LBL_HTICKS, tbTicks)
        strReply = COMP_setValue__Result
            
        if strReply == _COMP_ARG_AKN
            Call LOG_write("FRETURN: 1")
            Call LOG_write("FEND: srvSetTicks(intTicks)")
            Return 1
        else
            Call LOG_write("Command has not been confirmed by receiver")
            Call LOG_write("FRETURN: 0")
            Call LOG_write("FEND: srvSetTicks(intTicks)")
            Return 0
        endif
            
    else
        Call LOG_write("hTicks not in range.")
        Call LOG_write("FRETURN: 0")
        Call LOG_write("FEND: srvSetTicks(intTicks)")
        return 0
    endif
    
    Call LOG_write("FRETURN: 1")     
    Call LOG_write("FEND: srvSetTicks(intTicks)")
Return 1
//============================================================================================== 
Sub rdrSetTicks()

    // Last edited: 2025-06-10, 8:46
    //
    // This function takes number of ticks for PWM pulse width from "set_hTicks" text-edit box,
    // then sends a command to MCU to set this number of PWM high ticks,
    // and updates sensor heading on terminal screen.
    //
    // Arguments: NONE
    // Return: 1 if succes, 0 if fail
    //
    // Calls/depends on these functions/global variables
    // PWM_HTICKS_MIN
    // PWM_TICKS_PER_ANG
    // MAIN: LOG_write()
    // MAIN: srvSetTicks()
    // "GENERAL_01.BAS": GEN_rhoAng2nlhoAng()

    Call LOG_write("FSTART: rdrSetTicks()")
         
    intTicks = ToNumber(GetEdit("set_hTicks"))
    
    Call LOG_write("intTicks = " + intTicks)
    
    if IsNumber(intTicks)
        Call  srvSetTicks(intTicks)
        if srvSetTicks__Result == 1
            ang_rho = (intTicks - _PWM_HTICKS_MIN)*_PWM_TICKS_PER_ANG
            Call GEN_rhoAng2nlhoAng(ang_rho)
            ang_nlho = GEN_rhoAng2nlhoAng__Result
            rHeading ang_nlho
         else
            Call LOG_write("Can not set PWM high ticks")
            Call LOG_write("FRETURN: 0")
            Call LOG_write("FEND: rdrSetTicks()")
            Return 0
         endif
    else
        Call LOG_write("not correct ticks number entered")
        Call LOG_write("FRETURN: 0")
        Call LOG_write("FEND: rdrSetTicks()")
        Return 0
    endif
    
    Call LOG_write("FRETURN: 1")     
    Call LOG_write("FEND: rdrSetTicks()")
Return 1
//============================================================================================== 
Sub srvSetAng(ang_rho)

    // Last edited: 2025-06-10, 8:39
    //
    // This function takes angle (rho) as argument,
    // then sends a command to MCU to turn the servo motor to this angle.
    //
    // Arguments:
    //  - ang_rho - angle, degree in rho systen
    // Return: 
    //  - 1 if succes, 0 if fail
    //
    // Calls/depends on these functions/global variables
    // SERVO_ANG_MIN
    // SERVO_ANG_MAX
    // PWM_HTICKS_MIN
    // PWM_TICKS_PER_ANG
    // MAIN: LOG_write()
    // MAIN: srvSetTicks()
    // "GENERAL_01.BAS": GEN_rhoAng2nlhoAng()

    Call LOG_write("FSTART: srvSetAng(ang_rho)")
    Call LOG_write("Argument: ang_rho = " + ang_rho)

    // check angle against servo allowed rotation range
    if ang_rho>=_SERVO_ANG_MIN AND ang_rho<=_SERVO_ANG_MAX
            
       // Find the PWM pulse width T_high in ticks.
       intTicks = Round(_PWM_HTICKS_MIN + ang_rho*_PWM_TICKS_PER_ANG)
            
       Call srvSetTicks(intTicks)
            
       if srvSetTicks__Result == 1
          // move sensor on the terminal screen
          Return 1
       else
          Call LOG_write("Failed to set servo angle")
          Call LOG_write("FRETURN: 0")
          Call LOG_write("FEND: srvSetAng(ang_rho)")
          Return 0
      endif
            
    else
       Call LOG_write("ang_rho not in range.")
       Call LOG_write("FRETURN: 0")
       Call LOG_write("FEND: srvSetAng(ang_rho)")
       return 0
    endif
     
    Call LOG_write("FRETURN: 1")    
    Call LOG_write("FEND: srvSetAng(ang_rho)")
Return 1
//============================================================================================== 
Sub rdrSetAng()

    // Last edited: 2025-06-10, 8:31
    //
    // This function takes angle (rho) from "set_ang_rho" text-edit box,
    // then sends a command to MCU to turn the servo motor to this angle,
    // and updates sensor heading on terminal screen.
    //
    // Arguments: NONE
    // Return: 1 if succes, 0 if fail
    //
    // Calls/depends on these functions/global variables
    // MAIN: LOG_write()
    // MAIN: srvSetAng()
    // "GENERAL_01.BAS": GEN_rhoAng2nlhoAng()

    Call LOG_write("FSTART: rdrSetAng()")
         
    ang_rho = ToNumber(GetEdit("set_ang_rho"))
    
    Call LOG_write("ang_rho = " + ang_rho)
    
    if IsNumber(ang_rho)
       Call srvSetAng(ang_rho)
       if srvSetAng__Result == 1
          Call GEN_rhoAng2nlhoAng(ang_rho)
          ang_nlho = GEN_rhoAng2nlhoAng__Result
          rHeading ang_nlho
       else
          Call LOG_write("Can not set servo angle")
          Call LOG_write("FRETURN: 0")
          Call LOG_write("FEND: rdrSetTicks()")
          Return 0
       endif
    else
       Call LOG_write("not correct angle.")
       Call LOG_write("FRETURN: 0")
       Call LOG_write("FEND: rdrSetAng()")
       Return 0
    endif
    
    Call LOG_write("FRETURN: 1")     
    Call LOG_write("FEND: rdrSetAng()")
Return 1
//==============================================================================================
//==============================================================================================
Sub abortHandler()

    // Last update: 2025-06-10, 13:19
    //
    // Handler for program closing events
    // 
    // Calls/depends on these functions/global variables
    // LOG_FH
    // MAIN: LOG_write()

    Call LOG_write("FSTART: abortHandler()")
    
    ClearScr
    xyText 200,300,"CLOSING.... (it can take some time)"
    
    // Save sonar data to a file
    if _SDB_ADG_SAVEONEXIT
        Call SDB_saveADG(_SDB_ADG_FNAME_ONEX)
        Call LOG_write("Sonar data saved to file " + _SDB_ADG_FNAME_ONEX)
    endif

    SetCommPort 0      // Close serial connection     
    Call LOG_write("COM port connection closed")
    Call LOG_write("Closing log file closed")
    Call LOG_write("Program termination")
    
    
    FileClose(_LOG_FH) // Close LOG file
        
    Terminate          // Terminate program
         
    OnAbort abortHandler

Return
//==============================================================================================
Sub kHandler()   
    
    // Last update: 2025-06-10, 13:15
    //
    // Handler for keyboard pressed events
    // 
    // Calls/depends on these functions/global variables
    // MAIN: LOG_write()
    // MAIN: trnLeftStep()
    // MAIN: trnRightStep()
    // MAIN: rdrSinglePing()
    
    Call LOG_write("Keyboard key has been pressed") 
    Call LOG_write("FSTART: kHandler()")
     
    n = LastKey()
    
    Call LOG_write("Last key code = " + ToString(n))
    
    // proceed only if connection established
    if _UART_FLAG_CONNECTED
        if n == kc_LArrow then Call trnLeftStep()
        if n == kc_RArrow then Call trnRightStep()
        if n == kc_Space then Call rdrSinglePing()
    endif
   
    Call LOG_write("FEND: kHandler()")
    
    OnKey kHandler
    
Return
//==============================================================================================
Sub drawADG(includeRawData)

    Call LOG_write("FSTART: drawADG(includeRawData)")
    Call LOG_write("Argument: includeRawData = " + ToString(includeRawData))
    
    // SDB_ADG
    // all angles in rho
    // all dist in mm

    m = MaxDim(SDB_ADG,1)
    n = MaxDim(SDB_ADG,2)
    
    Call LOG_write("m = " + ToString(m) + ", n=" + ToString(n))
    
    Call SNR_initProgSlider(0,m-1,0) 
    
    for i = 0 to m-1
    
    
        // check how much poits to draw
        // Copy row of ADG grid with row index = i intoto ADGRow array
        Call SDB_getADGRowSum(i)
        rowSum = SDB_getADGRowSum__Result
        
        if rowSum == 0
            // Skip if there is nothing to draw
            continue
        endif
        
        // qty of points already drawn
        drawn = 0 
        
    
        // Retrieve current angle 
        currAng = SDB_ASPACE[0,i]
        Call GEN_rhoAng2nlhoAng(currAng)
        currAng_nlho = GEN_rhoAng2nlhoAng__Result
        
        Call LOG_write("i = " + ToString(i) + ", ang_rho=" + ToString(currAng)+ ", ang_nlho=" + ToString(currAng_nlho))
    
        for j = 0 to n-1
        
           // Retrieve current distance
            currDist = SDB_DSPACE[0,j]
            
           // Get current confidence
            currConf = SDB_ADG[i,j]
            
            Call LOG_write("j = " + ToString(j) + ", dist=" + ToString(currDist)))
        
            if includeRawData 
                if currConf == 1                
                    Call SNR_putCircle_nlho_mm(currDist,currAng_nlho,_SNR_ACC_MM,0,DarkGray)                
                elseif currConf == 2                
                    Call SNR_putCircle_nlho_mm(currDist,currAng_nlho,_SNR_ACC_MM,1,DarkGray)                    
                endif
            endif
            
            if currConf == 3
                // Sub putCircle_nlho_mm(dist_mm,ang_nlho,r_mm,fillCircle,crcCol) 
                Call SNR_putCircle_nlho_mm(currDist,currAng_nlho,_SNR_ACC_MM,1,Blue)                        
            elseif currConf > 3
                // Sub putCircle_nlho_mm(dist_mm,ang_nlho,r_mm,fillCircle,crcCol) 
                Call SNR_putCircle_nlho_mm(currDist,currAng_nlho,_SNR_ACC_MM,1,Red)
            endif
            
            drawn = drawn + currConf
            
            // if all has beed drawn, stop checking this row
            if drawn >= rowSum
                break
            endif
            
        next
        
        Call SNR_setProgSlider(i,0,m-1)
        
    next
    
    Call SNR_hideProgSlider()
    
    Call LOG_write("FEND: drawADG(includeRawData)")

Return
//==============================================================================================
Sub drawSDT(includeRawData)

    Call LOG_write("FSTART: drawSDT(includeRawData)")
    Call LOG_write("Argument: includeRawData = " + ToString(includeRawData))
    
    // SDB_SDT
    // all angles in rho
    // all dist in mm

    m = MaxDim(SDB_SDT,1)
    
    Call SNR_initProgSlider(0,m-1,0) 
    
    for i = 0 to m-1

        dist = SDB_SDT[i,1]
        
        if dist >= _SNR_RANGE_MIN_MM
            
            // Retrieve current angle 
            currAng = SDB_ASPACE[0,i]
            Call GEN_rhoAng2nlhoAng(currAng)
            currAng_nlho = GEN_rhoAng2nlhoAng__Result
                
            if includeRawData 
                if SDB_SDT[i,2] == 1                
                    Call SNR_putCircle_nlho_mm(dist,currAng_nlho,_SNR_ACC_MM,0,Red)                                 
                endif
                if SDB_SDT[i,2] == 2                
                    Call SNR_putCircle_nlho_mm(dist,currAng_nlho,_SNR_ACC_MM,1,Green)                               
                endif
            endif
            
            if SDB_SDT[i,2] == 2                 
                //Call SNR_putCircle_nlho_mm(dist,currAng_nlho,_SNR_ACC_MM,1,Green)
            elseif SDB_SDT[i,2] == 3
                // Sub putCircle_nlho_mm(dist_mm,ang_nlho,r_mm,fillCircle,crcCol) 
                Call SNR_putCircle_nlho_mm(dist,currAng_nlho,_SNR_ACC_MM,1,Blue)                        
            elseif SDB_SDT[i,2] > 3
                // Sub putCircle_nlho_mm(dist_mm,ang_nlho,r_mm,fillCircle,crcCol) 
                Call SNR_putCircle_nlho_mm(dist,currAng_nlho,_SNR_ACC_MM,1,Red)
            else
            endif
        else
        endif
        
        Call SNR_setProgSlider(i,0,m-1)
    next
           
    Call SNR_hideProgSlider()
    
    Call LOG_write("FEND: drawSDT(includeRawData)")

Return
//==============================================================================================
SUb cbHandler()

   n = lastcheckbox()
   
   if n == "Draw All"
   
    if GetCheckBox(n)
        _SNR_DRAW_ALL = TRUE
    else
        _SNR_DRAW_ALL = FALSE
    endif
   
   endif
   
   
   oncheckbox cbHandler


Return
//==============================================================================================
Sub bHandler()

    // Last update: 2025-06-10, 13:09
    //
    // Handler for GUI button pressed events
    // 
    // Calls/depends on these functions/global variables
    // UART_BAUD_RATE
    // UART_FLAG_CONNECTED
    // "LOGGING_01.BAS": LOG_write()
    // MAIN: connectToUART()
    // MAIN: trnCenter()
    // MAIN: trnLeftStep()
    // MAIN: trnLeftFull()
    // MAIN: trnRightStep()
    // MAIN: trnRightFull()
    // MAIN: rdrUpdActAng()
    // MAIN: rdrSinglePing()
    // MAIN: rdrSingleSweep()
    // MAIN: rdrSetAng()
    // MAIN: rdrSetTicks()
    // MAIN: calibCenter()
    // MAIN: calibLeftStep()
    // MAIN: calibLeftFull()
    // MAIN: calibRightStep()
    // MAIN: calibRightFull()
    // MAIN: refreshRadar()
    // MAIN: SCR_putObj()
    // MAIN: drawADG()
    // MAIN: drawSDT()
    // "SNR_01.BAS": SNR_putCircle_nlho_mm()
    // "SNR_01.BAS": SNR_putLine_nlho_mm()
    // "SDB_01.BAS": SDB_saveADG()
    // "SDB_01.BAS": SDB_loadADG()
    // "SDB_01.BAS": SDB_updSDTfromADG()
    // "SDB_01.BAS": SDB_saveSDT()
    // "SDB_01.BAS": SDB_loadSDT()
    // "SDB_01.BAS": SDB_analyseSDT6()

    
    
    Call LOG_write("Button has been pressed")
    Call LOG_write("FSTART: bHandler()")

    lb = LastButton()   //must be done at least once before returning
    
    Call LOG_write("Last button code = " + ToString(lb))
    
    // Connect to com port selected in drop box
    if lb ==  "Connect to UART"
        comPortNo = GetListBoxText("COMList")
        Call connectToUART(ToNumber(comPortNo),_UART_BAUD_RATE)
    endif
    
    // proceed only if connection established
    if _UART_FLAG_CONNECTED
        
        // Servo turn to center button
        if lb == "Center"
            Call trnCenter()
        endif
            
        // Servo turn one step left
        if lb == "<--"
            Call trnLeftStep()
        endif
            
        // Servo turn max left
        if lb == "<=="
            Call trnLeftFull()
        endif
            
        // servo one step turn right
        if lb == "-->"
            Call trnRightStep()
        endif
            
        // Servo turn max right
        if lb == "==>"
            Call trnRightFull()
        endif
            
        // Get actual pos of servo and update screen robot heading
        if lb == "Actual"
            Call rdrUpdActAng()
        endif
            
        // Sonar one time ping
        if lb == "PING"
            Call rdrSinglePing()
        endif
         
        // Sonar sweep 
        if lb == "SWEEP"
            Call rdrSingleSweep(1,2,0)  // Sweep right to left, do not retur to center
            Call rdrSingleSweep(1,1,1)  // Sweep left yo right, retur to center 
            Call SDB_saveADG(_SDB_ADG_FNAME) // Save data to file
            Call LOG_write("Sonar data has been saved to " + _SDB_ADG_FNAME) 
        endif
              
        // move servo to angle specified in corresponding text edit box
        if lb == "Set ang."
            Call rdrSetAng()
        endif
         
        // Set PWM pulse width in ticks specified in corresponding text edit box
        if lb == "Set ticks"
            Call rdrSetTicks()
        endif
    
    // end if "connected to UART"        
    endif
         
    // Other buttons
         
    // Calibrate: screen robot to center pos.
    if lb == "~N~"
        Call calibCenter()
    endif
    
    // Calibrate: screen robot one step turn left
    if lb == "<~~"
        Call calibLeftStep()
    endif
         
    // Calibrate: max left 
    if lb == "<<~"
        Call calibLeftFull()
    endif
    
    // Calibrate: screen robot one step turn right
    if lb == "~~>"
        Call calibRightStep()
    endif

    // Calibrate: max right 
    if lb == "~>>"
        Call calibRightFull()
    endif
    
    // Clear/refresh screen     
    if lb == "Clear screen"
        Call refreshRadar()
    endif
         
    // Put a circle on the screen     
    if lb == "Put circle"
        pvX_mm = ToNumber(GetEdit("pvX_mm"))
        pvY_mm = ToNumber(GetEdit("pvY_mm"))
        r_mm = ToNumber(GetEdit("circleRad_mm")) 
        Call SNR_putCircle2(pvX_mm,pvY_mm,r_mm,1,Brown)
    endif
    
    // Put a line on the screen     
    if lb == "Put line"
        pvX1_mm = ToNumber(GetEdit("pvX1_mm"))
        pvY1_mm = ToNumber(GetEdit("pvY1_mm"))
        pvX2_mm = ToNumber(GetEdit("pvX2_mm"))
        pvY2_mm = ToNumber(GetEdit("pvY2_mm"))
        lineWidth_mm = ToNumber(GetEdit("lineWidth_mm"))
        Call SNR_putLine2(pvX1_mm,pvY1_mm,pvX2_mm,pvY2_mm,lineWidth_mm,Brown)
    endif
    
    // Put predefined objects on the screen
    if lb == "Put predef."
    
        Call SCR_putObj()
    
    endif
        
    // Draw ADG     
    if lb == "Draw ADG"
        Call drawADG(_SNR_DRAW_ALL)        
    endif
    
    // Load ADG    
    if lb == "Load ADG"
        fName = FilePrompt(5)
        Call LOG_write("Loading data from " + fName) 
        Call SDB_loadADG(fName)
        Call drawADG(_SNR_DRAW_ALL)
    endif
    
    // Save ADG    
    if lb == "Save ADG"
        fName = FileSave(5)
        Call SDB_saveADG(fName)
        WriteBMP fName+"_IMG" 
        Call LOG_write("Sonar data has been saved to " + fName)       
    endif
    
    // Update SDT woth ADG data   
    if lb == "ADG->SDT"
        Call SDB_updSDTfromADG()
        Call drawSDT(_SNR_DRAW_ALL) 
        Call SDB_saveSDT(_SDB_SDT_FNAME)
        WriteBMP _SDB_SDT_FNAME+"_IMG" 
    endif
    
    // Save averaged data data   
    if lb == "Save SDT"
        fName = FileSave(5)
        Call SDB_saveSDT(fName)
        WriteBMP fName+"_IMG" 
        Call LOG_write("Averaged data has been saved to " + fName)
    endif
    
    // Load AV   
    if lb == "Load SDT"
        fName = FilePrompt(5)
        Call LOG_write("Loading averaged data from " + fName) 
        Call SDB_loadSDT(fName)
        Call drawSDT(_SNR_DRAW_ALL) 
    endif
    
    // Draw raw data     
    if lb == "Draw SDT"
        Call drawSDT(_SNR_DRAW_ALL)        
    endif
    
    // Save screen bmp   
    if lb == "Save screen"
        fName = FileSave(1)
        WriteBMP fName 
        Call LOG_write("Screen has been saved to " + fName)      
    endif
    
    // Analyse avetaged data
    if lb = "AN SDT"
        //Sub analyseAveragedData(sweepDir, minAng, maxAng, minDist, maxDist, devAng, devDist, shiftRT, devDistCoef)
        //Call SDB_analyseSDT("L2R", _SERVO_ANG_MIN, _SERVO_ANG_MAX, ROUND(_SNR_RANGE_MIN_MM), ROUND(_SNR_RANGE_MAX_MM), _SNR_DEV_ANG, _SNR_ACC_MM, _SNR_RTSHIFT_MM, _SNR_L2RDEVDST_COEF)
        //Call SDB_analyseSDT("R2L", _SERVO_ANG_MIN, _SERVO_ANG_MAX, ROUND(_SNR_RANGE_MIN_MM), ROUND(_SNR_RANGE_MAX_MM), _SNR_DEV_ANG, _SNR_ACC_MM, _SNR_RTSHIFT_MM, _SNR_R2LDEVDST_COEF)
        //Call SDB_analyseSDT6(minAng, maxAng, minDist, maxDist, devAng, devDist, shiftX, shiftY, distCoefMin,distCoefMax)
        Call SDB_analyseSDT6(_SERVO_ANG_MIN, _SERVO_ANG_MAX, ROUND(_SNR_RANGE_MIN_MM), ROUND(_SNR_RANGE_MAX_MM), _SNR_DEV_ANG, _SNR_ACC_MM, _SNR_RTXSHIFT_MM, _SNR_RTYSHIFT_MM, _SNR_DEVDST_RCOEFMIN, _SNR_DEVDST_RCOEFMAX, _SNR_DEVDST_LCOEFMIN, _SNR_DEVDST_LCOEFMAX)
        Call drawSDT(_SNR_DRAW_ALL) 
        Call SDB_saveSDT(_SDB_SDT_ANALYSED_FNAME)
        WriteBMP _SDB_SDT_ANALYSED_FNAME+"_IMG" 
    endif
    

    // This button is used to start search of optimal tuning parameters
    // for SDT sonar data analysis
    // Brute force method - just check all possible parameters combinations
    // and save pictures with result.
    // Button is hiden y default.   
    if lb == "Auto Test"
        Call autoTest()    
    endif
                
    Call LOG_write("FEND: bHandler()")
    
    onbutton bHandler

Return
//==============================================================================================
Sub autoTest()

// This function to be used in order to find optimal tuning parameters
// for SDT sonar data analysis
// Brute force method - just check all possible parameters combinations
// and save pictures with result.
// Button is hiden by default.

// List of deviation angles
Dim LIST_dA[2]
LIST_dA[0] = 8
LIST_dA[1] = 15

Dim LIST_dir[2]
LIST_dir[0] = -1    // right
LIST_dir[1] = 1     // left

// List of coefs for right side deviation angle, min distance
Dim LIST_radMin[5]
LIST_radMin[0] = -2
LIST_radMin[1] = -1
LIST_radMin[2] = 0
LIST_radMin[3] = 1
LIST_radMin[4] = 2


// List of coefs for right side deviation angle, max distance
Dim LIST_radMax[5]
LIST_radMax[0] = -2
LIST_radMax[1] = -1
LIST_radMax[2] = 0
LIST_radMax[3] = 1
LIST_radMax[4] = 2

// List of coefs for left side deviation angle, min distance
Dim LIST_ladMin[5]
LIST_ladMin[0] = -2
LIST_ladMin[1] = -1
LIST_ladMin[2] = 0
LIST_ladMin[3] = 1
LIST_ladMin[4] = 2


// List of coefs for left side deviation angle, max distance
Dim LIST_ladMax[5]
LIST_ladMax[0] = -2
LIST_ladMax[1] = -1
LIST_ladMax[2] = 0
LIST_ladMax[3] = 1
LIST_ladMax[4] = 2


angMin = _SERVO_ANG_MIN
angMax = _SERVO_ANG_MAX
distMin = ROUND(_SNR_RANGE_MIN_MM)
distMax = ROUND(_SNR_RANGE_MAX_MM)
devDist = _SNR_ACC_MM
shiftX = _SNR_RTXSHIFT_MM
shiftY = _SNR_RTYSHIFT_MM

// Check all options and save pictures

// for each measuring angle spread
for i_dA = 0 to MaxDim(LIST_dA) - 1

    // for each right edge min dist coef
    for i_radMin = 0 to MaxDim(LIST_radMin) - 1
    
        // for each right edge max dist coef
        for i_radMax = 0 to MaxDim(LIST_radMax) - 1
            
            // for each left edge min dist coef
            for i_ladMin = 0 to MaxDim(LIST_ladMin) - 1
                
                // for each left edge min dist coef
                for i_ladMax = 0 to MaxDim(LIST_ladMax) - 1
            
                    
                    Call refreshRadar()                 // Clear screen
                    Call SCR_putObj()                   // Draw predefined obstacles
                    Call SDB_loadSDT(_SDB_SDT_FNAME)    // Load SDT from file
                    devAng = LIST_dA[i_dA]
                    devAngR = -devAng
                    devAngL = devAng
                    devCoefMinR = LIST_radMin[i_radMin]
                    devCoefMaxR = LIST_radMax[i_radMax]
                    devCoefMinL = LIST_ladMin[i_ladMin]
                    devCoefMaxL = LIST_ladMax[i_ladMax]
                    Call SDB_analyseSDT7(angMin, angMax, distMin, distMax, devAngR, devDist, -0*shiftX, -shiftY, devCoefMinR, devCoefMaxR)
                    Call SDB_analyseSDT7(angMin, angMax, distMin, distMax, devAngL, devDist, -0*shiftX, -shiftY, devCoefMinL, devCoefMaxL)
                    Call drawSDT(_SNR_DRAW_ALL)
                    
                    imgFname = "dA" + ToString(devAng) + "_rMn" + ToString(devCoefMinR) + "_rMx" + ToString(devCoefMaxR) + "_lMn" + ToString(devCoefMinL)+ "_lMx" + ToString(devCoefMaxL) + ".bmp" 
                    
                    WriteBMP imgFname
        
                next
            next
        next        
    next
next



Return
//==============================================================================================
errHandler:

    // Updated on 2026-06-10, 10:33
    // 
    // Handler for OnError event
    //
    // Arguments: NONE
    //
    // Return: NONE
    //
    // Calls/depends on these functions/global variables
    // UART_FLAG_CONNECTED
    // MAIN: LOG_write()
    
    GetError vn_ErrNo,vs_ErrMessage,vn_LineNo,vn_CharNo
    
    Call LOG_write("Error: " + vn_ErrNo + ", " + vs_ErrMessage + ", " +  vn_LineNo + ", " + vn_CharNo)
           
    // 93 - SERIAL CONNECTION ERROR
    if(vn_ErrNo == 93)
         _UART_FLAG_CONNECTED = 0
         ErrMsg("No serial connection","Error",MB_ERROR)    
    else
        StringBox("Error: " + vn_ErrNo + ", " + vs_ErrMessage + ", " +  vn_LineNo + ", " + vn_CharNo)
    endif
           
    // break any loop
    break

    onerror errHandler 
return


