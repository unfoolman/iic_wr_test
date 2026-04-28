`timescale 1ns / 1ps

module tb_iic_wr_loop();

logic					sys_clk				;
logic					sys_rst_n			;

logic					iic_scl				;
wire					iic_sda				;
logic					rx_bit_in			;
logic					tx_bit_out			;

iic_wr_loop #(
	.SYSTEM_CLK						(50_000_000			),
	.IIC_FREQ						(100_000			),
	.SLAVE_ADDR						(7'b1010_000		),
	.WORD_LENGTH_SET				(1'h0				),		// word length; 1'h0:8bit; 1'h1:16bit
	.BPS_SPEED						(115200				),
	.RX_BYTE						(1					),		// receive bytes length
	.TX_BYTE						(1					),		// send bytes length
	.STOP_BIT						(1					),		// 1:1bit ; 2:2bit
	.CHECK_EN						(0					),		// 0:off ; 1:on
	.CHECK_PATH						(0					)		// 0:once ; 1:twice
)u_iic_wr_loop(
	.	sys_clk						(sys_clk			),
	.	sys_rst_n					(sys_rst_n			),
	                                 
	.	iic_scl						(iic_scl			),
	.	iic_sda						(iic_sda			),
	.	rx_bit_in					(rx_bit_in			),		// bit_data input
	.	tx_bit_out					(tx_bit_out			)		// bit_data output
);

initial begin
	sys_clk = 1'd1;
	rx_bit_in = 1'd1;
end

always #10 sys_clk = ~sys_clk;

initial begin
	sys_rst_n <= 1'd0;
	#200;
	sys_rst_n <= 1'd1;
	#200_000;
	
	rx_data_task(8'haa,8680);
	#2_000_000;
	rx_data_task(8'h11,8680);
	#2_000_000;
	
	$stop;
end

task rx_data_task(
	input	[ 7:0]				data_in		,
	input	[15:0]				bit_times	
);
	rx_bit_in <= 1'h1;
	@(posedge sys_clk);
	rx_bit_in <= 1'h0;
	#bit_times;
	rx_bit_in <= data_in[0];
	#bit_times;
	rx_bit_in <= data_in[1];
	#bit_times;
	rx_bit_in <= data_in[2];
	#bit_times;
	rx_bit_in <= data_in[3];
	#bit_times;
	rx_bit_in <= data_in[4];
	#bit_times;
	rx_bit_in <= data_in[5];
	#bit_times;
	rx_bit_in <= data_in[6];
	#bit_times;
	rx_bit_in <= data_in[7];
	#bit_times;
	rx_bit_in <= 1'h1;
	#bit_times;
endtask

endmodule