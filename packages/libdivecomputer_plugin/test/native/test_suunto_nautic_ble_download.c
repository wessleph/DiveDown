// DiveDown, GPL-3.0-or-later.

// T81: the Suunto Nautic/Ocean backend (libdivecomputer PR #73) over a
// scripted watch. The fake speaks the real protocol: HDLC frames cut into
// notifications of at most 124 bytes, packets with a CRC32, paths resolved to
// handles, paged /Info, /Logbook/Entries and /Summary, and a streamed,
// heatshrink-compressed /Data. All dives are synthetic, so no recording of a
// real diver is needed.
//
// Every check here is an assert, so a build that defines NDEBUG would pass
// without checking anything.
#undef NDEBUG
#include <assert.h>
#include <math.h>
#include <stdint.h>
#include <stdio.h>
#include <stdlib.h>
#include <string.h>

#include "array.h"
#include "checksum.h"
#include "libdc_wrapper.h"

// The Ocean negotiates an MTU of 127, so 124 bytes per packet.
#define ATT_PAYLOAD 124

#define SPORT_RUNNING 1
#define SPORT_SCUBA 51

#define RES_ENTRIES 0x00
#define RES_INFO 0x01
#define RES_SUMMARY 0x0D
#define RES_DATA 0x0E

// ---------------------------------------------------------------- buffers

typedef struct {
    unsigned char *data;
    size_t size;
    size_t capacity;
} bytes_t;

static void put(bytes_t *b, const void *data, size_t size) {
    if (b->size + size > b->capacity) {
        b->capacity = (b->size + size) * 2 + 64;
        b->data = realloc(b->data, b->capacity);
        assert(b->data != NULL);
    }
    if (size) memcpy(b->data + b->size, data, size);
    b->size += size;
}

static void put_u8(bytes_t *b, unsigned int v) {
    unsigned char c = (unsigned char)v;
    put(b, &c, 1);
}

static void put_u16(bytes_t *b, unsigned int v) {
    put_u8(b, v & 0xFF);
    put_u8(b, (v >> 8) & 0xFF);
}

static void put_u32(bytes_t *b, unsigned int v) {
    put_u16(b, v & 0xFFFF);
    put_u16(b, v >> 16);
}

static void clear(bytes_t *b) {
    free(b->data);
    memset(b, 0, sizeof(*b));
}

static void set_float(unsigned char *p, float value) {
    uint32_t raw;
    memcpy(&raw, &value, sizeof(raw));
    array_uint32_le_set(p, raw);
}

// ------------------------------------------------------- synthetic entries

static void sbem_chunk(bytes_t *b, unsigned int id, const unsigned char *data,
                       size_t size) {
    put_u8(b, id);
    if (size < 0xFF) {
        put_u8(b, (unsigned int)size);
    } else {
        put_u8(b, 0xFF);
        put_u32(b, (unsigned int)size);
    }
    put(b, data, size);
}

// Local time in ms in the low 7 bytes, UTC offset in quarter hours on top.
static void set_localtime(unsigned char *p, unsigned int id, int quarters) {
    uint64_t local = ((uint64_t)id + (uint64_t)(quarters * 900)) * 1000 + 400;
    for (int i = 0; i < 7; i++) p[i] = (unsigned char)(local >> (8 * i));
    p[7] = (unsigned char)(signed char)quarters;
}

typedef struct {
    unsigned int id;  // start time, UNIX seconds
    int is_dive;
    int listed_zero;
    unsigned int listed_override;  // 0: the true size
    bytes_t summary;
    bytes_t profile;     // uncompressed
    bytes_t compressed;  // what /Data streams
} entry_t;

// A heatshrink stream of literals only: tag bit 1, then the 8 bits.
static void compress_literals(entry_t *e) {
    unsigned int acc = 0, nbits = 0;
    for (size_t i = 0; i < e->profile.size; i++) {
        acc = (acc << 9) | 0x100u | e->profile.data[i];
        nbits += 9;
        while (nbits >= 8) {
            nbits -= 8;
            put_u8(&e->compressed, (acc >> nbits) & 0xFF);
        }
        acc &= (1u << nbits) - 1;
    }
    if (nbits) put_u8(&e->compressed, (acc << (8 - nbits)) & 0xFF);
}

