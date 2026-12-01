# src/main.s — boot512: Strict 512-byte BIOS boot sector image builder (zero libc)
# Reads raw 16-bit boot code, verifies size <= 510 bytes (rejects overflow),
# zero-pads to 510 bytes, and appends the 0x55 0xAA BIOS boot signature.
#
# Usage:
#   boot512 <raw_code.bin> <out.img>

.equ SYS_READ,   0
.equ SYS_WRITE,  1
.equ SYS_OPEN,   2
.equ SYS_CLOSE,  3
.equ SYS_EXIT,   60

.equ O_RDONLY,   0
.equ O_WRCREAT,  0x241
.equ MODE_FILE,  0644

.equ BOOT512_MAX_CODE, 510
.equ BOOT512_IMG_SIZE, 512

.section .rodata
msg_usage:
    .ascii "usage: boot512 <raw_code.bin> <out.img>\n"
.equ msg_usage_len, . - msg_usage

msg_ver:
    .ascii "boot512 0.1.0 (pure x86_64 assembly 512-byte BIOS boot image builder)\n"
.equ msg_ver_len, . - msg_ver

err_open_in:
    .ascii "boot512: error: cannot open input raw boot binary\n"
.equ err_open_in_len, . - err_open_in

err_empty:
    .ascii "boot512: error: input boot binary is empty\n"
.equ err_empty_len, . - err_empty

err_oversize:
    .ascii "boot512: error: boot code exceeds 510-byte limit (cannot fit 0x55AA signature)\n"
.equ err_oversize_len, . - err_oversize

err_open_out:
    .ascii "boot512: error: cannot create output image file\n"
.equ err_open_out_len, . - err_open_out

err_write:
    .ascii "boot512: error: failed to write 512-byte image\n"
.equ err_write_len, . - err_write

msg_ok:
    .ascii "boot512: wrote verified 512-byte boot sector image (0x55AA)\n"
.equ msg_ok_len, . - msg_ok

.section .bss
.align 8
boot512_img:
    .space 516                  # 512-byte sector + overflow probe bytes

.section .text

# boot512_stamp_sector(rdi=img_buf, rsi=code_len) -> rax = 0 ok, -1 oversize/empty
.globl boot512_stamp_sector
boot512_stamp_sector:
    testq %rsi, %rsi
    jz    .Lbs_err
    cmpq  $BOOT512_MAX_CODE, %rsi
    ja    .Lbs_err
    # Zero-pad bytes [code_len .. 510)
    movq  %rsi, %rcx
.Lbs_pad:
    cmpq  $BOOT512_MAX_CODE, %rcx
    jae   .Lbs_sig
    movb  $0, (%rdi,%rcx,1)
    incq  %rcx
    jmp   .Lbs_pad
.Lbs_sig:
    movb  $0x55, 510(%rdi)
    movb  $0xaa, 511(%rdi)
    xorq  %rax, %rax
    ret
.Lbs_err:
    movq  $-1, %rax
    ret

.globl _start
_start:
    movq  0(%rsp), %r12         # argc
    leaq  8(%rsp), %r13         # argv

    cmpq  $2, %r12
    jb    .Lusage
    movq  8(%r13), %rdi
    cmpb  $'-', 0(%rdi)
    jne   .Lchk_args
    cmpb  $'h', 1(%rdi)
    je    .Lusage_ok
    cmpb  $'V', 1(%rdi)
    je    .Lshow_ver
    cmpb  $'-', 1(%rdi)
    jne   .Lusage
    cmpb  $'h', 2(%rdi)
    je    .Lusage_ok
    cmpb  $'v', 2(%rdi)
    je    .Lshow_ver
    jmp   .Lusage

