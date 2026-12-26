module bench;
 bit clk,rst;
 wire [31:0] pc;
 logic [31:0] rom[0:4095];
 wire [31:0] insn=rom[pc[13:2]];
 wire halted;
 wire [511:0] result;
 soc dut(.*);
 always #5 clk=~clk;
 integer fd,expected,cycles;
 initial begin
   for(integer hw=0; hw<2; hw++) begin
     if(hw) $readmemh("build/accelerated.hex",rom);
     else $readmemh("build/software.hex",rom);
     fd=$fopen("build/reference.txt","r");
     for(integer m=0;m<32;m++) begin
       rst=1;
       @(negedge clk);
       for(integer i=0;i<16;i++) begin
         dut.ram[i/4][8*(i%4)+:8]=(m*37+i*17)%256-128;
         dut.ram[4+i/4][8*(i%4)+:8]=(m*13+i*43)%256-128;
         dut.ram[8+i]='x;
       end
       rst=0; cycles=0;
       while(!halted && cycles<5000) begin @(negedge clk); cycles=cycles+1; end
       if(halted!==1) $fatal(1,"timeout");
       for(integer j=0;j<16;j++) begin
         if($fscanf(fd,"%d",expected)!=1 || dut.ram[8+j]!==expected)
           $fatal(1,"hw=%d case=%d j=%d",hw,m,j);
       end
       if(m==0) $display("hw=%0d cycles=%0d",hw,cycles);
     end
     $fclose(fd);
   end
   $display("PASS both ROMs 32 matrices each");
   $finish;
 end
endmodule