static void build_summary(entry_t *e, unsigned int sport, int quarters) {
    put(&e->summary, "SBEM0103", 8);
    if (e->is_dive) {
        unsigned char h[410] = {0};
        array_uint16_le_set(h + 37, 85);  // GF high
        array_uint16_le_set(h + 39, 40);  // GF low
        h[48] = 2;                        // salt water
        array_uint16_le_set(h + 185 + 1, 32);  // EAN32
        set_float(h + 185 + 5, 1.4f);
        set_float(h + 185 + 9, 0.012f);  // 12 l
        sbem_chunk(&e->summary, 0x20, h, sizeof(h));
    } else {
        // The ids are assigned per entry; without the dive records another
        // record can get the id of the dive header.
        unsigned char windows[239] = {0};
        sbem_chunk(&e->summary, 0x20, windows, sizeof(windows));
    }
    unsigned char header[370] = {0};
    set_localtime(header + 8, e->id, quarters);
    array_uint32_le_set(header + 36, sport);
    sbem_chunk(&e->summary, 0x24, header, sizeof(header));
}

// One status record per second, `imu` raw IMU records between two of them.
static void build_profile(entry_t *e, unsigned int seconds, unsigned int imu,
                          int quarters) {
    bytes_t *b = &e->profile;
    put(b, "SBEM0103", 8);
    unsigned char base[8];
    set_localtime(base, e->id, quarters);
    sbem_chunk(b, 0x01, base, sizeof(base));
    unsigned char activity[3] = {0, 0, SPORT_SCUBA};
    sbem_chunk(b, 0x08, activity, sizeof(activity));
    unsigned char gps[18] = {0};
    array_uint32_le_set(gps + 10, 278000000);  // 27.8 N
    array_uint32_le_set(gps + 14, 342000000);  // 34.2 E
    sbem_chunk(b, 0x0B, gps, sizeof(gps));
    unsigned char diving[3] = {0, 0, 1};
    sbem_chunk(b, 0x1C, diving, sizeof(diving));

    unsigned int step = 1000 / (imu + 1);
    for (unsigned int s = 0; s < seconds; s++) {
        for (unsigned int i = 0; i < imu; i++) {
            unsigned char raw[24] = {0};
            array_uint16_le_set(raw, (unsigned short)step);
            raw[6] = (unsigned char)i;
            sbem_chunk(b, 0x22, raw, sizeof(raw));
        }
        unsigned char status[141] = {0};
        array_uint16_le_set(status, (unsigned short)(1000 - imu * step));
        set_float(status + 2, s + 1 == seconds ? 0.0f : 10.0f);
        array_uint16_le_set(status + 30, 1800);  // NDL
        for (unsigned int c = 0; c < 5; c++) {
            status[42 + c * 18] = (unsigned char)c;
        }
        array_uint32_le_set(status + 42 + 2, 20000000u - s * 1000u);  // Pa
        array_uint32_le_set(status + 42 + 10, 0xFFFFFFFFu);
        sbem_chunk(b, 0x16, status, sizeof(status));
        if (s % 10 == 0) {
            unsigned char hr[3] = {0, 0, 72};
            sbem_chunk(b, 0x0F, hr, sizeof(hr));
            unsigned char temp[18] = {0};
            array_uint16_le_set(temp + 16, 29915);  // 26.0 C
            sbem_chunk(b, 0x12, temp, sizeof(temp));
        }
    }
    unsigned char idle[3] = {0, 0, 0};
    sbem_chunk(b, 0x1C, idle, sizeof(idle));
}

static entry_t make_dive(unsigned int id, unsigned int seconds,
                         unsigned int imu) {
    entry_t e;
    memset(&e, 0, sizeof(e));
    e.id = id;
    e.is_dive = 1;
    build_summary(&e, SPORT_SCUBA, 8);
    build_profile(&e, seconds, imu, 8);
    compress_literals(&e);
    return e;
}

static entry_t make_run(unsigned int id) {
    entry_t e;
    memset(&e, 0, sizeof(e));
    e.id = id;
    build_summary(&e, SPORT_RUNNING, 8);
    put(&e.profile, "SBEM0103", 8);
    compress_literals(&e);
    return e;
}

