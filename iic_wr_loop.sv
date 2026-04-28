`timescale 1ns / 1ps

module iic_wr_loop #(
	parameter		SYSTEM_CLK		=	50_000_000		,
	parameter		IIC_FREQ		=	100_000			,
	parameter		SLAVE_ADDR		=	7'b1010_000		,
	parameter		WORD_LENGTH_SET	=	1'h0			,		// word length; 1'h0:8bit; 1'h1:16bit
	parameter		BPS_SPEED		=	115200			,
	parameter		RX_BYTE			=	1				,		// receive bytes length
	parameter		TX_BYTE			=	1				,		// send bytes length
	parameter		STOP_BIT		=	1				,		// 1:1bit ; 2:2bit
	parameter		CHECK_EN		=	0				,		// 0:off ; 1:on
	parameter		CHECK_PATH		=	0						// 0:once ; 1:twice
)(
	input	logic					sys_clk				,
	input	logic					sys_rst_n			,
	
	output	logic					iic_scl				,
	inout							iic_sda				,
	input	logic					rx_bit_in			,		// bit_data input
	output	logic					tx_bit_out					// bit_data output
);

logic								rx_valid		;
logic	[RX_BYTE*8-1:0]				rx_data			;

logic								iic_w_en_edge	;
logic								iic_r_en_edge	;
logic	[ 7:0]						iic_w_data		;
logic	[ 7:0]						iic_r_data		;
logic								iic_valid		;

logic								uart_tx_on		;
logic	[ 7:0]						tx_data_out		;

logic								iic_error		;

uart_rx #(
	.SYSTEM_CLK						(SYSTEM_CLK			),		// system clock in
	.BPS_SPEED						(BPS_SPEED			),
	.RX_BYTE						(RX_BYTE			),		// receive bytes length
	.STOP_BIT						(STOP_BIT			),		// 1:1bit ; 2:2bit
	.CHECK_EN						(CHECK_EN			),		// 0:off ; 1:on
	.CHECK_PATH						(CHECK_PATH			)		// 0:once ; 1:twice
)uart_rx_inst(
	.sys_clk						(sys_clk			),
	.sys_rst_n						(sys_rst_n			),
	.uart_rx_on						(1'h1				),		// push on ; high edge valid
	.rx_bit_in						(rx_bit_in			),		// bit_data input
	.rx_valid						(rx_valid			),		// aim data receive finish
	.rx_data						(rx_data			),		// aim data
	.rx_error						(					),
	.rx_busy						(					)	
);

iic_ctrl #(
	.SYSTEM_CLK						(SYSTEM_CLK			),
	.IIC_FREQ						(IIC_FREQ			),
	.SLAVE_ADDR						(SLAVE_ADDR			),
	.WORD_LENGTH_SET				(WORD_LENGTH_SET	)		// word length; 1'h0:8bit; 1'h1:16bit
)iic_ctrl_inst(
	.sys_clk						(sys_clk			),
	.sys_rst_n						(sys_rst_n			),
	.w_en_edge						(iic_w_en_edge		),		// write enable; high edge valid
	.r_en_edge						(iic_r_en_edge		),		// read enable; high edge valid
	.word_addr						(16'h0000			),
	.w_data							(iic_w_data			),
	.r_data							(iic_r_data			),
	.iic_valid						(iic_valid			),		// write or read valid; high valid
	.iic_scl						(iic_scl			),
	.iic_sda						(iic_sda			),
	.iic_error						(iic_error     		),
	.iic_busy						(					)
);

uart_tx #(
	.SYSTEM_CLK						(SYSTEM_CLK			),		// system clock in
	.BPS_SPEED						(BPS_SPEED			),
	.TX_BYTE						(TX_BYTE			),		// send bytes length
	.STOP_BIT						(STOP_BIT			),		// 1:1bit ; 2:2bit
	.CHECK_EN						(CHECK_EN			),		// 0:off ; 1:on
	.CHECK_PATH						(CHECK_PATH			)		// 0:once ; 1:twice
)uart_tx_inst(
	.sys_clk						(sys_clk			),
	.sys_rst_n						(sys_rst_n			),
	.uart_tx_on						(uart_tx_on			),		// push on ; high edge valid
	.tx_data						(tx_data_out		),		// aim data
	.tx_bit_out						(tx_bit_out			),		// bit_data output
	.tx_valid						(					),		// aim data send finish
	.tx_busy						(					)		// high busy ; low ready
);

wr_loop_task wr_loop_task_inst(
	.sys_clk						(sys_clk			),
	.sys_rst_n						(sys_rst_n			),
	.rx_done						(rx_valid			),
	.tx_on_edge						(uart_tx_on			),
	.rx_error						(					),
	.tx_busy						(					),			// high busy ; low ready
	
	.iic_w_en_edge					(iic_w_en_edge		),
	.iic_r_en_edge					(iic_r_en_edge		),
	.iic_done						(iic_valid			),
	.rx_data_in						(rx_data			),
	.tx_data_out					(tx_data_out		),
	.iic_w_data						(iic_w_data			),
	.iic_r_data						(iic_r_data			)
);

ila ila_inst (
	.clk(sys_clk), // input wire clk


	.probe0(iic_scl		), // input wire [0:0]  probe0  
	.probe1(iic_valid	), // input wire [0:0]  probe1 
	.probe2(rx_bit_in	), // input wire [0:0]  probe2 
	.probe3(iic_error	), // input wire [0:0]  probe3 
	.probe4(rx_valid	), // input wire [0:0]  probe4 
	.probe5(tx_data_out	), // input wire [7:0]  probe5 
	.probe6(iic_w_data	), // input wire [7:0]  probe6 
	.probe7(iic_r_data	) // input wire [7:0]  probe7
);

endmodule