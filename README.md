# STM32F205 FPGA Voltage Glitcher (RDP1 & RDP2 Fault Injection)

[![Technique](https://img.shields.io/badge/Fault%20Injection-Voltage%20Glitch-critical.svg)](#two-stage-rdp2--rdp1-bypass-workflow)
[![Clock Step](https://img.shields.io/badge/FPGA%20Step-7.8125%20ns%20(1%20Cycle%20%40%20128%20MHz)-blueviolet.svg)](#1-crowbar-voltage-glitch-78125-ns-clock-step--vcore-waveform)
[![Protection Bypass](https://img.shields.io/badge/Target%20Bypass-RDP1%20%26%20RDP2-success.svg)](#two-stage-rdp2--rdp1-bypass-workflow)
[![FPGA](https://img.shields.io/badge/FPGA-Papilio%20Pro%20(Spartan--6%20LX9)-red.svg)](#fpga-gateware-architecture-mainv)
[![Target](https://img.shields.io/badge/MCU-STM32F205%20(QFP64)-blue.svg)](#system-architecture--wiring-schematic)
[![YouTube Demo](https://img.shields.io/badge/YouTube-Hardware%20Demo-FF0000?logo=youtube&logoColor=white)](https://youtu.be/nCOxKqDhmdc)

A high-precision **Voltage Glitch** hardware platform—a physical **Fault Injection** technique—built around the **Papilio Pro (Xilinx Spartan-6 LX9 FPGA)** and targeting **STM32F205** microcontrollers (*Trezor One* architecture / **QFP64** package).

Unlike baseline setups limited to **Readout Protection Level 1 (RDP1)**, this architecture is upgraded to bypass **both RDP Level 2 (RDP2) and RDP Level 1 (RDP1)**. Inside the top-level Verilog design (`main.v`), the Spartan-6 DCM/PLL synthesizes a **128 MHz** clock (`7.8125 ns` per single FPGA clock cycle) to drive a deterministic crowbar trigger state machine alongside hardware-accelerated **Custom SWD Master** and **Custom UART** cores—eliminating host USB latency during debug verification and protected memory extraction.

---

## Video Demonstration

Watch the complete hardware fault-injection demonstration—covering **RDP2 downgrade**, **RDP1 / System Memory bypass**, encrypted flash extraction, and PIN recovery—on YouTube:

- **YouTube Demo:** https://youtu.be/nCOxKqDhmdc

---

## Two-Stage RDP2 & RDP1 Bypass Workflow

1. **Stage 1 — RDP Level 2 (RDP2) to RDP Level 1 (RDP1) Downgrade**:
   - Under **RDP2**, the JTAG/SWD debug interface is permanently disabled and booting from System Memory is locked out.
   - The `main.v` trigger state machine on the Spartan-6 FPGA injects a timed crowbar voltage glitch (stepped in exact `7.8125 ns` FPGA clock cycles) on `VCORE` (`VCOR1`) during the STM32 Boot ROM option-byte loading window, corrupting the RDP2 latch so the device falls back to **RDP1** and re-enables SWD access.
   - Immediately after each glitch pulse, the FPGA's **Custom SWD Core** (`SCLK` & `SWDIO`) polls the target to verify debug port reactivation in microseconds.
2. **Stage 2 — RDP Level 1 (RDP1) & System Memory (`AN3155`) Bypass**:
   - Once downgraded to **RDP1** with `BOOT0 = 1`, the target enters the internal System Memory bootloader.
   - A second precision crowbar glitch is triggered during the bootloader's *Read Memory* protection check, bypassing readout restrictions and streaming protected Flash sectors (`EDEK`, `ESAK`, `PVC`), `OTP-fuse` values, and `Chip ID` over the **Custom FPGA UART Core** (`115200` baud, even parity).
3. **Stage 3 — Offline Key Derivation & PIN Recovery**:
   - The extracted hardware dump is processed offline using `PBKDF2` key derivation and `ChaCha20Poly1305` decryption to recover the device PIN.

---

## FPGA Gateware Architecture (`main.v`)

The top-level Verilog module (`main.v`) on the **Papilio Pro (Xilinx Spartan-6 LX9)** coordinates clock synthesis, target power-cycling, nanosecond crowbar pulse generation, and zero-latency protocol verification in parallel hardware logic:

- **Clock Management (`32 MHz` -> `128 MHz`)**: Multiplies the onboard `32 MHz` oscillator (`4x`) via the Spartan-6 DCM/PLL to generate the primary `128 MHz` state-machine clock (`7.8125 ns` period).
- **Glitch Trigger & Offset State Machine (`P119` / `SIG1`)**: Counts exact `128 MHz` clock cycles from target boot/UART trigger events before asserting the `GLITCH` gate signal (`P119`) and external oscilloscope sync trigger (`P117` / `SIG1`). Each increment in offset or pulse width corresponds to **1 synchronous FPGA clock cycle (`7.8125 ns`)**.
- **Automated Power-Cycle Controller (`P120`)**: Controls `IC1` (`MAX4684/MAX4685`) to execute deterministic hard resets between unsuccessful fault-injection attempts.
- **Custom SWD Master Core (`P98`, `P99`, `P100`)**: Bit-accurate hardware serializer/deserializer driving `SCLK` and `SWDIO` to read the target `DPIDR` / debug status immediately after an RDP2 glitch attempt.
- **Custom UART Transceiver & Sniffer (`P133`, `P134`, `P127`, `P131`)**: Sends `AN3155` bootloader commands (`115200` baud, 8E1) and captures memory dump frames directly in FPGA logic without host OS scheduling jitter.

---

## System Architecture & Wiring Schematic

![Papilio Pro Spartan-6 STM32F205 Voltage Glitch Wiring Schematic](https://hexchiper.com/images/image.png)

### Key Hardware Components
1. **Papilio Pro (Xilinx Spartan-6 LX9 FPGA)**: Executes `main.v` at `128 MHz` (`7.8125 ns` cycle step) to control glitch timing (`P119`), target power cycling (`P120`), Custom SWD (`P98`–`P100`), and Custom UART (`P127`, `P131`, `P133`, `P134`).
2. **Dual MAX4684 / MAX4685 High-Speed Analog Switches**:
   - **IC1 (Power Switching)**: Switches the main `5V` / `3.3V` target supply rail for automated hard power-cycles.
   - **IC2 (Crowbar Voltage Glitching)**: Momentarily shorts the target core voltage rail (`VCOR1 / VCOR2` on **Pin 31**) to `GND` when gated by `P119` to induce a sharp core voltage drop.
3. **Socket QFP64-0.5-REV1 & Trezor Target Interface**: Test fixture for the STM32F205 (`50.0mm × 57.0mm` outer footprint, `45.72mm × 53.34mm` inner socket) paired with pogo-pin pads and an R2K USB interface for Trezor hardware testing.
4. **Safety Switch (`Sefty Switch`)**: Physical toggle switch isolating `GLITCH OUT` from `VCOR1` to protect the STM32 core during normal operation or firmware flashing.
5. **USB-to-TTL & Serial Monitor**: Connects target `TX` (`Pin 43`) and `RX` (`Pin 42`) to a host terminal while allowing non-intrusive traffic monitoring by the FPGA.

---

## Pinout Mapping (`main.v` / Papilio Pro -> Target QFP64)

| Signal / Function | Papilio Pro Pin (Spartan-6) | Target Pin (QFP64) | Technical Description |
| :--- | :---: | :---: | :--- |
| **GLITCH Trigger** | `P119` | `Pin 31` (`VCOR1`) | Crowbar gate pulse (`7.8125 ns` / cycle @ `128 MHz`) to `IC2` via *Safety Switch* |
| **POWER Control** | `P120` | `Pin 64` (`PWR 3.3V`) | Automated target supply power-cycling via `IC1` (`3.3V` / `5V`) |
| **SCLK / SWCLK (Custom SWD)** | `P99` / `P100` | `Pin 49` (`SWCLK`) | Serial Wire Debug clock driven by FPGA SWD core |
| **SWDIO (Custom SWD)** | `P98` | `Pin 46` (`SWDIO`) | Bidirectional Serial Wire Debug data line |
| **UART TX (FPGA -> Target)** | `P134` | `Pin 42` (`RX`) | Bootloader command transmission from FPGA UART core to STM32 |
| **UART RX (Target -> FPGA)** | `P133` | `Pin 43` (`TX`) | Protected memory dump reception from STM32 to FPGA |
| **TX / RX Monitor** | `P127`, `P131` | `Pin 43`, `Pin 42` | Real-time serial traffic sniffing across target & USB-TTL |
| **Ground Reference** | `GND` | `Pin 12` (`GND`) | Common system ground plane |
| **Button 1 & Button 2** | `P114`, `P116` | — | Manual control pushbuttons (`3.3V` pull-up) |
| **Status LEDs & Sync** | `P93`, `P117`, `P118` | — | Status indicators (`LED 1`, `LED 2 / SIG1` scope trigger, `LED 3`) |

---

## Operating Modes & Jumper Configuration (`BOOT0`)

Verify the `BOOT0` jumper position and **Safety Switch** state before powering on the hardware:

| Operating Mode | `BOOT0` Jumper | *Safety Switch* State | System Behavior |
| :--- | :---: | :---: | :--- |
| **GLITCH MODE** | `BOOT0 = 1` | **ON (`I`)** | Target boots into *System Memory (Bootloader)*; the `VCOR1` crowbar path is active for FPGA fault injection. |
| **NORMAL MODE** | `BOOT0 = 0` | **OFF (`O`)** | Target executes main user firmware (connected to **R2K USB**); the glitch path is physically disconnected. |

> **Hardware Safety Warning:** Always keep the **Safety Switch** in the **OFF (`O`)** position when inserting/removing the target chip in the `QFP64-0.5-REV1` socket or when operating in `NORMAL MODE`.

---

## Custom Carrier PCB (`BITCOIN TREZOR` Shield)

![Custom Carrier PCB Layout](https://hexchiper.com/images/gallery/gallery-05.jpg)

To minimize parasitic inductance and preserve fast crowbar switching edges, the analog switches and target interfaces are integrated onto a **Custom Carrier PCB** that stacks directly onto the Papilio Pro Spartan-6 wing headers:

- **Top Control & Power Section**: Houses `BTN1`, `BTN2`, status indicators (`LED1`–`LED3`), oscilloscope trigger test point `SIG1`, power selector switches `SWITCH 1` & `SWITCH 2` (`+5V` / `+3V3` / `pwr`), and the `USB TTL` header.
- **High-Speed Switching Block (`IC1` & `IC2 vcor`)**: Low-impedance traces route both MAX4684/MAX4685 switches directly to the `safety` toggle switch, `glicth sig` test point, and `boot-0` jumper.
- **Target Interface (`TREZOR` & `QFP64`)**: Provides dedicated pogo-pin pads for **TREZOR** hardware alongside a breakout footprint for QFP64 targets.

---

## Oscilloscope Signal Analysis (RIGOL)

### 1. Crowbar Voltage Glitch (`7.8125 ns` Clock Step) & `VCORE` Waveform

![Crowbar Voltage Glitch Waveform on Rigol Oscilloscope](https://hexchiper.com/images/gallery/gallery-01.jpg)

The glitch pulse generator inside `main.v` (**Papilio Pro / Xilinx Spartan-6 LX9**) runs at **128 MHz** (synthesized via the Spartan-6 DCM/PLL from the onboard `32 MHz` crystal), giving a single-cycle timing resolution of:

$$
T_{\mathrm{step}} = \frac{1}{128\,\mathrm{MHz}} = 7.8125\,\mathrm{ns}
$$

- **FPGA Clock Step (`P119` — `7.8125 ns` / 1 clock cycle @ `128 MHz`)**: At `128 MHz`, one synchronous FPGA clock cycle (`7.8125 ns`) is the finest timing step of the Verilog trigger state machine—allowing both trigger delay offset and gate pulse duration on `P119` to be incremented in exact `7.8125 ns` steps.
- **Analog Crowbar Response (`IC2` — `MAX4684/MAX4685`)**: The `7.8125 ns`-stepped digital gate signal momentarily closes the low-$R_{\mathrm{ON}}$ analog switch between `VCOR1` (`Pin 31`) and `GND`, while the resulting `VCORE` dip depth and width are shaped by the switch's propagation delay and local decoupling network.
- **Oscilloscope Capture Breakdown (`50.00 µs/div`, Trigger Delay `+517.3 ms` at `2.92 V`)**:
  - **Channel 1 (Yellow — `1.00 V/div`)**: Monitors the main `3.3V` target supply (`Vmax = 3.44 V`, `Vmin = 3.20 V`, `Vpp = 240 mV`), confirming that the primary power rail remains well above brown-out reset thresholds during the fault event.
  - **Channel 2 (Cyan — `100 mV/div`, AC-Coupled)**: Captures the sharp downward **crowbar voltage dip** on `VCOR1`, followed by inductive overshoot/ringing and a visible shift in core current ripple—indicating successful instruction corruption / option-byte latch bypass inside the STM32F205 pipeline.

| Glitch Parameter | Value / Specification | Hardware Source |
| :--- | :--- | :--- |
| **FPGA Glitch Clock** | `128 MHz` (`32 MHz × 4` DCM/PLL) | Papilio Pro (Spartan-6 LX9) |
| **Timing Step Resolution** | `7.8125 ns` (`1 FPGA clock cycle @ 128 MHz`) | Synchronous Verilog State Machine (`main.v` -> `P119`) |
| **Crowbar Switching Element** | `MAX4684 / MAX4685` | `IC2` (`VCOR1` / `Pin 31` to `GND`) |
| **Target Supply Stability (`CH1`)** | `3.20 V – 3.44 V` (`240 mVpp`) | `IC1` (`3.3V` Rail / `Pin 64`) |
| **Core Transient Response (`CH2`)** | Sharp negative dip + ringing shift | `GLITCH SIGNAL` Test Point (`AC-Coupled`) |

### 2. Custom FPGA SWD Port Signals (`SCLK` & `SWDIO`)

![Custom FPGA SWD Signals on Rigol Oscilloscope](https://hexchiper.com/images/gallery/gallery-06.jpg)

Capture of the **Custom SWD Port** signals generated directly by `main.v` on the **Papilio Pro Spartan-6** to verify debug port reactivation immediately after downgrading RDP2:
- **Timebase & Trigger**: `10.00 µs/div` with trigger delay `+51.20 µs` on Channel 1 rising edge (`2.64 V`).
- **Channel 1 (Yellow — `2.00 V/div`)**: **`SCLK` (`SWCLK`)** clock bursts driven by the FPGA (`Vmax = 3.60 V`, `Vmin = -560 mV`, `Vpp = 4.16 V`).
- **Channel 2 (Cyan — `2.00 V/div`)**: **`SWDIO`** bidirectional data frames synchronized with `SCLK`, confirming active SWD response packets from the target once RDP2 is downgraded to RDP1.

---

## Oscilloscope Test Points

| Test Point Label | Circuit Location | Measured Parameter |
| :--- | :--- | :--- |
| **`SIG1`** | `P117` / `LED 2` trace | External synchronization trigger from `main.v` to oscilloscope |
| **`PWR`** | `IC1` (`MAX4684/85`) output | Regulated `3.3V` / `5V` supply stability to target |
| **`GLITCH SIGNAL`** | *Safety Switch* output -> `VCOR1` | Crowbar voltage drop depth and `7.8125 ns`-step pulse response |
| **`GND`** | Main Ground header | Oscilloscope probe ground reference clip |

---

## Disclaimer

This hardware design, FPGA gateware documentation, and demonstration video are published strictly for **hardware security research, authorized device recovery, and educational purposes**. The author assumes no liability for any misuse of this information or hardware outside lawful testing environments.