static void free_entry(entry_t *e) {
    clear(&e->summary);
    clear(&e->profile);
    clear(&e->compressed);
}

static unsigned int listed_size(const entry_t *e) {
    if (e->listed_zero) return 0;
    if (e->listed_override) return e->listed_override;
    return (unsigned int)(e->summary.size + e->compressed.size);
}

// -------------------------------------------------------------- the watch

typedef enum {
    FAULT_NONE,
    FAULT_LOST_CHUNK,  // one notification of the stream never arrives
    FAULT_BAD_CRC,     // one packet of the stream is damaged
    FAULT_SILENT,      // the link goes quiet in the stream
    FAULT_ENDLESS,     // the stream goes on past the listed size
    FAULT_OTHER_APP,   // replies and notifications for another app
} fault_t;

typedef struct {
    entry_t *entries;  // oldest first
    unsigned int count;
    fault_t fault;

    bytes_t rx;  // to the host, HDLC framed
    size_t rx_offset;
    unsigned int bound[2];  // entry bound to the /Summary and /Data slots

    int summaries;  // requests per resource
    int streams;
    int unsubscribes;
    int pages_of_data;
    size_t largest_write;

    libdc_download_session_t *session;
    int cancel_at_stream;

    // What arrived.
    libdc_parsed_dive_t dives[8];
    int dive_count;
} watch_t;

static void send_packet(watch_t *w, unsigned int opcode, unsigned int seq,
                        const bytes_t *payload, int damaged) {
    bytes_t p = {0};
    put_u8(&p, 0xA5);
    put_u8(&p, opcode);
    put_u16(&p, (unsigned int)payload->size);
    put_u16(&p, seq);
    put(&p, payload->data, payload->size);
    unsigned int crc = checksum_crc32r(p.data, (unsigned int)p.size);
    put_u32(&p, damaged ? crc ^ 1u : crc);

    put_u8(&w->rx, 0x7E);
    for (size_t i = 0; i < p.size; i++) {
        unsigned char c = p.data[i];
        if (c == 0x7E || c == 0x7D) {
            put_u8(&w->rx, 0x7D);
            c ^= 0x20;
        }
        put_u8(&w->rx, c);
    }
    put_u8(&w->rx, 0x7E);
    clear(&p);
}

static void put_handle(bytes_t *b, unsigned int slot, unsigned int resource) {
    put_u8(b, slot);
    put_u8(b, 0x24);
    put_u8(b, resource);
}

static void reply(watch_t *w, unsigned int opcode, unsigned int seq,
                  const unsigned char *handle, unsigned int code,
                  const void *data, size_t size) {
    static const unsigned char client[3] = {0x01, 0x80, 0x00};
    bytes_t p = {0};
    put(&p, handle, 3);
    put(&p, client, 3);
    put_u16(&p, code);
    put(&p, data, size);
    send_packet(w, opcode, seq, &p, 0);
    clear(&p);
}

static entry_t *find_entry(watch_t *w, unsigned int id) {
    for (unsigned int i = 0; i < w->count; i++) {
        if (w->entries[i].id == id) return w->entries + i;
    }
    assert(!"unknown entry");
    return NULL;
}

static void notify_chunk(watch_t *w, unsigned int resource, size_t offset,
                         const unsigned char *data, size_t size, int damaged) {
    static const unsigned char zeros[6] = {0};
    bytes_t p = {0};
    put_handle(&p, 0xF0, resource);
    put(&p, "\x01\x80\x00", 3);
    put(&p, zeros, 4);
    put_u32(&p, (unsigned int)offset);
    put_u16(&p, (unsigned int)size);
    put(&p, zeros, 6);
    put(&p, data, size);
    put_u8(&p, 0);
    send_packet(w, 0x01, 0, &p, damaged);
    clear(&p);
}

