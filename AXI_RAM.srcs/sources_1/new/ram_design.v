module ram_design #(
    parameter ADDR_WIDTH = 4,
    parameter DATA_WIDTH = 32,
    parameter DEPTH      = 16
)(
    input  wire                     clk,
    input  wire                     rst_n,

    input  wire                     write_en,
    input  wire [ADDR_WIDTH-1:0]    waddr,
    input  wire [DATA_WIDTH-1:0]    wdata,

    input  wire                     read_en,
    input  wire [ADDR_WIDTH-1:0]    raddr,
    output reg  [DATA_WIDTH-1:0]    rdata
);

    reg [DATA_WIDTH-1:0] mem [0:DEPTH-1];

    always @(posedge clk) begin
        if (!rst_n) begin
            rdata <= 0;
        end else begin
            if (write_en)
                mem[waddr] <= wdata;

            if (read_en)
                rdata <= mem[raddr];   // synchronous read
        end
    end
endmodule
