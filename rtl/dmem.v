
`default_nettype none
`include "rv16_defs.vh"

module dmem #(
    parameter INIT_FILE = "dmem.hex"
) (
    input wire clk,
    input wire rst,

    input wire req,
    input wire we,
    input wire [15:0] addr,
    input wire [15:0] wdata,
    input wire [1:0] be,

    output reg [15:0] rdata,
    output wire ready
);

    (* ram_style = "block" *) reg [15:0] mem [0:16383];

    reg rd_pend;

    initial begin
        $readmemh(INIT_FILE, mem);
   end

    assign ready = req && (we || rd_pend);

    always @(posedge clk) begin
        if (rst) begin
            rd_pend <= 1'b0;
            rdata <= 16'h0000;
       end
        else begin
            if (req && we) begin
                if (be[0])
                    mem[addr[14:1]][7:0] <= wdata[7:0];

                if (be[1])
                    mem[addr[14:1]][15:8] <= wdata[15:8];

                rd_pend <= 1'b0;
          end
            else if (req && !we) begin
                   if (!rd_pend) begin
                    rdata <= mem[addr[14:1]];
                    rd_pend <= 1'b1;
                end
               else begin
                    rd_pend <= 1'b0;
              end
           end
            else begin
                rd_pend <= 1'b0;
             end
         end
         end

endmodule

`default_nettype wire
