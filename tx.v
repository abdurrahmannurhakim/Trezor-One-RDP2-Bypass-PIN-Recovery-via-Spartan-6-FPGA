`timescale 1ns / 1ps

module uart_tx 
  #(parameter CLKS_PER_BIT = 278) 
  (
   input       i_Clock,
   input       i_Tx_DV,     // Trigger untuk memulai transmisi
   input [7:0] i_Tx_Byte,   // Data byte yang akan dikirim
   output      o_Tx_Active, // Menunjukkan bahwa transmisi sedang berlangsung
   output reg  o_Tx_Serial, // Sinyal serial output
   output      o_Tx_Done    // Menunjukkan bahwa transmisi telah selesai
   );

  // Pendefinisian state machine menggunakan localparam
  localparam s_IDLE         = 3'b000;
  localparam s_TX_START_BIT = 3'b001;
  localparam s_TX_DATA_BITS = 3'b010;
  localparam s_TX_STOP_BIT  = 3'b011;
  localparam s_CLEANUP      = 3'b100;
  
  reg [2:0]    r_SM_Main     = s_IDLE;  
  reg [8:0]    r_Clock_Count = 0;       // 9-bit untuk mendukung nilai hingga 511
  reg [2:0]    r_Bit_Index   = 0;       // 3-bit cukup untuk 8 bit data (0-7)
  reg [7:0]    r_Tx_Data     = 0;  
  reg          r_Tx_Done     = 0;
  reg          r_Tx_Active   = 0;
     
  always @(posedge i_Clock)
  begin
    case (r_SM_Main)
      s_IDLE:
      begin
        o_Tx_Serial   <= 1'b1;         // Baris idle harus high
        r_Tx_Done     <= 1'b0;
        r_Clock_Count <= 0;
        r_Bit_Index   <= 0;
         
        if (i_Tx_DV == 1'b1)
        begin
          r_Tx_Active <= 1'b1;
          r_Tx_Data   <= i_Tx_Byte;     // Ambil data yang akan dikirim
          r_SM_Main   <= s_TX_START_BIT;
        end
        else
          r_SM_Main <= s_IDLE;
      end 
      
      // Transmisi Start Bit (nilai 0)
      s_TX_START_BIT:
      begin
        o_Tx_Serial <= 1'b0;
         
        if (r_Clock_Count < CLKS_PER_BIT-1)
        begin
          r_Clock_Count <= r_Clock_Count + 1;
          r_SM_Main     <= s_TX_START_BIT;
        end
        else
        begin
          r_Clock_Count <= 0;
          r_SM_Main     <= s_TX_DATA_BITS;
        end
      end
      
      // Transmisi Data Bit
      s_TX_DATA_BITS:
      begin
        o_Tx_Serial <= r_Tx_Data[r_Bit_Index];
         
        if (r_Clock_Count < CLKS_PER_BIT-1)
        begin
          r_Clock_Count <= r_Clock_Count + 1;
          r_SM_Main     <= s_TX_DATA_BITS;
        end
        else
        begin
          r_Clock_Count <= 0;
          if (r_Bit_Index < 7)
          begin
            r_Bit_Index <= r_Bit_Index + 1;
            r_SM_Main   <= s_TX_DATA_BITS;
          end
          else
          begin
            r_Bit_Index <= 0;
            r_SM_Main   <= s_TX_STOP_BIT;
          end
        end
      end
      
      // Transmisi Stop Bit (nilai 1)
      s_TX_STOP_BIT:
      begin
        o_Tx_Serial <= 1'b1;
         
        if (r_Clock_Count < CLKS_PER_BIT-1)
        begin
          r_Clock_Count <= r_Clock_Count + 1;
          r_SM_Main     <= s_TX_STOP_BIT;
        end
        else
        begin
          r_Tx_Done     <= 1'b1;
          r_Clock_Count <= 0;
          r_SM_Main     <= s_CLEANUP;
          r_Tx_Active   <= 1'b0;
        end
      end
      
      // Cleanup: Menahan sinyal Tx_Done selama satu siklus
      s_CLEANUP:
      begin
        r_Tx_Done <= 1'b1;
        r_SM_Main <= s_IDLE;
      end
      
      default:
        r_SM_Main <= s_IDLE;
    endcase
  end
  
  assign o_Tx_Active = r_Tx_Active;
  assign o_Tx_Done   = r_Tx_Done;
   
endmodule
