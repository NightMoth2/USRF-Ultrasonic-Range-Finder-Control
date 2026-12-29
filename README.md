# Ultrasonic Range Finder Sweeper

The original project discussion is available on [EEVblog](https://www.eevblog.com/forum/projects/improving-obstacle-recognition-level-for-hc-sr04-sonar-sweeper).

## Problem

The HC-SR04 detects obstacles within a sector of approximately 15–30 degrees along its orientation. As a result, an obstacle detected during a sweep can appear much wider than it is in reality.

An obstacle can be detected too early as the edge of the sensor's detection sector first touches it, or too late after the sensor has already passed it but the obstacle remains within the detection sector.

### Real setup

![Setup](Images/20250626-RealSetup2.jpg)

### Original ultrasonic sensor data

![Raw data](Images/03-20250626_TEST_AVERAGED.bmp)

## Solution method

Assume that the sonar data is stored in a table, called the **Sonar Data Table (SDT)**. This table contains angle-distance records and detection confidence levels.

It has `m` rows, with each row corresponding to one discrete sensor orientation angle, and three columns:

- Column 0, **Angle, deg**: the sensor orientation angle.
- Column 1, **Dist, mm**: the detected obstacle distance at that angle.
- Column 2, **Confidence**: the detection confidence level at that angle (`0` means no detection).

For each angle-distance pair, the program checks whether a matching detection, within a configurable distance tolerance, occurs near the edges of the sensor's detection sector. When a possible early or late detection is found, the confidence level of the corresponding obstacle detection is increased.

### Analyzed ultrasonic sensor data

Red circles indicate noise, green indicates confidence level 1, and blue indicates confidence level 2.

![Analyzed data](Images/04-20250626_TEST_ANALYSED.bmp)

## Project description

USRF-Ultrasonic-Range-Finder-Control is an experimental ultrasonic obstacle-scanning system. An HC-SR04 ultrasonic ranging module is mounted on an SG90 servo motor and controlled by a PIC16F73 microcontroller. The servo sweeps the sensor across a 180-degree range while the microcontroller measures distances and communicates with a PC through a CP2102 USB-to-UART adapter.

The PC application is written in RobotBasic. It provides a radar-style graphical view, serial-port controls, servo controls, and tools for storing, loading, averaging, analysing, and drawing the collected sonar measurements.

### Repository layout

- `PIC16F73/`: PIC firmware source, headers, and a prebuilt `Sonar_Control_01.hex` file.
- `RobotBasic/`: RobotBasic user interface and sonar-processing modules.
- `ServoMotorTest/`: a small RobotBasic servo idle-time test.
- `Hardware/`: KiCad schematics, breadboard layout, schematics, and PDF exports.
- `Images/`: setup photographs and sample raw, averaged, analysed, and clear radar images.
- `LICENSE`: GNU General Public License, version 3.

### System components

- Microcontroller: PIC16F73.
- Ultrasonic sensor: HC-SR04.
- Servo motor: SG90, 9 g.
- Serial adapter: CP2102 USB-to-TTL/UART module.
- Servo isolation: 74HC04 inverter and 6N136 optocoupler.
- PC application: RobotBasic.

The PIC uses a 4.096 MHz crystal, operates at 9600 baud, and communicates using bracket-delimited text packets. The HC-SR04 trigger is connected to RB0 and the echo input to RB1. The servo PWM output is connected to RC2.

### Firmware behavior

The firmware initialises the UART, HC-SR04 interface, and servo PWM, then waits for commands in a main loop. UART reception is handled by an interrupt. Supported operations include:

- Set the servo to center, step left, step right, full left, or full right.
- Set or read the servo PWM high-time in Timer1 ticks.
- Request one distance measurement in millimeters.
- Return an acknowledgment or an error message.

The communication packet format is `[LABEL=ARGUMENT]` or `[LABEL?ARGUMENT]`. For example, `[T=r ]` moves the servo one step right, `[D?  ]` requests a distance, and `[M=OK]` is an acknowledgment.

## User manual

### 1. Prepare the hardware

1. Use the files in `Hardware/` as the reference for wiring and construction.
2. Build or obtain isolated servo power circuitry. Do not power the SG90 directly from the PIC supply or connect the servo signal directly to the PIC.
3. Confirm that the servo receives the same PWM reference and voltage level shown in the schematics.
4. Connect the HC-SR04 trigger and echo pins to RB0 and RB1 respectively.
5. Connect the servo PWM connection to RC2.
6. Connect the PIC UART to the CP2102 module and connect the CP2102 to the PC.
7. Connect the PIC to a 4.096 MHz oscillator and provide the PIC, sensor, and servo with suitable power supplies.

The project documentation explicitly cautions that servo motor noise and current peaks can reset the MCU. The optocoupler and inverter isolation circuitry should be included.

### 2. Prepare the firmware

Use MPLAB X and an XC8-compatible build environment to rebuild the source in `PIC16F73/`. Before compiling, verify these settings:

- FOSC is configured for a high-speed crystal oscillator.
- The watchdog timer is disabled.
- `_XTAL_FREQ` is `4096000`.
- UART baud rate is `9600`.
- Servo high-time limits and PWM period match the selected servo.
- HC-SR04 pins and timing constants match the wiring.

A prebuilt firmware image is provided as `PIC16F73/Sonar_Control_01.hex`. Program it to the PIC16F73 using an MPLAB-compatible programmer if rebuilding is not required.

### 3. Start the RobotBasic application

1. Install and open RobotBasic.
2. Open `RobotBasic/Sonar_Control_01.BAS`.
3. Allow the program to load its included modules.
4. Select the CP2102's COM port from the **COMList** dropdown.
5. Click **Connect to UART**.
6. The button changes to **Disconnect** when the connection is established.

The default baud rate is 9600 with 8 data bits, no parity, and 1 stop bit.

### 4. Control the servo

- **Center**: move the servo to 90 degrees.
- **<==** and **==>**: move to full left or full right.
- **<--** and **-->**: move one step in the corresponding direction.
- **Set ang.**: move to the angle entered in the angle field.
- **Set ticks**: set the PWM high-time directly using Timer1 ticks.
- **Actual**: query the servo position and update the radar display.

The servo's normal operating range is 0–180 degrees. PWM high-time values outside the firmware limits are ignored.

### 5. Collect measurements

Click **PING** to request one distance measurement. The radar screen shows the current measurement at the corresponding angle. Repeated measurements at the same angle and distance increase the local confidence value.

Click **SWEEP** to perform two sweeps: one from right to left and one from left to right. At the end of the second sweep, the servo returns to center. The complete sweep data is automatically stored as `SDB_ADG.txt`.

During collection, a sweep measurement beyond 20–500 mm is not added to the radar range.

### 6. View and manage data

- **Clear screen**: clear the displayed screen and redraw the radar background.
- **Save screen**: save the current radar view as a BMP image.
- **Put circle** and **Put line**: draw reference obstacles by entering coordinates and dimensions.
- **Put predef.**: draw the predefined obstacle layout.
- **Draw ADG**: display the raw angle-distance grid.
- **Save ADG** / **Load ADG**: save or load raw sweep data.
- **ADG->SDT**: summarise the raw grid into the Sonar Data Table.
- **Draw SDT**: draw the summarised or loaded table.
- **AN SDT**: analyse the data and increase confidence for likely early and late detections.
- **Save SDT** / **Load SDT**: save or load the summarised or analysed table.

The data file format is semicolon-separated text. The application normally uses these filenames:

- `SDB_ADG.txt`: raw angle-distance grid.
- `SDB_ADG_ONEX.txt`: raw grid saved on program exit.
- `SDB_SDT.txt`: summarised sonar data.
- `SDB_SDT_ANALYSED.txt`: analysed sonar data.

RobotBasic may create additional BMP images beside saved text data. Log output is written to a log file while logging is enabled.

### 7. Interpret the radar display

The screen is calibrated around a fixed sensor position. Dark-gray circles represent lower-confidence measurements, blue circles represent higher-confidence detections, and red or brown graphics may represent manual test objects or noise, depending on the selected operation. Use **Draw All** to include all data or clear it to show only higher-confidence results.

### 8. Run the servo motor test

`ServoMotorTest/RobotBasic/TestServoIdleTime.BAS` helps measure the minimum delay needed between servo commands. Open it in RobotBasic and follow the comments in `ServoMotorTest/RobotBasic/readme.txt`.


