// Compare multiplier output activity with deterministically changing idle inputs.
module activity;
 bit clk,rst,clear,step;
 logic signed [7:0] west,north;
 wire signed [7:0] east,south;
 wire signed [31:0] acc;
 pe #(.ISOLATE(1)) dut(.*);
 wire signed [15:0] raw=west*north;
 logic [15:0] prev,prev_iso;
 integer baseline,isolated;
 always #5 clk=~clk;
 initial begin
   rst=1; west=0; north=0;
   baseline=0; isolated=0; prev=0; prev_iso=0;
   @(negedge clk);
   rst=0;
   for(integer i=0;i<1024;i++) begin
     step=(i%16)<4;
     west=(i*37+5)%256;
     north=(i*29+17)%256;
     #1;
     if(dut.product!==(step?raw:16'b0)) $fatal(1,"isolation mismatch");
     for(integer j=0;j<16;j++) begin
       baseline=baseline+(prev[j]^raw[j]);
       isolated=isolated+(prev_iso[j]^dut.product[j]);
     end
     prev=raw; prev_iso=dut.product;
     @(negedge clk);
   end
   $display("PE product bit flips: baseline=%0d isolated=%0d",baseline,isolated);
   $finish;
 end
endmodule
