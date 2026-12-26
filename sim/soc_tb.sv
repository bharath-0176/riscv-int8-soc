module soc_tb;
 bit clk,rst;
 wire [31:0] pc;
 logic [31:0] rom[0:63];
 wire [31:0] insn=rom[pc[7:2]];
 wire halted;
 wire [511:0] result;
 soc dut(.*);
 always #5 clk=~clk;
 integer fd,expected,cycles;
 initial begin
   if($test$plusargs("trace")) begin
     $dumpfile("build/soc.vcd");
     $dumpvars(0,soc_tb);
   end
   fd=$fopen("build/reference.txt","r");
   for(integer i=0;i<64;i++) rom[i]=19;
   // Copy eight packed words from RAM to the two input windows.
   for(integer i=0;i<8;i++) begin
     rom[2*i]=32'h00002083+(i<<22); // lw x1,4*i(x0)
     rom[2*i+1]=32'h10102023+(i<<9); // sw x1,256+4*i(x0)
   end
   rom[16]=32'h00100113; // addi x2,x0,1
   rom[17]=32'h12202023; // sw x2,288(x0)
   rom[18]=32'h12002183; // lw x3,288(x0)
   rom[19]=32'hfe019ee3; // bne x3,x0,-4
   rom[20]=32'h14002203; // lw x4,320(x0)
   rom[21]=32'h02402023; // sw x4,32(x0)
   rom[22]=32'h00100073; // ebreak
   for(integer m=0;m<32;m++) begin
     rst=1;
     @(negedge clk);
     for(integer i=0;i<16;i++) begin
       dut.ram[i/4][8*(i%4)+:8]=(m*37+i*17)%256-128;
       dut.ram[4+i/4][8*(i%4)+:8]=(m*13+i*43)%256-128;
     end
     dut.ram[8]='x;
     rst=0; cycles=0;
     while(!halted && cycles<100) begin @(negedge clk); cycles=cycles+1; end
     if(halted!==1 || dut.busy!==0 || dut.ram[8]!==result[31:0]) $fatal(1,"CPU case %d pc %h",m,pc);
     for(integer j=0;j<16;j++) begin
       if($fscanf(fd,"%d",expected)!=1) $fatal(1,"Reference missing");
       if(result[32*j+:32]!==expected) $fatal(1,"case %d index %d got %h expected %h",m,j,result[32*j+:32],expected);
     end
   end
   $display("PASS SoC 32 products, 512 outputs, last run %0d cycles",cycles);
   $finish;
 end
endmodule
