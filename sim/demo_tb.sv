module demo_tb;
 bit clk,rst;
 wire halted,pass;
 demo dut(.*);
 always #5 clk=~clk;
 initial begin
   rst=1; repeat(3) @(negedge clk); rst=0;
   repeat(100) @(negedge clk);
   if(pass!==1) $fatal(1,"demo failed");
   $display("PASS demo ROM"); $finish;
 end
endmodule
