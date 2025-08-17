module fixed_point_multi(
    input clk,
    input start,
    input signed [15:0] input_a,
    input signed [15:0] input_b,
    output signed [15:0] result,
    output reg done
);

    reg [25:0] temp;
    reg [3:0] stage;

    wire [15:0] r_positive = {~input_a[15], input_a[14:0]};
    wire [15:0] r_negative = {1'b1, 15'b0};
    wire [15:0] i_positive = ~r_positive;
    wire [15:0] i_negative = ~r_negative;

    assign result = temp[25:10];

    always @(posedge clk) begin
        if (start) begin
            stage <= 0;
            temp <= (1<<31) + (1<<16);
            done <= 0;
        end else if (!done) begin
            if (stage < 15) begin
                if (input_b[stage] == 1'b1) begin
                    temp <= temp + (r_positive << stage);
                end else begin
                    temp <= temp + (r_negative << stage);
                end
                stage <= stage + 1;
            end else if (stage == 15) begin
                if (input_b[stage] == 1'b1) begin
                    temp <= temp + (i_positive << stage);
                end else begin
                    temp <= temp + (i_negative << stage);
                end
                done <= 1;
            end
        end
    end

endmodule

module pqn(
    input clk,
    input rst_n,
    input mode,
    input signed [15:0] I_stim,
    output reg signed [15:0] v_out
);
    reg signed [15:0] v, n;

    reg signed [15:0] a, b;
    reg start;
    wire done;

    reg signed [15:0] result;
    reg [3:0] stage;

    fixed_point_multi multi(
        .clk(clk),
        .input_a(a), 
        .input_b(b), 
        .result(result),
        .start(start), 
        .done(done)
    );

    reg signed [15:0] f_vv_n, f_coef, f_v_n, f_const_n;
    reg signed [15:0] f_vv_p, f_v_p, f_const_p;
    reg signed [15:0] g_coef, g_vv_n, g_v_n, g_const_n;
    reg signed [15:0] g_vv_p, g_v_p, g_const_p;
    reg signed [15:0] I_coef, rg, rh;

    // coefficients
    always @* begin
        case (mode)
            0: begin
                f_coef = 16'b0000000000000010;
                f_vv_n = 16'b0000000000000111;
                f_v_n = 16'b0000000000011100;
                f_const_n = 16'b1111111111111101;
                f_vv_p = 16'b1111111111111001;
                f_v_p = 16'b0000000000011100;
                f_const_p = 16'b1111111111111101;
                g_coef = 16'b0000000000010000;
                g_vv_n = 16'b1111111111111000;
                g_v_n = 16'b1111111111010000;
                g_const_n = 16'b1111111010111000;
                g_vv_p = 16'b0000000000101000;
                g_v_p = 16'b0000000011000000;
                g_const_p = 16'b1111111111100100;
                I_coef = 16'b0000000000010000;
                rg = 16'b1111011000000000;
            end
            1: begin
                f_coef = 16'b0000000000000010;
                f_vv_n = 16'b0000000000001000;
                f_v_n = 16'b0000000000100000;
                f_const_n = 16'b0000000000001010;
                f_vv_p = 16'b1111111111111000;
                f_v_p = 16'b0000000000100000;
                f_const_p = 16'b0000000000001010;
                g_coef = 16'b0000000000010000;
                g_vv_n = 16'b1111111111010000;
                g_v_n = 16'b1111111101000000;
                g_const_n = 16'b1111111001000000;
                g_vv_p = 16'b0000000000110000;
                g_v_p = 16'b0000000100100000;
                g_const_p = 16'b0000000010011000;
                I_coef = 16'b0000000000010000;
                rg = 16'b1111011000000000;
            end
        endcase
    end
   

    always @(posedge clk) begin
        if (!rst_n) begin
            // initial values
            v_out <= 16'b1111100000000000;

            v <= 16'b1111100000000000;
            n <= 16'b1110110000000000;

            stage <= 0;
            start <= 1;

            a <= f_coef;
            b <= 16'b1110110000000000;

        end else begin
            if(start==0 && done == 1) begin
                if(stage == 0) begin
                    v <= v - result;

                    a <= I_coef;
                    b <= I_stim;
                end else if(stage == 1) begin
                    v <= v + result;

                    a <= g_coef;
                    b <= n;
                end else if(stage == 2) begin
                    n <= n - result;

                    a <= v_out;
                    b <= v_out;             
                end else if(stage == 3) begin
                    if(v_out < 0) begin
                        a <= f_vv_n;
                    end else begin
                        a <= f_vv_p;
                    end
                    b <= result;
                end else if(stage == 4) begin
                    v <= v + result;
                    
                    if(v_out < rg) begin
                        a <= g_vv_n;
                    end else begin
                        a <= g_vv_p;
                    end                    
                end else if(stage == 5) begin
                    n <= n + result;

                    if(v_out < 0) begin
                        a <= f_v_n;
                        b <= v_out;
                    end else begin
                        a <= f_v_p;
                        b <= v_out;
                    end
                end else if(stage == 6) begin
                    v <= v + result;

                    if(v_out < rg) begin
                        a <= g_v_n;
                        b <= v_out;
                    end else begin
                        a <= g_v_p;
                        b <= v_out;
                    end
                end else if(stage == 7) begin
                    n <= n + result;

                    if(v_out < 0) begin
                        v <= v + f_const_n;
                    end else begin
                        v <= v + f_const_p;
                    end
                end else if(stage == 8) begin
                    if(v_out < rg) begin
                        n <= n + g_const_n;
                    end else begin
                        n <= n + g_const_p;
                    end          
                end else if(stage == 9) begin
                    // v_out <= v;

                    a <= f_coef;
                    b <= n;
                end

                if(stage < 9) begin
                    stage <= stage + 1;
                end else if(stage == 9) begin
                    stage <= 0;
                end
                
                start <= 1;
            end else begin
                start <= 0;
            end
            v_out <= stage;
        end
    end
endmodule