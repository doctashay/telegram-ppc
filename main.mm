#import "Sources/Common.h"
#import "Sources/AppDelegate.h"

#if defined(__ppc__) && defined(SAILPLANE_SELECT_CPU)
#include <mach/machine.h>
#include <mach-o/dyld.h>
#include <sys/sysctl.h>
#include <unistd.h>
#include <limits.h>
#include <cstring>

static void launchOptimizedSlice(char **argv) {
  int subtype = 0;
  size_t size = sizeof(subtype);
  if (sysctlbyname("hw.cpusubtype", &subtype, &size, NULL, 0) != 0) return;
  const char *suffix = NULL;
  switch (subtype) {
    case CPU_SUBTYPE_POWERPC_7400:
    case CPU_SUBTYPE_POWERPC_7450: suffix = "-g4"; break;
    case CPU_SUBTYPE_POWERPC_970: suffix = "-g5"; break;
    default: return;
  }
  char path[PATH_MAX];
  uint32_t capacity = sizeof(path);
  if (_NSGetExecutablePath(path, &capacity) != 0) return;
  if (strlen(path) + strlen(suffix) >= sizeof(path)) return;
  strcat(path, suffix);
  execv(path, argv);
  // Continue with the baseline build if the optimized executable is unavailable.
}
#endif

int main(int argc, char *argv[]) {
#if defined(__ppc__) && defined(SAILPLANE_SELECT_CPU)
  launchOptimizedSlice(argv);
#endif
  (void)argc; (void)argv;
  NSAutoreleasePool *pool = [[NSAutoreleasePool alloc] init];
  NSApplication *app = [NSApplication sharedApplication];
  AppDelegate *del = [[[AppDelegate alloc] init] autorelease];
  [app setDelegate:del];
  [del createMenus];
  [app run];
  [pool release];
  return 0;
}
