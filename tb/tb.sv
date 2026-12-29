`include "isa.svh"
`timescale 1ns/1ps
// ===================== SETTINGS =====================
// MILESTONE 0: everything        1: scalar baseline
//           2: policies A and B  3: policy C and renaming
//           4: evaluation of all policies
`ifndef MILESTONE
`define MILESTONE 0
`endif
// WIDTH 2 is the project machine. 4 gives four ALUs and four-issue.
`ifndef WIDTH
`define WIDTH 2
`endif
// Random programs made by this testbench at run time. Change SEED for new ones.
`ifndef RANDOM_TESTS
`define RANDOM_TESTS 10
`endif
`ifndef SEED
`define SEED 447
`endif
// ====================================================
//
// Every program runs on every selected policy. Registers, memory and the
// instruction count are compared with the reference model below.
//
//  policy 0  scalar baseline, same operation latencies as the dual core
//         1  A       in-order issue, in-order completion
//         2  B       in-order issue, out-of-order completion
//         3  C       out-of-order issue with renaming
//         4  C without renaming          5  C with one integer ALU
//         6  C with a 4-entry window     7  C with one-cycle operations
//         8  scalar baseline with one-cycle operations (reference for 7)
//
// +milestone=N selects a milestone without recompiling.
// +vectors=FILE +tests=N runs external tests instead of the built-in suite.


