`ifndef GLOBAL_DEFS_VH
`define GLOBAL_DEFS_VH

`timescale 1ns / 1ps
//-------------------------------------------------------
// Global memory-address table used by the stage-2 bootloader
// UART attack (see main.v).
//
// Dimension layout of address_table:
//   [9:0]  -> 10 entries (memory locations to write/read)
//   [4:0]  -> 5 bytes per entry: 4 address bytes + 1 checksum byte
//   [7:0]  -> bits of each byte (bit 0 = LSB)
//-------------------------------------------------------
reg address_table[9:0][4:0][7:0];

//-------------------------------------------------------
// Macro that initializes address_table with per-bit assignments
//-------------------------------------------------------
`define INIT_ADDRESS_TABLE \
/* Entry 0: address 0x1FFF791C (option bytes area) */ \
    /* Byte 0: 0x1F -> 00011111 */ \
    address_table[0][0][0] = 1;     address_table[0][0][1] = 1;     address_table[0][0][2] = 1;     address_table[0][0][3] = 1;     address_table[0][0][4] = 1;     address_table[0][0][5] = 0;     address_table[0][0][6] = 0;     address_table[0][0][7] = 0; \
    /* Byte 1: 0xFF -> 11111111 */ \
    address_table[0][1][0] = 1;     address_table[0][1][1] = 1;     address_table[0][1][2] = 1;     address_table[0][1][3] = 1;     address_table[0][1][4] = 1;     address_table[0][1][5] = 1;     address_table[0][1][6] = 1;     address_table[0][1][7] = 1; \
    /* Byte 2: 0x79 -> 01111001 */ \
    address_table[0][2][0] = 1;     address_table[0][2][1] = 0;     address_table[0][2][2] = 0;     address_table[0][2][3] = 1;     address_table[0][2][4] = 1;     address_table[0][2][5] = 1;     address_table[0][2][6] = 1;     address_table[0][2][7] = 0; \
    /* Byte 3: 0x1C -> 00011100 */ \
    address_table[0][3][0] = 0;     address_table[0][3][1] = 0;     address_table[0][3][2] = 1;     address_table[0][3][3] = 1;     address_table[0][3][4] = 1;     address_table[0][3][5] = 0;     address_table[0][3][6] = 0;     address_table[0][3][7] = 0; \
    /* Byte 4: 0x85 -> 10000101 */ \
    address_table[0][4][0] = 1;     address_table[0][4][1] = 0;     address_table[0][4][2] = 1;     address_table[0][4][3] = 0;     address_table[0][4][4] = 0;     address_table[0][4][5] = 0;     address_table[0][4][6] = 0;     address_table[0][4][7] = 1; \
/* Entry 1: address 0x1FFF7800 (option bytes area) */ \
    /* Byte 0: 0x1F -> 00011111 */ \
    address_table[1][0][0] = 1;     address_table[1][0][1] = 1;     address_table[1][0][2] = 1;     address_table[1][0][3] = 1;     address_table[1][0][4] = 1;     address_table[1][0][5] = 0;     address_table[1][0][6] = 0;     address_table[1][0][7] = 0; \
    /* Byte 1: 0xFF -> 11111111 */ \
    address_table[1][1][0] = 1;     address_table[1][1][1] = 1;     address_table[1][1][2] = 1;     address_table[1][1][3] = 1;     address_table[1][1][4] = 1;     address_table[1][1][5] = 1;     address_table[1][1][6] = 1;     address_table[1][1][7] = 1; \
    /* Byte 2: 0x78 -> 01111000 */ \
    address_table[1][2][0] = 0;     address_table[1][2][1] = 0;     address_table[1][2][2] = 0;     address_table[1][2][3] = 1;     address_table[1][2][4] = 1;     address_table[1][2][5] = 1;     address_table[1][2][6] = 1;     address_table[1][2][7] = 0; \
    /* Byte 3: 0x00 -> 00000000 */ \
    address_table[1][3][0] = 0;     address_table[1][3][1] = 0;     address_table[1][3][2] = 0;     address_table[1][3][3] = 0;     address_table[1][3][4] = 0;     address_table[1][3][5] = 0;     address_table[1][3][6] = 0;     address_table[1][3][7] = 0; \
    /* Byte 4: 0x98 -> 10011000 */ \
    address_table[1][4][0] = 0;     address_table[1][4][1] = 0;     address_table[1][4][2] = 0;     address_table[1][4][3] = 1;     address_table[1][4][4] = 1;     address_table[1][4][5] = 0;     address_table[1][4][6] = 0;     address_table[1][4][7] = 1; \
