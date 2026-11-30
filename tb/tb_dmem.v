
`default_nettype none
`include "rv16_defs.vh"

module tb_dmem;

    reg clk;
    reg rst;
    reg req;
    reg we;
    reg [15:0] addr;
    reg [15:0] wdata;
    reg [1:0] be;

    wire [15:0] rdata;
    wire ready;

    wire [31:0] dmem_checker_errors;
    integer errors;
    integer checkpoint;

    dmem #(
        .INIT_FILE("dmem.hex")
    ) dut (
        .clk(clk),
        .rst(rst),
        .req(req),
        .we(we),
        .addr(addr),
        .wdata(wdata),
        .be(be),
        .rdata(rdata),
        .ready(ready)
    );

    bus_checker #(
        .NAME("G15_DMEM")
    ) dmem_checker (
        .clk(clk),
        .rst(rst),
        .req(req),
        .we(we),
        .addr(addr),
        .wdata(wdata),
        .be(be),
        .rdata(rdata),
        .ready(ready),
        .err(1'b0),
        .error_count(dmem_checker_errors)
    );

    initial begin
        clk = 0;
        forever #5 clk = ~clk;
      end

    task write_word;
        input [15:0] address;
        input [15:0] data;
        input [1:0] byte_enable;
        begin
            @(negedge clk);
            req = 1;
            we = 1;
            addr = address;
            wdata = data;
            be = byte_enable;

            #1;
            if (ready !== 1'b1) begin
                $display("FAIL: write ready not asserted");
                errors = errors + 1;
              end

            @(posedge clk);
            #1;
            req = 0;
            we = 0;
            @(posedge clk);
      end
    endtask

    task read_word;
        input [15:0] address;
        input [15:0] expected;
        begin
            @(negedge clk);
            req = 1;
            we = 0;
            addr = address;
            wdata = 0;
            be = 2'b11;

            #1;
            if (ready !== 1'b0) begin
                $display("FAIL: read ready asserted too early");
                errors = errors + 1;
              end

            @(posedge clk);
            #1;

            if (ready !== 1'b1) begin
                $display("FAIL: read ready not asserted");
                errors = errors + 1;
              end

            if (rdata !== expected) begin
                $display("FAIL: address %h expected %h got %h",
                         address, expected, rdata);
                errors = errors + 1;
       end

            @(posedge clk);
            #1;
            req = 0;
            @(posedge clk);
          end
  endtask

    task consecutive_reads;
        input [15:0] address1;
        input [15:0] expected1;
        input [15:0] address2;
        input [15:0] expected2;
        begin
            @(negedge clk);
            req = 1;
            we = 0;
            addr = address1;
            be = 2'b11;
            wdata = 0;

            @(posedge clk);
            #1;

            if (ready !== 1 || rdata !== expected1) begin
                $display("FAIL: first consecutive read");
                errors = errors + 1;
               end

            @(posedge clk);
            #1;

            @(negedge clk);
            addr = address2;

            #1;
            if (ready !== 0) begin
                $display("FAIL: second read ready too early");
                errors = errors + 1;
              end

            @(posedge clk);
            #1;

            if (ready !== 1 || rdata !== expected2) begin
                $display("FAIL: second consecutive read expected %h got %h",
                         expected2, rdata);
                errors = errors + 1;
               end

            @(posedge clk);
            #1;

            @(negedge clk);
            req = 0;

            @(posedge clk);
      end
    endtask

    initial begin
        $dumpfile("tb_dmem.vcd");
        $dumpvars(0, tb_dmem);

        errors = 0;
        checkpoint = 0;

        rst = 1;
        req = 0;
        we = 0;
        addr = 0;
        wdata = 0;
        be = 0;

        repeat (2) @(posedge clk);
        @(negedge clk);
        rst = 0;

        $display("Starting T15-6: Memory initialization test");
        checkpoint = errors;

        read_word(16'h0004, 16'h0000);

        if (errors == checkpoint)
            $display("PASS T15-6: Memory initialization");
        else
            $display("FAIL T15-6: Memory initialization");

        
        $display("Starting T15-4: Halfword and byte-write tests");
        checkpoint = errors;

        write_word(16'h0000, 16'hABCD, 2'b11);
        read_word(16'h0000, 16'hABCD);

        
        write_word(16'h0000, 16'h5555, 2'b01);
        read_word(16'h0000, 16'hAB55);

        
        write_word(16'h0001, 16'h6666, 2'b10);
        read_word(16'h0000, 16'h6655);

        if (errors == checkpoint)
            $display("PASS T15-4: Halfword and byte writes");
        else
            $display("FAIL T15-4: Halfword and byte writes");

        
        $display("Starting T15-5: Read sequencing tests");
        checkpoint = errors;

        consecutive_reads(16'h0000, 16'h6655,
                          16'h0002, 16'h0000);

        write_word(16'h0002, 16'h2468, 2'b11);
        read_word(16'h0002, 16'h2468);

        read_word(16'h0000, 16'h6655);
        write_word(16'h0000, 16'h1357, 2'b11);
        read_word(16'h0000, 16'h1357);

        if (errors == checkpoint)
            $display("PASS T15-5: Read sequencing");
        else
            $display("FAIL T15-5: Read sequencing");

        
        $display("Starting T15-7: RAM protocol checker test");
        checkpoint = errors;

        @(posedge clk);
        #1;

        if (dmem_checker_errors != 0) begin
            $display("FAIL: G15_DMEM checker errors = %0d",
                     dmem_checker_errors);
            errors = errors + 1;
         end

        if (errors == checkpoint)
            $display("PASS T15-7: RAM protocol checker");
       else
            $display("FAIL T15-7: RAM protocol checker");

        if (errors == 0)
            $display("PASS");
          else
            $display("FAIL: %0d errors", errors);

        $finish;
     end

endmodule

`default_nettype wire
