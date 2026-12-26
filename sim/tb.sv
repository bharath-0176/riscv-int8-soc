module tb #(parameter integer N=4);
    bit clk, rst, clear, step;
    logic [8*N-1:0] left, top;
    wire [32*N*N-1:0] result;
    logic [32*N*N-1:0] expected, held;
    integer fd;
    systolic_array #(.N(N)) dut (.*);
    always #5 clk = ~clk;
    initial begin
        if ($test$plusargs("trace")) begin
            $dumpfile("build/array.vcd");
            $dumpvars(0, tb);
        end
        fd = $fopen("build/vectors.txt", "r");
        if (!fd) $fatal(1,"Missing vectors");
        rst = 1;
        @(negedge clk);
        if (result !== '0) $fatal(1,"Reset failed");
        rst = 0;
        for (integer m=0; m<104; m++) begin
            clear = 1;
            @(negedge clk);
            if (result !== '0) $fatal(1,"Clear failed");
            clear = 0;
            for (integer t=0; t<3*N-2; t++) begin
                if ($fscanf(fd,"%h %h",left,top)!=2) $fatal(1,"Missing inputs");
                if ((m+t)%5==0) begin
                    held = result;
                    step = 0;
                    @(negedge clk);
                    if (result !== held) $fatal(1,"Stall failed");
                end
                step = 1;
                @(negedge clk);
            end
            if ($fscanf(fd,"%h",expected)!=1) $fatal(1,"Missing reference");
            if (result !== expected)
                $fatal(1,"Case %0d got %h expected %h",m,result,expected);
        end
        $display("PASS N=%0d: 104 matrix products",N);
        $finish;
    end
endmodule