/* Entry 2: address 0x08008300 (flash region) */ \
    /* Byte 0: 0x08 -> 00001000 */ \
    address_table[2][0][0] = 0;     address_table[2][0][1] = 0;     address_table[2][0][2] = 0;     address_table[2][0][3] = 1;     address_table[2][0][4] = 0;     address_table[2][0][5] = 0;     address_table[2][0][6] = 0;     address_table[2][0][7] = 0; \
    /* Byte 1: 0x00 -> 00000000 */ \
    address_table[2][1][0] = 0;     address_table[2][1][1] = 0;     address_table[2][1][2] = 0;     address_table[2][1][3] = 0;     address_table[2][1][4] = 0;     address_table[2][1][5] = 0;     address_table[2][1][6] = 0;     address_table[2][1][7] = 0; \
    /* Byte 2: 0x83 -> 10000011 */ \
    address_table[2][2][0] = 1;     address_table[2][2][1] = 1;     address_table[2][2][2] = 0;     address_table[2][2][3] = 0;     address_table[2][2][4] = 0;     address_table[2][2][5] = 0;     address_table[2][2][6] = 0;     address_table[2][2][7] = 1; \
    /* Byte 3: 0x00 -> 00000000 */ \
    address_table[2][3][0] = 0;     address_table[2][3][1] = 0;     address_table[2][3][2] = 0;     address_table[2][3][3] = 0;     address_table[2][3][4] = 0;     address_table[2][3][5] = 0;     address_table[2][3][6] = 0;     address_table[2][3][7] = 0; \
    /* Byte 4: 0x8B -> 10001011 */ \
    address_table[2][4][0] = 1;     address_table[2][4][1] = 1;     address_table[2][4][2] = 0;     address_table[2][4][3] = 1;     address_table[2][4][4] = 0;     address_table[2][4][5] = 0;     address_table[2][4][6] = 0;     address_table[2][4][7] = 1; \
/* Entry 3: address 0x08008400 (flash region) */ \
    /* Byte 0: 0x08 -> 00001000 */ \
    address_table[3][0][0] = 0;     address_table[3][0][1] = 0;     address_table[3][0][2] = 0;     address_table[3][0][3] = 1;     address_table[3][0][4] = 0;     address_table[3][0][5] = 0;     address_table[3][0][6] = 0;     address_table[3][0][7] = 0; \
    /* Byte 1: 0x00 -> 00000000 */ \
    address_table[3][1][0] = 0;     address_table[3][1][1] = 0;     address_table[3][1][2] = 0;     address_table[3][1][3] = 0;     address_table[3][1][4] = 0;     address_table[3][1][5] = 0;     address_table[3][1][6] = 0;     address_table[3][1][7] = 0; \
    /* Byte 2: 0x84 -> 10000100 */ \
    address_table[3][2][0] = 0;     address_table[3][2][1] = 0;     address_table[3][2][2] = 1;     address_table[3][2][3] = 0;     address_table[3][2][4] = 0;     address_table[3][2][5] = 0;     address_table[3][2][6] = 0;     address_table[3][2][7] = 1; \
    /* Byte 3: 0x00 -> 00000000 */ \
    address_table[3][3][0] = 0;     address_table[3][3][1] = 0;     address_table[3][3][2] = 0;     address_table[3][3][3] = 0;     address_table[3][3][4] = 0;     address_table[3][3][5] = 0;     address_table[3][3][6] = 0;     address_table[3][3][7] = 0; \
    /* Byte 4: 0x8C -> 10001100 */ \
    address_table[3][4][0] = 0;     address_table[3][4][1] = 0;     address_table[3][4][2] = 1;     address_table[3][4][3] = 1;     address_table[3][4][4] = 0;     address_table[3][4][5] = 0;     address_table[3][4][6] = 0;     address_table[3][4][7] = 1; \
