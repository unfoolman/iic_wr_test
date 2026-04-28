`timescale 1ns / 1ps

module tb_iic_ctrl();

logic					sys_clk				;
logic					sys_rst_n			;
logic					w_en_edge			;
logic					r_en_edge			;
logic	[15:0]			word_addr			;
logic	[ 7:0]			w_data				;
logic	[ 7:0]			r_data				;
logic					iic_valid			;
logic					iic_scl				;
wire					iic_sda				;
logic					iic_error			;


iic_ctrl #(
	.SYSTEM_CLK						(50_000_000			),
	.IIC_FREQ						(100_000			),
	.SLAVE_ADDR						(7'b1010_000		),
	.WORD_LENGTH_SET				(1'h0				)		// word length; 1'h0:8bit; 1'h1:16bit
)u_iic_ctrl(
	.sys_clk						(sys_clk			),
	.sys_rst_n						(sys_rst_n			),
	.w_en_edge						(w_en_edge			),		// write enable; high edge valid
	.r_en_edge						(r_en_edge			),		// read enable; high edge valid
	.word_addr						(word_addr			),
	.w_data							(w_data				),
	.r_data							(r_data				),
	.iic_valid						(iic_valid			),		// write or read valid; high valid
	.iic_scl						(iic_scl			),
	.iic_sda						(iic_sda			),
	.iic_error						(iic_error			)
);

initial begin
	sys_clk = 1'h1;
	w_en_edge = 1'h0;
	r_en_edge = 1'h0;
	word_addr = 16'h0;
	w_data = 8'h0;
end

always #10 sys_clk = ~sys_clk;

initial begin
	sys_rst_n <= 1'h0;
	#200;
	sys_rst_n <= 1'h1;
	#200;
	
	iic_w_data (16'haabb,8'haa);
	#200_000;
	iic_r_data (16'haabb);
	#200_000;
	
	iic_w_data (16'haaab,8'hab);
	#200_000;
	iic_r_data (16'habab);
	#200_000;
	
	#200_000;
	$stop;
end

task iic_w_data (
	input		[15:0]	slave_word_addr	,
	input		[ 7:0]	data_in			
);

begin
	w_en_edge <= 1'h0;
	r_en_edge <= 1'h0;
	word_addr <= slave_word_addr;
	w_data <= data_in;
	@(posedge sys_clk);
	w_en_edge <= 1'h1;
	@(posedge sys_clk);
	w_en_edge <= 1'h0;
	@(iic_valid);
end
	
endtask

task iic_r_data (
	input		[15:0]	slave_word_addr
);

begin
	w_en_edge <= 1'h0;
	r_en_edge <= 1'h0;
	word_addr <= slave_word_addr;
	@(posedge sys_clk);
	r_en_edge <= 1'h1;
	@(posedge sys_clk);
	r_en_edge <= 1'h0;
	@(iic_valid);
end
	
endtask

endmodule