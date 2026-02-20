module axi_top_ram #(
    parameter DATA_WIDTH = 32,
    parameter ADDR_WIDTH = 4,
    parameter DEPTH      = 16
)(
    input  wire                     aclk,
    input  wire                     aresetn,

    input  wire [ADDR_WIDTH-1:0]    s_axi_awaddr,
    input  wire                     s_axi_awvalid,
    output reg                      s_axi_awready,

    input  wire [DATA_WIDTH-1:0]    s_axi_wdata,
    input  wire                     s_axi_wvalid,
    output reg                      s_axi_wready,

    output reg  [1:0]               s_axi_bresp,
    output reg                      s_axi_bvalid,
    input  wire                     s_axi_bready,

    input  wire [ADDR_WIDTH-1:0]    s_axi_araddr,
    input  wire                     s_axi_arvalid,
    output reg                      s_axi_arready,

    output reg  [DATA_WIDTH-1:0]    s_axi_rdata,
    output reg  [1:0]               s_axi_rresp,
    output reg                      s_axi_rvalid,
    input  wire                     s_axi_rready
);

    localparam OKAY = 2'b00;

    reg [ADDR_WIDTH-1:0] awaddr_reg, araddr_reg;
    reg aw_hs, w_hs;

    reg write_en;
    reg read_en, read_en_d;

    wire [DATA_WIDTH-1:0] ram_rdata;

    ram_design #(
        .ADDR_WIDTH(ADDR_WIDTH),
        .DATA_WIDTH(DATA_WIDTH),
        .DEPTH(DEPTH)
    ) ram_i (
        .clk     (aclk),
        .rst_n   (aresetn),
        .write_en(write_en),
        .waddr   (awaddr_reg),
        .wdata   (s_axi_wdata),
        .read_en (read_en),
        .raddr   (araddr_reg),
        .rdata   (ram_rdata)
    );

    // WRITE 
    always @(posedge aclk) begin
        if (!aresetn) begin
            s_axi_awready <= 1;
            s_axi_wready  <= 1;
            s_axi_bvalid  <= 0;
            aw_hs <= 0;
            w_hs  <= 0;
        end else begin
            if (s_axi_awvalid && s_axi_awready) begin
                awaddr_reg <= s_axi_awaddr;
                aw_hs <= 1;
            end
            if (s_axi_wvalid && s_axi_wready)
                w_hs <= 1;

            if (aw_hs && w_hs && !s_axi_bvalid)
                s_axi_bvalid <= 1;

            if (s_axi_bvalid && s_axi_bready) begin
                s_axi_bvalid <= 0;
                aw_hs <= 0;
                w_hs  <= 0;
            end
        end
    end


// WRITE ENABLE + BRESP (REGISTERED)
always @(posedge aclk) begin
    if (!aresetn) begin
        write_en     <= 1'b0;
        s_axi_bresp  <= OKAY;
    end else begin
        // write fires for exactly ONE cycle
        write_en <= aw_hs && w_hs && !s_axi_bvalid;

        // AXI-Lite always OKAY response
        s_axi_bresp <= OKAY;
    end
end
    //READ ADDRESS 
    always @(posedge aclk) begin
        if (!aresetn) begin
            s_axi_arready <= 1;
            read_en <= 0;
        end else begin
            read_en <= 0;
            if (s_axi_arvalid && s_axi_arready) begin
                araddr_reg <= s_axi_araddr;
                read_en <= 1;          // fire read
            end
        end
    end

    // delay read_en by 1 cycle
    always @(posedge aclk)
        read_en_d <= read_en;

    // READ DATA
    always @(posedge aclk) begin
        if (!aresetn) begin
            s_axi_rvalid <= 0;
            s_axi_rdata  <= 0;
            s_axi_rresp  <= OKAY;
        end else begin
            if (read_en_d) begin
                s_axi_rvalid <= 1;
                s_axi_rdata  <= ram_rdata;  
            end else if (s_axi_rvalid && s_axi_rready) begin
                s_axi_rvalid <= 0;
            end
        end
    end

endmodule
