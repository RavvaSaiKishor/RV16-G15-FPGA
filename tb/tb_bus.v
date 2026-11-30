
`default_nettype none
`include "rv16_defs.vh"

module tb_bus;

    reg clk;
    reg rst;

    reg m_req;
    reg m_we;
    reg [15:0] m_addr;
    reg [15:0] m_wdata;
    reg [1:0] m_be;

    wire [15:0] m_rdata;
    wire m_ready;
    wire m_err;

    wire [5:0] s_req;
    wire s_we;
    wire [15:0] s_addr;
    wire [15:0] s_wdata;
    wire [1:0] s_be;

    reg [15:0] s0_rdata;
    reg [15:0] s1_rdata;
    reg [15:0] s2_rdata;
    reg [15:0] s3_rdata;
    reg [15:0] s4_rdata;
    reg [15:0] s5_rdata;
    reg [5:0] s_ready;

    wire [31:0] master_errors;
    wire [31:0] ram_errors;

    integer errors;
    integer group_errors;

    bus dut (
        .m_req(m_req),
        .m_we(m_we),
        .m_addr(m_addr),
        .m_wdata(m_wdata),
        .m_be(m_be),
        .m_rdata(m_rdata),
        .m_ready(m_ready),
        .m_err(m_err),
        .s_req(s_req),
        .s_we(s_we),
        .s_addr(s_addr),
        .s_wdata(s_wdata),
        .s_be(s_be),
        .s0_rdata(s0_rdata),
        .s1_rdata(s1_rdata),
        .s2_rdata(s2_rdata),
        .s3_rdata(s3_rdata),
        .s4_rdata(s4_rdata),
        .s5_rdata(s5_rdata),
        .s_ready(s_ready)
    );

    bus_checker #(
        .NAME("G15_MASTER")
    ) master_checker (
        .clk(clk),
        .rst(rst),
        .req(m_req),
        .we(m_we),
        .addr(m_addr),
        .wdata(m_wdata),
        .be(m_be),
        .rdata(m_rdata),
        .ready(m_ready),
        .err(m_err),
        .error_count(master_errors)
    );

    bus_checker #(
        .NAME("G15_RAM")
    ) ram_checker (
        .clk(clk),
        .rst(rst),
        .req(s_req[`SLV_RAM]),
        .we(s_we),
        .addr(s_addr),
        .wdata(s_wdata),
        .be(s_be),
        .rdata(s0_rdata),
        .ready(s_req[`SLV_RAM] ? s_ready[`SLV_RAM] : 1'b0),
        .err(1'b0),
        .error_count(ram_errors)
    );
    initial begin
        clk = 0;
        forever #5 clk = ~clk;
    end

    task check_address;
        input [15:0] address;
        input [5:0] expected;
        begin
            @(negedge clk);

            m_req = 1;
            m_we = 0;
            m_addr = address;
            m_wdata = 0;
            s_ready = 6'b111111;

            if (address[0] == 0)
                m_be = 2'b11;
            else
                m_be = 2'b10;

            #1;

            if (s_req !== expected) begin
                $display("FAIL T15-1: address %h expected %b got %b",
                         address, expected, s_req);
                errors = errors + 1;
             end

            if (expected == 0) begin
                if (m_ready !== 1 || m_err !== 1 ||
                    m_rdata !== 16'h0000) begin
                    $display("FAIL T15-1: unmapped address %h", address);
                    errors = errors + 1;
                end
              end
           else begin
                if (m_err !== 0 || m_ready !== 1) begin
                    $display("FAIL T15-1: mapped address %h", address);
                    errors = errors + 1;
                  end
              end

            @(posedge clk);
            @(negedge clk);
            m_req = 0;
            @(posedge clk);
       end
   endtask

   
    task check_return;
        input [15:0] address;
        input [5:0] slave;
        input [15:0] expected_data;
        input integer wait_cycles;
        integer i;
        begin
            @(negedge clk);

            m_req = 1;
            m_we = 0;
            m_addr = address;
            m_wdata = 0;
            m_be = 2'b11;

            s_ready = 6'b111111;
            s_ready[slave] = 0;

            #1;

            if (s_req !== (6'b000001 << slave)) begin
                $display("FAIL T15-2: wrong slave for address %h",
                         address);
                errors = errors + 1;
               end

            for (i = 0; i < wait_cycles; i = i + 1) begin
                @(posedge clk);
                #1;

                if (m_ready !== 0) begin
                    $display("FAIL T15-2: ready asserted too early at %h",
                             address);
                    errors = errors + 1;
               end
            end

            @(negedge clk);
            s_ready[slave] = 1;

            #1;

            if (m_ready !== 1) begin
                $display("FAIL T15-2: ready not returned for %h",
                         address);
                errors = errors + 1;
             end

            if (m_rdata !== expected_data) begin
                $display("FAIL T15-2: address %h expected data %h got %h",
                         address, expected_data, m_rdata);
                errors = errors + 1;
          end

            @(posedge clk);
            @(negedge clk);

            m_req = 0;
            s_ready = 6'b111111;

            @(posedge clk);
       end
   endtask
   
    task check_unmapped;
        input [15:0] address;
        begin
            @(negedge clk);

            m_req = 1;
            m_we = 0;
            m_addr = address;
            m_wdata = 0;
            m_be = address[0] ? 2'b10 : 2'b11;

            #1;

            if (m_ready !== 1) begin
                $display("FAIL T15-3: ready not asserted at %h",
                         address);
                errors = errors + 1;
              end

            if (m_err !== 1) begin
                $display("FAIL T15-3: error not asserted at %h",
                         address);
                errors = errors + 1;
             end

            if (m_rdata !== 16'h0000) begin
                $display("FAIL T15-3: read data not zero at %h",
                         address);
                errors = errors + 1;
               end

            if (s_req !== 6'b000000) begin
                $display("FAIL T15-3: slave selected at %h",
                         address);
                errors = errors + 1;
               end

            @(posedge clk);
            @(negedge clk);

            m_req = 0;

            @(posedge clk);
       end
   endtask

    
    initial begin
        $dumpfile("tb_bus.vcd");
        $dumpvars(0, tb_bus);

        errors = 0;
        group_errors = 0;

        rst = 1;

        m_req = 0;
        m_we = 0;
        m_addr = 0;
        m_wdata = 0;
        m_be = 2'b11;

        s0_rdata = 16'h1234;
        s1_rdata = 16'h5678;
        s2_rdata = 16'h3000;
        s3_rdata = 16'h9ABC;
        s4_rdata = 16'h5000;
        s5_rdata = 16'h6000;

        s_ready = 6'b111111;

        repeat (2) @(posedge clk);
        @(negedge clk);
        rst = 0;

        

        $display("Starting T15-1: Address decoder tests");

        group_errors = errors;

        check_address(16'h0000, 6'b000001);
        check_address(16'h7FFF, 6'b000001);

        check_address(16'h8000, 6'b000010);
        check_address(16'h80FF, 6'b000010);

        check_address(16'h8100, 6'b000100);
        check_address(16'h81FF, 6'b000100);

        check_address(16'h8200, 6'b001000);
        check_address(16'h82FF, 6'b001000);

        check_address(16'h8300, 6'b010000);
        check_address(16'h83FF, 6'b010000);

        check_address(16'h8400, 6'b100000);
        check_address(16'h84FF, 6'b100000);

        check_address(16'h8500, 6'b000000);
        check_address(16'hFFFF, 6'b000000);

        if (errors == group_errors)
            $display("PASS T15-1: Address decoder tests");
        else
            $display("FAIL T15-1: Address decoder tests");

       

        $display("Starting T15-2: Return path and wait-state tests");

        group_errors = errors;

        check_return(16'h0000, 0, 16'h1234, 2);
        check_return(16'h8000, 1, 16'h5678, 1);
        check_return(16'h8200, 3, 16'h9ABC, 3);

        if (errors == group_errors)
            $display("PASS T15-2: Return path and wait-state tests");
        else
            $display("FAIL T15-2: Return path and wait-state tests");

        

        $display("Starting T15-3: Unmapped address tests");

        group_errors = errors;

        check_unmapped(16'h8500);
        check_unmapped(16'hFFFF);

        if (errors == group_errors)
            $display("PASS T15-3: Unmapped address tests");
        else
            $display("FAIL T15-3: Unmapped address tests");

       
        @(posedge clk);
        #1;

        $display("Checking T15-7: Master and RAM protocol checkers");

        if (master_errors != 0) begin
            $display("FAIL T15-7: master checker errors = %0d",
                     master_errors);
            errors = errors + 1;
         end
       else begin
            $display("PASS T15-7: Master checker, error_count = 0");
         end

        if (ram_errors != 0) begin
            $display("FAIL T15-7: RAM checker errors = %0d",
                     ram_errors);
            errors = errors + 1;
          end
       else begin
            $display("PASS T15-7: RAM checker, error_count = 0");
        end

        

        if (errors == 0)
            $display("PASS");
        else
            $display("FAIL: %0d errors", errors);

        $finish;
  end

endmodule

`default_nettype wire
