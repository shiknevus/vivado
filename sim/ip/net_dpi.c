/* ModelSim-only closed loop. No sockets and no hardware addresses.
 * Run the real firmware parser, and take every read value from PS7 VIP.
 * The exported tasks in tb_ps issue GP0 requests and consume simulation time.
 */
#include <stdint.h>
#include <stdio.h>
#include <string.h>
#include "y044_dpi.h"
#include "../../sw/firmware/y044_net.h"

static y044_stream stations[2];
static uint8_t tx[260],rx[260];
static unsigned rx_size,sent,answers,fail,accesses;

#define EXPECT(expr) do { if (!(expr) && !fail) fail=__LINE__; } while(0)
static uint32_t read_word(unsigned off)
{
    unsigned int val=0;
    EXPECT(off<=4092 && !(off&3u));
    if (!fail) EXPECT(y044_gp_read(off,&val)==0);
    ++accesses;
    return val;
}
static void write_word(unsigned off,uint32_t val)
{
    EXPECT(!(off&3u) && (off==16 || off==20 || (off>=32 && off<=108)));
    if (!fail) EXPECT(y044_gp_write(off,val)==0);
    ++accesses;
}
static const y044_io io={read_word,write_word};

static int save(void *context,const uint8_t *data,unsigned length)
{
    if (!context || length<9 || length>sizeof rx) return -1;
    ++answers;
    memcpy(rx,data,length);
    rx_size=length;
    return 0;
}
static void word16(unsigned i,unsigned v)
{
    tx[i]=(uint8_t)(v>>8);
    tx[i+1]=(uint8_t)v;
}
static uint32_t response_word(unsigned index)
{
    const uint8_t *p=&rx[9+index*4];
    return ((uint32_t)p[0]<<24)|((uint32_t)p[1]<<16)|((uint32_t)p[2]<<8)|p[3];
}
static void request(unsigned role,unsigned fc,unsigned offset,unsigned n,const uint32_t *values,unsigned exception)
{
    y044_stream *s=stations+role;
    unsigned i,pos,fragment,total=fc==16 ? 13+4*n : 12;
    if (fail) return;
    ++sent;
    memset(tx,0,sizeof tx);
    word16(0,sent);
    word16(4,total-6);
    tx[6]=1;
    tx[7]=(uint8_t)fc;
    word16(8,offset/2);
    word16(10,2*n);
    if (fc==16) {
        tx[12]=(uint8_t)(4*n);
        for (i=0;i<n;++i) {
            word16(13+i*4,values[i]>>16);
            word16(15+i*4,values[i]);
        }
    }
    /* These fragments are deliberately unrelated to the 16-bit boundaries. */
    for (pos=0;pos<total;pos+=fragment) {
        fragment=1+(sent+pos)%7;
        if (fragment>total-pos) fragment=total-pos;
        EXPECT(y044_feed(s,role,&io,tx+pos,fragment,save,s)==0);
        EXPECT(answers==(pos+fragment==total ? sent : sent-1));
    }
    EXPECT(!s->used && rx_size==6+256u*rx[4]+rx[5] && memcmp(tx,rx,4)==0 && rx[6]==1);
    if (exception) EXPECT(rx_size==9 && rx[7]==(fc|0x80) && rx[8]==exception);
    else if (fc==16) EXPECT(rx_size==12 && memcmp(tx+7,rx+7,5)==0);
    else EXPECT(rx_size==9+4*n && rx[7]==fc && rx[8]==4*n);
}
static void write_one(unsigned role,unsigned off,uint32_t v,unsigned exception)
{
    request(role,16,off,1,&v,exception);
}
static void read_expect(unsigned role,unsigned fc,unsigned off,uint32_t value,uint32_t mask)
{
    request(role,fc,off,1,NULL,0);
    if (!fail && (response_word(0)&mask)!=(value&mask))
        printf("DPI offset 0x%03x expected %08x mask %08x actual %08x\n",off,value,mask,response_word(0));
    EXPECT((response_word(0)&mask)==(value&mask));
}

int y044_network_test(int *error_line,int *requests,int *transactions)
{
    unsigned i;
    uint32_t setup[20]={0,598,90,10000,0,1,650,205,4,13,2,0x20002000,32768,32768,
                        0x01020408,0,0,0,0,0x01};
    memset(stations,0,sizeof stations);
    rx_size=sent=answers=fail=accesses=0;
    request(0,3,0,2,NULL,0);
    EXPECT(response_word(0)==0x59303434u && response_word(1)==0x00010000u);
    read_expect(1,4,0x178,300000000u,~0u);
    read_expect(1,3,0xc0,1,~0u);
    read_expect(0,4,0xd4,128,~0u);
    write_one(1,0x14,0xa4411234,6);                  /* station not selected */
    write_one(0,0x14,0xa440fffe,0);
    write_one(0,0x14,0xa440fffe,3);                  /* no lease replay */
    write_one(0,0x14,0xa440ffff,0);
    write_one(0,0x14,0xa4400000,0);
    read_expect(0,3,0x14,0,~0u);
    read_expect(0,3,8,0x710,0x7ff);
    write_one(1,0x24,20,6);
    write_one(0,0xf0,1,2);                            /* no per-module control */
    request(0,16,0x20,20,setup,0);
    request(1,3,0x20,20,NULL,0);
    for (i=0;i<20;i++) EXPECT(response_word(i)==setup[i]);
    write_one(0,0x24,0x10256,0);                     /* invalid full-width shadow */
    write_one(0,0x10,0x59440001,6);
    read_expect(0,4,0x18,0x22,0xffff);               /* range plus OV <= invalid setpoint */
    read_expect(0,4,0x160,0,~0u);
    write_one(0,0x24,598,0);
    write_one(0,0x10,0x59440001,0);
    read_expect(1,4,0x160,598,~0u);
    read_expect(1,4,0x16c,(10000u<<10)|90u,~0u);
    read_expect(1,4,0x170,(2u<<26)|(4u<<22)|(13u<<16)|(205u<<7),~0u);
    write_one(1,0x10,0x59440002,6);                  /* rejected before GP0 command */
    write_one(0,0x10,0x59440002,6);                  /* rejected by PL boot interlock */
    read_expect(0,3,0x10,0x00030002u,~0u);
    write_one(0,0x10,0x59440010,0);
    read_expect(1,4,8,0x8080,0x8080);
    write_one(1,0x10,0x59440011,0);                  /* remote OFF remains available */
    read_expect(0,4,8,0,0x8080);
    read_expect(0,3,0x10,0x00050111u,~0u);
    read_expect(1,3,0x0c,0,~0u);
    EXPECT(answers==sent);
    *error_line=(int)fail;
    *requests=(int)sent;
    *transactions=(int)accesses;
    return 0;
}
