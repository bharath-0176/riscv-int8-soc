module pe #(parameter ISOLATE=0) (
    input logic clk, rst, clear, step,
    input logic signed [7:0] west, north,
    output logic signed [7:0] east, south,
    output logic signed [31:0] acc
);
    wire signed [7:0] active_west = (!ISOLATE || step) ? west : 8'sd0;
    wire signed [15:0] product = active_west * north;
    always_ff @(posedge clk) begin
        if (rst || clear) begin
            east <= 0;
            south <= 0;
            acc <= 0;
        end else if (step) begin
            east <= west;
            south <= north;
            acc <= acc + {{16{product[15]}}, product};
        end
    end
endmodule
