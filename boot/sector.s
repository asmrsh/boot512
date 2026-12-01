# boot/sector.s — 16-bit Real-Mode x86 BIOS Boot Sector (bare-metal, zero OS)
# Loaded by BIOS at physical address 0x7C00.
# Outputs banner to BOTH BIOS VGA teletype (INT 0x10) and COM1 serial (0x3F8),
# then halts cleanly.

.code16
.section .text
.globl _boot512_entry
_boot512_entry:
    cli
    xorw  %ax, %ax
    movw  %ax, %ds
    movw  %ax, %es
    movw  %ax, %ss
    movw  $0x7c00, %sp
    cld
    sti

    # Print banner to VGA (BIOS INT 0x10 AH=0x0E) + COM1 serial (port 0x3F8)
    leaw  boot_msg, %si
.Lprint_loop:
    lodsb
    testb %al, %al
    jz    .Lhalt

    # BIOS video teletype output
    movb  $0x0e, %ah
    xorw  %bx, %bx
    int   $0x10

    # Direct COM1 UART (0x3F8) output for headless QEMU serial capture
    movw  $0x3f8, %dx
    outb  %al, %dx
    jmp   .Lprint_loop

.Lhalt:
    cli
    hlt
    jmp   .Lhalt

boot_msg:
    .asciz "boot512: pure GAS bare-metal BIOS boot OK!\r\n"
