#include <utmpx.h>
int sched_getcpu();

int findmycpu_ ()
{
    int cpu;
    cpu = sched_getcpu();
    return cpu;
}
#ifdef __APPLE__
int sched_getcpu() { return -1;}
#endif
