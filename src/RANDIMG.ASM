; RANDIMG.ASM - shows a random ANSI picture, never the same one twice until all have been seen (C-Net's RandomImage).
;   64tass -b -C -B -o RANDIMG.PF src/RANDIMG.ASM   (tools/build.py does this and the rest)
; PICS.LST is one picture per line (the name without .ANS, up to 12 characters; tools/mkindex.py makes it): to add a
; picture, copy NAME.ANS into the folder and run mkindex.py again, there is nothing to rebuild.
; A caller on ASCII or PETSCII is not shown anything (the PFile leaves at once). Y or Return: another one, N leaves.
        .enc "none"
        .include "u64bbs.inc"
        * = $E000
        #pf_header pf_enter, pf_input

MAXPICS = 144                   ; the size of the 'seen' bitmap in PF_STATE (18 bytes)
seen    = PF_STATE+18           ; how many pictures were shown since the bitmap was cleared
p_ptr   = PF_SCRATCH+200        ; the text of PICS.LST (it stays in the transient buffer while this event runs)
p_cnt   = PF_SCRATCH+202
p_idx   = PF_SCRATCH+203
p_msk   = PF_SCRATCH+204

pf_enter:
        jsr api_term
        cmp #1                  ; ANSI only
        beq _ansi
        lda #PF_LEAVE
        rts
_ansi   lda #1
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
_bye    lda #<s_nl
        ldy #>s_nl
        jsr api_mci
        lda #PF_LEAVE
        rts

show_one:
        ldx #0                  ; PF_SCRATCH = "PICS.LST"
_n      lda n_list,x
        sta PF_SCRATCH,x
        inx
        cpx #9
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
        ldx #17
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
_cp     ldx #0
_cl     lda ($FB),y
        cmp #' '+1
        bcc _ce
        cpx #12
        bcs _ce
        sta PF_SCRATCH,x
        inx
        jsr step
        jmp _cl
_ce     lda #0
        sta PF_SCRATCH,x
        lda #<s_cls             ; clear, then the picture
        ldy #>s_cls
        jsr api_print
        lda #<PF_SCRATCH
        ldy #>PF_SCRATCH
        jsr api_show
        bcc _shown
        lda #<s_miss            ; PICS.LST names a picture that is not in the folder
        ldy #>s_miss
        jsr api_mci
_shown  lda #<s_more
        ldy #>s_more
        jsr api_mci
        lda #PF_STAY
        rts
_gone   lda #PF_LEAVE
        rts

step    iny
        bne _s
        inc $FC
_s      rts

bits    .byte 1, 2, 4, 8, 16, 32, 64, 128
n_list  .null "PICS.LST"
s_cls   .text 27, "[2J", 27, "[H", 0
s_miss  .text 25, "n1", "(that picture is not in the folder)", 0
s_nl    .text 25, "n1", 0
s_more  .text 25, "n1", 25, "c6Would you like to see another (", 25, "ca", "Y", 25, "c6", "/", 25, "cb", "n", 25, "c6", ")? ", 25, "cf", 0
