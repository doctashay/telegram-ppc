#include "td/utils/tl_storers.h"
#include "td/utils/endian_load.h"
#include "td/telegram/logevent/LogEventChecksum.h"
#include <cstring>

static bool checkLoginRecords() {
  using namespace td::log_event;
  const unsigned char legacy[] = {125, 0, 0, 0, 0x12, 0x34, 0x56, 0x78};
  const unsigned char expected[] = {61, 0, 0, 0x40, 0x78, 0x56, 0x34, 0x12};
  unsigned char current[8];
  store_word(current, 61 | LOG_EVENT_CHECKSUM_FLAG);
  store_word(current + 4, 0x12345678);
  if (std::memcmp(current, expected, sizeof(current)) || checksum_flag(61) != 0) return false;
  const unsigned char *records[] = {legacy, current};
  for (auto record : records) {
    auto header = td::le_load_int32(record);
    if ((header & ~checksum_flag(header)) != 61 || load_checksum(header, record + 4) != 0x12345678) return false;
  }
  return true;
}

int main() {
  if (!checkLoginRecords()) return 2;
  constexpr td::uint32 id = 0xe317af7e;
  const unsigned char expected[] = {0x7e, 0xaf, 0x17, 0xe3};
  unsigned char packet[4];
  td::TlStorerUnsafe storer(packet);
  storer.store_int(static_cast<td::int32>(id));
  return std::memcmp(packet, expected, sizeof(packet)) != 0 ||
         static_cast<td::uint32>(td::le_load_int32(packet)) != id;
}
