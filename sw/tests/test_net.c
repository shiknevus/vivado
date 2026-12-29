/* Portable protocol tests. No socket is opened and no physical MMIO is used. */
#include <stdint.h>
#include <stdio.h>
#include <stdlib.h>
#include <string.h>
#include "y044_net.h"

static unsigned checks, sends, writes, reads, reply_size;
static uint8_t req[520], rsp[260];
static uint32_t mem[1024];
static int drop_write, deny_command, refuse_reply;
static y044_stream stream;

#define CHECK(x) do { ++checks; if (!(x)) { \
    fprintf(stderr,"FAIL line %d: %s\n",__LINE__,#x); exit(1); } } while (0)
static uint32_t rd(unsigned addr)
{
    CHECK(addr<4096 && !(addr&3u));
    reads++;
    return mem[addr>>2];
}
static void wr(unsigned addr,uint32_t value)
{
    CHECK(!(addr&3u) && (addr==16 || addr==20 || (addr>=32 && addr<=108)));
    writes++;
    if(drop_write) return;
    if(addr==16) mem[4]=((mem[4]+0x10000u)&0xffff0000u) |
                         (deny_command?0u:256u) | (value&255);
    else if(addr==20) { mem[5]=value&0x1ffffu; mem[2]|=0x10; }
    else mem[addr/4]=value;
}
static const y044_io io={rd,wr};
static int send_mock(void *arg,const uint8_t *buf,unsigned size)
{
    CHECK(arg==&stream && size>=9 && size<=sizeof rsp);
    CHECK(size==6u+256u*buf[4]+buf[5] && buf[2]==0 && buf[3]==0 && buf[6]==1);
    sends++;
    memcpy(rsp,buf,size); reply_size=size;
    return refuse_reply?-1:0;
}
static int feed(unsigned role,unsigned offset,unsigned bytes)
{
    return y044_feed(&stream,role,&io,req+offset,bytes,send_mock,&stream);
}
static void init_stream(void) { memset(&stream,0,sizeof stream); }
static void put16(unsigned pos,unsigned v)
{
    req[pos]=(uint8_t)(v>>8); req[pos+1]=(uint8_t)v;
}
static void put32(unsigned pos,uint32_t v) { put16(pos,v>>16); put16(pos+2,v); }
static void header(unsigned function,unsigned reg,unsigned qty)
{
    memset(req,0,sizeof req); put16(0,0x9b31); put16(4,6);
    req[6]=1; req[7]=(uint8_t)function;
    put16(8,reg); put16(10,qty);
}
static void write_msg(unsigned reg,unsigned qty,uint32_t value)
{
    header(16,reg,qty); put16(4,7+qty*2);
    req[12]=(uint8_t)(2*qty); put32(13,value);
}
static void transact(unsigned role,unsigned exception)
{
    unsigned count=sends;
    CHECK(feed(role,0,6+256*req[4]+req[5])==0);
    CHECK(stream.used==0 && sends==count+1 && memcmp(req,rsp,4)==0);
    if(exception) CHECK(reply_size==9 && rsp[7]==(req[7]|128u) && rsp[8]==exception);
    else if(req[7]==16) CHECK(reply_size==12 && memcmp(req+7,rsp+7,5)==0);
    else CHECK(rsp[7]==req[7] && rsp[8]==req[11]*2 && reply_size==9u+rsp[8]);
}
static int readable(unsigned a)
{
    return a<0x70 || (a>=0x80 && a<0x180) || a>=0x800;
}
int main(void)
{
    unsigned i,n,split,k,w,old;
    uint32_t x;
    for(i=0;i<1024;i++) mem[i]=0x9fab1234u+i*0x12345u;
    mem[0]=0x59303434; mem[2]=0; mem[4]=0xffff0000; mem[5]=0; mem[6]=0;
    for(i=0;i<2048;i++) {
        header(3+(i&1u),i,1);
        transact(i&1u,readable(2*i)?0:2);
        x=mem[i/2]>>(i&1u ? 0:16);
        if(readable(2*i)) CHECK(256u*rsp[9]+rsp[10]==(uint16_t)x);
    }
    header(4,1025,125); n=reads; transact(0,0);
    CHECK(reply_size==259 && reads-n==63);
    header(3,2047,2); transact(0,2);
    header(3,0,126); transact(0,3);
    header(4,0,0); transact(0,3);
    header(3,54,4); transact(0,2);
    header(6,0,2); transact(0,1);
    header(3,0,2);
    for(split=1;split<12;split++) {
        n=sends; CHECK(feed(0,0,split)==0 && sends==n);
        CHECK(feed(0,split,12-split)==0 && sends==n+1 && reply_size==13);
        CHECK(memcmp(rsp+9,"Y044",4)==0);
    }
    memcpy(req+12,req,12); req[13]=0x32; n=sends;
    CHECK(feed(0,0,24)==0 && sends==n+2 && rsp[1]==0x32 && !stream.used);
    req[6]=2; CHECK(feed(0,0,12)==-1); init_stream(); req[6]=1;
    CHECK(feed(2,0,12)==-1); init_stream();
    req[3]=1; CHECK(feed(0,0,6)==-1); init_stream(); req[3]=0;
    put16(4,1); CHECK(feed(0,0,6)==-1); init_stream();
    put16(4,255); CHECK(feed(0,0,6)==-1); init_stream();
    put16(4,6); refuse_reply=1; CHECK(feed(0,0,12)==-1); init_stream(); refuse_reply=0;
    CHECK(writes==0);
    write_msg(16,2,600); transact(0,6);
    write_msg(10,2,0xa4410001); transact(0,3); transact(1,6);
    write_msg(10,2,0xa440ffff); transact(0,0);
    transact(0,3); put32(13,0xa4400000); transact(0,0); CHECK(mem[5]==0);
    put32(13,0xa4400002); transact(0,3);
    w=writes;
    write_msg(16,40,0);
    for(i=0;i<20;i++) put32(13+4*i,0x80010203u+i);
    for(i=0;i<92;i++) CHECK(feed(0,i,1)==0 && writes==w);
    CHECK(feed(0,92,1)==0 && writes==w+20);
    for(i=0;i<20;i++) CHECK(mem[i+8]==0x80010203u+i);
    w=writes;
    for(i=0;i<2048;i+=2) {
        if(i==8 || i==10 || (i>=16 && i<=54)) continue;
        write_msg(i,2,0x59440003); transact(0,2);
    }
    write_msg(17,2,1); transact(0,2);
    write_msg(16,1,1); transact(0,2);
    write_msg(54,4,1); transact(0,2);
    write_msg(8,4,0x59440004); transact(0,2);
    write_msg(16,2,1); req[12]=3; transact(0,3);
    write_msg(16,2,1); put16(4,6); transact(0,3);
    write_msg(16,2,1); mem[2]=0x11; transact(0,6); mem[2]=0x10;
    write_msg(8,2,0x59440103); transact(0,3);
    write_msg(8,2,0x59440003); transact(1,6);
    CHECK(writes==w);
    transact(0,0); CHECK(mem[4]==0x103);
    deny_command=1; transact(0,6); deny_command=0;
    drop_write=1; transact(0,4); write_msg(16,2,77); transact(0,6); drop_write=0;
    mem[2]=0x1000;
    write_msg(10,2,0xa4411234); transact(1,0); CHECK(mem[5]==0x11234);
    write_msg(16,2,99); transact(0,6); transact(1,0);
    for(k=1;k<=0x21;k++) {
        int stop=k==4 || k==0x11 || k==0x13 || k==0x15;
        old=writes; write_msg(8,2,0x59440000u+k); transact(0,stop?0:6);
        CHECK(writes==old+(unsigned)stop);
    }
    printf("PASS test_net %u assertions, %u replies, 2048 register addresses, "
           "fragmentation, coalescing, exceptions, owner, ACK, watchdog\n",checks,sends);
    return 0;
}
