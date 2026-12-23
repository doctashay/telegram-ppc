#include "td/utils/tl_storers.h"
#include "td/utils/endian_load.h"
#include <cstring>

int main() {
  constexpr td::uint32 id = 0xe317af7e;
  const unsigned char expected[] = {0x7e, 0xaf, 0x17, 0xe3};
  unsigned char packet[4];
  td::TlStorerUnsafe storer(packet);
  storer.store_int(static_cast<td::int32>(id));
  return std::memcmp(packet, expected, sizeof(packet)) != 0 ||
         static_cast<td::uint32>(td::le_load_int32(packet)) != id;
}
