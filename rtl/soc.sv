// 4x4 accelerator register window: A 0x100..10c, B 110..11c,
// start/status 120 (bit 0 busy), result 140..17c. Word writes only.
module soc(input logic clk,rst, output wire [31:0] pc,
 input wire [31:0] insn, output wire halted, output wire [511:0] result);
 wire [31:0] addr,wdata;
 wire [3:0] we;
 logic [31:0] ram[0:63];
 logic [127:0] a,b;
 wire busy,done;
 wire start=addr==32'h120 && &we && wdata[0];
 wire [31:0] rdata=addr==32'h120 ?{31'b0,busy}:
   addr[31:6]==5?result[32*addr[5:2]+:32]:ram[addr[7:2]];
 cpu core(.*);
 controller engine(.*);
 always_ff @(posedge clk) begin
   if(addr<256) begin
     for(integer i=0;i<4;i++)
       if(we[i]) ram[addr[7:2]][8*i+:8]<=wdata[8*i+:8];
   end else if(&we) begin
     if(addr[31:4]==16) a[32*addr[3:2]+:32]<=wdata;
     if(addr[31:4]==17) b[32*addr[3:2]+:32]<=wdata;
   end
 end
endmodule
