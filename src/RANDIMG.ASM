; RANDIMG.ASM - shows a random picture, never the same one twice until all have been seen (C-Net's RandomImage).
;   64tass -b -C -B -o RANDIMG.PF src/RANDIMG.ASM   (tools/build.py does this and the rest)
; ANSI callers: IMAGES/NAME.ANS, the names in PICS.LST. PETSCII callers (40 columns): PETSCII/NAME.P40, the names in
; PETS.LST. An ASCII caller is not shown anything (the PFile leaves at once).
; PICS.LST / PETS.LST are one picture per line (the name without the extension, up to 12 characters): to add a
; picture, copy it into the folder and add its name, there is nothing to rebuild.
; Y or Return: another one, N leaves. A PETSCII caller leaves with the screen cleared and the lower case set ($93, $0E).
        .enc "none"
        DEBUG = 1                       ; 1: after each picture say which one it was (set to 0 for the shipped build)
.include "u64bbs.inc"
        * = $E000
        #pf_header pf_enter, pf_input

MAXPICS = 176                   ; the size of the 'seen' bitmap in PF_STATE (22 bytes)
seen    = PF_STATE+22           ; how many pictures were shown since the bitmap was cleared
pet     = PF_STATE+23           ; 0 an ANSI caller, 1 a PETSCII caller
p_ptr   = PF_SCRATCH+200        ; the text of the list (it stays in the transient buffer while this event runs)
p_cnt   = PF_SCRATCH+202
p_idx   = PF_SCRATCH+203
p_msk   = PF_SCRATCH+204

pf_enter:
        jsr api_term
        ldy #0
        cmp #1                  ; ANSI
        beq _ok
        ldy #1
        cmp #2                  ; PETSCII
        beq _ok
        lda #PF_LEAVE           ; ASCII: nothing to show
        rts
_ok     sty pet
        lda #1
        jsr api_mode            ; single keys
        jmp show_one

pf_input:
        cmp #13
        beq show_one
        and #$DF
        cmp #'Y'
        beq show_one
        cmp #'N'
        beq _bye
        lda #PF_STAY
        rts
_bye    lda pet
        beq _anl
        lda #<s_petexit         ; PETSCII: clear the screen and back to lower case
        ldy #>s_petexit
        jsr api_print
        lda #PF_LEAVE
        rts
_anl    lda #<s_nl
        ldy #>s_nl
        jsr api_mci
        lda #PF_LEAVE
        rts

show_one:
        ldx pet                 ; PF_SCRATCH = "PICS.LST" or "PETS.LST"
        beq _x
        ldx #9
_x      ldy #0
_n      lda n_list,x
        sta PF_SCRATCH,y
        inx
        iny
        cpy #9
        bcc _n
        jsr api_read_own
        bcs _gone
        sta p_ptr
        sty p_ptr+1
        sta $FB
        sty $FC
        ldy #0                  ; count the names: runs of characters above the space
        sty p_cnt
        ldx #0                  ; X = 1 inside a name
_c      lda ($FB),y
        beq _cd
        cmp #' '+1
        bcc _sep
        cpx #0
        bne _nx
        inc p_cnt
        ldx #1
        bne _nx
_sep    ldx #0
_nx     iny
        bne _c
        inc $FC
        bne _c
_cd     lda p_cnt
        beq _gone
        cmp #MAXPICS+1
        bcc _cnt
        lda #MAXPICS
        sta p_cnt
_cnt    lda seen
        cmp p_cnt
        bcc _pick
        lda #0                  ; all of them were shown: start again
        ldx #21
_z      sta PF_STATE,x
        dex
        bpl _z
        sta seen
_pick   jsr api_rand
        cmp p_cnt
        bcs _pick
        sta p_idx
        and #7
        tay
        lda bits,y
        sta p_msk
        lda p_idx
        lsr a
        lsr a
        lsr a
        tax
        lda PF_STATE,x
        and p_msk
        bne _pick               ; seen already
        lda PF_STATE,x
        ora p_msk
        sta PF_STATE,x
        inc seen
        lda p_ptr               ; find the p_idx'th name
        sta $FB
        lda p_ptr+1
        sta $FC
        ldy #0
_sk     lda ($FB),y             ; skip the characters at or below the space
        beq _gone
        cmp #' '+1
        bcs _nm
        jsr step
        jmp _sk
_nm     lda p_idx
        beq _cp
        dec p_idx
_ov     lda ($FB),y             ; over this name
        beq _gone
        cmp #' '+1
        bcc _sk
        jsr step
        jmp _ov
_cp     sty p_idx               ; (Y = where the name starts)
        ldx #0                  ; PF_SCRATCH = "IMAGES/" or "PETSCII/", then the name
        lda pet
        beq _f
        ldx #8
_f      ldy #0
_fl     lda n_dir,x
        beq _fd
        sta PF_SCRATCH,y
        inx
        iny
        bne _fl
_fd     tya
        tax
        ldy p_idx
_cl     lda ($FB),y
        cmp #' '+1
        bcc _ce
        cpx #20
        bcs _ce
        sta PF_SCRATCH,x
        inx
        jsr step
        jmp _cl
_ce     lda #0
        sta PF_SCRATCH,x
        lda #<s_cls             ; clear, then the picture
        ldy #>s_cls
        ldx pet
        beq _cs
        lda #<s_pcls
        ldy #>s_pcls
_cs     jsr api_print
        lda #<PF_SCRATCH
        ldy #>PF_SCRATCH
        jsr api_show
        bcc _shown
        lda #<s_miss            ; the list names a picture that is not in the folder
        ldy #>s_miss
        jsr api_mci
_shown
.if DEBUG
        lda #<s_was             ; debug: "that was NAME. " on the line of the question
        ldy #>s_was
        jsr api_mci
        lda #7                  ; (the name starts after IMAGES/ or PETSCII/ in the path the program opened)
        ldx pet
        beq _dn
        lda #8
_dn     clc
        adc #<PF_SCRATCH
        ldy #>PF_SCRATCH
        jsr api_print
        lda #<s_dot
        ldy #>s_dot
        jsr api_mci
.endif
        lda #<(s_more+DEBUG*3)  ; (DEBUG: the question follows "that was NAME. " on the same line: its own new line is skipped)
        ldy #>(s_more+DEBUG*3)
        ldx pet
        beq _ms
        lda #<(s_pmore+DEBUG*3)
        ldy #>(s_pmore+DEBUG*3)
_ms     jsr api_mci
        jsr api_flush
        lda #PF_STAY
        rts
_gone   lda #PF_LEAVE
        rts

step    iny
        bne _s
        inc $FC
_s      rts

bits    .byte 1, 2, 4, 8, 16, 32, 64, 128
n_dir   .null "IMAGES/"
        .null "PETSCII/"
n_list  .null "PICS.LST"
        .null "PETS.LST"
s_petexit .byte $93, $0E, 0
s_cls   .text 27, "[2J", 27, "[H", 0
s_pcls  .byte $93, 0
s_miss  .text 25, "n1", "(that picture is not in the folder)", 0
s_nl    .text 25, "n1", 0
s_was   .text 25, "n1", 25, "c6", "that was ", 0
s_dot   .text ". ", 0
s_more  .text 25, "n1", 25, "c6Would you like to see another (", 25, "ca", "Y", 25, "c6", "/", 25, "cb", "n", 25, "c6", ")? ", 25, "cf", 0
s_pmore .text 25, "n1", 25, "c6would you like to see another (", 25, "ca", "y", 25, "c6", "/", 25, "cb", "n", 25, "c6", ")? ", 25, "cf", 0
