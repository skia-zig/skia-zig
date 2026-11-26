#include "sk_internal.h"

extern "C" {

skz_abi_version_t skz_get_abi_version(void) {
    return { SKZ_ABI_MAJOR, SKZ_ABI_MINOR };
}

uint32_t skz_get_feature_flags(void) {
    uint32_t flags = 0;
#ifdef SKZ_HAS_CODECS
    flags |= (1u << 0);
#endif
#ifdef SKZ_HAS_PDF
    flags |= (1u << 1);
#endif
#ifdef SKZ_HAS_SVG
    flags |= (1u << 2);
#endif
#ifdef SKZ_HAS_PARAGRAPH
    flags |= (1u << 3);
#endif
#ifdef SKZ_HAS_SKOTTIE
    flags |= (1u << 4);
#endif
#ifdef SKZ_HAS_METAL
    flags |= (1u << 5);
#endif
#ifdef SKZ_HAS_GRAPHITE
    flags |= (1u << 6);
#endif
    return flags;
}

}  // extern "C"
