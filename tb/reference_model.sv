`timescale 1ns/1ps
// ------------------------------------------------------------ REFERENCE MODEL
// Executes one instruction at a time and knows nothing about pipelines. It
// shares no code with the design. FP uses the simulator's 64-bit real numbers.
module reference_model;
    reg [31:0] rom[0:255],mem[0:255],r[0:31];
    integer count;
    reg finished;

    function real widen(input [31:0] x);   // binary32 to real, subnormal = 0
        if(x[30:23]==0) widen=$bitstoreal({x[31],63'd0});
        else if(x[30:23]==255) widen=$bitstoreal({x[31],11'h7ff,x[22:0],29'd0});
        else widen=$bitstoreal({x[31],11'd896+{3'd0,x[30:23]},x[22:0],29'd0});
    endfunction
    function [31:0] narrow(input real v);  // real to binary32, nearest even
        reg [63:0] d; reg [24:0] m; integer e;
        begin
            d=$realtobits(v); e=d[62:52]; e=e-896;
            m={2'b01,d[51:29]}+(d[28] && (d[29] || d[27:0]!=0));
            if(m[24]) begin m=m>>1; e=e+1; end
            if(d[62:52]==2047) narrow=d[51:0]!=0 ? 32'h7fc00000 : {d[63],31'h7f800000};
            else if(e<=0) narrow={d[63],31'd0};
            else if(e>=255) narrow={d[63],31'h7f800000};
            else narrow={d[63],e[7:0],m[22:0]};
        end
    endfunction

    task run;
        reg [31:0] w,pc,a,b,im,ad; reg [4:0] rd; reg f,wr; reg [31:0] v; integer n;
        begin
            for(n=0;n<32;n=n+1) r[n]=0;
            pc=0; count=0; finished=0;
            while(!finished && count<4500) begin
                if ((^pc)===1'bx || pc>255)
                    $fatal(1,"Reference PC outside ROM: %h",pc);
                w=rom[pc]; count=count+1; pc=pc+1;
                f=w[31:28]==4'hC || w[31:28]==4'hD;
                rd={f || (w[31:28]==4'h8 && w[16]),w[27:24]};
                a=r[{f,w[23:20]}];
                b=r[{f || (w[31:28]==4'h9 && w[24]),w[19:16]}];
                im=$signed(w[15:0]); ad=a+im; wr=1; v=0;
                // Check all 32 address bits before looking up a word.
                if ((w[31:28]==8 || w[31:28]==9) && ((^ad)===1'bx || ad>255))
                    $fatal(1,"Reference RAM address out of range at PC %0d: %h",pc-1,ad);
                case(w[31:28])
                    4'h0: v=a+b;            4'h1: v=a-b;
                    4'h2: v=a&b;            4'h3: v=a|b;
                    4'h4: v=a*b;            4'h5: v=a<<(b%32);
                    4'h6: v=a>>(b%32);      4'h7: v=ad;
                    4'h8: v=mem[ad];
                    4'h9: begin wr=0; mem[ad]=b; end
                    4'hA: begin wr=0; if(a==b) pc=pc+im; end
                    4'hB: begin wr=0; pc=pc+im; end
                    4'hC: v=narrow(widen(a)+widen(b));
                    4'hD: v=narrow(widen(a)*widen(b));
                    4'hE: wr=0;
                    4'hF: begin wr=0; finished=1; end
                endcase
                if(wr && rd!=0) r[rd]=v;
            end
        end
    endtask
endmodule
