.code64
.text

/* from helpers.c and other */
.extern board_init
.extern board_get_key
.extern board_put_char
.extern game_exit
.extern rand
.extern usleep

/* from c entrypoint */
.globl  start_game
.type   start_game, @function

/* constants */
.set    WIDTH, 60
.set    HEIGHT, 20
.set    CAP, (WIDTH*HEIGHT)           /* max snake capacity */
.set    MAX_APPLES, 64
.set    TICK_USEC, 80000

/* read-only */
.section .rodata
        dx_table:       .long  0,  1,  0, -1          /* 0=UP,1=RIGHT,2=DOWN,3=LEFT */
        dy_table:       .long -1,  0,  1,  0
        ch_head:        .long 'O'
        ch_body:        .long 'o'
        ch_apple:       .long '*'
        ch_blank:       .long ' '

/* uninit global arrays */
.section .bss
        .align 8
        .comm   snake_x, CAP*4, 4
        .comm   snake_y, CAP*4, 4
        .comm   apple_x, MAX_APPLES*4, 4
        .comm   apple_y, MAX_APPLES*4, 4

/* globals variables */
.data
        g_len:          .long 0
        g_napples:      .long 0
        g_dir:          .long 1                        /* start RIGHT */
        g_head_idx:     .long 0
        tmp_tail_x:     .long 0
        tmp_tail_y:     .long 0

        .text

normalize_idx:
        cmpl    $0, %eax
        jge     1f
        addl    $CAP, %eax
1:      cmpl    $CAP, %eax
        jl      2f
        subl    $CAP, %eax
2:      ret

rand_mod:
        push    %rbx
        movl    %edi, %ebx
        call    rand
        cdq
        idivl   %ebx
        movl    %edx, %eax
        pop     %rbx
        ret

/*  Entry point which initializes the game and runs the main loop */
start_game:
        push    %rbp
        mov     %rsp, %rbp
        push    %rbx
        push    %r12
        push    %r13
        push    %r14
        push    %r15
        sub     $8, %rsp
        movl    %edi, %eax
        cmpl    $2, %eax
        jge     .len_min_ok
        movl    $2, %eax

.len_min_ok:
        cmpl    $WIDTH, %eax
        jle     .len_max_ok
        movl    $WIDTH, %eax

.len_max_ok:
        movl    %eax, g_len(%rip)
        movl    %esi, %eax
        cmpl    $1, %eax
        jge     .app_min_ok
        movl    $1, %eax

.app_min_ok:
        cmpl    $MAX_APPLES, %eax
        jle     .app_max_ok
        movl    $MAX_APPLES, %eax

.app_max_ok:
        movl    %eax, g_napples(%rip)

        /* init board */
        call    board_init

        /* initial direction to RIGHT */
        movl    $1, g_dir(%rip)

        /* center row */
        movl    $HEIGHT/2, %r13d
        movl    g_len(%rip), %r14d
        movl    $WIDTH, %ebx
        subl    %r14d, %ebx
        sarl    $1, %ebx

        /* build initial snake horizontally */
        xorl    %r15d, %r15d

.init_snake_loop:
        cmpl    %r14d, %r15d
        jge     .init_snake_done

        movl    %r15d, %eax
        movl    %ebx, %edx
        addl    %r15d, %edx
        movl    %edx, snake_x(,%rax,4)
        movl    %r13d, %edx
        movl    %edx, snake_y(,%rax,4)

        movl    %r14d, %ecx
        decl    %ecx
        cmpl    %ecx, %r15d
        je      .draw_head0

        /* draw body */
        movl    %edx, %esi
        movl    snake_x(,%rax,4), %edi
        movl    ch_body(%rip), %edx
        call    board_put_char
        jmp     .init_snake_next

.draw_head0:
        /* draw head */
        movl    %r13d, %esi
        movl    snake_x(,%rax,4), %edi
        movl    ch_head(%rip), %edx
        call    board_put_char

.init_snake_next:
        incl    %r15d
        jmp     .init_snake_loop

.init_snake_done:
        movl    g_len(%rip), %eax
        decl    %eax
        movl    %eax, g_head_idx(%rip)

        /* place apples randomly */
        xorl    %r15d, %r15d
        movl    g_napples(%rip), %r14d

.place_apples_loop:
        cmpl    %r14d, %r15d
        jge     .place_apples_done

        movl    $WIDTH, %edi
        call    rand_mod
        movl    %eax, apple_x(,%r15,4)

        movl    $HEIGHT, %edi
        call    rand_mod
        movl    %eax, apple_y(,%r15,4)

        movl    apple_x(,%r15,4), %edi
        movl    apple_y(,%r15,4), %esi
        movl    ch_apple(%rip), %edx
        call    board_put_char

        incl    %r15d
        jmp     .place_apples_loop

.place_apples_done:
        /* No code here, just to exit we are using this */

/* main loop */
.game_loop:
        movl    $TICK_USEC, %edi
        call    usleep

        call    board_get_key
        cmpl    $-1, %eax
        je      .key_done

        /* change direction if arrow and not opposite */
        movl    g_dir(%rip), %ecx
        cmpl    $261, %eax                    /* RIGHT */
        jne     1f
        cmpl    $3, %ecx
        je      .key_done
        movl    $1, g_dir(%rip)
        jmp     .key_done