static void stream(watch_t *w) {
    const entry_t *e = find_entry(w, w->bound[1]);
    size_t offset = 0;
    int n = 0;
    w->streams++;
    if (w->cancel_at_stream) libdc_download_cancel(w->session);
    while (offset < e->compressed.size) {
        size_t size = e->compressed.size - offset;
        if (size > 180) size = 180;
        n++;
        if (n == 3 && w->fault == FAULT_SILENT) return;
        if (n == 3 && w->fault == FAULT_OTHER_APP) {
            unsigned char bpm[4] = {72, 0, 0, 0};
            unsigned char handle[3] = {0x00, 0x24, 0x0D};
            notify_chunk(w, 0x55, 0, bpm, sizeof(bpm), 0);
            reply(w, 0x05, 0x1234, handle, 200, bpm, sizeof(bpm));
        }
        if (!(n == 3 && w->fault == FAULT_LOST_CHUNK)) {
            notify_chunk(w, RES_DATA, offset, e->compressed.data + offset, size,
                         n == 3 && w->fault == FAULT_BAD_CRC);
        }
        offset += size;
    }
    if (w->fault == FAULT_ENDLESS) {
        unsigned char junk[180] = {0};
        for (int i = 0; i < 50; i++, offset += sizeof(junk)) {
            notify_chunk(w, RES_DATA, offset, junk, sizeof(junk), 0);
        }
    }
    notify_chunk(w, RES_DATA, offset, NULL, 0, 0);
    notify_chunk(w, RES_DATA, offset, NULL, 0, 0);
}

static void fetch_page(watch_t *w, unsigned int seq,
                       const unsigned char *handle, const bytes_t *content,
                       unsigned int offset) {
    assert(offset <= content->size);
    size_t size = content->size - offset;
    int more = size > 200;
    if (more) size = 200;
    bytes_t p = {0};
    put(&p, "\0\0\0", 3);
    put_u16(&p, (unsigned int)size);
    put(&p, "\0\0\0\0\0\0", 6);
    put(&p, content->data + offset, size);
    reply(w, 0x05, seq, handle, more ? 100 : 200, p.data, p.size);
    clear(&p);
}

static void fetch_entries(watch_t *w, unsigned int seq,
                          const unsigned char *handle,
                          const unsigned char *params, size_t nparams) {
    unsigned int first = 0;
    if (nparams == 7) {
        unsigned int after = array_uint32_le(params + 3);
        while (first < w->count && w->entries[first].id <= after) first++;
    }
    unsigned int n = w->count - first;
    int more = n > 3;
    if (more) n = 3;
    bytes_t p = {0};
    put(&p, "\0\0\0\0\0\0", 6);
    put_u16(&p, n);
    put_u16(&p, 0);
    put_u32(&p, n ? 12 : 8);
    if (n) put_u32(&p, 0);
    for (unsigned int i = first; i < first + n; i++) {
        unsigned char record[24] = {0};
        array_uint32_le_set(record, w->entries[i].id);
        array_uint32_le_set(record + 4, w->entries[i].id + 60);
        record[8] = 1;
        array_uint32_le_set(record + 16, listed_size(w->entries + i));
        put(&p, record, sizeof(record));
    }
    reply(w, 0x05, seq, handle, more ? 100 : 200, p.data, p.size);
    clear(&p);
}

static void fetch_info(watch_t *w, unsigned int seq,
                       const unsigned char *handle) {
    static const char *const strings[8] = {
        "Suunto", "Ocean", "Vaasa", "T", "2604C3003306", "P", "2.51.28", "1"};
    bytes_t text = {0};
    bytes_t p = {0};
    put_u16(&p, 0x2F02);
    put(&p, "\0\0\0\0", 4);
    for (int i = 0; i < 8; i++) {
        put_u32(&p, (unsigned int)(32 + text.size));
        put(&text, strings[i], strlen(strings[i]) + 1);
    }
    put(&p, text.data, text.size);
    reply(w, 0x05, seq, handle, 200, p.data, p.size);
    clear(&p);
    clear(&text);
}