// ------------------------------------------------------------------ TESTBENCH
module tb;
    localparam W=`WIDTH, MAX_TESTS=1000, MAX_LOG=60;
    reg clk=0,reset=1;
    always #5 clk=~clk;
    reg [31:0] suite[0:MAX_TESTS*801-1],rom[0:255],ram[0:255];
    `include "stored.svh"

    integer tests,testno,run_no,policy,base,i,t,s,cycles,commits,n_int,external;
    integer ints,fps,lsus,kept,summary,trace,alus,errors,fails,milestone,seed,runs,n_issue;
    // Lost cycles: nothing issued. Lost slots: W minus the useful issues.
    // Causes: 1 data hazard, 2 busy unit, 3 branch or jump, 0 anything else
    // (start-up, full window, unresolved control, waiting for commit).
    integer lost_cycles[0:3],lost_slots[0:3],why,recovering;
    reg [8*200:1] vectors;
    reg do_trace;
    // Results kept for the report: index = policy*MAX_TESTS + test.
    integer cyc[0:9*MAX_TESTS-1],stall[0:36*MAX_TESTS-1];
    real use_int[0:9*MAX_TESTS-1],use_fp[0:9*MAX_TESTS-1],use_lsu[0:9*MAX_TESTS-1];
    reg failed[0:9*MAX_TESTS-1];
    // What issued in each cycle of the two dependency programs.
    reg [7:0] log_pc[0:2*9*MAX_LOG*4-1];
    reg [8*4:1] log_unit[0:2*9*MAX_LOG*4-1],unit;
    integer began[0:26],ended[0:26];     // waveform times of tests 0, 1 and 2
    // Shown in the waveforms.
    reg [7:0] show_pc[0:1];
    reg [8*4:1] show_unit[0:1];
    reg [2:0] show_issued,show_commit;
    reg show_data,show_busy,show_branch;

    wire scalar=policy==0 || policy==8;
    wire [2:0] mode=scalar ? 3'd0 : policy[2:0]-3'd1;
    wire [31:0] sp,dp,sa,da,sd,dd;
    wire sw,dw,ss,sr,sh,dh;
    wire [31:0] addr=scalar ? sa : da;
    // Only real memory operations are checked. Unused ALU outputs can be anything.
    wire [31:0] data=(addr<256) ? ram[addr] : 32'd0;
    // A speculative fetch beyond the last word is harmless when flushed.
    // A real out-of-range instruction is rejected when it starts.
    wire [31:0] scalar_word=(sp<256) ? rom[sp] : `BUBBLE;
    wire [32*W-1:0] group;
    genvar g;
    generate for(g=0;g<W;g=g+1) begin: rom_ports
        wire [32:0] a={1'b0,dp}+g;
        assign group[32*g +: 32]=(a<256) ? rom[a] : `BUBBLE;
    end endgenerate
    scalar_cpu baseline(clk,reset || !scalar,policy==8,scalar_word,data,sp,sa,sd,sw,ss,sr,sh);
    dual #(W) cpu(clk,reset || scalar,mode,group,data,dp,da,dd,dw,dh);
    reference_model model();
    waves wave(clk,reset,testno[7:0],policy[3:0],policy_name(policy),cycles[15:0],scalar ? sp[7:0] : dp[7:0],
               scalar ? 8'd0 : {4'd0,cpu.count},show_issued,show_pc[0],show_unit[0],show_pc[1],
               show_unit[1],show_commit,show_data,show_busy,show_branch,scalar ? sh : dh);
    task automatic check_ram(input [31:0] a);
        if ((^a)===1'bx || a>255)
            $fatal(1,"Test %0d policy %0d: RAM address out of range: %h",testno,policy,a);
    endtask
    always @(posedge clk) if(!reset && (scalar ? sw : dw)) begin
        check_ram(addr);
        ram[addr] <= scalar ? sd : dd;
    end

    function integer slot(input integer test,p,c,l); slot=((test*9+p)*MAX_LOG+c)*4+l; endfunction
    function integer at(input integer p,test); at=p*MAX_TESTS+test; endfunction
    function real speedup(input integer p,test);
        speedup=$itor(cyc[at((p==7 || p==8) ? 8 : 0,test)])/cyc[at(p,test)];
    endfunction
    // Which policies does the selected milestone need?
    function needed(input integer p);
        case(milestone)
            1: needed=p==0;
            2: needed=p<=2;
            3: needed=p==0 || p==2 || p==3 || p==4;
            default: needed=1;
        endcase
    endfunction
    function [8*12:1] policy_name(input integer p);
        case(p)
            0: policy_name="scalar";     1: policy_name="A";
            2: policy_name="B";          3: policy_name="C";
            4: policy_name="C-norename"; 5: policy_name="C-1alu";
            6: policy_name="C-window4";  7: policy_name="C-unitlat";
            default: policy_name="scalar-unit";
        endcase
    endfunction


    `include "random.svh"

    // Run the reference model. The stored suite also carries results from the
    // Python model, so there the two models check each other.
    task get_expected(input integer number,input stored);
        integer b,k; reg same_result;
        begin
            b=number*801;
            for(k=0;k<256;k=k+1) begin model.rom[k]=suite[b+k]; model.mem[k]=suite[b+256+k]; end
            model.run;
            if(!model.finished) $fatal(1,"Test %0d: reference never halted",number);
            same_result=model.finished && model.count==suite[b+800];
            for(k=0;k<32;k=k+1) if(model.r[k]!==suite[b+512+k]) same_result=0;
            for(k=0;k<256;k=k+1) if(model.mem[k]!==suite[b+544+k]) same_result=0;
            if(stored && !same_result) begin
                errors=errors+1; $display("FAIL test %0d: the two reference models disagree",number);
            end
            for(k=0;k<32;k=k+1) suite[b+512+k]=model.r[k];
            for(k=0;k<256;k=k+1) suite[b+544+k]=model.mem[k];
            suite[b+800]=model.count;
        end
    endtask

    // Count one useful issue and, if asked, print "pc:unit" in the trace.
    task count_issue(input [3:0] op,input integer pc_value);
        begin
            if ((^pc_value)===1'bx || pc_value<0 || pc_value>255)
                $fatal(1,"Test %0d policy %0d: issued PC out of range: %h",testno,policy,pc_value);
            if(op<=`ADDI) begin
                ints=ints+1;
                unit="INT0"; unit[8:1]="0"+n_int;
                n_int=n_int+1;
            end else if(op==`FADD || op==`FMUL) begin
                fps=fps+1; unit="FP";
            end else if(op==`LOAD || op==`STORE) begin
                lsus=lsus+1; unit="LSU";
            end else unit="CTRL";
            if(do_trace) $fwrite(trace,",%0d:%0s",pc_value,unit);
            if(n_issue<2) begin show_pc[n_issue]=pc_value; show_unit[n_issue]=unit; end
            if(testno<2 && cycles<MAX_LOG) begin
                log_pc[slot(testno,policy,cycles,n_issue)]=pc_value;
                log_unit[slot(testno,policy,cycles,n_issue)]=unit;
            end
            n_issue=n_issue+1;
        end
    endtask

    task observe_scalar;
        begin
            why=0;
            if(baseline.m_valid && (baseline.m_op==`LOAD || baseline.m_op==`STORE))
                check_ram(sa);
            if(baseline.w_valid) commits=commits+1;
            // An empty EX, or EX still busy with one long operation.
            if(!baseline.x_valid || baseline.x_busy) begin
                why=baseline.x_busy ? 2 : recovering>0 ? 3 : recovering<0 ? 1 : 0;
                lost_cycles[why]=lost_cycles[why]+1; lost_slots[why]=lost_slots[why]+1;
            end else begin kept=kept+1; count_issue(baseline.x_op,baseline.x_pc); end
            if(sr) recovering=2;
            else if(ss && !baseline.x_busy) recovering=-1;
            else if(recovering>0) recovering=recovering-1;
            else if(recovering<0) recovering=0;
        end
    endtask

    // A jump redirects at decode, before the jump itself issues. A taken BEQ
    // redirects at execute. Track the target through fetch and decode in both
    // cases. Older useful work can overlap recovery without ending it early.
    reg refilling;
    task observe_dual;
        integer useful;
        begin
            commits=commits+cpu.retire;
            useful=0;
            for(t=0;t<W;t=t+1) if(cpu.keep[t]) useful=useful+1;
            kept=kept+useful;
            for(t=0;t<W;t=t+1)
                if(cpu.x_valid[t] && cpu.memory[cpu.x_slot[t]]) check_ram(cpu.effective);
            // Assign one cause per lost slot. Actual BEQ flush takes priority.
            // Keep blocked operands and units separate from missing target work.
            // A held decode group is a full-window wait, not another fetch delay.
            if(cpu.redirect) why=3;
            else if(cpu.cause==1 || cpu.cause==2) why=cpu.cause;
            else if(refilling && (cpu.d_count==0 || cpu.accept)) why=3;
            else why=0;
            if(useful==0) lost_cycles[why]=lost_cycles[why]+1;
            lost_slots[why]=lost_slots[why]+W-useful;
            // The target can issue on the cycle AFTER its decode group enters
            // the window. Another redirect starts a new recovery interval.
            if(cpu.redirect || cpu.jump_redirect) refilling=1;
            else if(cpu.d_count!=0) refilling=0;
            if(do_trace) $fwrite(trace,"%0d,%0s,%0d,%0d,%0d,%0d",testno,policy_name(policy),
                                 cycles,cpu.retire,cpu.redirect || cpu.jump_redirect,why);
            for(t=0;t<W;t=t+1) if(cpu.keep[t]) begin
                s=cpu.lane[t];
                count_issue(cpu.op[s],cpu.location[s]);
                if(cpu.raw[s]) $fatal(1,"RAW issue");
                if(policy==4 && (cpu.war[s] || cpu.waw[s])) $fatal(1,"WAR/WAW issue");
            end
            if(do_trace) $fwrite(trace,"\n");
        end
    endtask

    task check;
        begin
            fails=errors;
            if(commits!==suite[base+800]) begin
                errors=errors+1; $display("FAIL test %0d %0s: committed %0d, expected %0d",
                    testno,policy_name(policy),commits,suite[base+800]);
            end
            for(i=0;i<32;i=i+1)
                if((scalar ? baseline.rf.regs[i] : cpu.regs[i])!==suite[base+512+i]) begin
                    errors=errors+1; $display("FAIL test %0d %0s: reg %0d expected %h got %h",
                        testno,policy_name(policy),i,suite[base+512+i],
                        scalar ? baseline.rf.regs[i] : cpu.regs[i]);
                end
            for(i=0;i<256;i=i+1)
                if(ram[i]!==suite[base+544+i]) begin
                    errors=errors+1; $display("FAIL test %0d %0s: mem %0d expected %h got %h",
                        testno,policy_name(policy),i,suite[base+544+i],ram[i]);
                end
            // Isolated transfers with a ready target. Count empty cycles only.
            if(!external && testno==14 && lost_cycles[3] !== (scalar ? 2 : 1))
                $fatal(1,"JUMP recovery count incorrect in %0s",policy_name(policy));
            if(!external && testno==9 && lost_cycles[3] !== (scalar ? 2 : 3))
                $fatal(1,"BEQ recovery count incorrect in %0s",policy_name(policy));
            // The counters must explain every cycle and every issue slot.
            t=scalar ? 1 : W;
            if(kept!=commits || kept+lost_slots[0]+lost_slots[1]+lost_slots[2]+lost_slots[3]!=t*cycles) begin
                errors=errors+1; $display("FAIL test %0d %0s: counters do not add up",testno,policy_name(policy));
            end
            failed[policy*MAX_TESTS+testno]=errors!=fails;
        end
    endtask


    // --------------------------------------------------------------- report
    task title(input [8*70:1] text);
        begin
            $display("");
            $display("==================================================================");
            $display(" %0s",text);
            $display("==================================================================");
        end
    endtask
    // One line for a group of tests on one policy.
    task verdict(input integer p,first,last,input [8*24:1] text);
        integer k,bad;
        begin
            bad=0;
            for(k=first;k<=last;k=k+1) if(failed[at(p,k)]) bad=bad+1;
            if(last>=first) $display("  %0s  %-11s %-24s %0d of %0d correct",bad==0 ? "PASS" : "FAIL",
                                     policy_name(p),text,last-first+1-bad,last-first+1);
        end
    endtask
    task verdicts(input integer p);
        begin
            verdict(p,0,5,"mandatory programs");
            verdict(p,6,SUITE_TESTS-1,"directed and stored");
            verdict(p,SUITE_TESTS,tests-1,"new random programs");
        end
    endtask
    task cell_text(input integer test,p,c);     // "pc:unit pc:unit"
        integer l; reg [8*9:1] one;
        begin
            for(l=0;l<W;l=l+1) begin
                one="";
                if(c<=cyc[at(p,test)] && log_unit[slot(test,p,c,l)]!=0)
                    $sformat(one,"%0d:%0s",log_pc[slot(test,p,c,l)],log_unit[slot(test,p,c,l)]);
                $write("%-8s",one);
            end
        end
    endtask
    // Which unit does each instruction use in each cycle? Two policies.
    task cycle_table(input integer test,p1,p2);
        integer c;
        begin
            $display("");
            $display("  Cycle table of %0s (instruction address:unit)",test_name(test));
            $write("  cycle  "); $write("%-11s",policy_name(p1));
            for(c=11;c<8*W+2;c=c+1) $write(" ");
            $display("%0s",policy_name(p2));
            for(c=1;c<=cyc[at(p1,test)] || c<=cyc[at(p2,test)];c=c+1) begin
                $write("  %4d   ",c); cell_text(test,p1,c); $write("  "); cell_text(test,p2,c); $display("");
            end
        end
    endtask

    task report_1;
        begin
            title("MILESTONE 1: scalar five-stage baseline");
            verdicts(0);
            $display(""); $display("  program         instructions  cycles    CPI");
            for(i=0;i<6;i=i+1) $display("  %-15s %12d %7d %6.2f",test_name(i),suite[i*801+800],
                                        cyc[at(0,i)],$itor(cyc[at(0,i)])/suite[i*801+800]);
        end
    endtask
    task report_2;
        begin
            title("MILESTONE 2: in-order issue, policies A and B");
            verdicts(1); verdicts(2);
            $display(""); $display("  program          scalar      A      B   speedup A   speedup B");
            for(i=0;i<6;i=i+1) show_ab(i);
            show_ab(20);
            cycle_table(0,1,2);
            cycle_table(1,1,2);
        end
    endtask
    task show_ab(input integer k);
        $display("  %-15s %7d %6d %6d %11.2f %11.2f",test_name(k),cyc[at(0,k)],cyc[at(1,k)],
                 cyc[at(2,k)],speedup(1,k),speedup(2,k));
    endtask
    task report_3;
        begin
            title("MILESTONE 3: out-of-order issue and register renaming, policy C");
            verdicts(3); verdicts(4);
            $display(""); $display("  program            B   C without renaming   C with renaming   speedup C");
            for(i=0;i<9;i=i+1) if(i!=6)
                $display("  %-15s %5d %20d %17d %11.2f",test_name(i),cyc[at(2,i)],cyc[at(4,i)],
                         cyc[at(3,i)],speedup(3,i));
            cycle_table(1,4,3);
        end
    endtask
    task report_4;
        integer p;
        begin
            title("MILESTONE 4: performance evaluation");
            for(p=1;p<9;p=p+1) verdict(p,0,tests-1,"all programs");
            $display(""); $display("  IPC              scalar      A      B      C");
            for(i=0;i<6;i=i+1) begin
                $write("  %-15s",test_name(i));
                for(p=0;p<4;p=p+1) $write(" %6.2f",$itor(suite[i*801+800])/cyc[at(p,i)]);
                $display("");
            end
            $display(""); $display("  Speedup               A      B      C   C-1alu  C-window4");
            for(i=0;i<6;i=i+1)
                $display("  %-15s  %6.2f %6.2f %6.2f %8.2f %10.2f",test_name(i),speedup(1,i),speedup(2,i),
                         speedup(3,i),speedup(5,i),speedup(6,i));
            $display(""); $display("  Cycles without any issue, by cause");
            $display("  program         policy    data  resource  branch  other");
            for(i=0;i<6;i=i+1) for(p=1;p<4;p=p+1)
                $display("  %-15s %-6s %7d %9d %7d %6d",p==1 ? test_name(i) : 0,policy_name(p),
                         stall[4*at(p,i)+1],stall[4*at(p,i)+2],stall[4*at(p,i)+3],stall[4*at(p,i)]);
            $display("");
            $display("  Test 14 JUMP | empty recovery cycles: scalar %0d, A %0d, B %0d, C %0d",
                     stall[4*at(0,14)+3],stall[4*at(1,14)+3],
                     stall[4*at(2,14)+3],stall[4*at(3,14)+3]);
            $display(""); $display("  Unit utilization, policy C (percent)");
            $display("  program            ALUs     FP    LSU");
            for(i=0;i<6;i=i+1) $display("  %-15s %7.1f %6.1f %6.1f",test_name(i),
                                        use_int[at(3,i)],use_fp[at(3,i)],use_lsu[at(3,i)]);
        end
    endtask

    // ----------------------------------------------------------------- main
    initial begin
        milestone=`MILESTONE; seed=`SEED; errors=0; runs=0;
        testno=0; policy=0; cycles=0; summary=0; trace=0;
        show_issued=0; show_commit=0; show_data=0; show_busy=0; show_branch=0;
        for(i=0;i<2;i=i+1) begin show_pc[i]=0; show_unit[i]=0; end
        for(i=0;i<2*9*MAX_LOG*4;i=i+1) begin log_pc[i]=0; log_unit[i]=0; end
        if($value$plusargs("milestone=%d",milestone)) ;
        if(milestone<0 || milestone>4 || (W!=2 && W!=4))
            $fatal(1,"Choose MILESTONE 0..4 and WIDTH 2 or 4");
        external=$value$plusargs("vectors=%s",vectors);
        if(external) begin
            if(!$value$plusargs("tests=%d",tests)) tests=1;
            if(tests<=0 || tests>MAX_TESTS) $fatal(1,"Invalid external test count");
            $readmemh(vectors,suite,0,tests*801-1);
            for(testno=0;testno<tests;testno=testno+1) get_expected(testno,1);
        end else begin
            init_tests; tests=SUITE_TESTS+`RANDOM_TESTS;
            if(tests<SUITE_TESTS || tests>MAX_TESTS) $fatal(1,"Invalid RANDOM_TESTS");
            for(testno=0;testno<SUITE_TESTS;testno=testno+1) get_expected(testno,1);
            for(testno=SUITE_TESTS;testno<tests;testno=testno+1) begin
                make_random(testno); get_expected(testno,0);
            end
            $dumpfile("dump.vcd"); $dumpvars(0,tb.wave);
            summary=$fopen("summary.csv","w"); trace=$fopen("cycles.csv","w");
            $fdisplay(summary,"test,policy,cycles,committed,CPI,IPC,speedup,stall_data,stall_resource,stall_branch,stall_other,slots_data,slots_resource,slots_branch,slots_other,INT_pct,FP_pct,LSU_pct");
            $fdisplay(trace,"test,policy,cycle,retired,redirect,loss_cause,issued(pc:unit)...");
        end
        for(testno=0;testno<tests;testno=testno+1) begin
            if(testno==3 && !external) $dumpoff;
            base=testno*801;
            for(run_no=0;run_no<9;run_no=run_no+1) begin
                policy=run_no==0 ? 0 : run_no==1 ? 8 : run_no-1;  // both baselines first
                if(needed(policy)) run_one;
            end
        end
        if(external) $display("width %0d: %0d external tests, %0d errors",W,tests,errors);
        else begin
            $fclose(summary); $fclose(trace);
            if(milestone==0 || milestone==1) report_1;
            if(milestone==0 || milestone==2) report_2;
            if(milestone==0 || milestone==3) report_3;
            if(milestone==0 || milestone==4) report_4;
            title("RESULT");
            $display("  Issue width %0d, %0d programs, %0d errors",W,tests,errors);
            $display("  Where to look in EPWave (times in ns):");
            for(i=0;i<3;i=i+1) for(t=0;t<4;t=t+1) if(needed(t))
                $display("    %-15s %-7s %6d to %0d",test_name(i),policy_name(t),began[i*9+t],ended[i*9+t]);
        end
        if(errors!=0) $fatal(1,"REGRESSION FAILED");
        $display("  ALL %0d RUNS PASSED",runs);
        $finish;
    end

    task run_one;
        begin
            do_trace=!external && policy>=1 && policy<=4 &&
                     (testno<2 || testno==7 || testno==8 || testno==9 || testno==14 || testno==20);
            reset=1;
            for(i=0;i<256;i=i+1) begin
                rom[i]=suite[base+i]; ram[i]=suite[base+256+i];
            end
            repeat(2) @(negedge clk);
            cycles=0; commits=0; kept=0; ints=0; fps=0; lsus=0; recovering=0; refilling=0;
            for(i=0;i<4;i=i+1) begin lost_cycles[i]=0; lost_slots[i]=0; end
            reset=0;
            if(testno<3) began[testno*9+policy]=$rtoi($realtime);
            #1;
            while(!(scalar ? sh : dh)) begin
                cycles=cycles+1; n_int=0; n_issue=0;
                for(i=0;i<2;i=i+1) begin show_pc[i]=0; show_unit[i]=0; end
                if(cycles>40000) $fatal(1,"Timeout test=%0d policy=%0d",testno,policy);
                if(scalar) observe_scalar; else observe_dual;
                show_issued=n_issue; show_commit=scalar ? baseline.w_valid : cpu.retire;
                show_data=n_issue<(scalar ? 1 : W) && why==1;
                show_busy=n_issue<(scalar ? 1 : W) && why==2;
                show_branch=scalar ? sr : cpu.redirect || cpu.jump_redirect;
                @(negedge clk); #1;
            end
            if(testno<3) ended[testno*9+policy]=$rtoi($realtime);
            show_issued=0; show_commit=0; show_data=0; show_busy=0; show_branch=0;
            check;
            runs=runs+1; cyc[at(policy,testno)]=cycles;
            for(i=0;i<4;i=i+1) stall[4*at(policy,testno)+i]=lost_cycles[i];
            alus=(scalar || policy==5) ? 1 : W;
            use_int[at(policy,testno)]=100.0*ints/(alus*cycles);
            use_fp[at(policy,testno)]=100.0*fps/cycles;
            use_lsu[at(policy,testno)]=100.0*lsus/cycles;
            if(!external)
                $fdisplay(summary,"%0d,%0s,%0d,%0d,%.4f,%.4f,%.4f,%0d,%0d,%0d,%0d,%0d,%0d,%0d,%0d,%.2f,%.2f,%.2f",
                    testno,policy_name(policy),cycles,commits,$itor(cycles)/commits,$itor(commits)/cycles,
                    speedup(policy,testno),
                    lost_cycles[1],lost_cycles[2],lost_cycles[3],lost_cycles[0],
                    lost_slots[1],lost_slots[2],lost_slots[3],lost_slots[0],
                    use_int[at(policy,testno)],use_fp[at(policy,testno)],use_lsu[at(policy,testno)]);
        end
    endtask
endmodule