/* Entry 4: address 0x08008500 (flash region) */ \
    /* Byte 0: 0x08 -> 00001000 */ \
    address_table[4][0][0] = 0;     address_table[4][0][1] = 0;     address_table[4][0][2] = 0;     address_table[4][0][3] = 1;     address_table[4][0][4] = 0;     address_table[4][0][5] = 0;     address_table[4][0][6] = 0;     address_table[4][0][7] = 0; \
    /* Byte 1: 0x00 -> 00000000 */ \
    address_table[4][1][0] = 0;     address_table[4][1][1] = 0;     address_table[4][1][2] = 0;     address_table[4][1][3] = 0;     address_table[4][1][4] = 0;     address_table[4][1][5] = 0;     address_table[4][1][6] = 0;     address_table[4][1][7] = 0; \
    /* Byte 2: 0x85 -> 10000101 */ \
    address_table[4][2][0] = 1;     address_table[4][2][1] = 0;     address_table[4][2][2] = 1;     address_table[4][2][3] = 0;     address_table[4][2][4] = 0;     address_table[4][2][5] = 0;     address_table[4][2][6] = 0;     address_table[4][2][7] = 1; \
    /* Byte 3: 0x00 -> 00000000 */ \
    address_table[4][3][0] = 0;     address_table[4][3][1] = 0;     address_table[4][3][2] = 0;     address_table[4][3][3] = 0;     address_table[4][3][4] = 0;     address_table[4][3][5] = 0;     address_table[4][3][6] = 0;     address_table[4][3][7] = 0; \
    /* Byte 4: 0x8D -> 10001101 */ \
    address_table[4][4][0] = 1;     address_table[4][4][1] = 0;     address_table[4][4][2] = 1;     address_table[4][4][3] = 1;     address_table[4][4][4] = 0;     address_table[4][4][5] = 0;     address_table[4][4][6] = 0;     address_table[4][4][7] = 1; \
/* Entry 5: address 0x08008600 (flash region) */ \
    /* Byte 0: 0x08 -> 00001000 */ \
    address_table[5][0][0] = 0;     address_table[5][0][1] = 0;     address_table[5][0][2] = 0;     address_table[5][0][3] = 1;     address_table[5][0][4] = 0;     address_table[5][0][5] = 0;     address_table[5][0][6] = 0;     address_table[5][0][7] = 0; \
    /* Byte 1: 0x00 -> 00000000 */ \
    address_table[5][1][0] = 0;     address_table[5][1][1] = 0;     address_table[5][1][2] = 0;     address_table[5][1][3] = 0;     address_table[5][1][4] = 0;     address_table[5][1][5] = 0;     address_table[5][1][6] = 0;     address_table[5][1][7] = 0; \
    /* Byte 2: 0x86 -> 10000110 */ \
    address_table[5][2][0] = 0;     address_table[5][2][1] = 1;     address_table[5][2][2] = 1;     address_table[5][2][3] = 0;     address_table[5][2][4] = 0;     address_table[5][2][5] = 0;     address_table[5][2][6] = 0;     address_table[5][2][7] = 1; \
    /* Byte 3: 0x00 -> 00000000 */ \
    address_table[5][3][0] = 0;     address_table[5][3][1] = 0;     address_table[5][3][2] = 0;     address_table[5][3][3] = 0;     address_table[5][3][4] = 0;     address_table[5][3][5] = 0;     address_table[5][3][6] = 0;     address_table[5][3][7] = 0; \
    /* Byte 4: 0x8E -> 10001110 */ \
    address_table[5][4][0] = 0;     address_table[5][4][1] = 1;     address_table[5][4][2] = 1;     address_table[5][4][3] = 1;     address_table[5][4][4] = 0;     address_table[5][4][5] = 0;     address_table[5][4][6] = 0;     address_table[5][4][7] = 1; \
/* Entry 6: address 0x08008700 (flash region) */ \
    /* Byte 0: 0x08 -> 00001000 */ \
    address_table[6][0][0] = 0;     address_table[6][0][1] = 0;     address_table[6][0][2] = 0;     address_table[6][0][3] = 1;     address_table[6][0][4] = 0;     address_table[6][0][5] = 0;     address_table[6][0][6] = 0;     address_table[6][0][7] = 0; \
    /* Byte 1: 0x00 -> 00000000 */ \
    address_table[6][1][0] = 0;     address_table[6][1][1] = 0;     address_table[6][1][2] = 0;     address_table[6][1][3] = 0;     address_table[6][1][4] = 0;     address_table[6][1][5] = 0;     address_table[6][1][6] = 0;     address_table[6][1][7] = 0; \
    /* Byte 2: 0x87 -> 10000111 */ \
    address_table[6][2][0] = 1;     address_table[6][2][1] = 1;     address_table[6][2][2] = 1;     address_table[6][2][3] = 0;     address_table[6][2][4] = 0;     address_table[6][2][5] = 0;     address_table[6][2][6] = 0;     address_table[6][2][7] = 1; \
    /* Byte 3: 0x00 -> 00000000 */ \
    address_table[6][3][0] = 0;     address_table[6][3][1] = 0;     address_table[6][3][2] = 0;     address_table[6][3][3] = 0;     address_table[6][3][4] = 0;     address_table[6][3][5] = 0;     address_table[6][3][6] = 0;     address_table[6][3][7] = 0; \
    /* Byte 4: 0x8F -> 10001111 */ \
    address_table[6][4][0] = 1;     address_table[6][4][1] = 1;     address_table[6][4][2] = 1;     address_table[6][4][3] = 1;     address_table[6][4][4] = 0;     address_table[6][4][5] = 0;     address_table[6][4][6] = 0;     address_table[6][4][7] = 1; \
