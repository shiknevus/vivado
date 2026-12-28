#ifndef Y044_NET_H
#define Y044_NET_H
#include <stdint.h>
#include <stddef.h>

/* Modbus/TCP, unit 1. PLC address = PL byte offset / 2, zero based.
 * 32-bit words are transferred high register first, network byte order.
 * The parser is intentionally independent of lwIP and Xilinx headers. */
enum { Y044_LOCAL=0, Y044_REMOTE=1, Y044_ADU_MAX=260 };
typedef struct {
    uint8_t buf[Y044_ADU_MAX];
    unsigned used;
} y044_stream;
typedef struct {
    uint32_t (*read32)(unsigned offset);
    void (*write32)(unsigned offset, uint32_t value);
} y044_io;
typedef int (*y044_reply)(void *context, const uint8_t *buf, unsigned size);
int y044_feed(y044_stream *s, unsigned role, const y044_io *io,
              const uint8_t *data, size_t len, y044_reply reply, void *context);
#endif
