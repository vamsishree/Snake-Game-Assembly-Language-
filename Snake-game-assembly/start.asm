.code64
.text
.globl  _start
.type   _start, @function
.extern start_game
.extern game_exit

_start:
        movl    $5, %edi              /* default initial length */
        movl    $3, %esi              /* default number of apples */
        call    start_game

        mov     $60, %rax
        xor     %rdi, %rdi
        syscall

        .size   _start, .-_start