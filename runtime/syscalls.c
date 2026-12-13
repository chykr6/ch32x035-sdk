/* SPDX-License-Identifier: MIT */
#include <errno.h>
#include <stddef.h>
#include <stdint.h>

extern char _end[];
extern char _heap_end[];

void *_sbrk(ptrdiff_t increment)
{
    static char *heap_top = _end;
    const uintptr_t current = (uintptr_t)heap_top;
    /* Unsigned addition also handles PTRDIFF_MIN without negating it. */
    const uintptr_t next = current + (uintptr_t)increment;

    if (next < (uintptr_t)_end || next > (uintptr_t)_heap_end ||
        (increment > 0 && next < current) || (increment < 0 && next > current)) {
        errno = ENOMEM;
        return (void *)-1;
    }

    heap_top = (char *)next;
    return (void *)current;
}
