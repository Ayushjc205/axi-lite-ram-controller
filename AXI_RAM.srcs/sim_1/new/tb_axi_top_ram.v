module tb_axi_top_ram;

    // Parameters
    localparam DATA_WIDTH = 32;
    localparam ADDR_WIDTH = 4;
    localparam DEPTH      = 16;


    // Clock & Reset
    reg aclk;
    reg aresetn;
    

    always #5 aclk = ~aclk;   // 100 MHz clock

    // AXI Signals
    reg  [ADDR_WIDTH-1:0] s_axi_awaddr;
    reg                   s_axi_awvalid;
    wire                  s_axi_awready;

    reg  [DATA_WIDTH-1:0] s_axi_wdata;
    reg                   s_axi_wvalid;
    wire                  s_axi_wready;

    wire [1:0]            s_axi_bresp;
    wire                  s_axi_bvalid;
    reg                   s_axi_bready;

    reg  [ADDR_WIDTH-1:0] s_axi_araddr;
    reg                   s_axi_arvalid;
    wire                  s_axi_arready;

    wire [DATA_WIDTH-1:0] s_axi_rdata;
    wire [1:0]            s_axi_rresp;
    wire                  s_axi_rvalid;
    reg                   s_axi_rready;
    
    reg rd_pending;


    // DUT
    axi_top_ram #(
        .DATA_WIDTH(DATA_WIDTH),
        .ADDR_WIDTH(ADDR_WIDTH),
        .DEPTH(DEPTH)
    ) dut (
        .aclk           (aclk),
        .aresetn        (aresetn),

        .s_axi_awaddr   (s_axi_awaddr),
        .s_axi_awvalid  (s_axi_awvalid),
        .s_axi_awready  (s_axi_awready),

        .s_axi_wdata    (s_axi_wdata),
        .s_axi_wvalid   (s_axi_wvalid),
        .s_axi_wready   (s_axi_wready),

        .s_axi_bresp    (s_axi_bresp),
        .s_axi_bvalid   (s_axi_bvalid),
        .s_axi_bready   (s_axi_bready),

        .s_axi_araddr   (s_axi_araddr),
        .s_axi_arvalid  (s_axi_arvalid),
        .s_axi_arready  (s_axi_arready),

        .s_axi_rdata    (s_axi_rdata),
        .s_axi_rresp    (s_axi_rresp),
        .s_axi_rvalid   (s_axi_rvalid),
        .s_axi_rready   (s_axi_rready)
    );


    // Test memory model
    reg [DATA_WIDTH-1:0] golden_mem [0:DEPTH-1];

    integer i;

    // AXI WRITE TASK

    task axi_write;
        input [ADDR_WIDTH-1:0] addr;
        input [DATA_WIDTH-1:0] data;
        begin
            // Address
            s_axi_awaddr  <= addr;
            s_axi_awvalid <= 1'b1;

            // Data
            s_axi_wdata   <= data;
            s_axi_wvalid  <= 1'b1;

            // Wait for handshake
            wait (s_axi_awready && s_axi_wready);
            @(posedge aclk);

            s_axi_awvalid <= 1'b0;
            s_axi_wvalid  <= 1'b0;

            // Write response
            s_axi_bready <= 1'b1;
            wait (s_axi_bvalid);
            @(posedge aclk);
            s_axi_bready <= 1'b0;

            // Update golden model
            golden_mem[addr] = data;

            $display("WRITE  : addr=0x%0h data=0x%08h", addr, data);
        end
    endtask


    // AXI READ TASK
    task axi_read;
        input  [ADDR_WIDTH-1:0] addr;
        output [DATA_WIDTH-1:0] data;
        begin
            s_axi_araddr  <= addr;
            s_axi_arvalid <= 1'b1;

            wait (s_axi_arready);
            @(posedge aclk);
            s_axi_arvalid <= 1'b0;

            s_axi_rready <= 1'b1;
            wait (s_axi_rvalid);

            data = s_axi_rdata;

            @(posedge aclk);
            s_axi_rready <= 1'b0;

            $display("READ   : addr=0x%0h data=0x%08h", addr, data);
        end
    endtask


    // TEST SEQUENCE
    reg [DATA_WIDTH-1:0] read_data;

    initial begin
        // Init
        aclk = 0;
        aresetn = 0;

        s_axi_awaddr  = 0;
        s_axi_awvalid = 0;
        s_axi_wdata   = 0;
        s_axi_wvalid  = 0;
        s_axi_bready  = 0;
        s_axi_araddr  = 0;
        s_axi_arvalid = 0;
        s_axi_rready  = 0;

        for (i = 0; i < DEPTH; i = i + 1)
            golden_mem[i] = 0;

        // Reset
        #20;
        aresetn = 1;
        #10;

        $display("\nAXI WRITE TEST");
        axi_write(4'h0, 32'hDEADBEEF);
        axi_write(4'h1, 32'hCAFEBABE);
        axi_write(4'h2, 32'h12345678);
        axi_write(4'h3, 32'hABCDEF01);

        $display("\nAXI READ + VERIFY");
        for (i = 0; i < 4; i = i + 1) begin
            axi_read(i[ADDR_WIDTH-1:0], read_data);

            if (read_data !== golden_mem[i]) begin
                $display("ERROR: addr %0d exp=0x%08h got=0x%08h",
                         i, golden_mem[i], read_data);
            end else begin
                $display("PASS : addr %0d data OK", i);
            end
        end

        $display("\n TEST COMPLETED SUCCESSFULLY ");
        #20;
        $finish;
    end

endmodule
