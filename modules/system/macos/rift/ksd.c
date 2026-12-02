#include <CoreGraphics/CoreGraphics.h>
#include <errno.h>
#include <stdio.h>
#include <stdlib.h>
#include <string.h>
#include <sys/socket.h>
#include <sys/stat.h>
#include <sys/un.h>
#include <unistd.h>

static void sendKey(CGKeyCode code, CGEventFlags flags) {
  CGEventRef down = CGEventCreateKeyboardEvent(NULL, code, true);
  CGEventRef up = CGEventCreateKeyboardEvent(NULL, code, false);
  if (down && up) {
    CGEventSetFlags(down, flags);
    CGEventSetFlags(up, flags);
    CGEventPost(kCGSessionEventTap, down);
    usleep(10000);
    CGEventPost(kCGSessionEventTap, up);
  }
  if (down) CFRelease(down);
  if (up) CFRelease(up);
}

static int serve(int fd, const struct sockaddr_un *address) {
  if (!CGPreflightPostEventAccess()) {
    CGRequestPostEventAccess();
    fprintf(stderr, "ksd: waiting for permission to post keyboard events\n");
    // Give the grant time to become visible. launchd retries with a fresh
    // process if this process continues to see the previous grant state.
    for (int attempt = 0; attempt < 30 && !CGPreflightPostEventAccess(); attempt++)
      sleep(1);
    if (!CGPreflightPostEventAccess()) return 1;
  }

  umask(0077);
  if (unlink(address->sun_path) < 0 && errno != ENOENT) {
    perror("ksd: remove stale socket");
    return 1;
  }
  if (bind(fd, (const struct sockaddr *)address, sizeof(*address)) < 0) {
    perror("ksd: bind");
    return 1;
  }

  for (;;) {
    char action[16];
    ssize_t size = recv(fd, action, sizeof(action) - 1, 0);
    if (size < 0) {
      if (errno == EINTR) continue;
      perror("ksd: receive");
      return 1;
    }
    action[size] = '\0';
    if (!CGPreflightPostEventAccess()) {
      fprintf(stderr, "ksd: permission to post keyboard events was lost\n");
      unlink(address->sun_path);
      return 1;
    }
    if (strcmp(action, "close") == 0) sendKey(13, kCGEventFlagMaskCommand);
    if (strcmp(action, "new") == 0) sendKey(45, kCGEventFlagMaskCommand);
    if (strcmp(action, "quit") == 0) sendKey(12, kCGEventFlagMaskCommand);
    if (strcmp(action, "quit-ghostty") == 0)
      sendKey(12, kCGEventFlagMaskCommand | kCGEventFlagMaskControl |
                      kCGEventFlagMaskAlternate);
  }
}

int main(int argc, char **argv) {
  if (argc != 3) {
    fprintf(stderr, "usage: ksd <socket-path> <serve|close|new|quit|quit-ghostty>\n");
    return 2;
  }
  struct sockaddr_un address = {.sun_family = AF_UNIX, .sun_len = sizeof(address)};
  if (strlcpy(address.sun_path, argv[1], sizeof(address.sun_path)) >= sizeof(address.sun_path)) {
    fprintf(stderr, "ksd: socket path is too long\n");
    return 2;
  }

  int fd = socket(AF_UNIX, SOCK_DGRAM, 0);
  if (fd < 0) {
    perror("ksd: socket");
    return 1;
  }
  int result = 0;
  if (strcmp(argv[2], "serve") == 0) {
    result = serve(fd, &address);
  } else if (sendto(fd, argv[2], strlen(argv[2]), MSG_DONTWAIT,
                    (const struct sockaddr *)&address, sizeof(address)) < 0) {
    perror("ksd: shortcut service unavailable");
    result = 1;
  }
  close(fd);
  return result;
}