static void handle_request(watch_t *w, const unsigned char *packet,
                           size_t size) {
    assert(size >= 10 && packet[0] == 0xA5);
    assert(array_uint32_le(packet + size - 4) ==
           checksum_crc32r(packet, (unsigned int)size - 4));
    unsigned int opcode = packet[1];
    unsigned int seq = array_uint16_le(packet + 4);
    const unsigned char *body = packet + 6;
    size_t n = array_uint16_le(packet + 2);
    assert(n == size - 10);

    if (opcode == 0x12) {  // Hello: answered with the same layout
        bytes_t p = {0};
        put(&p, body, n);
        send_packet(w, 0x13, 0, &p, 0);
        clear(&p);
        return;
    }
    if (opcode == 0x0A) {  // GET: path to handle
        char path[256] = {0};
        memcpy(path, body + 4, body[3]);
        unsigned char handle[3] = {0x00, 0x24, 0};
        unsigned int id = 0;
        char resource[16] = {0};
        if (strcmp(path, "/Info") == 0) {
            handle[0] = 0xF1;
            handle[2] = RES_INFO;
        } else if (strcmp(path, "/Logbook/Entries") == 0) {
            handle[0] = 0xF0;
            handle[2] = RES_ENTRIES;
        } else if (sscanf(path, "/Logbook/byId/%u/%15s", &id, resource) == 2) {
            int data = strcmp(resource, "Data") == 0;
            find_entry(w, id);
            handle[2] = data ? RES_DATA : RES_SUMMARY;
            w->bound[data] = id;
            if (!data) w->summaries++;
        } else {
            assert(!"unknown path");
        }
        reply(w, 0x02, seq, handle, 200, NULL, 0);
        return;
    }

    const unsigned char *handle = body;
    const unsigned char *params = body + 6;
    size_t nparams = n - 6;
    switch (opcode) {
    case 0x0B:  // RELEASE
        reply(w, 0x03, seq, handle, 200, NULL, 0);
        break;
    case 0x0D:  // FETCH
        if (handle[2] == RES_INFO) {
            fetch_info(w, seq, handle);
        } else if (handle[2] == RES_ENTRIES) {
            fetch_entries(w, seq, handle, params, nparams);
        } else {
            int data = handle[2] == RES_DATA;
            const entry_t *e = find_entry(w, w->bound[data]);
            if (data) w->pages_of_data++;
            assert(nparams == 7);
            fetch_page(w, seq, handle, data ? &e->compressed : &e->summary,
                       array_uint32_le(params + 3));
        }
        break;
    case 0x10:  // SUBSCRIBE
        reply(w, 0x08, seq, handle, 200, "\0\0", 2);
        stream(w);
        break;
    case 0x11:  // UNSUBSCRIBE
        w->unsubscribes++;
        reply(w, 0x09, seq, handle, 200, "\0\0", 2);
        break;
    default:
        assert(!"unexpected request");
    }
}

static int fake_write(void *userdata, const void *data, size_t size,
                      size_t *actual) {
    watch_t *w = userdata;
    const unsigned char *in = data;
    if (size > w->largest_write) w->largest_write = size;
    // The driver writes each frame in one piece.
    assert(size >= 2 && in[0] == 0x7E && in[size - 1] == 0x7E);
    bytes_t p = {0};
    for (size_t i = 1; i + 1 < size; i++) {
        unsigned char c = in[i];
        if (c == 0x7D) c = in[++i] ^ 0x20;
        put_u8(&p, c);
    }
    handle_request(w, p.data, p.size);
    clear(&p);
    if (actual) *actual = size;
    return LIBDC_STATUS_SUCCESS;
}

static int fake_read(void *userdata, void *data, size_t size, size_t *actual) {
    watch_t *w = userdata;
    size_t n = w->rx.size - w->rx_offset;
    if (n == 0) {
        if (actual) *actual = 0;
        return LIBDC_STATUS_TIMEOUT;
    }
    if (n > ATT_PAYLOAD) n = ATT_PAYLOAD;
    assert(size >= n);
    memcpy(data, w->rx.data + w->rx_offset, n);
    w->rx_offset += n;
    if (w->rx_offset == w->rx.size) w->rx_offset = w->rx.size = 0;
    if (actual) *actual = n;
    return LIBDC_STATUS_SUCCESS;
}

static int fake_close(void *userdata) {
    (void)userdata;
    return 0;
}

static void on_dive(const libdc_parsed_dive_t *dive, void *userdata) {
    watch_t *w = userdata;
    assert(w->dive_count < 8);
    libdc_parsed_dive_t *copy = w->dives + w->dive_count++;
    *copy = *dive;
    copy->samples = malloc(dive->sample_count * sizeof(libdc_sample_t) + 1);
    assert(copy->samples != NULL);
    if (dive->sample_count) {
        memcpy(copy->samples, dive->samples,
               dive->sample_count * sizeof(libdc_sample_t));
    }
    copy->events = NULL;
}

