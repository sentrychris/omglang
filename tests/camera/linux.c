#include <stdio.h>
#include <string.h>
#include <stdlib.h>
#include <fcntl.h>
#include <unistd.h>
#include <errno.h>
#include <poll.h>
#include <sys/ioctl.h>
#include <sys/mman.h>
#include <linux/videodev2.h>
/*
 * What Linux's own driver for webcams (uvcvideo) makes of the camera that does not exist:
 *
 *     gcc -static -o linux tests/camera/linux.c && ./linux /dev/video0
 *
 * It takes 12 pictures in every format and size, looks whether they are those of
 * tests/fixtures/os/webcam_picture.omg, lists what can be set, and sets the brightness.
 * README.md in this directory says how to get there.
 */
/* The fields in the lower half are the number of the picture; -1 when they are no such thing. */
static int number(unsigned char *b, int w, int h) {
    int n = 0, at = h * 3 / 4 * w * 2;
    for (int i = 0; i < 16; i++) { int v = b[at + (w * (2 * i + 1) / 32) * 2]; if (v > 215) n = n * 2 + 1; else if (v < 36) n = n * 2; else return -1; }
    return n;
}
int main(int c, char **v) {
    int fd = open(v[1], O_RDWR | O_NONBLOCK), stop = c > 2 ? atoi(v[2]) : 12;
    if (fd < 0) { printf("%s: %s\n", v[1], strerror(errno)); return 1; }
    struct v4l2_capability q; ioctl(fd, VIDIOC_QUERYCAP, &q);
    printf("%s: %s, %s, caps %x\n", v[1], q.driver, q.card, q.device_caps);
    if (!(q.device_caps & V4L2_CAP_VIDEO_CAPTURE)) return 0;
    for (int f = 0; ; f++) {
        struct v4l2_fmtdesc d = { .index = f, .type = V4L2_BUF_TYPE_VIDEO_CAPTURE };
        if (ioctl(fd, VIDIOC_ENUM_FMT, &d)) break;
        for (int s = 0; ; s++) {
            struct v4l2_frmsizeenum z = { .index = s, .pixel_format = d.pixelformat };
            if (ioctl(fd, VIDIOC_ENUM_FRAMESIZES, &z)) break;
            int w = z.discrete.width, h = z.discrete.height, best = 0;
            for (int i = 0; ; i++) {
                struct v4l2_frmivalenum t = { .index = i, .pixel_format = d.pixelformat, .width = w, .height = h };
                if (ioctl(fd, VIDIOC_ENUM_FRAMEINTERVALS, &t)) break;
                int r = t.discrete.denominator / t.discrete.numerator; if (r > best) best = r;
            }
            struct v4l2_format m = { .type = V4L2_BUF_TYPE_VIDEO_CAPTURE };
            m.fmt.pix.width = w; m.fmt.pix.height = h; m.fmt.pix.pixelformat = d.pixelformat; m.fmt.pix.field = V4L2_FIELD_ANY;
            if (ioctl(fd, VIDIOC_S_FMT, &m)) { printf("S_FMT %s\n", strerror(errno)); continue; }
            struct v4l2_requestbuffers r = { .count = 4, .type = V4L2_BUF_TYPE_VIDEO_CAPTURE, .memory = V4L2_MEMORY_MMAP };
            ioctl(fd, VIDIOC_REQBUFS, &r);
            unsigned char *p[8]; unsigned len[8];
            for (unsigned i = 0; i < r.count; i++) {
                struct v4l2_buffer b = { .index = i, .type = r.type, .memory = r.memory };
                ioctl(fd, VIDIOC_QUERYBUF, &b); len[i] = b.length;
                p[i] = mmap(0, b.length, PROT_READ | PROT_WRITE, MAP_SHARED, fd, b.m.offset); ioctl(fd, VIDIOC_QBUF, &b);
            }
            int type = r.type, got = 0, bad = 0, errs = 0, last = -1; unsigned size = 0;
            int e = ioctl(fd, VIDIOC_STREAMON, &type);
            if (e) printf("STREAMON %s\n", strerror(errno));
            while (!e && got < stop) {
                struct pollfd k = { fd, POLLIN, 0 };
                if (poll(&k, 1, 8000) <= 0) { printf("nothing comes\n"); break; }
                struct v4l2_buffer b = { .type = r.type, .memory = r.memory };
                if (ioctl(fd, VIDIOC_DQBUF, &b)) { if (errno == EAGAIN) continue; printf("DQBUF %s\n", strerror(errno)); break; }
                got++; size = b.bytesused;
                unsigned char *x = p[b.index];
                if (b.flags & V4L2_BUF_FLAG_ERROR) errs++;
                else if (d.pixelformat == V4L2_PIX_FMT_YUYV) { int n = number(x, w, h); if (n < 0 || n % 1000 != 7) bad++; last = n; }
                else if (d.pixelformat == V4L2_PIX_FMT_MJPEG) { if (x[0] != 0xFF || x[1] != 0xD8 || x[size - 2] != 0xFF || x[size - 1] != 0xD9) bad++; }
                ioctl(fd, VIDIOC_QBUF, &b);
            }
            ioctl(fd, VIDIOC_STREAMOFF, &type);
            for (unsigned i = 0; i < r.count; i++) munmap(p[i], len[i]);
            r.count = 0; ioctl(fd, VIDIOC_REQBUFS, &r);
            printf("%.4s %dx%d up to %d/s: %d pictures, %d with errors, %d wrong, last %d, %u bytes\n", (char *)&d.pixelformat, w, h, best, got, errs, bad, last, size);
        }
    }
    struct v4l2_queryctrl k = { .id = V4L2_CTRL_FLAG_NEXT_CTRL };
    while (!ioctl(fd, VIDIOC_QUERYCTRL, &k)) {
        struct v4l2_control g = { .id = k.id };
        if (k.type != V4L2_CTRL_TYPE_CTRL_CLASS) {
            int e = ioctl(fd, VIDIOC_G_CTRL, &g);
            printf("%s: %d to %d step %d usual %d now %d%s\n", k.name, k.minimum, k.maximum, k.step, k.default_value, g.value, e ? " (error)" : "");
        }
        if (!strcmp((char *)k.name, "Brightness")) { g.value = 21; int e = ioctl(fd, VIDIOC_S_CTRL, &g); g.value = 0; ioctl(fd, VIDIOC_G_CTRL, &g); printf("Brightness set to 21: %d, now %d\n", e, g.value); g.value = 0; ioctl(fd, VIDIOC_S_CTRL, &g); }
        k.id |= V4L2_CTRL_FLAG_NEXT_CTRL;
    }
    printf("done\n");
    return 0;
}
