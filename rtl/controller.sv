// A and B are row-major, least significant byte first.
// Accept start when idle. Result is valid on done and held until next start.
module controller #(parameter integer N=4) (
    input logic clk, rst, start,
    input logic [8*N*N-1:0] a,b,
    output logic busy, done,
    output wire [32*N*N-1:0] result
);
    localparam integer STEPS=3*N-2;
    logic [$clog2(STEPS+1)-1:0] t;
    logic [8*N*N-1:0] aa,bb;
    logic [8*N-1:0] left,top;
    wire accept=start && !busy;
    always_comb begin
        left='0;
        top='0;
        for (integer i=0; i<N; i++) begin
            if (t>=i && t<i+N) begin
                left[8*i+:8]=aa[8*(i*N+t-i)+:8];
                top[8*i+:8]=bb[8*((t-i)*N+i)+:8];
            end
        end
    end
    systolic_array #(.N(N)) grid(.clk(clk), .rst(rst), .clear(accept),
        .step(busy), .left(left), .top(top), .result(result));
    always_ff @(posedge clk) begin
        if (rst) begin
            busy<=0;
            done<=0;
            t<=0;
        end else begin
            done<=0;
            if (accept) begin
                aa<=a;
                bb<=b;
                busy<=1;
                t<=0;
            end else if (busy) begin
                if (t==STEPS-1) begin
                    busy<=0;
                    done<=1;
                end else t<=t+1'b1;
            end
        end
    end
endmodule
