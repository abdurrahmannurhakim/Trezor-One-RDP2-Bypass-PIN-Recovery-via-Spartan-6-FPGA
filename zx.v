 //-------------------------------------------------------
 // creator  : Abdurrahman Nurhakim
 // email    : abdurrahmannurhakim@gmail.com
 // purposes : Fault Injection for Trezor Series using FPGA Spartan 6 
 // detail   : Downgrading STM32F204/STM32F405 from RDP2 into RDP0
 //-------------------------------------------------------

`timescale 1ns / 1ps
`include "global_defs.vh"

module main(
    input  wire i_Clock,         // 32 MHz clock input
    input  wire i_Reset,         // Reset input, aktif tinggi
    input  wire glitch_start,		// Button untuk memulai glitch
	 input  wire swdio_in,
	 input  wire command_rx,
	 output wire monitor_rx,
	 output wire monitor_tx,
	 output wire output_swd,
	 output wire glitch_signal,
    output wire power_signal,
	 output wire go_to_bootloader,
	 output wire command_tx,
	 output wire sclk,
	 inout  wire swdio,
	 output  wire status_bootloader
);

    //-------------------------------------------------------
    // 1) Instansiasi PLL untuk mengubah 32 MHz → 128 MHz
    //-------------------------------------------------------
    wire clk_pll;      // Clock output dari PLL (128 MHz)
    wire clk_fb;       // Feedback clock internal
    wire pll_locked;   // Sinyal yang menunjukkan PLL sudah stabil

    // Konfigurasi PLL:
    // Fpfd = Fin / DIVCLK_DIVIDE = 32 MHz / 1 = 32 MHz (dalam rentang 19-500 MHz)
    // Fvco = Fpfd * CLKFBOUT_MULT = 32 MHz * 20 = 640 MHz (dalam rentang 400-1080 MHz)
    // Fout = Fvco / CLKOUT0_DIVIDE = 640 MHz / 5 = 128 MHz
    PLL_ADV #(
        .BANDWIDTH("OPTIMIZED"),
        .CLKIN1_PERIOD(31.25),    // Periode clock input 32 MHz = 31.25 ns
        .DIVCLK_DIVIDE(1),        // Membagi clock input: 32 MHz/1 = 32 MHz
        .CLKFBOUT_MULT(20),       // Mengalikan clock: 32 MHz * 20 = 640 MHz (VCO)
        .CLKOUT0_DIVIDE(5),       // Membagi VCO: 640 MHz / 5 = 128 MHz
        .COMPENSATION("SYSTEM_SYNCHRONOUS")
    ) pll_adv_inst (
        // Input Clock & Reset
        .CLKIN1(i_Clock),       // Masukan clock 32 MHz
        .CLKFBIN(clk_fb),
        .RST(i_Reset),
    
        // Output Clock & Feedback
        .CLKFBOUT(clk_fb),
        .CLKOUT0(clk_pll),      // Output clock 128 MHz
        .LOCKED(pll_locked),
    
        // Port yang tidak digunakan
        .CLKIN2(1'b0),
        .CLKINSEL(1'b1),
        .CLKOUT1(),
        .CLKOUT2(),
        .CLKOUT3(),
        .CLKOUT4(),
        .CLKOUT5()
    );

    //-------------------------------------------------------
    // 2) Parameter Glitch Generator (sama seperti semula)
    //-------------------------------------------------------
	 //parameter BASE_POS		= 379200; //test nukleo
	 //parameter BASE_POS		= 185000; //1.5mS atara v internal dengan internal
	 
	 parameter BASE_POS		= 179200; //1.4
	 //parameter TARGET_POS 	= 26600;
	 //parameter BASE_POS		= 128000; //1ms testing
	 
	 //parameter BASE_POS		= 129900; //1ms testing
	 //parameter TARGET_POS 	= 45500;
	 
	 parameter TARGET_POS 	= 29900;
	 //parameter TARGET_POS 	= 22600;
	 parameter RANGE_GLITCH_VAL_1 = 19228;
	 parameter RANGE_GLITCH_VAL_2 = 19228;
	 parameter KEY_READ_POS = 128000000; //1s;
	 
	 reg [31:0] POS         = BASE_POS + TARGET_POS;  //1.4mS + TARGET_POS
	 reg [31:0] POS_2			= 13312; //100uS
    reg [31:0] REPEAT_GLITCH = 3;
	 //reg [31:0] GLITCH_WIDTH = 75; //700nS--
	 //reg [31:0] GLITCH_WIDTH = 60; //500nS++
	 //reg [31:0] GLITCH_WIDTH = 39; //300nS++
	 //reg [31:0] GLITCH_WIDTH = 20; //150nS++
	 reg [31:0] GLITCH_WIDTH_POWER = 19200; //150uS++
	 reg [31:0] GLITCH_WIDTH = 15; //100nS++
    reg [31:0] RANGE_GLITCH = RANGE_GLITCH_VAL_1; 
	 reg [31:0] RANGE_GLITCH_2 = RANGE_GLITCH_VAL_2; 
	 reg [31:0] UPDATE_RANGE = 100;
    //reg [31:0] MAX_RANGE    = 1000;
	 //reg [31:0] KEY_READ_POS = 29900;
	 reg [31:0] READ_SWD_POSITION = BASE_POS + TARGET_POS + RANGE_GLITCH_VAL_1 + 29900;
	 reg [31:0] READ_BOOT_POSITION = BASE_POS + TARGET_POS + RANGE_GLITCH_VAL_1 + KEY_READ_POS;
    reg [31:0] WAIT_TIME    = 2640000;
	 //reg [31:0] PULSE_SIGNAL = 106560; //833uS or 1200
	 //reg [31:0] PULSE_SIGNAL = 12900; //100uS or 9600
	 //reg [31:0] PULSE_SIGNAL = 13312; //104uS or 9600
	 //reg [31:0] PULSE_SIGNAL = 1111; //8.68uS or 115200
	 reg [31:0] PULSE_SIGNAL = 2223; //17.36uS or 57600
	 reg [31:0] TIMEOUT = 384000000;
	 //reg [31:0] HALF_PULSE = 53280; //106560 / 2;
	 //reg [31:0] HALF_PULSE = 6450; //12900 / 2;
	 //reg [31:0] HALF_PULSE = 6656; //13312 / 2;
	 //reg [31:0] HALF_PULSE = 556; //1111 / 2;
	 reg [31:0] HALF_PULSE = 1111; //2223 / 2;
	 reg [31:0] DELAY_TIME = 8000000; //25ms
	 reg [31:0] TIMEOUT_READ = 128000000; //1s

    //-------------------------------------------------------
    // 3) Register internal & sinyal output (sama seperti semula)
    //-------------------------------------------------------
    reg [31:0] shift_pos = 0;
	 reg [31:0] shift_pos_save = 0;
	 reg [31:0] shift_pos_2 = 0;
	 reg [31:0] shift_pos_save_2 = 0;
    reg [31:0] counter_shift = 0;
	 reg [31:0] save_position_glitch_1 = 0;
	 reg [31:0] save_position_glitch_2 = 0;

    reg start_glitch_command   = 0;
	 reg find_glitch_swd         = 0;
	 reg swd_founded_flag   = 0;
    reg find_glitch_command     = 0;
	 reg found_glitch_state     = 0;
    reg stay_pos_command       = 0;
    reg reset_process_command  = 0;
    reg restart_glitch_process = 0;
    reg buff_glitch = 0;
	 reg buff_glitch_2 = 0;
    reg buff_power  = 0;
	 reg status_glitch_1 = 0;
	 reg start_glitch_2 = 0;
	 reg finish = 0;
	 	 
	 //CHEK RDP1 USING UART
	 reg status_RDP1_UART = 0;
	 //reg read_data_status = 0;
	 reg buff_output_RDP1 = 0;
	 
	 //TX RX untuk glitch kedua
	 reg buff_command_tx = 0;
	 reg buff_status_bootloader  = 0;
	 reg bootloader_activation  = 0;
	 reg bootloader_done_send   = 0;
	 reg parsing_bootloader_ack = 0;
	 reg status_parsing_ack = 0;
	 reg status_parsing_nack = 0;
	 reg glitch_2_start = 0;
	 reg find_glitch_2_position = 0;
	 reg [8:0]  REPEAT_SEND	= 0;
	 reg done_read_status = 0;
	 reg permission_read_rx = 0;
	 
	 //DATA INPUT READER
    reg [0:9] buffer; // Array buffer dengan 10 elemen
	 reg [0:8] buffer_read_boot_ack; // Array buffer dengan 9 elemen (1 start bit)
	 reg [0:8] buffer_read_boot_ack_2; // Array buffer dengan 9 elemen (1 start bit)
	 reg [0:8] buffer_read_boot_ack_3; // Array buffer dengan 9 elemen (1 start bit)
    reg [31:0] i = 0;
	 
	 //SWDIO CHECKER
	 reg status_swd = 0;
	 reg first_flag_swd = 0;
	 reg buff_sclk = 0;
	 reg buff_swdio = 1;
	 reg buff_swdo = 1;
	 reg mode_i_o = 0;
	 reg read_data_status = 0;
	 reg buff_output_swd = 0;
	 
	 //bit parsing
	 reg [7:0] bits;
	 reg [7:0] array_bits;
	 
	 //counter
	 reg [31:0] mode_UART 				 = 0;
	 reg [31:0] counter_array  	    = 0;
	 reg [31:0] counter_waiting  	    = 0;
    reg [31:0] counter_one 		    = 0;
	 reg [31:0] counter_zero 		    = 0;
	 reg [31:0] counter_tx_boot_cek 	 = 0;
	 reg [31:0] counter_rx_boot_cek 	 = 0;
    reg [31:0] counter    			    = 0;
	 reg [31:0] counter_second_glitch = 0;
    reg [31:0] counterButton  	    = 0; 
    reg [31:0] counterDrop   		    = 0;
	 reg [31:0] counterInBootloader   = 0;
	 reg [31:0] countersclk 		    = 0;
	 reg [31:0] counteGotoUART 		 = 0;
	 reg [31:0] counterGotoDFU 	    = 0;
	 reg [31:0] counterswd 			    = 0;
	 reg [31:0] counter_read_hash	    = 0;
	 reg [31:0] counterUART_Timeout 	 = 0;
    reg [31:0] counterUARTtxBootACK  = 0;
	 reg [31:0] counterUARTrxBootACK  = 0;	 
	 

    //-------------------------------------------------------
    // 4) Gunakan clock dari PLL (clk_pll) untuk always block
    //-------------------------------------------------------
    always @(posedge clk_pll or posedge i_Reset) begin
        if (i_Reset) begin
            // Reset semua counter, flags, dan output
				`INIT_DATA_ADDRESS;
            counter             <= 0;
				finish					  <= 0;
            counterButton       <= 0;
            counterDrop         <= 0;
				counterswd			  <= 0;
				countersclk			  <= 0;
				counteGotoUART		  <= 0;
				shift_pos_save		  <= 0;
				shift_pos_save_2	  <= 0;
				swd_founded_flag	  <= 0;
				counterUART_Timeout	  <= 0;
				counterUARTtxBootACK	  <= 0;
				counterUARTrxBootACK	  <= 0;
            start_glitch_command   <= 0;
				counterInBootloader	  <= 0;
            find_glitch_command     <= 0;
            stay_pos_command       <= 0;
            reset_process_command  <= 0;
            restart_glitch_process <= 0;
				bootloader_activation  <= 0;
				bootloader_done_send	  <= 0;
				buffer_read_boot_ack	  <= 9'b0;
				find_glitch_2_position  <= 0;
				save_position_glitch_2 <= 0;
				parsing_bootloader_ack <= 0;
				counter_second_glitch  <= 0;
				counter_tx_boot_cek <= 0;
				counter_rx_boot_cek <= 0;
				read_data_status	 <= 0;
				counter_waiting	 <= 0;
				counterGotoDFU		 <= 0;
            buff_power          <= 0;
            buff_glitch         <= 0;
            shift_pos          <= 0;
            counter_shift      <= 0;
				status_RDP1_UART   <= 0;
				found_glitch_state <= 0;
				buffer 				 <= 10'b0;
				counter_array		 <= 0;
				counter_zero		 <= 0;
				counter_one 		 <= 0;
				status_glitch_1 	 <= 0;
				start_glitch_2		 <= 0;
				status_swd 			 <= 0;
				buff_sclk 			 <= 0;
				buff_swdio    		 <= 1;
				mode_UART    		 <= 0;
				first_flag_swd 		 <= 0;
				glitch_2_start		 <= 0;
				REPEAT_SEND			 <= 0;
				buff_command_tx		 <= 1;
				counter_read_hash  <= 0;
				done_read_status   <= 0;
				counter_tx_boot_cek <= 0;
				counter_rx_boot_cek <= 0;
				status_parsing_ack  <= 0;
				status_parsing_nack <= 0;
        end else begin
				//pendeteksi RDP1 ketika glitch berhasil MENGGUNAKAN SWD
            if (status_swd) begin
                // Pengaturan awal menggunakan counterswd dan first_flag_swd
                if (first_flag_swd == 0) begin
                    if (counterswd >= 10) begin
                        first_flag_swd <= 1;
                        counterswd     <= 0;
                    end else begin
                        buff_sclk <= 1;
                        counterswd <= counterswd + 1;
                    end
                end else if (first_flag_swd == 1 && counterswd >= 10) begin
                    buff_sclk   <= ~buff_sclk;
                    countersclk <= countersclk + 1;
                    counterswd  <= 0;
                    // Jika sudah memasuki mode baca maka, simpan data dari swdio_in
                    if (read_data_status == 1) begin
                        buffer[counter_array] <= swdio_in;
                        counter_array <= counter_array + 1;
                    end else begin
                        buffer        <= 10'b0;
                        counter_array <= 0;
                    end
                end else begin
                    counterswd <= counterswd + 1;
                end

                // --- Integrasi Pengaturan SWDIO/SCLK berdasarkan countersclk ---
                if (countersclk == 106 || countersclk == 107) begin
                    buff_sclk <= 1;
                end else if (countersclk == 108) begin // Data pertama di sini
                    buff_sclk  <= 0;
                    buff_swdio <= 0;
                end else if (countersclk == 110) begin
                    buff_swdio <= 1;
                end else if (countersclk == 118) begin
                    buff_swdio <= 0;
                end else if (countersclk == 122) begin
                    buff_swdio <= 1;
                end else if (countersclk == 130) begin
                    buff_swdio <= 0;
                end else if (countersclk == 134) begin
                    buff_swdio <= 1;
                end else if (countersclk == 250) begin
                    buff_swdio <= 0;
                end else if (countersclk >= 253 && countersclk <= 258) begin
                    buff_sclk <= 1;
                end else if (countersclk == 259) begin
                    buff_sclk  <= 0;
                    buff_swdio <= 1;
                end else if (countersclk == 261) begin
                    buff_swdio <= 0;
                end else if (countersclk == 263) begin
                    buff_swdio <= 1;
                end else if (countersclk == 265) begin
                    buff_swdio <= 0;
                end else if (countersclk == 269) begin
                    buff_swdio <= 1;
                end else if (countersclk == 271) begin
                    buff_swdio <= 0;
                end else if (countersclk == 273) begin
                    buff_swdio <= 1;
                end else if (countersclk == 275) begin
                    buff_sclk <= 1;
                end else if (countersclk == 276) begin
                    mode_i_o        <= 1; // Aktifkan mode input untuk membaca data dari pin SWDIO
                    read_data_status<= 1; // Siap untuk membaca data
                end else if (countersclk >= 400) begin
                    mode_i_o        <= 0; // Reset kembali ke mode output setelah membaca
                    read_data_status<= 0; // Reset status
						  reset_process_command <= 1;
                end

                if (counter_array >= 10 && read_data_status == 1) begin
                    for (i = 0; i < 10; i = i + 1) begin
                        if (buffer[i] == 1'b0)
                            counter_zero <= counter_zero + 1;
                        else if (buffer[i] == 1'b1)
                            counter_one <= counter_one + 1;
                    end

                    if (counter_zero >= 2 && counter_one >= 2) begin
                        counter_array   <= 0;
                        buff_output_swd  <= 1;
								find_glitch_swd  <= 1;
								shift_pos_save  <= shift_pos;
                        counter_zero    <= 0;
                        counter_one     <= 0;
                    end
                end else if (read_data_status == 0) begin
                    counter_array <= 0;
                    counter_zero  <= 0;
                    counter_one   <= 0;				
                end
                // --- Akhir integrasi ---
            end else begin
                buff_sclk       <= 0;
                buff_swdio      <= 1;
                counterswd      <= 0;
                first_flag_swd  <= 0;
                countersclk     <= 0;
                mode_i_o        <= 0; // Reset kembali ke mode output
                read_data_status<= 0; // Reset status
            end
				
				///METODE DETEKSI RDP1 MENGGUNAKAN UART
				if (status_RDP1_UART) begin
					//perhitungan timeout setiap loop
					if (counterUART_Timeout >= TIMEOUT_READ) begin
						counterUART_Timeout <= 0;
						bootloader_activation <= 0;
						reset_process_command <= 1;
					end else begin
						counterUART_Timeout <= counterUART_Timeout + 1;
					end
					
					if (counterUARTtxBootACK >= PULSE_SIGNAL) begin
						if (counter_tx_boot_cek > 11) begin
						   counter_tx_boot_cek <= 0;
						end else begin
						   counter_tx_boot_cek <= counter_tx_boot_cek + 1;
						end
						counterUARTtxBootACK <= 0;
					end else begin
						counterUARTtxBootACK <= counterUARTtxBootACK + 1;
					end
					
					
					if (bootloader_done_send == 0) begin
					   //send 0x7F for command sync 0 11111110 (lsb ->01111111)
						if (counter_tx_boot_cek == 1) begin //start bit
							buff_command_tx <= 0;						
						end else if (counter_tx_boot_cek > 1 && counter_tx_boot_cek <= 8) begin
							buff_command_tx <= 1;							
						end else if (counter_tx_boot_cek == 9) begin
							buff_command_tx <= 0;
						end else if (counter_tx_boot_cek == 10) begin //parity even
							buff_command_tx <= 0 ^ 1 ^ 1 ^ 1 ^ 1 ^ 1 ^ 1 ^ 1;
						end else if (counter_tx_boot_cek == 11) begin //stop bit
							buff_command_tx <= 1;
							bootloader_done_send <= 1;		
							buffer_read_boot_ack 	  <= 9'b0;
							status_parsing_ack  <= 0;
							status_parsing_nack <= 0;	
						end
					end
					//response catcher, response yang harus ditangkap 0x79	
					if (bootloader_done_send == 1) begin
						if (command_rx == 0 && counter_rx_boot_cek == 0) begin //baca start bit pertama
							if (counterUARTrxBootACK >= HALF_PULSE) begin //+-50uS setengah pulsa
								counterUARTrxBootACK <= 0;
								buffer_read_boot_ack[0] <= command_rx;
								counter_rx_boot_cek <= counter_rx_boot_cek + 1;
							end else if (command_rx == 1) begin //jika timer mcu tidak stabil cenderung lebih cepat maka:
								counterUARTrxBootACK <= counterUARTrxBootACK + 1;
							end else begin
								counterUARTrxBootACK <= counterUARTrxBootACK + 1;
							end
						end else if (counter_rx_boot_cek == 1) begin
							if (counterUARTrxBootACK >= PULSE_SIGNAL) begin //+-100uS
								counterUARTrxBootACK <= 0;
								buffer_read_boot_ack[1] <= command_rx;
								counter_rx_boot_cek <= counter_rx_boot_cek + 1;
							end else begin
								counterUARTrxBootACK <= counterUARTrxBootACK + 1;
							end
						end else if (counter_rx_boot_cek == 2) begin
							if (counterUARTrxBootACK >= PULSE_SIGNAL) begin //+-100uS
								counterUARTrxBootACK <= 0;
								buffer_read_boot_ack[2] <= command_rx;
								counter_rx_boot_cek <= counter_rx_boot_cek + 1;
							end else begin
								counterUARTrxBootACK <= counterUARTrxBootACK + 1;
							end	
						end else if (counter_rx_boot_cek == 3) begin
							if (counterUARTrxBootACK >= PULSE_SIGNAL) begin //+-100uS
								counterUARTrxBootACK <= 0;
								buffer_read_boot_ack[3] <= command_rx;
								counter_rx_boot_cek <= counter_rx_boot_cek + 1;
							end else begin
								counterUARTrxBootACK <= counterUARTrxBootACK + 1;
							end
						end else if (counter_rx_boot_cek == 4) begin
							if (counterUARTrxBootACK >= PULSE_SIGNAL) begin //+-100uS
								counterUARTrxBootACK <= 0;
								buffer_read_boot_ack[4] <= command_rx;
								counter_rx_boot_cek <= counter_rx_boot_cek + 1;
							end else begin
								counterUARTrxBootACK <= counterUARTrxBootACK + 1;
							end
						end else if (counter_rx_boot_cek == 5) begin
							if (counterUARTrxBootACK >= PULSE_SIGNAL) begin //+-100uS
								counterUARTrxBootACK <= 0;
								buffer_read_boot_ack[5] <= command_rx;
								counter_rx_boot_cek <= counter_rx_boot_cek + 1;
							end else begin
								counterUARTrxBootACK <= counterUARTrxBootACK + 1;
							end							
						end else if (counter_rx_boot_cek == 6) begin
							if (counterUARTrxBootACK >= PULSE_SIGNAL) begin //+-100uS
								counterUARTrxBootACK <= 0;
								buffer_read_boot_ack[6] <= command_rx;
								counter_rx_boot_cek <= counter_rx_boot_cek + 1;
							end else begin
								counterUARTrxBootACK <= counterUARTrxBootACK + 1;
							end							
						end else if (counter_rx_boot_cek == 7) begin
							if (counterUARTrxBootACK >= PULSE_SIGNAL) begin //+-100uS
								counterUARTrxBootACK <= 0;
								//buff_status_bootloader <= command_rx;
								buffer_read_boot_ack[7] <= command_rx;
								counter_rx_boot_cek <= counter_rx_boot_cek + 1;
							end else begin
								counterUARTrxBootACK <= counterUARTrxBootACK + 1;
							end
						end else if (counter_rx_boot_cek == 8) begin
							if (counterUARTrxBootACK >= PULSE_SIGNAL) begin //+-100uS
								counterUARTrxBootACK <= 0;
								buffer_read_boot_ack[8] <= command_rx;
								counter_rx_boot_cek <= 0;
								parsing_bootloader_ack <= 1;
							end else begin
								counterUARTrxBootACK <= counterUARTrxBootACK + 1;
							end
						end else begin
							counterUARTrxBootACK <= 0;
						end
							
						//parsing data
						if (parsing_bootloader_ack == 1) begin
						   status_parsing_ack <= (buffer_read_boot_ack[0] == 0 && buffer_read_boot_ack[1] == 1 && buffer_read_boot_ack[2] == 0 && 
                     buffer_read_boot_ack[3] == 0 && buffer_read_boot_ack[4] == 1) && (buffer_read_boot_ack[5] == 1 && 
							buffer_read_boot_ack[6] == 1 && buffer_read_boot_ack[7] == 1 && buffer_read_boot_ack[8] == 0);
							
							if (status_parsing_ack == 1) begin
								status_parsing_ack	  <= 0;
								buffer_read_boot_ack 	  <= 9'b0;
								find_glitch_command	  <= 1;
							end
						end
					end
            end
				
				// first glitch
				// ------------------------------------------------------------
            // (Kode glitch generator sama seperti semula, hanya ganti clock)
            // ------------------------------------------------------------
            // Debounce: Perintah start glitch (dari glitch_start)
            if (glitch_start == 1 && finish == 0) begin
                if (counterButton >= (5*DELAY_TIME)) begin
					     counterButton <= 0;
						  if (status_glitch_1 == 0) begin
								start_glitch_command <= 1;
						  end else if (status_glitch_1 == 1) begin
								start_glitch_2 <= 1;
						  end
                end else begin
                    counterButton <= counterButton + 1;
                end
            end
				
            if (start_glitch_command == 1 && status_glitch_1 == 0) begin
                if (reset_process_command == 1) begin
                    if (shift_pos >= RANGE_GLITCH) begin
                        shift_pos <= 0;
                        counter_shift <= 0;
                    end else begin
                        if (stay_pos_command == 0) begin           
                            if (counter_shift >= REPEAT_GLITCH) begin
                                counter_shift <= 0;
                                shift_pos <= shift_pos + 1;
                            end else begin
                                counter_shift <= counter_shift + 1;
                            end
                        end
                     end   
                end			 				 

                // Logika Utama Glitch
					 if (find_glitch_swd == 1 && swd_founded_flag == 0) begin //jika posisi glitch belum ditemukan !!
						 buff_power <= 0;
						 if (counteGotoUART >= (TIMEOUT)) begin
								swd_founded_flag <= 1;
								bootloader_activation <= 0;
								counteGotoUART <= 0;
						 end else begin
								bootloader_activation <= 1;
								counteGotoUART <= counteGotoUART + 1;
						 end
                end else if (find_glitch_command == 1) begin
						  if (counterGotoDFU >= (TIMEOUT)) begin
								counter <= 0;
								buff_power  <= 1;
								counterGotoDFU <= 0;
								buff_glitch <= 0;
								shift_pos   <= 0;
								counter_shift <= 0;
								stay_pos_command <= 0;
								status_glitch_1 <= 1;
								start_glitch_command <= 0; //reset supaya masuk ke glitch kedua
								buff_command_tx <= 1;
								find_glitch_command <= 0;
						   	found_glitch_state <= 1;
								start_glitch_2 <= 1;
								bootloader_activation <= 1;
								//reset semua variable di glitch 2
								status_RDP1_UART <= 0;
								status_parsing_ack  <= 0;
								bootloader_done_send <= 0;
								buffer_read_boot_ack 	<= 9'b0;
								counter_waiting		<= 0;
								counterUARTtxBootACK <= 0;
								counterUARTrxBootACK <= 0;
								counter_tx_boot_cek <= 0;
								counter_rx_boot_cek <= 0;
								bootloader_done_send <= 0;
								parsing_bootloader_ack <= 0;
								buffer_read_boot_ack 	  <= 9'b0;
								counterUART_Timeout <= 0;
								buff_glitch_2			<= 0;
								done_read_status		<= 0;
								REPEAT_SEND <= 0;
								mode_UART <= 0;
						  end else begin
								bootloader_activation <= 0;
								counterGotoDFU <= counterGotoDFU + 1;
						  end
                end else if (restart_glitch_process == 1) begin
                    if (counterDrop >= WAIT_TIME) begin
                        counter  <= 0;
                        buff_power  <= 1;
                        buff_glitch <= 0;
                        restart_glitch_process <= 0;  
                        counterDrop <= 0;								
                    end else begin
                        counterDrop <= counterDrop + 1;
                        buff_power  <= 0;
                        buff_glitch <= 0;
                    end
                end else begin
                    counter <= counter + 1;
                    if (counter == (POS + ((find_glitch_swd == 1) ? shift_pos_save:shift_pos))) begin
                        buff_glitch <= 1;
                        buff_power  <= 1; //GLITCH_WIDTH_POWER
                    end else if (counter == (POS + ((find_glitch_swd == 1) ? shift_pos_save:shift_pos) + GLITCH_WIDTH_POWER)) begin
                        buff_glitch <= 0;
                        buff_power  <= 1;
						  end else if (counter == READ_SWD_POSITION && find_glitch_swd == 0) begin
								status_swd <= 1;
								buff_glitch <= 0;
								buff_power  <= 1;
						  end else if (counter == READ_BOOT_POSITION && find_glitch_swd == 1) begin
								status_RDP1_UART <= 1;
								buff_glitch <= 0;
								buff_power  <= 1;
								buff_command_tx       <= 1;
								//reset semua variable di glitch 2
								status_parsing_ack  <= 0;
								bootloader_done_send <= 0;
								buffer_read_boot_ack 	<= 9'b0;
								counter_waiting		<= 0;
								counterUARTtxBootACK <= 0;
								counterUARTrxBootACK <= 0;
								counter_tx_boot_cek <= 0;
								counter_rx_boot_cek <= 0;
								parsing_bootloader_ack <= 0;
								buffer_read_boot_ack 	  <= 9'b0;
								counterUART_Timeout <= 0;
                    end else if (reset_process_command == 1) begin
                        restart_glitch_process <= 1;
                        buff_power  <= 0;
                        buff_glitch <= 0;
								status_swd <= 0;
								status_RDP1_UART <= 0;
								reset_process_command <= 0;
                    end
                end
            end else if (start_glitch_command == 0 && status_glitch_1 == 0) begin
					 status_RDP1_UART <= 0;
                counter     <= 0;
                buff_power  <= 0;
                buff_glitch <= 0;
                shift_pos   <= 0;
                counter_shift <= 0;
					 reset_process_command <= 0;
					 status_swd <= 0;
					 mode_i_o <= 0;
					 read_data_status<= 0; // Reset status
					 stay_pos_command <= 0;
					 buffer 				<= 10'b0;
            end
				
				//Second glitch
			if (start_glitch_2 == 1 && finish == 0) begin
					buff_power <= 1;
					if (bootloader_activation == 1) begin
						if (counterUARTtxBootACK >= PULSE_SIGNAL) begin//100uS
						   if (counter_tx_boot_cek >= 11) begin
							   counter_tx_boot_cek <= 0;
							end else begin
							   counter_tx_boot_cek <= counter_tx_boot_cek + 1;
							end
							counterUARTtxBootACK <= 0;
						end else begin
							counterUARTtxBootACK <= counterUARTtxBootACK + 1;
						end
						
						///buat timeout
						if (bootloader_activation == 1) begin
							if (counterUART_Timeout >= TIMEOUT) begin
								counterUART_Timeout <= 0;
								if (REPEAT_SEND >= 5) begin //jika chip crash sebelum mode bootloader dan sudah loop sebanyak 5x
									start_glitch_2 <= 0;
									bootloader_activation <= 0;
									start_glitch_command <= 1;
									status_glitch_1 <= 0;
									REPEAT_SEND <= 0;
									mode_UART<=0;
								end else begin
									REPEAT_SEND <= REPEAT_SEND + 1;
									bootloader_done_send <= 0;
									counterUARTtxBootACK <= 0;
									counter_tx_boot_cek <= 0;
								end
							end else begin
								counterUART_Timeout <= counterUART_Timeout + 1;
							end
						end
						
						//Algoritma glitch 2 setelah uart mengirim command
						if (glitch_2_start == 1) begin
							counter_second_glitch <= counter_second_glitch + 1;
							if (counter_second_glitch >= (POS_2 + RANGE_GLITCH_2 + GLITCH_WIDTH)) begin
								save_position_glitch_2 <= POS_2 + shift_pos_2;
								buff_glitch_2 <= 0;
								
								if (shift_pos_2 >= RANGE_GLITCH_2) begin
									shift_pos_2 <= 0;
								end else begin
									shift_pos_2 <= shift_pos_2 + 1;
								end
								glitch_2_start <= 0;
								counter_second_glitch <= 0;
							end else if (counter_second_glitch == (POS_2 + ((find_glitch_2_position == 1) ? shift_pos_save_2:shift_pos_2))) begin
								buff_glitch_2 <= 1;
							end else if (counter_second_glitch == (POS_2 + ((find_glitch_2_position == 1) ? shift_pos_save_2:shift_pos_2) + GLITCH_WIDTH)) begin
								buff_glitch_2 <= 0;
							end
						end else begin
							//buff_status_bootloader <= 0;
							counter_second_glitch <= 0;
						end
							
						//tunggu sampai beberapa waktu untuk mengirim perintah pembacaan flash	
						if (bootloader_done_send == 0 && mode_UART == 0) begin
						   //setelah selesai membaca dan mengulang, harus diambah delay-nya
							counter_tx_boot_cek <= 0;
							counterUART_Timeout <= 0;
							counterUARTtxBootACK <= 0;
							REPEAT_SEND <= 0;
							if (counter_waiting >= (DELAY_TIME)) begin 
								mode_UART <= mode_UART + 1;								
							end else begin
								counter_waiting <= counter_waiting + 1;
							end		
						end else if (bootloader_done_send == 0 && mode_UART == 1) begin // wait 1 siklus
						   //setelah selesai membaca dan mengulang, harus diambah delay-nya
							counterUART_Timeout <= 0;
							counterUARTtxBootACK <= 0;
							REPEAT_SEND <= 0;
							if (counter_waiting >= ((done_read_status==1)? (DELAY_TIME*50) : DELAY_TIME)) begin
								counter_waiting <= 0;
								mode_UART <= mode_UART + 1;
								done_read_status <= 0; //reset status
							end else begin
								counter_waiting <= counter_waiting + 1;
							end
						end else if (bootloader_done_send == 0 && mode_UART == 2) begin // send 0x11
							//send 0x11 for command sync 0 10001000 (lsb ->00010001)
							if (counter_tx_boot_cek == 1) begin //start bit
								buff_command_tx <= 0; 
							end else if (counter_tx_boot_cek == 2) begin
								buff_command_tx <= 1;
							end else if (counter_tx_boot_cek == 3) begin
								buff_command_tx <= 0;
							end else if (counter_tx_boot_cek == 4) begin
								buff_command_tx <= 0;
							end else if (counter_tx_boot_cek == 5) begin
								buff_command_tx <= 0;
							end else if (counter_tx_boot_cek == 6) begin
								buff_command_tx <= 1;
							end else if (counter_tx_boot_cek == 7) begin
								buff_command_tx <= 0;
							end else if (counter_tx_boot_cek == 8) begin
								buff_command_tx <= 0;
							end else if (counter_tx_boot_cek == 9) begin
								buff_command_tx <= 0;
							end else if (counter_tx_boot_cek == 10) begin //parity
								buff_command_tx <= 1 ^ 0 ^ 0 ^ 0 ^ 1 ^ 0 ^ 0 ^ 0;
							end else if (counter_tx_boot_cek == 11) begin //stop bit
								buff_command_tx <= 1;
								counter_tx_boot_cek <= 0;
								mode_UART <= mode_UART + 1; // lanjut ke paragraf command 2
								counterUART_Timeout <= 0;
								REPEAT_SEND <= 0;
							end
						end else if (bootloader_done_send == 0 && mode_UART == 3) begin // wait 1 siklus
							if (counter_waiting >= DELAY_TIME) begin 
								counter_tx_boot_cek <= 0;
								counter_waiting <= 0;
								mode_UART <= mode_UART + 1;
								counterUARTtxBootACK <= 0;
								counterUART_Timeout <= 0;
								REPEAT_SEND <= 0;
							end else begin
								counter_tx_boot_cek <= 0;
								counter_waiting <= counter_waiting + 1;
							end
						end else if (bootloader_done_send == 0 && mode_UART == 4) begin // send	komplement 0xEE
							//send 0x11 for command sync 0 01110111 (lsb ->11101110)
							if (counter_tx_boot_cek == 1) begin //start bit
								buff_command_tx <= 0; 
							end else if (counter_tx_boot_cek == 2) begin
								buff_command_tx <= 0;
							end else if (counter_tx_boot_cek == 3) begin
								buff_command_tx <= 1;
							end else if (counter_tx_boot_cek == 4) begin
								buff_command_tx <= 1;
							end else if (counter_tx_boot_cek == 5) begin
								buff_command_tx <= 1;
							end else if (counter_tx_boot_cek == 6) begin
								buff_command_tx <= 0;
							end else if (counter_tx_boot_cek == 7) begin
								buff_command_tx <= 1;
							end else if (counter_tx_boot_cek == 8) begin
								buff_command_tx <= 1;
							end else if (counter_tx_boot_cek == 9) begin
								buff_command_tx <= 1;
							end else if (counter_tx_boot_cek == 10) begin //parity
								buff_command_tx <= 0 ^ 1 ^ 1 ^ 1 ^ 0 ^ 1 ^ 1 ^ 1;
							end else if (counter_tx_boot_cek == 11) begin //stop bit
								buff_command_tx <= 1;
								bootloader_done_send <= 1; //baca data
								buffer_read_boot_ack 	  <= 9'b0;
								status_parsing_ack  <= 0;
								status_parsing_nack <= 0;
								glitch_2_start <= 1;
								counter_tx_boot_cek <= 0;
							end
						end else if (bootloader_done_send == 0 && mode_UART == 5) begin // wait 1 siklus
							if (counter_waiting >= DELAY_TIME) begin 
								counter_tx_boot_cek <= 0;
								counter_waiting <= 0;
								mode_UART <= mode_UART + 1;
								counterUARTtxBootACK <= 0;
								counterUART_Timeout <= 0;
								REPEAT_SEND <= 0;
							end else begin
								counter_tx_boot_cek <= 0;
								counter_waiting <= counter_waiting + 1;
							end
						end else if (bootloader_done_send == 0 && mode_UART == 6) begin // send	address 
							//send 0x08 for command sync 0 00010000 (lsb ->00001000)
							if (counter_tx_boot_cek == 1) begin //start bit
								buff_command_tx <= 0; 
							end else if (counter_tx_boot_cek == 2) begin
								buff_command_tx <= data_address[counter_read_hash][0][0];
							end else if (counter_tx_boot_cek == 3) begin
								buff_command_tx <= data_address[counter_read_hash][0][1];
							end else if (counter_tx_boot_cek == 4) begin
								buff_command_tx <= data_address[counter_read_hash][0][2];
							end else if (counter_tx_boot_cek == 5) begin
								buff_command_tx <= data_address[counter_read_hash][0][3];
							end else if (counter_tx_boot_cek == 6) begin
								buff_command_tx <= data_address[counter_read_hash][0][4];
							end else if (counter_tx_boot_cek == 7) begin
								buff_command_tx <= data_address[counter_read_hash][0][5];
							end else if (counter_tx_boot_cek == 8) begin
								buff_command_tx <= data_address[counter_read_hash][0][6];
							end else if (counter_tx_boot_cek == 9) begin
								buff_command_tx <= data_address[counter_read_hash][0][7];
							end else if (counter_tx_boot_cek == 10) begin //parity
								buff_command_tx <= data_address[counter_read_hash][0][0] ^ data_address[counter_read_hash][0][1] ^ data_address[counter_read_hash][0][2] ^ data_address[counter_read_hash][0][3] ^ data_address[counter_read_hash][0][4] ^ data_address[counter_read_hash][0][5] ^ data_address[counter_read_hash][0][6] ^ data_address[counter_read_hash][0][7];
							end else if (counter_tx_boot_cek == 11) begin //stop bit
								buff_command_tx <= 1;
								counter_tx_boot_cek <= 0;
								mode_UART <= mode_UART + 1;
							   counterUART_Timeout <= 0;
								REPEAT_SEND <= 0;
							end
						end else if (bootloader_done_send == 0 && mode_UART == 7) begin // wait 1 siklus
							if (counter_waiting >= DELAY_TIME) begin 
								counter_tx_boot_cek <= 0;
								counter_waiting <= 0;
								mode_UART <= mode_UART + 1;
								counterUARTtxBootACK <= 0;
								counterUART_Timeout <= 0;
								REPEAT_SEND <= 0;
							end else begin
								counter_tx_boot_cek <= 0;
								counter_waiting <= counter_waiting + 1;
							end
						end else if (bootloader_done_send == 0 && mode_UART == 8) begin // send	value 0x01
							//send 0x11 for command sync 0 10000000 (lsb ->00000001)
							if (counter_tx_boot_cek == 1) begin //start bit
								buff_command_tx <= 0; 
							end else if (counter_tx_boot_cek == 2) begin
								buff_command_tx <= data_address[counter_read_hash][1][0];
							end else if (counter_tx_boot_cek == 3) begin
								buff_command_tx <= data_address[counter_read_hash][1][1];
							end else if (counter_tx_boot_cek == 4) begin
								buff_command_tx <= data_address[counter_read_hash][1][2];
							end else if (counter_tx_boot_cek == 5) begin
								buff_command_tx <= data_address[counter_read_hash][1][3];
							end else if (counter_tx_boot_cek == 6) begin
								buff_command_tx <= data_address[counter_read_hash][1][4];
							end else if (counter_tx_boot_cek == 7) begin
								buff_command_tx <= data_address[counter_read_hash][1][5];
							end else if (counter_tx_boot_cek == 8) begin
								buff_command_tx <= data_address[counter_read_hash][1][6];
							end else if (counter_tx_boot_cek == 9) begin
								buff_command_tx <= data_address[counter_read_hash][1][7];
							end else if (counter_tx_boot_cek == 10) begin //parity
								buff_command_tx <= data_address[counter_read_hash][1][0] ^ data_address[counter_read_hash][1][1] ^ data_address[counter_read_hash][1][2] ^ data_address[counter_read_hash][1][3] ^ data_address[counter_read_hash][1][4] ^ data_address[counter_read_hash][1][5] ^ data_address[counter_read_hash][1][6] ^ data_address[counter_read_hash][1][7];
							end else if (counter_tx_boot_cek == 11) begin //stop bit
								buff_command_tx <= 1;
								counter_tx_boot_cek <= 0;
								mode_UART <= mode_UART + 1;
								counterUART_Timeout <= 0;
								REPEAT_SEND <= 0;
							end
						end else if (bootloader_done_send == 0 && mode_UART == 9) begin // wait 1 siklus
							if (counter_waiting >= DELAY_TIME) begin 
								counter_tx_boot_cek <= 0;
								counter_waiting <= 0;
								counterUARTtxBootACK <= 0;
								mode_UART <= mode_UART + 1;
								counterUART_Timeout <= 0;
								REPEAT_SEND <= 0;
							end else begin
								counter_tx_boot_cek <= 0;
								counter_waiting <= counter_waiting + 1;
							end
						end else if (bootloader_done_send == 0 && mode_UART == 10) begin // send	value 0x00
							//send 0x11 for command sync 0 10000000 (lsb ->000000010)
							if (counter_tx_boot_cek == 1) begin //start bit
								buff_command_tx <= 0; 
							end else if (counter_tx_boot_cek == 2) begin
								buff_command_tx <= data_address[counter_read_hash][2][0];
							end else if (counter_tx_boot_cek == 3) begin
								buff_command_tx <= data_address[counter_read_hash][2][1];
							end else if (counter_tx_boot_cek == 4) begin
								buff_command_tx <= data_address[counter_read_hash][2][2];
							end else if (counter_tx_boot_cek == 5) begin
								buff_command_tx <= data_address[counter_read_hash][2][3];
							end else if (counter_tx_boot_cek == 6) begin
								buff_command_tx <= data_address[counter_read_hash][2][4];
							end else if (counter_tx_boot_cek == 7) begin
								buff_command_tx <= data_address[counter_read_hash][2][5];
							end else if (counter_tx_boot_cek == 8) begin
								buff_command_tx <= data_address[counter_read_hash][2][6];
							end else if (counter_tx_boot_cek == 9) begin
								buff_command_tx <= data_address[counter_read_hash][2][7];
							end else if (counter_tx_boot_cek == 10) begin //parity
								buff_command_tx <= data_address[counter_read_hash][2][0] ^ data_address[counter_read_hash][2][1] ^ data_address[counter_read_hash][2][2] ^ data_address[counter_read_hash][2][3] ^ data_address[counter_read_hash][2][4] ^ data_address[counter_read_hash][2][5] ^ data_address[counter_read_hash][2][6] ^ data_address[counter_read_hash][2][7];
							end else if (counter_tx_boot_cek == 11) begin //stop bit
								buff_command_tx <= 1;
								counter_tx_boot_cek <= 0;
								mode_UART <= mode_UART + 1;
								counterUART_Timeout <= 0;
								REPEAT_SEND <= 0;
							end
						end else if (bootloader_done_send == 0 && mode_UART == 11) begin // wait 1 siklus
							if (counter_waiting >= DELAY_TIME) begin 
								counter_tx_boot_cek <= 0;
								counter_waiting <= 0;
								counterUARTtxBootACK <= 0;
								mode_UART <= mode_UART + 1;
								counterUART_Timeout <= 0;
								REPEAT_SEND <= 0;
							end else begin
								counter_tx_boot_cek <= 0;
								counter_waiting <= counter_waiting + 1;
							end
						end else if (bootloader_done_send == 0 && mode_UART == 12) begin // send	value 0x00
							//send 0x11 for command sync 0 00000000 (lsb ->00000000)
							if (counter_tx_boot_cek == 1) begin //start bit
								buff_command_tx <= 0; 
							end else if (counter_tx_boot_cek == 2) begin
								buff_command_tx <= data_address[counter_read_hash][3][0];
							end else if (counter_tx_boot_cek == 3) begin
								buff_command_tx <= data_address[counter_read_hash][3][1];
							end else if (counter_tx_boot_cek == 4) begin
								buff_command_tx <= data_address[counter_read_hash][3][2];
							end else if (counter_tx_boot_cek == 5) begin
								buff_command_tx <= data_address[counter_read_hash][3][3];
							end else if (counter_tx_boot_cek == 6) begin
								buff_command_tx <= data_address[counter_read_hash][3][4];
							end else if (counter_tx_boot_cek == 7) begin
								buff_command_tx <= data_address[counter_read_hash][3][5];
							end else if (counter_tx_boot_cek == 8) begin
								buff_command_tx <= data_address[counter_read_hash][3][6];
							end else if (counter_tx_boot_cek == 9) begin
								buff_command_tx <= data_address[counter_read_hash][3][7];
						   end else if (counter_tx_boot_cek == 10) begin //parity
								buff_command_tx <= data_address[counter_read_hash][3][0] ^ data_address[counter_read_hash][3][1] ^ data_address[counter_read_hash][3][2] ^ data_address[counter_read_hash][3][3] ^ data_address[counter_read_hash][3][4] ^ data_address[counter_read_hash][3][5] ^ data_address[counter_read_hash][3][6] ^ data_address[counter_read_hash][3][7];
							end else if (counter_tx_boot_cek == 11) begin //stop bit
								buff_command_tx <= 1;
								counter_tx_boot_cek <= 0;
								mode_UART <= mode_UART + 1;
								counterUART_Timeout <= 0;
								REPEAT_SEND <= 0;
							end
						end else if (bootloader_done_send == 0 && mode_UART == 13) begin // wait 1 siklus
							if (counter_waiting >= DELAY_TIME) begin 
								counter_tx_boot_cek <= 0;
								counter_waiting <= 0;
								counterUARTtxBootACK <= 0;
								mode_UART <= mode_UART + 1;
								counterUART_Timeout <= 0;
								REPEAT_SEND <= 0;
							end else begin
								counter_tx_boot_cek <= 0;
								counter_waiting <= counter_waiting + 1;
							end
						end else if (bootloader_done_send == 0 && mode_UART == 14) begin // send	komplement 0x09
							//send 0x11 for command sync 0 10010000 (lsb ->00001001)
							if (counter_tx_boot_cek == 1) begin //start bit
								buff_command_tx <= 0; 
							end else if (counter_tx_boot_cek == 2) begin
								buff_command_tx <= data_address[counter_read_hash][4][0];
							end else if (counter_tx_boot_cek == 3) begin
								buff_command_tx <= data_address[counter_read_hash][4][1];
							end else if (counter_tx_boot_cek == 4) begin
								buff_command_tx <= data_address[counter_read_hash][4][2];
							end else if (counter_tx_boot_cek == 5) begin
								buff_command_tx <= data_address[counter_read_hash][4][3];
							end else if (counter_tx_boot_cek == 6) begin
								buff_command_tx <= data_address[counter_read_hash][4][4];
							end else if (counter_tx_boot_cek == 7) begin
								buff_command_tx <= data_address[counter_read_hash][4][5];
							end else if (counter_tx_boot_cek == 8) begin
								buff_command_tx <= data_address[counter_read_hash][4][6];
							end else if (counter_tx_boot_cek == 9) begin
								buff_command_tx <= data_address[counter_read_hash][4][7];
							end else if (counter_tx_boot_cek == 10) begin //parity
								buff_command_tx <= data_address[counter_read_hash][4][0] ^ data_address[counter_read_hash][4][1] ^ data_address[counter_read_hash][4][2] ^ data_address[counter_read_hash][4][3] ^ data_address[counter_read_hash][4][4] ^ data_address[counter_read_hash][4][5] ^ data_address[counter_read_hash][4][6] ^ data_address[counter_read_hash][4][7];
							end else if (counter_tx_boot_cek == 11) begin //stop bit
								buff_command_tx <= 1;
								bootloader_done_send <= 1; //baca data
							   buffer_read_boot_ack 	  <= 9'b0;
								status_parsing_ack  <= 0;
								status_parsing_nack <= 0;
								counter_tx_boot_cek <= 0;
							end
						end else if (bootloader_done_send == 0 && mode_UART == 15) begin // wait 1 siklus
							if (counter_waiting >= DELAY_TIME) begin 
								counter_tx_boot_cek <= 0;
								counter_waiting <= 0;
								counterUARTtxBootACK <= 0;
								mode_UART <= mode_UART + 1;
								counterUART_Timeout <= 0;
								REPEAT_SEND <= 0;
							end else begin
								counter_tx_boot_cek <= 0;
								counter_waiting <= counter_waiting + 1;
							end
						end else if (bootloader_done_send == 0 && mode_UART == 16) begin // send jumlah byte (max 256)
							//send 0x11 for command sync 0 11111111 (lsb ->11111111)
							if (counter_tx_boot_cek == 1) begin //start bit
								buff_command_tx <= 0; 
							end else if (counter_tx_boot_cek == 2) begin
								buff_command_tx <= 1;
							end else if (counter_tx_boot_cek == 3) begin
								buff_command_tx <= 1;
							end else if (counter_tx_boot_cek == 4) begin
								buff_command_tx <= 1;
							end else if (counter_tx_boot_cek == 5) begin
								buff_command_tx <= 1;
							end else if (counter_tx_boot_cek == 6) begin
								buff_command_tx <= 1;
							end else if (counter_tx_boot_cek == 7) begin
								buff_command_tx <= 1;
							end else if (counter_tx_boot_cek == 8) begin
								buff_command_tx <= 1;
							end else if (counter_tx_boot_cek == 9) begin
								buff_command_tx <= 1;
							end else if (counter_tx_boot_cek == 10) begin //parity
								buff_command_tx <= 1 ^ 1 ^ 1 ^ 1 ^ 1 ^ 1 ^ 1 ^ 1;
							end else if (counter_tx_boot_cek == 11) begin //stop bit
								buff_command_tx <= 1;
								counter_tx_boot_cek <= 0;
								mode_UART <= mode_UART + 1;
								counterUART_Timeout <= 0;
								REPEAT_SEND <= 0;
							end
						end else if (bootloader_done_send == 0 && mode_UART == 17) begin // wait 1 siklus
							if (counter_waiting >= DELAY_TIME) begin 
								counter_tx_boot_cek <= 0;
								counter_waiting <= 0;
								counterUARTtxBootACK <= 0;
								mode_UART <= mode_UART + 1;
								counterUART_Timeout <= 0;
								REPEAT_SEND <= 0;
							end else begin
								counter_tx_boot_cek <= 0;
								counter_waiting <= counter_waiting + 1;
							end
						end else if (bootloader_done_send == 0 && mode_UART == 18) begin // send komplement 0x00
							//send 0x11 for command sync 0 00000000 (lsb ->00000000)
							if (counter_tx_boot_cek == 1) begin //start bit
								buff_command_tx <= 0; 
							end else if (counter_tx_boot_cek == 2) begin
								buff_command_tx <= 0;
							end else if (counter_tx_boot_cek == 3) begin
								buff_command_tx <= 0;
							end else if (counter_tx_boot_cek == 4) begin
								buff_command_tx <= 0;
							end else if (counter_tx_boot_cek == 5) begin
								buff_command_tx <= 0;
							end else if (counter_tx_boot_cek == 6) begin
								buff_command_tx <= 0;
							end else if (counter_tx_boot_cek == 7) begin
								buff_command_tx <= 0;
							end else if (counter_tx_boot_cek == 8) begin
								buff_command_tx <= 0;
							end else if (counter_tx_boot_cek == 9) begin
								buff_command_tx <= 0;
							end else if (counter_tx_boot_cek == 10) begin //parity
								buff_command_tx <= 0 ^ 0 ^ 0 ^ 0 ^ 0 ^ 0 ^ 0 ^ 0;
							end else if (counter_tx_boot_cek == 11) begin //stop bit
								buff_command_tx <= 1;
								bootloader_done_send <= 1; //baca data
								buffer_read_boot_ack 	  <= 9'b0;
								status_parsing_ack  <= 0;
								status_parsing_nack <= 0;
								counter_tx_boot_cek <= 0;
								counterUARTtxBootACK <= 0;
								counterUART_Timeout <= 0;
								REPEAT_SEND <= 0;								
							end
						end
						
						//response catcher, response yang harus ditangkap 0x79
						if (bootloader_done_send == 1) begin
							if (command_rx == 0 && counter_rx_boot_cek == 0) begin //baca start bit pertama
								if (counterUARTrxBootACK >= HALF_PULSE) begin //+-50uS setengah pulsa
									counterUARTrxBootACK <= 0;
									buffer_read_boot_ack[0] <= command_rx;
									counter_rx_boot_cek <= counter_rx_boot_cek + 1;
								end else if (command_rx == 1) begin //jika timer mcu tidak stabil cenderung lebih cepat maka:
									counterUARTrxBootACK <= counterUARTrxBootACK + 1;
								end else begin
									counterUARTrxBootACK <= counterUARTrxBootACK + 1;
								end
							end else if (counter_rx_boot_cek == 1) begin
								if (counterUARTrxBootACK >= PULSE_SIGNAL) begin //+-100uS
									counterUARTrxBootACK <= 0;
									buffer_read_boot_ack[1] <= command_rx;
									counter_rx_boot_cek <= counter_rx_boot_cek + 1;
								end else begin
									counterUARTrxBootACK <= counterUARTrxBootACK + 1;
								end
							end else if (counter_rx_boot_cek == 2) begin
								if (counterUARTrxBootACK >= PULSE_SIGNAL) begin //+-100uS
									counterUARTrxBootACK <= 0;
									buffer_read_boot_ack[2] <= command_rx;
									counter_rx_boot_cek <= counter_rx_boot_cek + 1;
								end else begin
									counterUARTrxBootACK <= counterUARTrxBootACK + 1;
								end	
							end else if (counter_rx_boot_cek == 3) begin
								if (counterUARTrxBootACK >= PULSE_SIGNAL) begin //+-100uS
									counterUARTrxBootACK <= 0;
									buffer_read_boot_ack[3] <= command_rx;
									counter_rx_boot_cek <= counter_rx_boot_cek + 1;
								end else begin
									counterUARTrxBootACK <= counterUARTrxBootACK + 1;
								end
							end else if (counter_rx_boot_cek == 4) begin
								if (counterUARTrxBootACK >= PULSE_SIGNAL) begin //+-100uS
									counterUARTrxBootACK <= 0;
									buffer_read_boot_ack[4] <= command_rx;
									counter_rx_boot_cek <= counter_rx_boot_cek + 1;
								end else begin
									counterUARTrxBootACK <= counterUARTrxBootACK + 1;
								end
							end else if (counter_rx_boot_cek == 5) begin
								if (counterUARTrxBootACK >= PULSE_SIGNAL) begin //+-100uS
									counterUARTrxBootACK <= 0;
									buffer_read_boot_ack[5] <= command_rx;
									counter_rx_boot_cek <= counter_rx_boot_cek + 1;
								end else begin
									counterUARTrxBootACK <= counterUARTrxBootACK + 1;
								end							
							end else if (counter_rx_boot_cek == 6) begin
								if (counterUARTrxBootACK >= PULSE_SIGNAL) begin //+-100uS
									counterUARTrxBootACK <= 0;
									buffer_read_boot_ack[6] <= command_rx;
									counter_rx_boot_cek <= counter_rx_boot_cek + 1;
								end else begin
									counterUARTrxBootACK <= counterUARTrxBootACK + 1;
								end							
							end else if (counter_rx_boot_cek == 7) begin
								if (counterUARTrxBootACK >= PULSE_SIGNAL) begin //+-100uS
									counterUARTrxBootACK <= 0;
									//buff_status_bootloader <= command_rx;
									buffer_read_boot_ack[7] <= command_rx;
									counter_rx_boot_cek <= counter_rx_boot_cek + 1;
								end else begin
									counterUARTrxBootACK <= counterUARTrxBootACK + 1;
								end
							end else if (counter_rx_boot_cek == 8) begin
								if (counterUARTrxBootACK >= PULSE_SIGNAL) begin //+-100uS
									counterUARTrxBootACK <= 0;
									buffer_read_boot_ack[8] <= command_rx;
									counter_rx_boot_cek <= 0;
									parsing_bootloader_ack <= 1;
								end else begin
									counterUARTrxBootACK <= counterUARTrxBootACK + 1;
								end
							end else begin
								counterUARTrxBootACK <= 0;
							end
							
							//
							if (parsing_bootloader_ack == 1) begin
							   status_parsing_ack <= (buffer_read_boot_ack[0] == 0 && buffer_read_boot_ack[1] == 1 && buffer_read_boot_ack[2] == 0 && 
                        buffer_read_boot_ack[3] == 0 && buffer_read_boot_ack[4] == 1) && (buffer_read_boot_ack[5] == 1 && 
								buffer_read_boot_ack[6] == 1 && buffer_read_boot_ack[7] == 1 && buffer_read_boot_ack[8] == 0);
								
								status_parsing_nack <= (buffer_read_boot_ack[0] == 0 && buffer_read_boot_ack[1] == 1 && buffer_read_boot_ack[2] == 1 && 
                        buffer_read_boot_ack[3] == 1 && buffer_read_boot_ack[4] == 1) && (buffer_read_boot_ack[5] == 1 && 
								buffer_read_boot_ack[6] == 0 && buffer_read_boot_ack[7] == 0 && buffer_read_boot_ack[8] == 0);
								
								
								if (status_parsing_ack == 1) begin
									bootloader_done_send <= 0;
									buffer_read_boot_ack	<= 9'b0;
									if (mode_UART >= 18) begin //berhasil membaca data !!!!
										done_read_status <= 1;
										if (counter_read_hash > 17) begin
										   counter_read_hash <= 0;
											glitch_2_start <= 0; //matikan glitch
											buff_glitch 	<= 0;
											buff_glitch_2 <= 0;
											finish			   <= 1;
											buff_status_bootloader <= 1;
										end else begin
										   mode_UART <= 0;
										   counter_read_hash <= counter_read_hash + 1;
										   //save_position_glitch_2 <= POS_2 + shift_pos_2 - UPDATE_RANGE;
										   //POS_2 <= save_position_glitch_2;
										   //RANGE_GLITCH_2 <= UPDATE_RANGE * 2;
										end
										
										///simpan posisi glitch terakhir
										if (find_glitch_2_position == 0) begin
											find_glitch_2_position <= 1;
											shift_pos_save_2 <= shift_pos_2;
										end
							
									end else begin	
										mode_UART <= mode_UART + 1;
									end
								   
									parsing_bootloader_ack <= 0;
									status_parsing_ack	<= 0;
									counterUART_Timeout <= 0;
									REPEAT_SEND <= 0;
								end else if (status_parsing_nack == 1) begin
									bootloader_done_send <= 0;
									save_position_glitch_2 <= 0;
									buffer_read_boot_ack	<= 9'b0;
									
									if (mode_UART >= 4) begin
										mode_UART <= 0; //ulangi siklus sampai berhasil dapat ack
									end
									
									parsing_bootloader_ack <= 0;
									status_parsing_nack	<= 0;
									counterUART_Timeout <= 0;
									REPEAT_SEND <= 0;
								end								
							end	
							
						end
					end
				end
        end
    end
	 
	 //update nilai array bits
	 

    // Output glitch & reset
    assign glitch_signal = (start_glitch_2 == 0) ? buff_glitch : buff_glitch_2;
    assign power_signal  = buff_power;
	 assign sclk = buff_sclk;
	 assign swdio = (mode_i_o == 0) ? buff_swdio : 1'bz; //jika mode_i_o = 0 maka yang dibaca sinyal output, jika tidak maka 
	 assign output_swd = bootloader_activation;
	 assign go_to_bootloader = 1'b1;; //always high untuk auto masuk ke bootloader internal (operating system mcu)
	 assign command_tx = buff_command_tx; //output command tx untuk glitch kedua
	 assign status_bootloader = buff_status_bootloader;
	 assign monitor_tx = command_rx;
	 assign monitor_rx = command_rx;
	 //assign monitor_rx = (mode_UART>=18) ? command_rx : 1;

endmodule

