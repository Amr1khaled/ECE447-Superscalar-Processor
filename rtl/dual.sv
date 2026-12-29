`include "isa.svh"
`timescale 1ns/1ps

// Superscalar core. W is the issue width: 2 is the project machine, 4 is used
// only for the "four integer ALUs" experiment. There are W integer ALUs, one
// FP unit and one load/store unit.
//
// Stages:  FETCH -> DECODE -> ISSUE -> EXECUTE -> COMMIT
//   FETCH    reads W instructions into the decode latch (d_*).
//   DECODE   splits them into fields, redirects on JUMP, writes the window.
//   ISSUE    renames, checks hazards, selects up to W, reads operands.
//   EXECUTE  works on the x_* latch. BEQ is resolved here. Results bypass
//            straight to ISSUE, so dependent instructions can run back to back.
//   COMMIT   writes registers and memory in program order.
//
// Eight circular slots form both the instruction window and the reorder buffer.
// A slot owns its physical register until commit, so no free list is needed.
module dual #(parameter W = 2) (
    input clk, reset, input [2:0] mode,
    input [32*W-1:0] fetch_words,      // word at pc in the low 32 bits
    input [31:0] mem_in,
    output reg [31:0] pc, output [31:0] address, store_data,
    output store_enable, output reg halted
);
    // 0=A, 1=B, 2=C. Controls 3..6 are extra experiments on policy C.
    wire ordered = mode==0;
    wire bypass = mode>=2;               // can skip a waiting instruction
    wire rename_on = bypass && mode!=3;  // 3: no renaming
    wire one_alu = mode==4;              // 4: a single integer ALU
    wire short_window = mode==5;         // 5: four slots instead of eight
    wire unit_latency = mode==6;         // 6: every operation takes one cycle

    integer i;  // used only by the clocked block

    // ---------------------------------------------------------------- state
    reg [31:0] regs[0:31];               // architectural registers
    // One entry per window slot.
    reg [3:0] op[0:7];
    reg [4:0] rd[0:7], rs[0:7], rt[0:7];
    reg [31:0] imm[0:7], location[0:7];
    reg use_s[0:7], use_t[0:7], started[0:7];
    reg [31:0] physical[0:7], store_q[0:7];
    reg [2:0] delay_q[0:7];
    reg [2:0] head;
    reg [3:0] count;
    // Decode latch.
    reg [31:0] d_word[0:W-1], d_pc;
    reg [2:0] d_count;
    reg stopped;                         // HALT was fetched
    // Execute latch, one per issue lane.
    reg x_valid[0:W-1];
    reg [2:0] x_slot[0:W-1];
    reg [31:0] x_a[0:W-1], x_b[0:W-1];

    wire writes[0:7], memory[0:7];
    genvar g;
    generate for(g=0;g<8;g=g+1) begin: slots
        assign writes[g] = rd[g]!=0 && (op[g]<=`LOAD || op[g]==`FADD || op[g]==`FMUL);
        assign memory[g] = op[g]==`LOAD || op[g]==`STORE;
    end endgenerate

    // ---------------------------------------------------------------- FETCH
    // Predict sequential execution. Nothing after a HALT is fetched.
    reg [2:0] f_count;
    reg f_halt;
    integer f;
    always @* begin
        f_count=0; f_halt=0;
        for(f=0;f<W;f=f+1) if(!f_halt) begin
            f_count=f_count+1;
            if(fetch_words[32*f+28 +: 4]==`HALT) f_halt=1;
        end
    end

    // --------------------------------------------------------------- DECODE
    wire [3:0] d_op[0:W-1];
    wire [4:0] d_rd[0:W-1], d_rs[0:W-1], d_rt[0:W-1];
    wire [31:0] d_imm[0:W-1];
    wire d_use_s[0:W-1], d_use_t[0:W-1];
    generate for(g=0;g<W;g=g+1) begin: decoders
        decoder dec(d_word[g],d_op[g],d_rd[g],d_rs[g],d_rt[g],d_imm[g],
                    d_use_s[g],d_use_t[g]);
    end endgenerate
    // JUMP needs no register, so its target is known here. Drop what follows it.
    reg [2:0] d_take;
    reg d_jump;
    reg [31:0] d_target;
    integer q;
    always @* begin
        d_take=0; d_jump=0; d_target=0;
        for(q=0;q<W;q=q+1) if(q<d_count && !d_jump) begin
            d_take=d_take+1;
            if(d_op[q]==`JUMP) begin
                d_jump=1; d_target=d_pc+q+1+d_imm[q];
            end
        end
    end
    // The whole group enters the window, or it waits.
    wire [3:0] limit = short_window ? 4'd4 : 4'd8;
    // Slots that commit in this cycle can be refilled at the same clock edge.
    reg [2:0] retire;
    wire accept = d_count!=0 && (count-{1'b0,retire}+{1'b0,d_take})<=limit;
    wire jump_redirect = accept && d_jump;
    wire can_fetch = !stopped && (d_count==0 || accept);
    wire [2:0] tail = head+count[2:0];

    // -------------------------------------------------------------- EXECUTE
    wire [31:0] answer[0:W-1], arith[0:W-1], fp_out;
    reg [31:0] fp_a, fp_b, effective;
    reg fp_mul;
    integer u;
    always @* begin  // route the lanes to the single FP unit and LSU
        fp_a=0; fp_b=0; fp_mul=0; effective=0;
        for(u=0;u<W;u=u+1) if(x_valid[u]) begin
            if(op[x_slot[u]]==`FADD || op[x_slot[u]]==`FMUL) begin
                fp_a=x_a[u]; fp_b=x_b[u]; fp_mul=op[x_slot[u]]==`FMUL;
            end
            if(memory[x_slot[u]]) effective=x_a[u]+imm[x_slot[u]];
        end
    end
    fp_alu fp(fp_mul,fp_a,fp_b,fp_out);
    generate for(g=0;g<W;g=g+1) begin: execution
        wire [3:0] xop=op[x_slot[g]];
        alu integer_unit(xop,x_a[g],xop==`ADDI ? imm[x_slot[g]] : x_b[g],arith[g]);
        assign answer[g]=xop==`LOAD ? mem_in : xop==`STORE ? effective :
                       (xop==`FADD || xop==`FMUL) ? fp_out : arith[g];
    end endgenerate
    // Which slots are in EX now, and what are they producing?
    reg in_ex[0:7];
    reg [31:0] result[0:7];
    reg redirect;                        // taken BEQ: the prediction was wrong
    reg [2:0] branch_id;
    integer e;
    always @* begin
        for(e=0;e<8;e=e+1) begin in_ex[e]=0; result[e]=physical[e]; end
        redirect=0; branch_id=head;
        for(e=0;e<W;e=e+1) if(x_valid[e]) begin
            in_ex[x_slot[e]]=1; result[x_slot[e]]=answer[e];
            if(op[x_slot[e]]==`BEQ && x_a[e]==x_b[e]) begin
                redirect=1; branch_id=x_slot[e];
            end
        end
    end
    wire [2:0] distance_to_branch=branch_id-head;

    // --------------------------------------------------------------- COMMIT
    // ready: the value may be used by a dependent. A exposes values in program
    // order. B and C let a fast instruction finish ahead of a slow one.
    reg [7:0] ready;
    reg prefix, commit_ok, store_seen;
    reg [2:0] k;
    integer h;
    always @* begin
        ready=0; prefix=1; commit_ok=1; store_seen=0; retire=0; k=head;
        for(h=0;h<8;h=h+1) begin
            k=head+h[2:0];
            ready[k]=(h<count) && started[k] && delay_q[k]==0 && (!ordered || prefix);
            prefix=prefix && ready[k];
            // Memory has one write port, so one store commits per cycle.
            commit_ok=commit_ok && ready[k] && !in_ex[k] && !(store_seen && op[k]==`STORE);
            store_seen=store_seen || op[k]==`STORE;
            if(h<W && commit_ok) retire=retire+1;
        end
    end
    // A store writes memory only when it commits. Loads wait for older stores,
    // so no load is in EX during that cycle and one address port is enough.
    reg store_now;
    reg [2:0] store_id, c;
    integer v;
    always @* begin
        store_now=0; store_id=head; c=head;
        for(v=0;v<W;v=v+1) begin
            c=head+v[2:0];
            if(v<retire && op[c]==`STORE) begin store_now=1; store_id=c; end
        end
    end
    assign store_enable=!reset && !halted && store_now;
    assign address=store_enable ? physical[store_id] : effective;
    assign store_data=store_q[store_id];

    // ---------------------------------------------------------------- ISSUE
    // Rebuild the register alias table in age order. Entry 8 means read the
    // committed register. Otherwise it names the youngest older writer.
    reg [3:0] rat[0:31], tag_a, tag_b;
    reg [31:0] lane_a[0:W-1], lane_b[0:W-1];  // operands of the selected lanes
    reg [31:0] readers;
    reg [7:0] raw, war, waw;
    reg [2:0] lane[0:W-1], issued, j;
    reg keep[0:W-1];
    reg blocked,fp_busy,alu_busy;
    reg lsu_busy;       // the LSU is taken, or an older memory operation waits
    reg store_pending;  // an older store has not written memory yet
    reg is_fp,is_int,conflict,wait_data;
    // Why the OLDEST waiting instruction waits. Used by the counters only.
    // 0 nothing waits, 1 data, 2 busy unit, 3 unresolved branch.
    reg [1:0] cause;
    integer age,n;
    always @* begin
        for(n=0;n<32;n=n+1) rat[n]=8;
        for(n=0;n<W;n=n+1) begin lane[n]=head; lane_a[n]=0; lane_b[n]=0; end
        raw=0; war=0; waw=0; tag_a=8; tag_b=8;
        readers=0; blocked=0; fp_busy=0; alu_busy=0; lsu_busy=0; store_pending=0;
        cause=0; issued=0; j=head;
        is_fp=0; is_int=0; conflict=0; wait_data=0;
        for(age=0;age<8;age=age+1) begin
            j=head+age[2:0];
            tag_a=rat[rs[j]];
            tag_b=rat[rt[j]];
            raw[j]=(use_s[j] && tag_a!=8 && !ready[tag_a[2:0]]) ||
                   (use_t[j] && tag_b!=8 && !ready[tag_b[2:0]]);
            war[j]=writes[j] && readers[rd[j]];
            waw[j]=writes[j] && rat[rd[j]]!=8;
            wait_data=raw[j] || (!rename_on && (war[j] || waw[j]));
            is_fp=op[j]==`FADD || op[j]==`FMUL;
            is_int=op[j]<=`ADDI;
            conflict=(memory[j] && lsu_busy) || (op[j]==`LOAD && store_pending) ||
                     (is_fp && fp_busy) ||
                     (is_int && one_alu && alu_busy);
            if(age<count) begin
                if(!started[j]) begin
                    if(issued<W && !blocked) begin
                        if(wait_data || conflict) begin
                            if(cause==0) cause=wait_data ? 2'd1 : 2'd2;
                            if(!bypass) blocked=1;
                        end else begin
                            for(n=0;n<W;n=n+1) if(n==issued) begin
                                lane[n]=j;
                                lane_a[n]=tag_a==8 ? regs[rs[j]] : result[tag_a[2:0]];
                                lane_b[n]=tag_b==8 ? regs[rt[j]] : result[tag_b[2:0]];
                            end
                            issued=issued+1;
                            if(is_int) alu_busy=1;
                            if(is_fp) fp_busy=1;
                        end
                    end else if(issued<W && cause==0) cause=3;
                    // Nothing issues ahead of, or together with, an older BEQ.
                    // It may issue one cycle later, while the BEQ is in EX.
                    if(op[j]==`BEQ) blocked=1;
                    if(use_s[j]) readers[rs[j]]=1;
                    if(use_t[j]) readers[rt[j]]=1;
                end
                // Memory operations issue in order, one per cycle. A load also
                // waits until every older store has written memory.
                if(memory[j] && !started[j]) lsu_busy=1;
                if(op[j]==`STORE) store_pending=1;
                if(writes[j]) rat[rd[j]]={1'b0,j};
            end
        end
        // A taken BEQ in EX cancels the younger instructions selected now.
        for(n=0;n<W;n=n+1)
            keep[n]=(n<issued) && !(redirect && (lane[n]-head)>distance_to_branch);
    end

    // An issue occupies its unit for one cycle. The extra delay models a
    // pipelined unit: the value may be used only after that many more cycles.
    function [2:0] extra;
        input [3:0] code;
        begin
            case(code)
                `FMUL: extra=3;
                `MUL,`FADD: extra=2;
                `LOAD: extra=1;
                default: extra=0;
            endcase
        end
    endfunction

    // ------------------------------------------------------------ registers
    reg [2:0] s;
    always @(posedge clk) begin
        if(reset) begin
            pc<=0; halted<=0; stopped<=0; head<=0; count<=0; d_count<=0; d_pc<=0;
            for(i=0;i<32;i=i+1) regs[i]<=0;
            for(i=0;i<W;i=i+1) begin
                x_valid[i]<=0; x_slot[i]<=0; x_a[i]<=0; x_b[i]<=0; d_word[i]<=`BUBBLE;
            end
            for(i=0;i<8;i=i+1) begin
                started[i]<=0; delay_q[i]<=0; physical[i]<=0; store_q[i]<=0;
                op[i]<=`NOP; rd[i]<=0; rs[i]<=0; rt[i]<=0; imm[i]<=0;
                use_s[i]<=0; use_t[i]<=0; location[i]<=0;
            end
        end else if(!halted) begin
            // COMMIT in order. If two write one register the later one wins.
            for(i=0;i<W;i=i+1) if(i<retire) begin
                s=head+i[2:0];
                if(writes[s]) regs[rd[s]]<=physical[s];
                if(op[s]==`HALT) halted<=1;
            end
            head<=head+retire;

            // EXECUTE -> physical register
            for(i=0;i<8;i=i+1) if(delay_q[i]!=0) delay_q[i]<=delay_q[i]-1;
            for(i=0;i<W;i=i+1) if(x_valid[i]) begin
                physical[x_slot[i]]<=answer[i];
                store_q[x_slot[i]]<=x_b[i];
            end

            // ISSUE -> EXECUTE
            for(i=0;i<W;i=i+1) begin
                x_valid[i]<=keep[i];
                x_slot[i]<=lane[i];
                x_a[i]<=lane_a[i];
                x_b[i]<=lane_b[i];
                if(keep[i]) begin
                    started[lane[i]]<=1;
                    delay_q[lane[i]]<=unit_latency ? 3'd0 : extra(op[lane[i]]);
                end
            end

            if(redirect) begin
                // Wrong prediction: cut the window after the branch, empty the
                // decode latch and fetch from the target.
                pc<=location[branch_id]+1+imm[branch_id];
                count<={1'b0,distance_to_branch}+4'd1-{1'b0,retire};
                d_count<=0; stopped<=0;
            end else begin
                // DECODE -> window
                count<=count+(accept ? {1'b0,d_take} : 4'd0)-{1'b0,retire};
                if(accept) for(i=0;i<W;i=i+1) if(i<d_take) begin
                    s=tail+i[2:0];
                    op[s]<=d_op[i]; rd[s]<=d_rd[i]; rs[s]<=d_rs[i]; rt[s]<=d_rt[i];
                    imm[s]<=d_imm[i]; use_s[s]<=d_use_s[i]; use_t[s]<=d_use_t[i];
                    location[s]<=d_pc+i; started[s]<=0; delay_q[s]<=0;
                end
                // FETCH -> decode latch
                if(jump_redirect) begin
                    pc<=d_target; d_count<=0; stopped<=0;
                end else if(can_fetch) begin
                    for(i=0;i<W;i=i+1) d_word[i]<=fetch_words[32*i +: 32];
                    d_pc<=pc; d_count<=f_count; pc<=pc+f_count; stopped<=f_halt;
                end else if(accept) d_count<=0;
            end
        end
    end
endmodule
