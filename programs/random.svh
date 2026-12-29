    // ------------------------------------------------- random program maker
    function integer pick(input integer n);
        begin pick=$random(seed); pick=(pick & 32'h7fffffff)%n; end
    endfunction
    task make_random(input integer number);
        integer b,k,o,im; reg [3:0] d,x,y;
        begin
            b=number*801;
            for(k=0;k<256;k=k+1) suite[b+k]=32'hF0000000;
            for(k=0;k<60;k=k+1) begin
                o=pick(15); d=pick(8); x=pick(8); y=pick(8); im=0;
                if(o==7) im=pick(41)-20;
                // R0 always holds zero. Only choose existing RAM words.
                if(o==8 || o==9) begin x=0; im=pick(256); end
                if(o==8) y=pick(2);                  // integer or FP load
                if(o==9) d=pick(2);                  // integer or FP store
                if(o==10 && pick(3)==0) y=x;         // certainly taken
                if(o==10 || o==11) im=pick(5);       // forward, so it always ends
                suite[b+k]={o[3:0],d,x,y,im[15:0]};
            end
            for(k=0;k<256;k=k+1) begin               // small integers and floats
                suite[b+256+k]=$random(seed);
                if(k%2==0) suite[b+256+k]=pick(32);
                else suite[b+256+k][30:23]=120+pick(15);
            end
        end
    endtask
