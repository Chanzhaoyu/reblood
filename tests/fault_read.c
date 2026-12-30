/* Test-only preload that makes inotify reads fail after a trigger file appears. */
#define _GNU_SOURCE
#include <dlfcn.h>
#include <errno.h>
#include <stddef.h>
#include <stdio.h>
#include <stdlib.h>
#include <string.h>
#include <sys/types.h>
#include <unistd.h>

typedef ssize_t (*ReadFn)(int, void *, size_t);

ssize_t read(int fd, void *buffer, size_t count) {
    static ReadFn next_read;
    if (next_read == NULL) {
        *(void **)(&next_read) = dlsym(RTLD_NEXT, "read");
        if (next_read == NULL) {
            errno = ENOSYS;
            return -1;
        }
    }
    const char *trigger = getenv("REBLOOD_FAULT_TRIGGER");
    if (trigger != NULL && trigger[0] != '\0' && access(trigger, F_OK) == 0) {
        char link[64];
        char target[128];
        int length = snprintf(link, sizeof(link), "/proc/self/fd/%d", fd);
        if (length > 0 && (size_t)length < sizeof(link)) {
            ssize_t got = readlink(link, target, sizeof(target) - 1);
            if (got > 0 && (size_t)got < sizeof(target)) {
                target[got] = '\0';
                if (strstr(target, "inotify") != NULL) {
                    errno = EIO;
                    return -1;
                }
            }
        }
    }
    return next_read(fd, buffer, count);
}