.Lchk_args:
    cmpq  $3, %r12
    jb    .Lusage
    movq  8(%r13), %r14         # in_path
    movq  16(%r13), %r15        # out_path

    # Open raw boot binary
    movq  $SYS_OPEN, %rax
    movq  %r14, %rdi
    movq  $O_RDONLY, %rsi
    xorq  %rdx, %rdx
    syscall
    testq %rax, %rax
    js    .Lerr_in
    movq  %rax, %rbx

    # Read up to 511 bytes so we detect >510 overflow cleanly
    xorq  %r12, %r12
.Lrd_loop:
    movq  $511, %rdx
    subq  %r12, %rdx
    jz    .Lrd_done
    movq  $SYS_READ, %rax
    movq  %rbx, %rdi
    leaq  boot512_img(%rip), %rsi
    addq  %r12, %rsi
    syscall
    cmpq  $0, %rax
    jle   .Lrd_done
    addq  %rax, %r12
    jmp   .Lrd_loop
.Lrd_done:
    movq  $SYS_CLOSE, %rax
    movq  %rbx, %rdi
    syscall

    testq %r12, %r12
    jz    .Lerr_empty
    cmpq  $BOOT512_MAX_CODE, %r12
    ja    .Lerr_oversize

    leaq  boot512_img(%rip), %rdi
    movq  %r12, %rsi
    call  boot512_stamp_sector
    testq %rax, %rax
    js    .Lerr_oversize

    # Write exact 512-byte bootable image
    movq  $SYS_OPEN, %rax
    movq  %r15, %rdi
    movq  $O_WRCREAT, %rsi
    movq  $MODE_FILE, %rdx
    syscall
    testq %rax, %rax
    js    .Lerr_out
    movq  %rax, %rbx

    movq  $SYS_WRITE, %rax
    movq  %rbx, %rdi
    leaq  boot512_img(%rip), %rsi
    movq  $BOOT512_IMG_SIZE, %rdx
    syscall
    cmpq  $BOOT512_IMG_SIZE, %rax
    jne   .Lerr_write

    movq  $SYS_CLOSE, %rax
    movq  %rbx, %rdi
    syscall

    movq  $SYS_WRITE, %rax
    movq  $1, %rdi
    leaq  msg_ok(%rip), %rsi
    movq  $msg_ok_len, %rdx
    syscall
    movq  $SYS_EXIT, %rax
    xorq  %rdi, %rdi
    syscall

.Lshow_ver:
    movq  $SYS_WRITE, %rax
    movq  $1, %rdi
    leaq  msg_ver(%rip), %rsi
    movq  $msg_ver_len, %rdx
    syscall
    movq  $SYS_EXIT, %rax
    xorq  %rdi, %rdi
    syscall

.Lusage_ok:
    movq  $SYS_WRITE, %rax
    movq  $1, %rdi
    leaq  msg_usage(%rip), %rsi
    movq  $msg_usage_len, %rdx
    syscall
    movq  $SYS_EXIT, %rax
    xorq  %rdi, %rdi
    syscall

.Lusage:
    leaq  msg_usage(%rip), %rsi
    movq  $msg_usage_len, %rdx
    jmp   .Ldie
.Lerr_in:
    leaq  err_open_in(%rip), %rsi
    movq  $err_open_in_len, %rdx
    jmp   .Ldie
.Lerr_empty:
    leaq  err_empty(%rip), %rsi
    movq  $err_empty_len, %rdx
    jmp   .Ldie
.Lerr_oversize:
    leaq  err_oversize(%rip), %rsi
    movq  $err_oversize_len, %rdx
    jmp   .Ldie
.Lerr_out:
    leaq  err_open_out(%rip), %rsi
    movq  $err_open_out_len, %rdx
    jmp   .Ldie
.Lerr_write:
    leaq  err_write(%rip), %rsi
    movq  $err_write_len, %rdx
.Ldie:
    movq  $SYS_WRITE, %rax
    movq  $2, %rdi
    syscall
    movq  $SYS_EXIT, %rax
    movq  $1, %rdi
    syscall
