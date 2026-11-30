
`default_nettype none
`include "rv16_defs.vh"

module bus (
    input wire          m_req,
    input wire          m_we,
    input wire [15:0]   m_addr,
    input wire [15:0]   m_wdata,
    input wire [1:0]    m_be,

    output reg [15:0]   m_rdata,
    output reg          m_ready,
    output reg          m_err,

    output wire [5:0]   s_req,
    output wire         s_we,
    output wire [15:0]  s_addr,
    output wire [15:0]  s_wdata,
    output wire [1:0]   s_be,

    input wire [15:0]   s0_rdata,
    input wire [15:0]   s1_rdata,
    input wire [15:0]   s2_rdata,
    input wire [15:0]   s3_rdata,
    input wire [15:0]   s4_rdata,
    input wire [15:0]   s5_rdata,
    input wire [5:0]    s_ready
);

    reg [5:0] sel;

    
    always @* begin
        sel = 6'b000000;

        if (m_addr[15] == 1'b0)
            sel[`SLV_RAM] = 1'b1;
         else begin
            case (m_addr[15:8])
                8'h80: sel[`SLV_GPIO]  = 1'b1;
                8'h81: sel[`SLV_UART]  = 1'b1;
                8'h82: sel[`SLV_TIMER] = 1'b1;
                8'h83: sel[`SLV_INTC]  = 1'b1;
                8'h84: sel[`SLV_MMU]   = 1'b1;
                default: sel = 6'b000000;
     endcase
     end
    end

    assign s_req   = {6{m_req}} & sel;
    assign s_we    = m_we;
    assign s_addr  = m_addr;
    assign s_wdata = m_wdata;
    assign s_be    = m_be;

    always @* begin
        m_rdata = 16'h0000;
        m_ready = 1'b0;
        m_err   = 1'b0;

        if (m_req && sel != 6'b000000) begin
            case (1'b1)
                sel[0]: begin
                    m_rdata = s0_rdata;
                    m_ready = s_ready[0];
                end
                sel[1]: begin
                    m_rdata = s1_rdata;
                    m_ready = s_ready[1];
                  end
                sel[2]: begin
                    m_rdata = s2_rdata;
                    m_ready = s_ready[2];
              end
                sel[3]: begin
                    m_rdata = s3_rdata;
                    m_ready = s_ready[3];
                   end
                sel[4]: begin
                    m_rdata = s4_rdata;
                    m_ready = s_ready[4];
                  end
                sel[5]: begin
                    m_rdata = s5_rdata;
                    m_ready = s_ready[5];
              end
                default: begin
                    m_rdata = 16'h0000;
                    m_ready = 1'b0;
               end
         endcase
      end
        else begin
            m_ready = m_req;
            m_err   = m_req;
            m_rdata = 16'h0000;
      end
     end
endmodule
`default_nettype wire
