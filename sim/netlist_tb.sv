module netlist_tb;
 bit clk,rst;
 wire [31:0] pc;
 logic [31:0] rom[0:4095];
 wire [31:0] insn=rom[pc[13:2]];
 wire halted;
 wire [511:0] result;
 soc dut(.*);
 integer fd,gold;
 always #5 clk=~clk;
 initial begin
   $readmemh("build/accelerated.hex",rom);
   // Replace RAM loads by LUI/ADDI pairs and MMIO writes.
   for(integer i=52;i>=16;i--) rom[i+8]=rom[i];
   for(integer i=0;i<8;i++) begin
     rom[3*i]=32'h010100b7;
     rom[3*i+1]=32'h10108093;
     rom[3*i+2]=32'h10102023+(i<<9);
   end
   rst=1;
   @(negedge clk); rst=0;
   repeat(150) begin
     @(negedge clk);
     if(halted) begin
       for(integer j=0;j<16;j++)
         if(result[32*j+:32]!==4) $fatal(1,"wrong result");
       $display("PASS netlist all-ones matrix");
       $finish;
     end
   end
   $fatal(1,"timeout");
 end
endmodule