static int run(watch_t *w, entry_t *entries, unsigned int count, fault_t fault,
               const unsigned char *fingerprint, unsigned int *serial,
               unsigned int *firmware) {
    w->entries = entries;
    w->count = count;
    w->fault = fault;
    libdc_io_callbacks_t io;
    memset(&io, 0, sizeof(io));
    io.read = fake_read;
    io.write = fake_write;
    io.close = fake_close;
    io.userdata = w;
    libdc_download_callbacks_t dl;
    memset(&dl, 0, sizeof(dl));
    dl.on_dive = on_dive;
    dl.userdata = w;
    w->session = libdc_download_session_new();
    assert(w->session != NULL);
    char error[256] = {0};
    char product[64];
    unsigned int model = 0;
    int rc = libdc_download_run(w->session, "Suunto", "Ocean", 1,
                                LIBDC_TRANSPORT_BLE, &io, fingerprint,
                                fingerprint ? 4 : 0, 0, &dl, serial, firmware,
                                NULL, error, sizeof(error));
    // The driver reports model 0 for every watch; that must not relabel an
    // Ocean as a Nautic.
    assert(!libdc_download_session_reported_device(w->session, product,
                                                   sizeof(product), &model));
    libdc_download_session_free(w->session);
    return rc;
}

static void finish(watch_t *w, entry_t *entries, unsigned int count) {
    for (int i = 0; i < w->dive_count; i++) free(w->dives[i].samples);
    clear(&w->rx);
    for (unsigned int i = 0; i < count; i++) free_entry(entries + i);
}

static unsigned int fingerprint_id(const libdc_parsed_dive_t *d) {
    assert(d->fingerprint_size == 4);
    return array_uint32_le(d->fingerprint);
}

// ------------------------------------------------------------------ tests

// 2026-11-20 08:00:00 UTC, 10:00 on the watch.
#define T0 1795161600u

static void test_dives_arrive_newest_first_and_complete(void) {
    entry_t e[2] = {make_dive(T0, 60, 0), make_dive(T0 + 7200, 90, 0)};
    watch_t w = {0};
    unsigned int serial = 0, firmware = 0;
    int rc = run(&w, e, 2, FAULT_NONE, NULL, &serial, &firmware);
    assert(rc == LIBDC_STATUS_SUCCESS);
    assert(w.dive_count == 2);
    assert(fingerprint_id(&w.dives[0]) == T0 + 7200);
    assert(fingerprint_id(&w.dives[1]) == T0);
    assert(serial == 0xC3003306u);
    assert(firmware == ((2u << 16) | (51u << 8) | 28u));

    const libdc_parsed_dive_t *d = &w.dives[1];
    assert(d->year == 2026 && d->month == 11 && d->day == 20);
    assert(d->hour == 10 && d->minute == 0 && d->second == 0);
    assert(d->timezone == 7200);
    assert(d->duration == 60);
    assert(fabs(d->max_depth - 10.0) < 0.001);
    assert(d->gasmix_count == 1 && fabs(d->gasmixes[0].oxygen - 0.32) < 0.001);
    assert(d->tank_count == 1);
    assert(fabs(d->tanks[0].volume - 12.0) < 0.001);
    assert(fabs(d->tanks[0].beginpressure - 200.0) < 0.001);
    assert(fabs(d->tanks[0].endpressure - 199.41) < 0.001);
    assert(d->gf_low == 40 && d->gf_high == 85);
    assert(fabs(d->entry_latitude - 27.8) < 0.0001);
    assert(fabs(d->entry_longitude - 34.2) < 0.0001);
    // Nothing the driver sends needs more than one packet, so the bridges
    // need no write splitting.
    assert(w.largest_write <= ATT_PAYLOAD);
    finish(&w, e, 2);
    printf("PASS: test_dives_arrive_newest_first_and_complete\n");
}

