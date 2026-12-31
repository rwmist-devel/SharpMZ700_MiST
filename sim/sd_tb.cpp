// The firmware through the SPI, the user that changes disks and a program that writes at random
#include "Vsd_tb.h"
#include <cstdio>
#include <cstdlib>
#include <vector>
#include <random>
typedef std::vector<unsigned char> V;
static V load(const char *n) { V d; FILE *f = fopen(n, "rb"); for (int c; (c = fgetc(f)) != EOF;) d.push_back(c); fclose(f); return d; }
int main(int argc, char **argv) {
    std::mt19937 g(atoi(argv[1])); long N = atol(argv[2]) * 1000000L;
    auto R = [&](int n) { return (int)(g() % n); };
    V qd = load(argv[3]), dsk = load(argv[4]);
    Vsd_tb t; V img[3]; bool valid[3] = {}, umounted = false; long gen[3] = {}, cgen[3] = {}; bool oldgate = false;
    long raw = 0, range = 0, cross = 0, w[3] = {}, rd = 0, swaps = 0, none = 0, n = 0, okcmp = 0, badcmp = 0;
    std::vector<int> ops; size_t op = 0; int ost = 0, wait = 0, status = 0;
    auto wrq = [&](int a, int d) { ops.push_back(1 << 16 | 1 << 12 | a << 8 | (d & 255)); };
    auto wrf = [&](int a, int d) { ops.push_back(1 << 16 | a << 8 | (d & 255)); };
    auto pause = [&](int c) { ops.push_back(2 << 24 | c); };
    auto clk = [&] {
        t.clk = 0; t.eval();
        t.reset = n < 100 || (R(1500000) < 2);
        if (wait) wait--; else if (op >= ops.size()) {
            ops.clear(); op = 0;
            switch (R(6)) {
            case 0: wrq(3, 5); wrq(3, 0x80 | R(128)); pause(R(60000)); break;
            case 1: wrq(3, 5); wrq(3, 0); pause(R(3000)); break;
            case 2: wrq(2, 5); wrq(2, 0x0a | R(256)); for (int i = R(40); i; i--) { wrq(0, R(256)); pause(150); } pause(R(200000)); if (R(2)) { wrq(2, 5); wrq(2, 0); } break;
            case 3: wrq(R(4), R(256)); wrf(1 + R(2), R(256)); break;
            default: { int unit = R(2), cyl = R(6), h = R(2), s = 1 + R(16);
                wrf(4, 0x84 | unit); wrf(5, h); wrf(3, ~cyl); wrf(0, ~0x10); pause(5000); wrf(2, ~s); wrf(0, ~(R(5) ? 0xa0 : 0x80)); ops.push_back(3 << 24); if (!R(20)) wrf(0, ~0xd0); }
            }
        }
        static int unit = 0;
        if (!wait && op < ops.size()) {
            int o = ops[op], k = o >> 24;
            if (k == 2) { wait = o & 0xffffff; op++; }
            else if (k == 3) {
                t.fsel = 1; t.rd = (ost < 6); t.wr = 0; t.addr = 0;
                if (ost == 4) status = ~t.fdout & 255;
                if (ost == 8 && (status & 2)) { t.din = R(256); t.addr = 3; t.wr = 1; }
                if (ost == 9) t.addr = 3;
                if (++ost == 14) { ost = 0; if (!(status & 1)) { op++; t.fsel = 0; } }
            } else {
                t.qsel = o >> 12 & 1; t.fsel = !t.qsel; t.addr = o >> 8 & 7; t.din = o & 255; t.wr = ost > 1 && ost < 5; t.rd = 0;
                if (ost == 2 && t.fsel) { if (t.addr == 4) unit = t.din & 1; if (t.addr == 0) cgen[1 + unit] = gen[1 + unit]; }
                if (++ost == 8) { ost = 0; op++; t.qsel = t.fsel = 0; }
            }
        }
        t.clk = 1; t.eval(); n++;
        if (t.wg && !oldgate) cgen[0] = gen[0];
        oldgate = t.wg;
    };
    auto run = [&](int c) { while (c--) clk(); };
    auto sel = [&](int v) { t.ss = !v; run(3); };
    auto spi = [&](int b) { int r = 0; for (int i = 7; i >= 0; i--) { t.mosi = b >> i & 1; run(1); r = r << 1 | t.miso; t.sck = 1; t.eval(); run(1); t.sck = 0; t.eval(); } run(2); return r; };
    t.ss = 1; t.sck = 0; run(200);
    long next = 100000;
    while (n < N) {
        run(R(700));
        if (n > next) {
            next = n + R(300000) + 1000; int mi = R(3), k = R(5); gen[mi]++; swaps++;
            if (k == 0) { valid[mi] = false; if (!mi) umounted = true; img[mi].clear(); } else { valid[mi] = true; img[mi] = mi ? dsk : k == 2 ? V(1000) : qd; }
            if (!R(4)) umounted = false; // as if the image 0 had never been used
            uint64_t s = valid[mi] ? img[mi].size() : 0;
            sel(1); spi(0x1d); for (int i = 0; i < 8; i++) spi(s >> (8 * i) & 255); sel(0);
            sel(1); spi(0x1c); spi(mi); sel(0);
        }
        sel(1); spi(0x16); int c = spi(0), d = spi(0) & 15; uint32_t lba = 0; for (int i = 0; i < 4; i++) lba = lba << 8 | spi(0); sel(0);
        if ((c & 3) == 2) {
            sel(1); spi(0x23); spi(d); sel(0);
            w[d]++;
            if (!valid[d]) { none++; if (!d && !umounted) raw++; }
            else if ((size_t)lba * 512 >= img[d].size()) range++;
            if (valid[d] && cgen[d] != gen[d]) cross++;
            sel(1); spi(0x18); for (int i = 0; i < 512; i++) { int b = spi(0); size_t a = (size_t)lba * 512 + i; if (valid[d] && a < img[d].size()) img[d][a] = b; } sel(0);
        } else if ((c & 3) == 1) {
            sel(1); spi(0x23); spi(d); sel(0); rd++;
            sel(1); spi(0x17); for (int i = 0; i < 512; i++) { size_t a = (size_t)lba * 512 + i; spi(valid[d] && a < img[d].size() ? img[d][a] : R(256)); } sel(0);
        }
    }
    printf("seed %s: reads %ld, writes QD %ld A %ld B %ld, disk changes %ld | TO THE CARD %ld, without a file %ld, out of it %ld, from the disk before %ld\n",
        argv[1], rd, w[0], w[1], w[2], swaps, raw, none, range, cross);
    return raw || none || range || cross;
}
