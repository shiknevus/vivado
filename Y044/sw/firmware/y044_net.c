#include "y044_net.h"
#include <string.h>

enum { STAT=8, COMMAND=16, HEARTBEAT=20, SHADOW=32, LAST=0x6c };
enum { ILLEGAL_FUNCTION=1, ILLEGAL_ADDRESS=2, ILLEGAL_VALUE=3, INTERNAL=4, BUSY=6 };

static unsigned u16(const uint8_t *p)
{
    return ((unsigned)p[0] << 8) | p[1];
}
static void be16(uint8_t *p, unsigned v)
{
    p[0]=(uint8_t)(v >> 8);
    p[1]=(uint8_t)v;
}
static uint32_t u32(const uint8_t *p)
{
    return ((uint32_t)u16(p) << 16) | u16(p+2);
}
static int exception(uint8_t *tx, unsigned reason)
{
    tx[7] |= 0x80;
    tx[8]=(uint8_t)reason;
    be16(tx+4,3);
    return 9;
}

static int readable(unsigned off)
{
    return off<=LAST || (off>=0x80 && off<=0x17c) || (off>=0x800 && off<=0xffc);
}

/* Only the selected owner may write. STOP, OFF and OPEN remain available
 * to either known operator station. There is no direct module bitmap write. */
static unsigned write_words(const y044_io *io, unsigned role, unsigned off,
                            const uint8_t *payload, unsigned words)
{
    uint32_t value=u32(payload), status=io->read32(STAT);
    unsigned own=((status>>12)&1u)==role, i;
    if (off==COMMAND && words==1) {
        unsigned op=value & 255u;
        uint32_t before,after;
        if ((value>>8)!=0x594400u) return ILLEGAL_VALUE;
        if (!own && op!=4 && op!=0x11 && op!=0x13 && op!=0x15) return BUSY;
        before=io->read32(COMMAND);
        io->write32(COMMAND,value);
        after=io->read32(COMMAND);
        if ((uint16_t)(after>>16)!=(uint16_t)((before>>16)+1)) return INTERNAL;
        if ((after&0x1ff)!=(0x100u|op)) return BUSY;
        return 0;
    }
    if (!own) return BUSY;
    if (off==HEARTBEAT && words==1) {
        uint32_t prev=io->read32(HEARTBEAT);
        if ((value>>16)!=(0xa440u+role)) return ILLEGAL_VALUE;
        if ((status&0x10u) && (uint16_t)value!=(uint16_t)(prev+1)) return ILLEGAL_VALUE;
        io->write32(HEARTBEAT,value);
        if ((io->read32(HEARTBEAT)&0x1ffffu)!=(value&0x1ffffu)
            || !(io->read32(STAT)&0x10u)) return BUSY;
        return 0;
    }
    if (off<SHADOW || off+4u*(words-1)>LAST) return ILLEGAL_ADDRESS;
    /* Each write is staged. Only CMD_COMMIT can atomically change the run
     * settings. Check accepted writes against both readback and reject count. */
    if ((status&0x17u)!=0x10u) return BUSY;
    {
        uint32_t prev=io->read32(0x18)>>16;
        for (i=0;i<words;i++) io->write32(off+4*i,u32(payload+4*i));
        for (i=0;i<words;i++)
            if (io->read32(off+4*i)!=u32(payload+4*i)) return BUSY;
        if ((io->read32(0x18)>>16)!=prev) return BUSY;
    }
    return 0;
}

static int dispatch(const uint8_t *buf, unsigned size, unsigned role, const y044_io *io,
                    uint8_t *tx)
{
    unsigned fc=buf[7], reg, qty, rc, k;
    uint32_t word=0;
    memcpy(tx,buf,8);
    if (buf[6]!=1 || role>Y044_REMOTE) return -1;
    if (fc!=3 && fc!=4 && fc!=16) return exception(tx,ILLEGAL_FUNCTION);
    if (size<12) return exception(tx,ILLEGAL_VALUE);
    reg=u16(buf+8);
    qty=u16(buf+10);
    if (qty==0 || qty>(fc==16 ? 123u : 125u)) return exception(tx,ILLEGAL_VALUE);
    if (reg+qty>2048) return exception(tx,ILLEGAL_ADDRESS);
    if (fc==16) {
        if (size!=13+qty*2 || buf[12]!=qty*2) return exception(tx,ILLEGAL_VALUE);
        if ((reg|qty)&1u) return exception(tx,ILLEGAL_ADDRESS);
        rc=write_words(io,role,reg*2,buf+13,qty/2);
        if (rc) return exception(tx,rc);
        be16(tx+4,6);
        memcpy(tx+8,buf+8,4);
        return 12;
    }
    if (size!=12) return exception(tx,ILLEGAL_VALUE);
    for (k=0;k<qty;k++) {
        unsigned off=((reg+k)>>1)*4;
        if (!readable(off)) return exception(tx,ILLEGAL_ADDRESS);
        if (!k || !((reg+k)&1)) word=io->read32(off);
        be16(tx+9+2*k,((reg+k)&1) ? word : (word>>16));
    }
    tx[8]=(uint8_t)(2*qty);
    be16(tx+4,3+2*qty);
    return (int)(9+2*qty);
}

int y044_feed(y044_stream *s, unsigned role, const y044_io *io,
              const uint8_t *data, size_t len, y044_reply reply, void *context)
{
    uint8_t tx[Y044_ADU_MAX];
    while (len--) {
        unsigned expected;
        int n;
        if (s->used>=sizeof s->buf) return -1;
        s->buf[s->used++]=*data++;
        if (s->used<6) continue;
        expected=6+u16(s->buf+4);
        if (u16(s->buf+2)!=0 || expected<8 || expected>sizeof s->buf) return -1;
        if (s->used<expected) continue;
        n=dispatch(s->buf,expected,role,io,tx);
        s->used=0;
        if (n<0 || reply(context,tx,(unsigned)n)!=0) return -1;
    }
    return 0;
}