/* Entry 7: address 0x08008800 (flash region) */ \
    /* Byte 0: 0x08 -> 00001000 */ \
    address_table[7][0][0] = 0;     address_table[7][0][1] = 0;     address_table[7][0][2] = 0;     address_table[7][0][3] = 1;     address_table[7][0][4] = 0;     address_table[7][0][5] = 0;     address_table[7][0][6] = 0;     address_table[7][0][7] = 0; \
    /* Byte 1: 0x00 -> 00000000 */ \
    address_table[7][1][0] = 0;     address_table[7][1][1] = 0;     address_table[7][1][2] = 0;     address_table[7][1][3] = 0;     address_table[7][1][4] = 0;     address_table[7][1][5] = 0;     address_table[7][1][6] = 0;     address_table[7][1][7] = 0; \
    /* Byte 2: 0x88 -> 10001000 */ \
    address_table[7][2][0] = 0;     address_table[7][2][1] = 0;     address_table[7][2][2] = 0;     address_table[7][2][3] = 1;     address_table[7][2][4] = 0;     address_table[7][2][5] = 0;     address_table[7][2][6] = 0;     address_table[7][2][7] = 1; \
    /* Byte 3: 0x00 -> 00000000 */ \
    address_table[7][3][0] = 0;     address_table[7][3][1] = 0;     address_table[7][3][2] = 0;     address_table[7][3][3] = 0;     address_table[7][3][4] = 0;     address_table[7][3][5] = 0;     address_table[7][3][6] = 0;     address_table[7][3][7] = 0; \
    /* Byte 4: 0x80 -> 10000000 */ \
    address_table[7][4][0] = 0;     address_table[7][4][1] = 0;     address_table[7][4][2] = 0;     address_table[7][4][3] = 0;     address_table[7][4][4] = 0;     address_table[7][4][5] = 0;     address_table[7][4][6] = 0;     address_table[7][4][7] = 1; \
/* Entry 8: address 0x08008900 (flash region) */ \
    /* Byte 0: 0x08 -> 00001000 */ \
    address_table[8][0][0] = 0;     address_table[8][0][1] = 0;     address_table[8][0][2] = 0;     address_table[8][0][3] = 1;     address_table[8][0][4] = 0;     address_table[8][0][5] = 0;     address_table[8][0][6] = 0;     address_table[8][0][7] = 0; \
    /* Byte 1: 0x00 -> 00000000 */ \
    address_table[8][1][0] = 0;     address_table[8][1][1] = 0;     address_table[8][1][2] = 0;     address_table[8][1][3] = 0;     address_table[8][1][4] = 0;     address_table[8][1][5] = 0;     address_table[8][1][6] = 0;     address_table[8][1][7] = 0; \
    /* Byte 2: 0x89 -> 10001001 */ \
    address_table[8][2][0] = 1;     address_table[8][2][1] = 0;     address_table[8][2][2] = 0;     address_table[8][2][3] = 1;     address_table[8][2][4] = 0;     address_table[8][2][5] = 0;     address_table[8][2][6] = 0;     address_table[8][2][7] = 1; \
    /* Byte 3: 0x00 -> 00000000 */ \
    address_table[8][3][0] = 0;     address_table[8][3][1] = 0;     address_table[8][3][2] = 0;     address_table[8][3][3] = 0;     address_table[8][3][4] = 0;     address_table[8][3][5] = 0;     address_table[8][3][6] = 0;     address_table[8][3][7] = 0; \
    /* Byte 4: 0x81 -> 10000001 */ \
    address_table[8][4][0] = 1;     address_table[8][4][1] = 0;     address_table[8][4][2] = 0;     address_table[8][4][3] = 0;     address_table[8][4][4] = 0;     address_table[8][4][5] = 0;     address_table[8][4][6] = 0;     address_table[8][4][7] = 1; \
`endif // GLOBAL_DEFS_VH
