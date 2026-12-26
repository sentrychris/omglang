/* air HOST PORT [accept]: the frames of mac80211_hwsim's radio (Linux) over a TCP connection, so that
 * something outside of this machine can be on the same channel. Each message:
 *   length (4 bytes, of the rest), kind (1), id (4), and for
 *   kind 1, a frame:   MHz (2), rate (1: index of hwsim), signal in dBm (1), the 802.11 frame without FCS
 *   kind 2, an answer: 1 when somebody has acknowledged it
 */
#include <stdio.h>
#include <stdlib.h>
#include <string.h>
#include <unistd.h>
#include <poll.h>
#include <errno.h>
#include <stdint.h>
#include <arpa/inet.h>
#include <netinet/tcp.h>
#include <sys/socket.h>
#include <linux/netlink.h>
#include <linux/genetlink.h>

static int nl, tcp, family; static uint32_t seq = 1;
static unsigned char radio[6]; static int have_radio;
static struct { uint32_t id, flags; uint64_t cookie; unsigned char tx[6], info[32]; int n, used; } sent[256];
static uint32_t next_id = 1;

static unsigned char m[20000]; static int mn;
static void begin(int type, int cmd, int flags) {
    struct nlmsghdr *h = (void *)m; memset(m, 0, 20); h->nlmsg_type = type; h->nlmsg_flags = NLM_F_REQUEST | flags; h->nlmsg_seq = seq++;
    struct genlmsghdr *g = (void *)(m + 16); g->cmd = cmd; g->version = 1; mn = 20;
}
static void attr(int type, const void *p, int n) {
    struct nlattr *a = (void *)(m + mn); a->nla_type = type; a->nla_len = 4 + n; memcpy(m + mn + 4, p, n); mn += 4 + n; while (mn & 3) m[mn++] = 0;
}
static void attr32(int type, uint32_t v) { attr(type, &v, 4); }
static void go(void) { ((struct nlmsghdr *)m)->nlmsg_len = mn; if (send(nl, m, mn, 0) < 0) perror("send"); }
static void full(int fd, const void *p, int n) { while (n > 0) { int r = write(fd, p, n); if (r <= 0) exit(2); p = (char *)p + r; n -= r; } }

static void out(int kind, uint32_t id, const void *a, int an, const void *b, int bn) {
    unsigned char h[9]; uint32_t n = 5 + an + bn; memcpy(h, &n, 4); h[4] = kind; memcpy(h + 5, &id, 4);
    full(tcp, h, 9); full(tcp, a, an); if (bn) full(tcp, b, bn);
}

static void from_radio(unsigned char *p, int n) {
    unsigned char *frame = 0, *tx = 0, *info = 0; int fn = 0, in = 0; uint32_t flags = 0, freq = 2412; uint64_t cookie = 0;
    for (int i = 0; i + 4 <= n;) {
        struct nlattr *a = (void *)(p + i); if (a->nla_len < 4) break; unsigned char *v = p + i + 4; int l = a->nla_len - 4;
        switch (a->nla_type & 0x3FFF) {
        case 2: tx = v; break; case 3: frame = v; fn = l; break; case 4: memcpy(&flags, v, 4); break;
        case 7: info = v; in = l; break; case 8: memcpy(&cookie, v, 8); break; case 19: memcpy(&freq, v, 4); break;
        }
        i += (a->nla_len + 3) & ~3;
    }
    if (!frame || !tx) return;
    memcpy(radio, tx, 6); have_radio = 1;
    int k = next_id & 255; sent[k].id = next_id; sent[k].flags = flags; sent[k].cookie = cookie; memcpy(sent[k].tx, tx, 6);
    sent[k].n = in > 32 ? 32 : in; memcpy(sent[k].info, info, sent[k].n); sent[k].used = 1;
    unsigned char h[4] = { freq & 255, freq >> 8, info ? info[0] : 0, (unsigned char)-40 };
    out(1, next_id++, h, 4, frame, fn);
}

