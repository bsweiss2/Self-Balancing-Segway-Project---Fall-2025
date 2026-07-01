# Self-Balancing Segway Project – Fall 2025

## Overview

This project was completed as part of Digital Design and Synthesis at the University of Wisconsin–Madison. The goal was to design and implement an FPGA-based self-balancing Segway system using SystemVerilog, sensor feedback, and control logic.

The project focused on building hardware-level control modules that could read motion sensor data, process balance information, and generate motor control outputs to improve system stability.

## Project Description

The Segway system used real-time sensor feedback to determine the tilt and movement of the platform. A PID-based control system was implemented to calculate corrective motor behavior and help maintain balance.

The design was developed using a modular RTL approach, allowing individual hardware components to be designed, simulated, tested, and integrated into the final FPGA-based system.

## Technologies Used

- SystemVerilog
- FPGA development
- ModelSim
- SPI communication
- PID control
- RTL design
- Digital logic design
- Hardware simulation and debugging

## Key Contributions

- Engineered an FPGA-based self-balancing Segway system using SystemVerilog RTL.
- Integrated SPI communication to receive real-time sensor feedback from motion sensors.
- Implemented PID control logic to improve balance response and system stability.
- Designed and tested hardware modules in ModelSim before FPGA synthesis.
- Debugged RTL modules and refined control logic to improve hardware-level reliability.
- Worked in a team-based engineering environment to integrate digital design, control systems, and hardware testing.

## System Design

The system was organized into several major hardware modules:

- Sensor communication logic
- SPI interface
- PID controller
- Motor control logic
- Balance and steering control logic
- Top-level FPGA integration

Each module was developed and verified separately before being connected into the full system. This modular structure made it easier to test, debug, and improve individual parts of the design.

## Testing and Verification

ModelSim was used to simulate and verify the behavior of the hardware modules before implementation on the FPGA board. Testing focused on checking signal behavior, module timing, control logic, and communication between system components.

After simulation, the design was synthesized and tested on FPGA hardware to evaluate system performance and stability.

## Skills Demonstrated

This project demonstrates experience with:

- FPGA-based hardware development
- SystemVerilog and RTL design
- PID control implementation
- SPI communication
- Sensor-based feedback systems
- Hardware simulation and verification
- Digital system debugging
- Team-based engineering design

## Future Improvements

Potential improvements include:

- Further PID tuning for smoother balance response
- Additional sensor filtering for more stable feedback
- Improved motor control accuracy
- More extensive hardware testing under different operating conditions
- Expanded documentation of system modules and signal flow

## Author

Brooke Weiss  
Computer Engineering  
University of Wisconsin–Madison