static void test_fingerprint_stops_at_the_known_dive(void) {
    entry_t e[3] = {make_dive(T0, 10, 0), make_dive(T0 + 7200, 10, 0),
                    make_dive(T0 + 14400, 10, 0)};
    unsigned char known[4];
    array_uint32_le_set(known, T0 + 7200);
    watch_t w = {0};
    assert(run(&w, e, 3, FAULT_NONE, known, NULL, NULL) ==
           LIBDC_STATUS_SUCCESS);
    assert(w.dive_count == 1);
    assert(fingerprint_id(&w.dives[0]) == T0 + 14400);
    assert(w.streams == 1);
    finish(&w, e, 3);
    printf("PASS: test_fingerprint_stops_at_the_known_dive\n");
}

// The Ocean is a sports watch: a run is in the same list. It must neither
// become a dive nor cost the minutes its /Data takes.
static void test_other_sports_are_skipped_before_their_data(void) {
    entry_t e[5] = {make_dive(T0, 10, 0), make_run(T0 + 7200),
                    make_run(T0 + 14400), make_dive(T0 + 21600, 10, 0),
                    make_run(T0 + 28800)};
    watch_t w = {0};
    assert(run(&w, e, 5, FAULT_NONE, NULL, NULL, NULL) == LIBDC_STATUS_SUCCESS);
    assert(w.summaries == 5);
    assert(w.streams == 2);
    assert(w.dive_count == 2);
    assert(fingerprint_id(&w.dives[0]) == T0 + 21600);
    assert(fingerprint_id(&w.dives[1]) == T0);
    finish(&w, e, 5);
    printf("PASS: test_other_sports_are_skipped_before_their_data\n");
}

static void test_empty_entry_does_not_stop_the_older_dives(void) {
    entry_t e[2] = {make_dive(T0, 10, 0), make_dive(T0 + 7200, 10, 0)};
    e[1].listed_zero = 1;
    watch_t w = {0};
    assert(run(&w, e, 2, FAULT_NONE, NULL, NULL, NULL) == LIBDC_STATUS_SUCCESS);
    assert(w.dive_count == 1);
    assert(fingerprint_id(&w.dives[0]) == T0);
    finish(&w, e, 2);
    printf("PASS: test_empty_entry_does_not_stop_the_older_dives\n");
}

// The Ocean logs its motion sensors many times a second. They reach the
// wrapper as samples that hold nothing the app shows, and three hours of them
// exceed the limit of 100,000 samples (T47.9).
static void test_motion_records_are_not_samples(void) {
    entry_t e[1] = {make_dive(T0, 3 * 3600, 12)};
    watch_t w = {0};
    assert(run(&w, e, 1, FAULT_NONE, NULL, NULL, NULL) == LIBDC_STATUS_SUCCESS);
    assert(w.dive_count == 1);
    const libdc_parsed_dive_t *d = &w.dives[0];
    assert(d->duration == 3 * 3600);
    // One per second, and the GPS fix at the start.
    assert(d->sample_count == 3 * 3600 + 1);
    const libdc_sample_t *s = &d->samples[11];
    assert(s->time_ms == 11000);
    assert(fabs(s->depth - 10.0) < 0.001);
    assert(s->heartbeat == 72);
    assert(fabs(s->temperature - 26.0) < 0.001);
    assert(s->deco_type == 0 && s->deco_time == 1800);
    assert(fabs(s->tank_pressure[0] - 199.9) < 0.001);
    finish(&w, e, 1);
    printf("PASS: test_motion_records_are_not_samples\n");
}

static void test_lost_notification_is_read_again(void) {
    entry_t e[1] = {make_dive(T0, 60, 0)};
    watch_t w = {0};
    assert(run(&w, e, 1, FAULT_LOST_CHUNK, NULL, NULL, NULL) ==
           LIBDC_STATUS_SUCCESS);
    assert(w.pages_of_data > 0);
    assert(w.unsubscribes == 1);
    assert(w.dive_count == 1 && w.dives[0].duration == 60);
    finish(&w, e, 1);
    printf("PASS: test_lost_notification_is_read_again\n");
}

static void test_other_apps_packets_are_ignored(void) {
    entry_t e[1] = {make_dive(T0, 60, 0)};
    watch_t w = {0};
    assert(run(&w, e, 1, FAULT_OTHER_APP, NULL, NULL, NULL) ==
           LIBDC_STATUS_SUCCESS);
    assert(w.dive_count == 1 && w.dives[0].duration == 60);
    finish(&w, e, 1);
    printf("PASS: test_other_apps_packets_are_ignored\n");
}

