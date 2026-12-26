// Lane 0 occupies the least significant byte. Outputs are row-major.
module systolic_array #(parameter integer N = 4) (
    input logic clk, rst, clear, step,
    input wire [8*N-1:0] left, top,
    output wire [32*N*N-1:0] result
);
    wire signed [7:0] horizontal [0:N-1][0:N];
    wire signed [7:0] vertical [0:N][0:N-1];
    for (genvar i=0; i<N; i++) begin : rows
        assign horizontal[i][0] = left[8*i +: 8];
        assign vertical[0][i] = top[8*i +: 8];
        for (genvar j=0; j<N; j++) begin : cols
            pe cell_mac (
                .clk(clk), .rst(rst), .clear(clear), .step(step),
                .west(horizontal[i][j]), .north(vertical[i][j]),
                .east(horizontal[i][j+1]), .south(vertical[i+1][j]),
                .acc(result[32*(i*N+j) +: 32])
            );
        end
    end
endmodule
