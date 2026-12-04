.ifndef BOOT512_INC
.equ BOOT512_INC, 1
.include "gas-macros/equ.inc"

gas_equ BOOT512_, "SECTOR_SIZE, 512", "MAX_CODE, 510", "SIG_LO, 0x55", "SIG_HI, 0xAA"

.endif
