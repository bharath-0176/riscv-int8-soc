// Built-in SoC test. Halt with pass high when all sixteen C values equal four.
module demo(input wire clk,rst,output wire halted,pass);
 wire [31:0] pc;
 wire [511:0] result;
 reg [31:0] insn;
 always @* begin
   insn=32'h00100073;
   case(pc[8:2])
     0:insn=32'h010100b7;
     1:insn=32'h10108093;
     2,3,4,5,6,7,8,9:insn=32'h10102023+((pc[8:2]-2)<<9);
     10:insn=32'h00100113;
     11:insn=32'h12202023;
     12:insn=32'h12002183;
     13:insn=32'hfe019ee3;
     default:insn=32'h00100073;
   endcase
 end
 soc dut(.*);
 assign pass=halted && result=={16{32'd4}};
endmodule