1:      cmpl    $260, %eax                    /* LEFT */
        jne     2f
        cmpl    $1, %ecx
        je      .key_done
        movl    $3, g_dir(%rip)
        jmp     .key_done
2:      cmpl    $259, %eax                    /* UP */
        jne     3f
        cmpl    $2, %ecx
        je      .key_done
        movl    $0, g_dir(%rip)
        jmp     .key_done
3:      cmpl    $258, %eax                    /* DOWN */
        jne     .key_done
        cmpl    $0, %ecx
        je      .key_done
        movl    $2, g_dir(%rip)

.key_done:
        /* current head */
        movl    g_head_idx(%rip), %ebx
        movl    snake_x(,%rbx,4), %r8d
        movl    snake_y(,%rbx,4), %r9d

        movl    g_dir(%rip), %eax
        movl    dx_table(,%rax,4), %edx
        movl    dy_table(,%rax,4), %ecx

        /* compute new head */
        movl    %r8d, %r12d
        addl    %edx, %r12d
        cmpl    $0, %r12d
        jge     4f
        movl    $WIDTH-1, %r12d
        jmp     5f
4:      cmpl    $WIDTH, %r12d
        jl      5f
        xorl    %r12d, %r12d
5:      movl    %r9d, %r13d
        addl    %ecx, %r13d
        cmpl    $0, %r13d
        jge     6f
        movl    $HEIGHT-1, %r13d
        jmp     7f
6:      cmpl    $HEIGHT, %r13d
        jl      7f
        xorl    %r13d, %r13d
7:

        /* is apple eaten */
        xorl    %r14d, %r14d
        xorl    %r15d, %r15d
        movl    g_napples(%rip), %eax

.apple_check_loop:
        cmpl    %eax, %r15d
        jge     .apple_check_done
        movl    apple_x(,%r15,4), %edx
        cmpl    %edx, %r12d
        jne     .apple_next
        movl    apple_y(,%r15,4), %edx
        cmpl    %edx, %r13d
        jne     .apple_next

        /* respawn this apple */
        movl    $WIDTH, %edi
        call    rand_mod
        movl    %eax, apple_x(,%r15,4)
        movl    $HEIGHT, %edi
        call    rand_mod
        movl    %eax, apple_y(,%r15,4)

        movl    apple_x(,%r15,4), %edi
        movl    apple_y(,%r15,4), %esi
        movl    ch_apple(%rip), %edx
        call    board_put_char

        movl    $1, %r14d
        jmp     .apple_check_done

.apple_next:
        incl    %r15d
        jmp     .apple_check_loop

.apple_check_done:
        /* tail index (before growth) */
        movl    g_head_idx(%rip), %eax
        movl    g_len(%rip), %edx
        subl    %edx, %eax
        addl    $1, %eax
        call    normalize_idx

        /* remember tail co ordinates for clearing if not growing */
        movl    snake_x(,%rax,4), %edx
        movl    %edx, tmp_tail_x(%rip)
        movl    snake_y(,%rax,4), %edx
        movl    %edx, tmp_tail_y(%rip)

        /* self collision check */
        movl    g_len(%rip), %r10d
        testl   %r14d, %r14d
        jne     .sc_no_ignore
        decl    %r10d

.sc_no_ignore:
        movl    g_head_idx(%rip), %eax
        movl    g_len(%rip), %edx
        subl    %edx, %eax
        addl    $1, %eax
        call    normalize_idx
        movl    %eax, %r11d
        xorl    %ebx, %ebx

.sc_loop:
        cmpl    %r10d, %ebx
        jge     .sc_done
        movl    snake_x(,%r11,4), %eax
        cmpl    %eax, %r12d
        jne     .sc_next
        movl    snake_y(,%r11,4), %eax
        cmpl    %eax, %r13d
        jne     .sc_next
        call    game_exit  /* collision exit */

.sc_next:
        movl    %r11d, %eax
        incl    %eax
        call    normalize_idx
        movl    %eax, %r11d
        incl    %ebx
        jmp     .sc_loop

.sc_done:
        /* draw old head as body */
        movl    g_head_idx(%rip), %eax
        movl    snake_y(,%rax,4), %esi
        movl    snake_x(,%rax,4), %edi
        movl    ch_body(%rip), %edx
        call    board_put_char

        /* advance head index */
        movl    g_head_idx(%rip), %eax
        incl    %eax
        call    normalize_idx
        movl    %eax, g_head_idx(%rip)

        /* write new head coords */
        movl    g_head_idx(%rip), %eax
        movl    %r12d, snake_x(,%eax,4) 
        movl    %r13d, snake_y(,%eax,4)

        /* draw new head */
        movl    %r13d, %esi
        movl    %r12d, %edi
        movl    ch_head(%rip), %edx
        call    board_put_char

        /* grow if ate, else clear tail */
        testl   %r14d, %r14d
        je      .clear_tail
        movl    g_len(%rip), %eax
        incl    %eax
        movl    %eax, g_len(%rip)
        jmp     .step_done

.clear_tail:
        movl    tmp_tail_y(%rip), %esi
        movl    tmp_tail_x(%rip), %edi
        movl    ch_blank(%rip), %edx
        call    board_put_char

.step_done:
        jmp     .game_loop
        add     $8, %rsp
        pop     %r15
        pop     %r14
        pop     %r13
        pop     %r12
        pop     %rbx
        leave
        ret

        .size   start_game, .-start_game
