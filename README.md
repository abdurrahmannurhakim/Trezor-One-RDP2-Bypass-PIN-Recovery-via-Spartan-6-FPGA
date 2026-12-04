<div align="center">

# STM32F205 FPGA Voltage Glitcher (RDP1 & RDP2 Fault Injection)

**Hardware Fault Injection Platform on Papilio Pro (Xilinx Spartan-6 LX9) Targeting STM32F205 (LQFP64 / Trezor One Architecture)**

[![Technique](https://img.shields.io/badge/Technique-Voltage%20Glitch%20Fault%20Injection-critical.svg)](#two-stage-rdp2--rdp1-bypass-workflow)
[![Clock](https://img.shields.io/badge/Clock-128%20MHz%20(7.8125%20ns)-blueviolet.svg)](#fpga-gateware-architecture-mainv)
[![FPGA](https://img.shields.io/badge/FPGA-Papilio%20Pro%20(Spartan--6%20LX9)-red.svg)](#fpga-gateware-architecture-mainv)
[![Target](https://img.shields.io/badge/Target-STM32F205%20(LQFP64)-blue.svg)](#system-architecture--wiring-schematic)
[![YouTube Demo](https://img.shields.io/badge/YouTube-Demo-FF0000?logo=youtube&logoColor=white)](https://youtu.be/nCOxKqDhmdc)

[Overview](#overview) • [Video Demo](#video-demonstration) • [Bypass Workflow](#two-stage-rdp2--rdp1-bypass-workflow) • [FPGA Gateware](#fpga-gateware-architecture-mainv) • [Schematic](#system-architecture--wiring-schematic) • [Carrier PCB](#custom-carrier-pcb-bitcoin-trezor-shield) • [Oscilloscope](#oscilloscope-signal-analysis-rigol)

</div>

---

## Overview

A hardware platform for voltage glitch fault injection, built around the **Papilio Pro (Xilinx Spartan-6 LX9 FPGA)** and an **STM32F205** target in an **LQFP64** package. The project studies readout protection on hardware based on the **Trezor One** architecture.

The project describes an FPGA design for target power control, pulse generation, and SWD and UART communication. Its stated clock frequency is **128 MHz**, corresponding to a nominal clock period of **7.8125 ns**. The duration of a voltage transient at the target is a separate quantity measured on the oscilloscope.

<details>
<summary><strong>Table of Contents (Click to Expand)</strong></summary>

- [Overview](#overview)
- [Video Demonstration](#video-demonstration)
- [Two-Stage RDP2 & RDP1 Bypass Workflow](#two-stage-rdp2--rdp1-bypass-workflow)
- [FPGA Gateware Architecture (`main.v`)](#fpga-gateware-architecture-mainv)
- [System Architecture & Wiring Schematic](#system-architecture--wiring-schematic)
- [Pinout Mapping](#pinout-mapping)
- [Operating Modes & Jumper Configuration (`BOOT0`)](#operating-modes--jumper-configuration-boot0)
- [Custom Carrier PCB (`BITCOIN TREZOR` Shield)](#custom-carrier-pcb-bitcoin-trezor-shield)
- [Oscilloscope Signal Analysis (RIGOL)](#oscilloscope-signal-analysis-rigol)
- [Oscilloscope Test Points](#oscilloscope-test-points)
- [Disclaimer](#disclaimer)

</details>

---

## Video Demonstration

The project video presents the hardware setup and the author's reported results for the RDP2 and RDP1 experiments, flash extraction, and offline PIN recovery.

<div align="center">

[![Watch the hardware demonstration on YouTube](https://img.youtube.com/vi/nCOxKqDhmdc/maxresdefault.jpg)](https://youtu.be/nCOxKqDhmdc)

**[Watch the hardware demonstration on YouTube](https://youtu.be/nCOxKqDhmdc)**

</div>

---

## Two-Stage RDP2 & RDP1 Bypass Workflow

1. **Stage 1 — RDP2 behavior.** The first experiment examines whether the target's debug interface responds during a test run. A decoded target response provides evidence of debug communication for that run. A persistent change to the stored protection setting is a separate claim.
2. **Stage 2 — RDP1 and the System Memory bootloader.** The second experiment examines readout behavior through the STM32 System Memory bootloader. ST documents its USART protocol in `AN3155`. A record of the returned data is needed to establish what the target actually disclosed.
3. **Post-processing — Offline analysis and PIN recovery.** The project describes offline processing of captured data using `PBKDF2` and `ChaCha20-Poly1305`. This takes place after data collection. The reported recovery result applies to the device and firmware used in the demonstration.

---

## FPGA Gateware Architecture (`main.v`)

The project identifies `main.v` as the top-level Verilog module for the Papilio Pro. The following table summarizes the functions described for the design.

| Function | Description |
| :--- | :--- |
| **Clock management** | The project describes a nominal `128 MHz` internal clock derived from the board's `32 MHz` oscillator. The clock-generation configuration determines the primitive and multiplication ratio used by a particular build. |
| **Pulse generation** | FPGA logic controls the digital pulse output. The physical waveform at the target also depends on the carrier board, switching components, target load, and measurement setup. |
| **Power control** | A control output operates the carrier board's target power switch. |
| **SWD interface** | The design describes logic for Serial Wire Debug communication. Decoding a transaction identifies the request and any response from the target. |
| **UART interface** | The design describes serial communication with the target. Baud rate, parity, and the division of work between the FPGA and host are properties of the implementation. |

---

## System Architecture & Wiring Schematic

<div align="center">

![Papilio Pro Spartan-6 and STM32F205 carrier board wiring schematic](https://hexchiper.com/images/image.png)

*Papilio Pro Spartan-6 and STM32F205 carrier board wiring schematic*

</div>

### Key Hardware Components

1. **Papilio Pro (Xilinx Spartan-6 LX9 FPGA).** Hosts the gateware and connects to the carrier board through the Papilio wing headers.
2. **MAX4684 / MAX4685 analog switches.** The project identifies `IC1` as the target power switch and `IC2` as the switching element for the pulse circuit.
3. **QFP64-0.5-REV1 socket and Trezor target interface.** The carrier provides a socket for the packaged MCU and a separate interface for board-level testing.
4. **Safety Switch.** A physical switch isolates the pulse circuit from the target during handling and normal operation.
5. **USB-to-TTL interface.** Provides a host-side connection for observing serial traffic.

> [!WARNING]
> The carrier drawing includes `+5V` and `+3V3` labels. The STM32F205 `VDD` operating range extends to `3.6 V`. A `+5V` marking on the carrier must not be interpreted as permission to apply `5 V` directly to the MCU supply. See the [STM32F205 datasheet](https://www.st.com/resource/en/datasheet/stm32f205rg.pdf).

---

## Pinout Mapping

The design uses three naming systems. A signal name in `main.v`, a Papilio package pin, and a target socket pin each identify a different point in the circuit.

| Item | Reference |
| :--- | :--- |
| **FPGA signal name and direction** | Top-level Verilog port declaration and assignments |
| **Papilio Pro package pin** | FPGA constraints file (`.ucf`) for the build |
| **Carrier header, switch, and test-point labels** | Carrier schematic and PCB silkscreen |
| **STM32F205 pin number and electrical function** | LQFP64 pinout in the STM32F205 datasheet |

> [!NOTE]
> The numeric FPGA-to-target mapping for this revision still requires verification against the constraints file and carrier schematic.

---

## Operating Modes & Jumper Configuration (`BOOT0`)

| Operating mode | Carrier configuration |
| :--- | :--- |
| **Normal operation** | Isolate the pulse circuit with the Safety Switch and use the target's normal firmware boot configuration. |
| **Measurement** | Record the boot configuration and Safety Switch position used for the capture so the waveform can be associated with the correct board state. |

> [!CAUTION]
> Power down the carrier and isolate the pulse circuit before inserting or removing the MCU from the QFP64 socket. The boot source depends on the target's boot configuration and protection state.

---

## Custom Carrier PCB (`BITCOIN TREZOR` Shield)

<div align="center">

![Custom carrier PCB layout](https://hexchiper.com/images/gallery/gallery-05.jpg)

*Custom carrier PCB layout*

</div>

The custom carrier stacks onto the Papilio Pro wing headers and brings the target fixture, switching components, and measurement points onto one board.

- **Control and power section.** Includes `BTN1`, `BTN2`, status indicators `LED1`–`LED3`, the `SIG1` test point, power selectors, and the `USB TTL` header.
- **Switching section.** Contains the analog switches, Safety Switch, and pulse-circuit test point.
- **Target interface.** Provides a QFP64 footprint and dedicated contact pads for the Trezor fixture.

---

## Oscilloscope Signal Analysis (RIGOL)

### 1. Crowbar Voltage Glitch and `VCORE` Waveform

<div align="center">

![Voltage transient captured on a Rigol oscilloscope](https://hexchiper.com/images/gallery/gallery-01.jpg)

*Voltage transient captured on a Rigol oscilloscope*

</div>

At the stated FPGA clock frequency, the nominal clock period is

$$
T_{\mathrm{clk}} = \frac{1}{128\,\mathrm{MHz}} = 7.8125\,\mathrm{ns}
$$

This calculation gives the duration of one clock cycle. Establishing the smallest programmable pulse increment requires the gateware configuration. Establishing the pulse width at the target requires a waveform measurement.

| Capture item | Reported value or observation |
| :--- | :--- |
| **Horizontal scale** | `50.00 µs/div` |
| **Channel 1 scale** | `1.00 V/div` |
| **Channel 1 voltage** | `Vmin = 3.20 V`, `Vmax = 3.44 V`, `Vpp = 240 mV` |
| **Channel 2 scale** | `100 mV/div`, AC-coupled |
| **Channel 2 waveform** | A downward transient followed by ringing |

Channel 1 gives the displayed supply range during the capture. AC coupling on Channel 2 shows changes in voltage while suppressing the DC level. The capture alone cannot establish the absolute minimum core voltage, the instruction executed by the MCU, or the protection state after the event.

---

### 2. Custom FPGA SWD Port Signals (`SCLK` & `SWDIO`)

<div align="center">

![SWD clock and data signals captured on a Rigol oscilloscope](https://hexchiper.com/images/gallery/gallery-06.jpg)

*SWD clock and data signals captured on a Rigol oscilloscope*

</div>

| Capture item | Reported value or observation |
| :--- | :--- |
| **Horizontal scale** | `10.00 µs/div` |
| **Channel 1** | Signal labeled `SCLK` (`SWCLK`), `2.00 V/div` |
| **Channel 2** | Signal labeled `SWDIO`, `2.00 V/div` |

The capture shows clock bursts and transitions on the data line. Attributing a response to the target requires a decoded transaction that identifies when the target drives `SWDIO`. The two traces alone do not establish an RDP downgrade.

---

## Oscilloscope Test Points

| Test point | Measurement |
| :--- | :--- |
| **`SIG1`** | Carrier synchronization signal for correlating a capture with an FPGA event |
| **`PWR`** | Voltage at the switched target supply output |
| **`GLITCH SIGNAL`** | Waveform at the labeled pulse-circuit test point |
| **`GND`** | Common reference for the measurement |

---

## Author

**Abdurrahman Nurhakim**  
[Web Portfolio](https://abdurrahman-nurhakim.web.app/)

## Disclaimer

> [!IMPORTANT]
> This project is intended for hardware security research, authorized device recovery, and education. Test only hardware you own or have explicit authorization to assess. Fault injection can damage the target or cause data loss.
