module isa_tb;
 bit clk,rst;
 wire [31:0] pc;
 logic [31:0] rom[0:4095],gold[0:39];
 wire [31:0] insn=rom[pc[13:2]];
 wire halted;
 wire [511:0] result;
 soc dut(.*);
 always #5 clk=~clk;
 initial begin
   $readmemh("build/isa.hex",rom);
   $readmemh("build/checks.hex",gold);
   rst=1;
   @(negedge clk);
   rst=0;
   repeat(500) begin
     @(negedge clk);
     if(halted) begin
       for(integer i=0;i<40;i++)
         if(dut.ram[i]!==gold[i]) $fatal(1,"check %d got %h expected %h",i,dut.ram[i],gold[i]);
       $display("PASS 40 directed CPU checks");
       $finish;
     end
   end
   $fatal(1,"timeout");
 end
endmodule
