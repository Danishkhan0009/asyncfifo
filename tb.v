`timescale 1ns/1ps

module tb_async_fifo_dual;

    parameter DATA_WIDTH = 8;
    parameter ADDR_WIDTH = 4;
    parameter DEPTH = 1 << ADDR_WIDTH;

    reg wr_clk, rd_clk, rst_n;
    reg wr_en, rd_en;
    reg [DATA_WIDTH-1:0] wr_data;
    wire [DATA_WIDTH-1:0] rd_data;
    wire full, empty;

    // Instantiate DUT
    async_fifo_dual #(
        .DATA_WIDTH(DATA_WIDTH),
        .ADDR_WIDTH(ADDR_WIDTH)
    ) dut (
        .wr_clk(wr_clk),
        .rd_clk(rd_clk),
        .rst_n(rst_n),
        .wr_en(wr_en),
        .rd_en(rd_en),
        .wr_data(wr_data),
        .rd_data(rd_data),
        .full(full),
        .empty(empty)
    );

    // Clock generation
    initial begin
        wr_clk = 0;
        forever #5 wr_clk = ~wr_clk;   // 100MHz
    end

    initial begin
        rd_clk = 0;
        forever #7 rd_clk = ~rd_clk;   // ~71MHz
    end

    // Reference model
    reg [DATA_WIDTH-1:0] ref_mem [0:1023];
    integer write_count = 0;
    integer read_count  = 0;

    initial begin
        rst_n = 0;
        wr_en = 0;
        rd_en = 0;
        wr_data = 0;

        #20;
        rst_n = 1;

        // Write phase
        repeat (20) begin
            @(posedge wr_clk);
            if (!full) begin
                wr_en = 1;
                wr_data = $random;
                ref_mem[write_count] = wr_data;
                write_count = write_count + 1;
            end
        end
        wr_en = 0;

        // Read phase
        repeat (20) begin
            @(posedge rd_clk);
            if (!empty) begin
                rd_en = 1;
                #1;
                if (rd_data !== ref_mem[read_count]) begin
                    $display("ERROR at %0t: Expected=%h Got=%h",
                              $time, ref_mem[read_count], rd_data);
                end
                else begin
                    $display("PASS at %0t: Data=%h", $time, rd_data);
                end
                read_count = read_count + 1;
            end
        end

        rd_en = 0;

        #100;
        $display("Simulation Finished");
        $stop;
    end

endmodule
