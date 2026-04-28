`timescale 1ns / 1ps

module wr_loop_task(
	input	logic				sys_clk		,
	input	logic				sys_rst_n	,
	input	logic				rx_done		,
	output	logic				tx_on_edge	,
	input	logic				rx_error	,
	input	logic				tx_busy		,			// high busy ; low ready
	
	output	logic				iic_w_en_edge	,
	output	logic				iic_r_en_edge	,
	input	logic				iic_done	,
	input	logic	[ 7:0]		rx_data_in	,
	output	logic	[ 7:0]		tx_data_out	,
	output	logic	[ 7:0]		iic_w_data	,
	input	logic	[ 7:0]		iic_r_data	
);

localparam						WAIT_CNT_MAX	=	20'd500_000;

logic		[ 3:0]				state		;
logic		[19:0]				wait_cnt	;

localparam						IDLE		=	'h0;
localparam						W_READY		=	'h1;
localparam						W_DONE		=	'h2;
localparam						WAIT		=	'h3;
localparam						R_READY		=	'h4;
localparam						R_DONE		=	'h5;

always_ff @(posedge sys_clk or negedge sys_rst_n)begin
	if(!sys_rst_n)begin
		state <= IDLE;
		wait_cnt <= 'h0;
		iic_w_en_edge <= 'h0;
		iic_r_en_edge <= 'h0;
		iic_w_data <= 'h0;
		tx_on_edge <= 'h0;
		tx_data_out <= 'h0;
	end else begin
		tx_on_edge <= 'h0;
		case(state)
			IDLE		:begin
				state <= W_READY;
			end
			W_READY		:begin
				if(rx_done)begin
					iic_w_en_edge <= 'h1;
					iic_r_en_edge <= 'h0;
					iic_w_data <= rx_data_in;
					state <= W_DONE;
				end
			end
			W_DONE		:begin
				iic_w_en_edge <= 'h0;
				iic_r_en_edge <= 'h0;
				if(iic_done)begin
					wait_cnt <= 'h0;
					state <= WAIT;
				end
			end
			WAIT		:begin
				if(wait_cnt == WAIT_CNT_MAX - 1'h1)begin
					state <= R_READY;
					wait_cnt <= 'h0;
				end else begin
					wait_cnt <= wait_cnt + 1'h1;
				end
			end
			R_READY		:begin
				iic_w_en_edge <= 'h0;
				iic_r_en_edge <= 'h1;
				state <= R_DONE;
			end
			R_DONE		:begin
				iic_w_en_edge <= 'h0;
				iic_r_en_edge <= 'h0;
				if(iic_done)begin
					tx_on_edge <= 'h1;
					tx_data_out <= iic_r_data;
					state <= IDLE;
				end
			end
			default:begin
				state <= IDLE;
			end
		endcase
	end
end

endmodule