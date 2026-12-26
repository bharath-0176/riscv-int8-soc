module controller_tb #(parameter integer N=4);
    bit clk,rst,start;
    logic [8*N*N-1:0] a,b;
    wire busy,done;
    wire [32*N*N-1:0] result;
    logic [32*N*N-1:0] expected;
    integer total;
    controller #(.N(N)) dut(.*);
    always #5 clk=~clk;
    initial begin
        rst=1;
        @(negedge clk);
        rst=0;
        for(integer m=0;m<100;m++) begin
            for(integer i=0;i<N*N;i++) begin
                a[8*i+:8]=$urandom;
                b[8*i+:8]=$urandom;
            end
            for(integer i=0;i<N;i++)
                for(integer j=0;j<N;j++) begin
                    total=0;
                    for(integer k=0;k<N;k++)
                        total=total+$signed(a[8*(i*N+k)+:8])*$signed(b[8*(k*N+j)+:8]);
                    expected[32*(i*N+j)+:32]=total;
                end
            start=1;
            @(negedge clk);
            a=0; b=0;
            for(integer t=0;t<3*N-2;t++) begin
                if ({busy,done}!==2'b10) $fatal(1,"Busy timing");
                start=(t==1);
                @(negedge clk);
            end
            start=0;
            if ({busy,done}!==2'b01 || result!==expected) $fatal(1,"Product %d",m);
            @(negedge clk);
            if ({busy,done}!==0 || result!==expected) $fatal(1,"Hold");
        end
        $display("PASS controller N=%0d 100 products",N);
        $finish;
    end
endmodule