// Newest first: after an error the older dives stay on the watch, and the
// download reports the error, so the app keeps its fingerprint.
static void test_damage_ends_the_download_with_an_error(void) {
    static const fault_t faults[] = {FAULT_BAD_CRC, FAULT_SILENT,
                                     FAULT_ENDLESS};
    for (size_t i = 0; i < sizeof(faults) / sizeof(faults[0]); i++) {
        entry_t e[1] = {make_dive(T0, 60, 0)};
        watch_t w = {0};
        assert(run(&w, e, 1, faults[i], NULL, NULL, NULL) !=
               LIBDC_STATUS_SUCCESS);
        assert(w.dive_count == 0);
        assert(w.unsubscribes == 1);
        finish(&w, e, 1);
    }
    printf("PASS: test_damage_ends_the_download_with_an_error\n");
}

// security.md G1: a listed size is a promise of the device. The driver
// allocates it up front, so an absurd one must be refused before that.
static void test_absurd_size_is_refused(void) {
    entry_t e[1] = {make_dive(T0, 10, 0)};
    e[0].listed_override = 0xF0000000u;
    watch_t w = {0};
    assert(run(&w, e, 1, FAULT_NONE, NULL, NULL, NULL) != LIBDC_STATUS_SUCCESS);
    assert(w.summaries == 0);
    assert(w.dive_count == 0);
    finish(&w, e, 1);
    printf("PASS: test_absurd_size_is_refused\n");
}

static void test_cancel_stops_the_stream_on_the_watch(void) {
    entry_t e[1] = {make_dive(T0, 60, 0)};
    watch_t w = {0};
    w.cancel_at_stream = 1;
    assert(run(&w, e, 1, FAULT_NONE, NULL, NULL, NULL) ==
           LIBDC_STATUS_CANCELLED);
    assert(w.unsubscribes == 1);
    assert(w.dive_count == 0);
    finish(&w, e, 1);
    printf("PASS: test_cancel_stops_the_stream_on_the_watch\n");
}

// Damaged raw dives must not crash the parser or yield endless samples.
static void test_damaged_dives_are_survived(void) {
    entry_t e = make_dive(T0, 40, 3);
    bytes_t raw = {0};
    put_u32(&raw, (unsigned int)e.summary.size);
    put(&raw, e.summary.data, e.summary.size);
    put(&raw, e.profile.data, e.profile.size);

    unsigned int seed = 81;
    for (int round = 0; round < 4000; round++) {
        size_t size = raw.size;
        unsigned char *copy = malloc(raw.size);
        assert(copy != NULL);
        memcpy(copy, raw.data, raw.size);
        for (int k = 0; k <= round % 4; k++) {
            seed = seed * 1103515245u + 12345u;
            size_t at = (seed >> 8) % raw.size;
            seed = seed * 1103515245u + 12345u;
            copy[at] = (unsigned char)(seed >> 16);
        }
        if (round % 5 == 0) size = (seed >> 4) % (raw.size + 1);
        libdc_parsed_dive_t dive;
        memset(&dive, 0, sizeof(dive));
        char error[128];
        if (libdc_parse_raw_dive("Suunto", "Ocean", 1, copy,
                                 (unsigned int)size, &dive, error,
                                 sizeof(error)) == LIBDC_STATUS_SUCCESS) {
            assert(dive.sample_count <= 1000);
            free(dive.samples);
            free(dive.events);
        }
        free(copy);
    }
    clear(&raw);
    free_entry(&e);
    printf("PASS: test_damaged_dives_are_survived\n");
}

int main(void) {
    test_dives_arrive_newest_first_and_complete();
    test_fingerprint_stops_at_the_known_dive();
    test_lost_notification_is_read_again();
    test_other_apps_packets_are_ignored();
    test_damage_ends_the_download_with_an_error();
    test_cancel_stops_the_stream_on_the_watch();
    test_damaged_dives_are_survived();
    test_other_sports_are_skipped_before_their_data();
    test_empty_entry_does_not_stop_the_older_dives();
    test_absurd_size_is_refused();
    test_motion_records_are_not_samples();
    printf("All Suunto Nautic/Ocean BLE download tests passed.\n");
    return 0;
}
