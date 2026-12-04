`timescale 1ns / 1ps

module uart_rx 
  #(parameter CLKS_PER_BIT = 278)
  (
   input        i_Clock,
   input        i_Rx_Serial, // Sinyal serial input
   output       o_Rx_DV,     // Data valid pulse (satu siklus)
   output [7:0] o_Rx_Byte    // Byte data yang diterima
   );
    
  // Pendefinisian state machine RX
  localparam s_IDLE         = 3'b000;
  localparam s_RX_START_BIT = 3'b001;
  localparam s_RX_DATA_BITS = 3'b010;
  localparam s_RX_STOP_BIT  = 3'b011;
  localparam s_CLEANUP      = 3'b100;
  
  // Double-register untuk mengatasi metastability
  reg r_Rx_Data_R = 1'b1;
  reg r_Rx_Data   = 1'b1;
   
  reg [8:0]     r_Clock_Count = 0;   // 9-bit untuk mendukung nilai hingga 511
  reg [2:0]     r_Bit_Index   = 0;
  reg [7:0]     r_Rx_Byte     = 0;
  reg           r_Rx_DV       = 0;
  reg [2:0]     r_SM_Main     = s_IDLE;
   
  // Proses sinkronisasi sinyal Rx ke domain clock
  always @(posedge i_Clock)
  begin
    r_Rx_Data_R <= i_Rx_Serial;
    r_Rx_Data   <= r_Rx_Data_R;
  end
   
  // State machine untuk menerima data UART
  always @(posedge i_Clock)
  begin
    case (r_SM_Main)
      s_IDLE:
      begin
        r_Rx_DV       <= 1'b0;
        r_Clock_Count <= 0;
        r_Bit_Index   <= 0;
         
        // Deteksi start bit (perubahan ke 0)
        if (r_Rx_Data == 1'b0)
          r_SM_Main <= s_RX_START_BIT;
        else
          r_SM_Main <= s_IDLE;
      end
      
      // Periksa tengah start bit untuk validasi
      s_RX_START_BIT:
      begin
        if (r_Clock_Count == (CLKS_PER_BIT-1)/2)
        begin
          if (r_Rx_Data == 1'b0)
          begin
            r_Clock_Count <= 0;
            r_SM_Main     <= s_RX_DATA_BITS;
          end
          else
            r_SM_Main <= s_IDLE;
        end
        else
        begin
          r_Clock_Count <= r_Clock_Count + 1;
          r_SM_Main     <= s_RX_START_BIT;
        end
      end
      
      // Sampling data bits
      s_RX_DATA_BITS:
      begin
        if (r_Clock_Count < CLKS_PER_BIT-1)
        begin
          r_Clock_Count <= r_Clock_Count + 1;
          r_SM_Main     <= s_RX_DATA_BITS;
        end
        else
        begin
          r_Clock_Count          <= 0;
          r_Rx_Byte[r_Bit_Index] <= r_Rx_Data;
          
          if (r_Bit_Index < 7)
          begin
            r_Bit_Index <= r_Bit_Index + 1;
            r_SM_Main   <= s_RX_DATA_BITS;
          end
          else
          begin
            r_Bit_Index <= 0;
            r_SM_Main   <= s_RX_STOP_BIT;
          end
        end
      end
      
      // Sampling stop bit
      s_RX_STOP_BIT:
      begin
        if (r_Clock_Count < CLKS_PER_BIT-1)
        begin
          r_Clock_Count <= r_Clock_Count + 1;
          r_SM_Main     <= s_RX_STOP_BIT;
        end
        else
        begin
          r_Rx_DV       <= 1'b1;   // Sinyal valid data selama satu siklus
          r_Clock_Count <= 0;
          r_SM_Main     <= s_CLEANUP;
        end
      end
      
      // Cleanup state: kembali ke idle
      s_CLEANUP:
      begin
        r_SM_Main <= s_IDLE;
        r_Rx_DV   <= 1'b0;
      end
      
      default:
        r_SM_Main <= s_IDLE;
    endcase
  end
   
  assign o_Rx_DV   = r_Rx_DV;
  assign o_Rx_Byte = r_Rx_Byte;
   
endmodule