static void from_air(unsigned char *p, int n) {
    uint32_t id; memcpy(&id, p + 1, 4);
    if (p[0] == 2) {
        int k = id & 255; if (!sent[k].used || sent[k].id != id) return; sent[k].used = 0;
        begin(family, 3, 0); attr(2, sent[k].tx, 6); attr32(4, sent[k].flags | (p[5] ? 4 : 0)); attr32(6, -40);
        if (sent[k].n >= 2) { sent[k].info[1] = 1; for (int i = 3; i < sent[k].n; i += 2) sent[k].info[i - 1] = 255, sent[k].info[i] = 0; }
        attr(7, sent[k].info, sent[k].n); attr(8, &sent[k].cookie, 8); go();
        return;
    }
    if (p[0] != 1 || n < 9 + 10 || !have_radio) return;
    uint32_t freq = p[5] | p[6] << 8;
    unsigned char ok = 1; out(2, id, &ok, 1, 0, 0);
    begin(family, 2, 0); attr(1, radio, 6); attr(3, p + 9, n - 9); attr32(5, p[7]); attr32(6, (int)(signed char)p[8]); attr32(19, freq); go();
}

int main(int c, char **v) {
    nl = socket(AF_NETLINK, SOCK_RAW, NETLINK_GENERIC);
    struct sockaddr_nl sa = { .nl_family = AF_NETLINK }; bind(nl, (void *)&sa, sizeof sa);
    int big = 4 << 20; setsockopt(nl, SOL_SOCKET, SO_RCVBUFFORCE, &big, 4);
    begin(GENL_ID_CTRL, CTRL_CMD_GETFAMILY, 0); attr(CTRL_ATTR_FAMILY_NAME, "MAC80211_HWSIM", 15); go();
    static unsigned char b[65536], t[65536]; int r = recv(nl, b, sizeof b, 0), tn = 0;
    for (int i = 20; i + 4 <= r;) { struct nlattr *a = (void *)(b + i); if (a->nla_type == CTRL_ATTR_FAMILY_ID) family = *(uint16_t *)(b + i + 4); if (a->nla_len < 4) break; i += (a->nla_len + 3) & ~3; }
    if (!family) { puts("air: no hwsim"); return 1; }
    struct sockaddr_in in = { .sin_family = AF_INET, .sin_port = htons(atoi(v[2])) }; inet_pton(AF_INET, v[1], &in.sin_addr);
    for (int i = 0; i < 300; i++) { tcp = socket(AF_INET, SOCK_STREAM, 0); if (!connect(tcp, (void *)&in, sizeof in)) break; close(tcp); tcp = -1; usleep(100000); }
    if (tcp < 0) { puts("air: nobody there"); return 1; }
    int one = 1; setsockopt(tcp, IPPROTO_TCP, TCP_NODELAY, &one, 4);
    begin(family, 1, NLM_F_ACK); go();
    puts("air: on"); fflush(stdout);
    struct pollfd f[2] = { { nl, POLLIN }, { tcp, POLLIN } };
    for (;;) {
        poll(f, 2, -1);
        if (f[0].revents) {
            r = recv(nl, b, sizeof b, MSG_DONTWAIT);
            for (int i = 0; r > 0 && i + 16 <= r;) {
                struct nlmsghdr *h = (void *)(b + i); if (h->nlmsg_len < 16) break;
                if (h->nlmsg_type == family && b[i + 16] == 2) from_radio(b + i + 20, h->nlmsg_len - 20);
                if (h->nlmsg_type == NLMSG_ERROR && *(int *)(b + i + 16)) printf("air: error %d\n", *(int *)(b + i + 16)), fflush(stdout);
                i += (h->nlmsg_len + 3) & ~3;
            }
        }
        if (f[1].revents) {
            r = read(tcp, t + tn, sizeof t - tn); if (r <= 0) { puts("air: gone"); return 0; } tn += r;
            int i = 0; uint32_t l; while (tn - i >= 4 && (memcpy(&l, t + i, 4), tn - i >= (int)l + 4)) { from_air(t + i + 4, l); i += 4 + l; }
            memmove(t, t + i, tn - i); tn -= i;
        }
    }
}
