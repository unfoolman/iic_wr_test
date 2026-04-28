`timescale 1ns / 1ps

module iic_ctrl #(
	parameter		SYSTEM_CLK		=	50_000_000		,
	parameter		IIC_FREQ		=	100_000			,
	parameter		SLAVE_ADDR		=	7'b1010_000		,
	parameter		WORD_LENGTH_SET	=	1'h1					// word length; 1'h0:8bit; 1'h1:16bit
)(
	input	logic					sys_clk				,
	input	logic					sys_rst_n			,
	input	logic					w_en_edge			,		// write enable; high edge valid
	input	logic					r_en_edge			,		// read enable; high edge valid
	input	logic	[15:0]			word_addr			,
	input	logic	[ 7:0]			w_data				,
	output	logic	[ 7:0]			r_data				,
	output	logic					iic_valid			,		// write or read valid; high valid
	output	logic					iic_scl				,
	inout							iic_sda				,
	output	logic					iic_error			,
	output	logic					iic_busy			
);

localparam			IIC_BPS_CNT		=	(SYSTEM_CLK / IIC_FREQ)>>1'h1;
localparam			SLAVE_ADDR_W	=	{SLAVE_ADDR,1'h0}		;
localparam			SLAVE_ADDR_R	=	{SLAVE_ADDR,1'h1}		;

logic				w_en_sync	[0:1]	;
logic				r_en_sync	[0:1]	;
logic				w_en_pose			;
logic				r_en_pose			;
logic				w_work_en			;
logic				r_work_en			;
logic				iic_start			;
logic	[11:0]		bps_cnt				;
logic	[11:0]		bps_half_cnt		;
logic	[ 7:0]		iic_bit_cnt			;
logic	[ 7:0]		bit_cnt				;
logic				bit_enable_flag		;		// high valid
logic				sda_ctrl			;
logic				sda_out				;
logic				sda_in				;
logic	[ 7:0]		r_data_reg			;

assign iic_sda = sda_ctrl ? sda_out : 1'dz	;
assign sda_in = iic_sda;

always_ff @(posedge sys_clk or negedge sys_rst_n)begin
	if(!sys_rst_n)begin
		w_en_sync[0] <= 1'h0;
		w_en_sync[1] <= 1'h0;
		r_en_sync[0] <= 1'h0;
		r_en_sync[1] <= 1'h0;
	end else begin
		w_en_sync[0] <= w_en_edge;
		w_en_sync[1] <= w_en_sync[0];
		r_en_sync[0] <= r_en_edge;
		r_en_sync[1] <= r_en_sync[0];
	end
end

assign w_en_pose = (w_en_sync[0]) && (~w_en_sync[1]);
assign r_en_pose = (r_en_sync[0]) && (~r_en_sync[1]);

always_ff @(posedge sys_clk or negedge sys_rst_n)begin
	if(!sys_rst_n)begin
		iic_start <= 1'h0;
		w_work_en <= 1'h0;
		r_work_en <= 1'h0;
	end else if(w_en_pose || r_en_pose)begin
		iic_start <= 1'h1;
		if(w_en_pose)begin
			w_work_en <= 1'h1;
		end else begin
			r_work_en <= 1'h1;
		end
	end else if(iic_valid)begin
		iic_start <= 1'h0;
		w_work_en <= 1'h0;
		r_work_en <= 1'h0;
	end
end

always_ff @(posedge sys_clk or negedge sys_rst_n)begin
	if(!sys_rst_n)begin
		bps_cnt <= 'h0;
	end else if(iic_start)begin
		if(bps_cnt == IIC_BPS_CNT-1'h1)begin
			bps_cnt <= 'h0;
		end else begin
			bps_cnt <= bps_cnt + 1'h1;
		end
	end else begin
		bps_cnt <= 1'h0;
	end
end

always_ff @(posedge sys_clk or negedge sys_rst_n)begin
	if(!sys_rst_n)begin
		bps_half_cnt <= 'h0;
	end else if(iic_start)begin
		if(bps_cnt == (IIC_BPS_CNT>>1'h1)-1'h1)begin
			bps_half_cnt <= 'h0;
		end else begin
			bps_half_cnt <= bps_half_cnt + 1'h1;
		end
	end else begin
		bps_half_cnt <= 1'h0;
	end
end

always_ff @(posedge sys_clk or negedge sys_rst_n)begin
	if(!sys_rst_n)begin
		iic_scl <= 1'h1;
	end else if(iic_start && (iic_bit_cnt > 2'h2))begin
		if(bps_half_cnt == (IIC_BPS_CNT>>1'h1)-1'h1)begin
			iic_scl <= ~iic_scl;
		end else begin
			iic_scl <= iic_scl;
		end
	end else begin
		iic_scl <= 1'h1;
	end
end

always_ff @(posedge sys_clk or negedge sys_rst_n)begin
	if(!sys_rst_n)begin
		iic_valid <= 1'h0;
		iic_error <= 1'h0;
		iic_bit_cnt <= 'h0;
		bit_cnt <= 'h0;
		bit_enable_flag <= 'h0;
		sda_ctrl <= 'h1;
		sda_out <= 'h1;
		r_data_reg <= 8'haa;
	end else if(iic_start)begin
		iic_valid <= 1'h0;
		iic_error <= 1'h0;
		if(bps_cnt == (IIC_BPS_CNT>>2)-1'h1)begin
			case(iic_bit_cnt)
				8'd0:begin
					sda_ctrl <= 'h1;
					sda_out <= 'h1;
					iic_bit_cnt <= iic_bit_cnt + 1'd1;
				end
				
				8'd1:begin
					sda_ctrl <= 'h1;
					sda_out <= 'h1;
					iic_bit_cnt <= iic_bit_cnt + 1'd1;
				end
				
				8'd2:begin
					bit_cnt <= 'h0;
					bit_enable_flag <= 'h1;
					sda_ctrl <= 'h1;
					sda_out <= 'h0;
					iic_bit_cnt <= iic_bit_cnt + 1'd1;
				end
				
				8'd3:begin
					sda_ctrl <= 'h1;
					bit_enable_flag <= ~bit_enable_flag;
					if(bit_enable_flag)begin
						if(bit_cnt <= 'h7)begin
							sda_out <= SLAVE_ADDR_W['h7-bit_cnt];
						end
						if(bit_cnt == 'h8)begin
							bit_cnt <= 'h0;
						end else begin
							bit_cnt <= bit_cnt + 1'd1;
						end
					end else begin
						if(bit_cnt == 'h8)begin
							bit_enable_flag <= 'h1;
							iic_bit_cnt <= iic_bit_cnt + 1'd1;
						end
					end
				end
				
				8'd4:begin
					if(bit_enable_flag)begin
						bit_cnt <= 'h0;
						sda_ctrl <= 'h0;
						sda_out <= 'h1;
						bit_enable_flag <= ~bit_enable_flag;
					end else begin
						if(sda_in)begin
							iic_error <= 1'h1;
						end
						bit_enable_flag <= 1'h1;
						iic_bit_cnt <= WORD_LENGTH_SET ? (iic_bit_cnt + 1'h1) : 8'd7;
					end
				end
				
				8'd5:begin
					sda_ctrl <= 'h1;
					bit_enable_flag <= ~bit_enable_flag;
					if(bit_enable_flag)begin
						if(bit_cnt <= 'h7)begin
							sda_out <= word_addr['d15-bit_cnt];
						end
						if(bit_cnt == 'h8)begin
							bit_cnt <= 'h0;
						end else begin
							bit_cnt <= bit_cnt + 1'd1;
						end
					end else begin
						if(bit_cnt == 'h8)begin
							bit_enable_flag <= 'h1;
							iic_bit_cnt <= iic_bit_cnt + 1'd1;
						end
					end
				end
				
				8'd6:begin
					if(bit_enable_flag)begin
						bit_cnt <= 'h0;
						sda_ctrl <= 'h0;
						sda_out <= 'h1;
						bit_enable_flag <= ~bit_enable_flag;
					end else begin
						if(sda_in)begin
							iic_error <= 1'h1;
						end
						bit_enable_flag <= 1'h1;
						iic_bit_cnt <= iic_bit_cnt + 1'h1;
					end
				end
				
				8'd7:begin
					sda_ctrl <= 'h1;
					bit_enable_flag <= ~bit_enable_flag;
					if(bit_enable_flag)begin
						if(bit_cnt <= 'h7)begin
							sda_out <= word_addr['d7-bit_cnt];
						end
						if(bit_cnt == 'h8)begin
							bit_cnt <= 'h0;
						end else begin
							bit_cnt <= bit_cnt + 1'd1;
						end
					end else begin
						if(bit_cnt == 'h8)begin
							bit_enable_flag <= 'h1;
							iic_bit_cnt <= iic_bit_cnt + 1'd1;
						end
					end
				end
				
				8'd8:begin
					if(bit_enable_flag)begin
						bit_cnt <= 'h0;
						sda_ctrl <= 'h0;
						sda_out <= 'h1;
						bit_enable_flag <= ~bit_enable_flag;
					end else begin
						if(sda_in)begin
							iic_error <= 1'h1;
						end
						bit_enable_flag <= 1'h1;
						iic_bit_cnt <= w_work_en ? (iic_bit_cnt + 1'h1) : 8'd11;
					end
				end
				
				8'd9:begin
					sda_ctrl <= 'h1;
					bit_enable_flag <= ~bit_enable_flag;
					if(bit_enable_flag)begin
						if(bit_cnt <= 'h7)begin
							sda_out <= w_data['d7-bit_cnt];
						end
						if(bit_cnt == 'h8)begin
							bit_cnt <= 'h0;
						end else begin
							bit_cnt <= bit_cnt + 1'd1;
						end
					end else begin
						if(bit_cnt == 'h8)begin
							bit_enable_flag <= 'h1;
							iic_bit_cnt <= iic_bit_cnt + 1'd1;
						end
					end
				end
				
				8'd10:begin
					if(bit_enable_flag)begin
						bit_cnt <= 'h0;
						sda_ctrl <= 'h0;
						sda_out <= 'h1;
						bit_enable_flag <= ~bit_enable_flag;
					end else begin
						if(sda_in)begin
							iic_error <= 1'h1;
						end
						bit_enable_flag <= 1'h1;
						iic_bit_cnt <= 8'd16;
					end
				end
				
				8'd11:begin
					sda_ctrl <= 'h1;
					if(bit_enable_flag)begin
						bit_cnt <= 'h0;
						sda_out <= 'h1;
						bit_enable_flag <= ~bit_enable_flag;
					end else begin
						bit_cnt <= 'h0;
						sda_out <= 'h0;
						bit_enable_flag <= 1'h1;
						iic_bit_cnt <= iic_bit_cnt + 1'h1;
					end
				end
				
				8'd12:begin
					sda_ctrl <= 'h1;
					bit_enable_flag <= ~bit_enable_flag;
					if(bit_enable_flag)begin
						if(bit_cnt <= 'h7)begin
							sda_out <= SLAVE_ADDR_R['h7-bit_cnt];
						end
						if(bit_cnt == 'h8)begin
							bit_cnt <= 'h0;
						end else begin
							bit_cnt <= bit_cnt + 1'd1;
						end
					end else begin
						if(bit_cnt == 'h8)begin
							bit_enable_flag <= 'h1;
							iic_bit_cnt <= iic_bit_cnt + 1'd1;
						end
					end
				end
				
				8'd13:begin
					if(bit_enable_flag)begin
						bit_cnt <= 'h0;
						sda_ctrl <= 'h0;
						sda_out <= 'h1;
						bit_enable_flag <= ~bit_enable_flag;
					end else begin
						if(sda_in)begin
							iic_error <= 1'h1;
						end
						bit_enable_flag <= 1'h1;
						iic_bit_cnt <= iic_bit_cnt + 1'd1;
					end
				end
				
				8'd14:begin
					sda_ctrl <= 'h0;
					sda_out <= 'h1;
					bit_enable_flag <= ~bit_enable_flag;
					if(bit_enable_flag)begin
						if(bit_cnt <= 'h7)begin
							r_data_reg['h7-bit_cnt] <= iic_sda;
						end
						if(bit_cnt == 'h8)begin
							bit_cnt <= 'h0;
						end else begin
							bit_cnt <= bit_cnt + 1'd1;
						end
					end else begin
						if(bit_cnt == 'h8)begin
							bit_enable_flag <= 'h0;
							iic_bit_cnt <= iic_bit_cnt + 1'd1;
						end
					end
				end
				
				8'd15:begin
					sda_ctrl <= 'h1;
					bit_cnt <= 'h0;
					if(bit_enable_flag)begin
						sda_out <= 'h1;
						bit_enable_flag <= 'h1;
						iic_bit_cnt <= iic_bit_cnt + 1'd1;
					end else begin
						bit_enable_flag <= ~bit_enable_flag;
					end
				end
				
				8'd16:begin
					sda_ctrl <= 'h1;
					if(bit_enable_flag)begin
						bit_cnt <= 'h0;
						sda_out <= 'h0;
						bit_enable_flag <= ~bit_enable_flag;
					end else begin
						iic_valid <= 1'h1;
						sda_out <= 'h1;
						bit_enable_flag <= 1'h1;
						iic_bit_cnt <= 'h0;
					end
				end
			endcase
		end
	end
end

assign r_data = r_data_reg;
assign iic_busy = iic_start;

endmodule