;-----------------------------------------------------------------------------
;
;  "Peg Solitaire" Game for the Apple 1
;
;  Jeff Jetton
;  October 2025
;
;  Designed to load starting at $0300
;  Written for the dasm assembler, but should work with tweaks for others
;
;-----------------------------------------------------------------------------


        processor 6502
        

; Constants  -----------------------------------------------------------------

KBD     equ $D010       ; Location of input character from keyboard
KBDCR   equ $D011       ; Keyboard control: Indicator that a new input
                        ;           character is ready
PRHEX   equ $FFE5       ; WozMon routine to display low half of a byte
ECHO    equ $FFEF       ; WozMon routine to display register A char
WOZMON  equ $FF1F       ; Entry point back to WozMonitor (GETLINE)
NULL    equ $00
CR      equ $0D
SP      equ $20
QUOTE   equ $22
EMPTY   equ "+"         ; Character to print for empty (zero) locations
ERR_MAX equ $09         ; Bad game inputs before redisplaying board



; Zero-page variables  -------------------------------------------------------
        seg.u VARS

        org $0000

BOARD   ds 15   ; Peg board state (stored in reverse order from how displayed)
CHOICE  ds 1    ; User choice for a peg to move or hop over

HOPPEG  ds 1    ; Location of peg doing the hopping, as offset into BOARD
OVERPEG ds 1    ; Location of peg being hopped over, as offset into BOARD
DEST    ds 1    ; Location of where the hopping peg will land, as BOARD offset
HOPCHAR ds 1    ; Character used for hopping peg
NUMPEGS ds 1    ; Count of pegs remaining on the board
ERRORS  ds 1    ; Errors remaining before board is redisplayed
TXTPTR  ds 2    ; Two-byte pointer used to print text strings

INDENT  ds 1    ; Number of spaces to print before each row of board
ROWPEGS ds 1    ; Number of pegs (or empty spots) to show on each row




; Code starts here  ----------------------------------------------------------

        seg CODE
        org $0300

        ; Intro
        cld             ; Clear decimal mode
        jsr CRPRINT
        dc CR, "PEG SOLITAIRE - BY JEFF JETTON", CR, CR
        dc "INSTRUCTIONS", NULL
        jsr YESNO       ; Did player press Y?
        bne INITGAM     ; No

        ; Instructions
        jsr CRPRINT
        dc CR, "HOP A PEG OVER ADJACENT PEG TO REMOVE.", CR
        dc "GAME OVER IF NO MOVES LEFT.", CR
        dc "ONLY GENIUSES CAN LEAVE ONE PEG!", CR, NULL

        ; Initialize a new game
INITGAM ldx #14         ; Write 15 alphabetic letters into BOARD from the end
        stx NUMPEGS     ; Initialize number of pegs remaining...
        stx ERRORS      ;    ...and error countdown while we're at it
        ldy #"A"
NXTINIT sty BOARD,X
        iny
        dex
        bpl NXTINIT

        ; Show initial board and get starting peg to remove
SKPINST jsr PRBOARD
        jsr CRPRINT
        dc "STARTING PEG TO REMOVE? (A-O) ", NULL
        jsr GETPEG      ; This returns BOARD index of choice in X
        lda #0          ; Make that location empty
        sta BOARD,X
        jsr PRCHOICE    ; Echo the player choice
REDISP  jsr PRBOARD     ; Redisplay board with newly-open spot



; Main game loop -------------------------------------------------------------

        ; Get peg choices from player
GLOOP   jsr CRPRINT
        dc "PEG ", NULL
GETHOP  jsr GETPEG
        stx HOPPEG      ; Remember index of peg to be hopped
        jsr PRCHOICE    ; This prints the choice and leaves it in A when done
        sta HOPCHAR     ; Remember the letter of the hopping peg
        jsr PRINT
        dc " HOPS OVER ", NULL
GETOVR  jsr GETPEG
        stx OVERPEG     ; Remember index of hopped over and removed peg
        jsr PRCHOICE
        
        ; Validate move
        lda HOPPEG      ; Get index of hopping peg
        asl             ; Multiply it by four
        asl
        tax             ; Make it the index into MOVES
        ldy #4          ; Prepare to search four possible moves
NXTVAL  lda MOVES,X     ; Load one of the possible moves into A
        and #$0F        ; Isolate lower four bits
        cmp OVERPEG     ; Does it match index of selected "hop over" peg?
        beq CHKLAND     ; Yes
        inx             ; Next move
        dey             ; Have we done four yet?
        bne NXTVAL      ; No
INVAL   jsr PRINT       ; Yes, "over" peg is not adjacent
        dc "  INVALID, TRY AGAIN", NULL
        dec ERRORS      ; Did we use up all the allowed errors?
        bne GLOOP       ; No, try to get player move again
        lda #14         ; Reset error counter
        sta ERRORS
        bne REDISP      ; Redisplay board before getting another move
CHKLAND jsr GETLAND     ; Get info on move's landing location--is it empty?
        bne INVAL       ; No

        ; Make the move
VALID   lda HOPCHAR     ; Get the letter that was hopped
        sta BOARD,X     ; Store where it landed (index still in X from GETLAND)
        lda #0          ; Remove peg that was hopped over
        ldx OVERPEG
        sta BOARD,X
        ldx HOPPEG      ; Remove hopping peg from former location
        sta BOARD,X
        dec NUMPEGS     ; That's one less peg
        jsr PRBOARD     ; Show updated board state
        
        ; Check for game over state by looking for at least one valid move
        ldy #57         ; Start with last real move in the MOVES table
NXTMOV  lda MOVES,Y
        and #$0F        ; Isolate the "over" peg location
        tax
        lda BOARD,X     ; Is there a peg there to hop over?
        beq NOMOVE      ; No
        tya             ; GETLAND expects MOVES index to be in X rather than Y
        tax
        jsr GETLAND     ; Get landing location info for this move--is it empty?
        bne NOMOVE      ; No
        tya             ; Get the location corresponding to this move
        lsr
        lsr
        tax
        lda BOARD,X     ; Is is empty?
        beq NOMOVE      ; Yes
        jmp GLOOP       ; No, found one valid move, game NOT over yet
NOMOVE  dey             ; Have we checked every move?
        bpl NXTMOV      ; No

        ; Game over, man
        jsr CRPRINT
        dc "GAME OVER", CR, "PEGS LEFT: ", NULL
        ; It's not possible to leave more than 10 pegs, so we just need to
        ; check for that one special case of exactly 10...
        lda NUMPEGS
        cmp #10
        bne SHOPEGS
        jsr PRINT
        dc "10", CR, "SO BAD, IT'S GOOD!", NULL
        jmp AGAIN
SHOPEGS jsr PRHEX       ; Pegs left is less than ten:  Print low nibble

        ; Calculate and display rating
RATING  jsr CRPRINT
        dc "RATING: ", NULL
        lda NUMPEGS
        cmp #5          ; 5 or more pegs left?
        bcc SETPTR      ; No
        lda #4          ; 4 is the worst we can rate
SETPTR  tax             ; Set pointer to the appropriate rating message
        lda MESSLO-1,X
        sta TXTPTR
        lda MESSHI-1,X
        sta TXTPTR+1
        jsr PRPTR       ; Print the pointed-at text string

        ; Play again or exit?
AGAIN   jsr CRPRINT
        dc CR, "TRY AGAIN", NULL
        jsr YESNO       ; Player pressed "Y"?
        bne EXIT        ; No
        jmp INITGAM     ; Yes
EXIT    jsr PRCR
        jmp WOZMON



; Subroutines  ---------------------------------------------------------------

        ; Print game board
PRBOARD 
        jsr PRCR
        lda #5          ; Spaces to indent (reduced each row)
        sta INDENT
        lda #1          ; Board locations to print (increased each row)
        sta ROWPEGS
        ldx #14         ; Index into the BOARD ARRAY
NXTROW  jsr PRCR
        ldy INDENT      ; Start by indenting the row some number of spaces
NXTIND  jsr PRSPACE
        dey
        bne NXTIND
        ldy ROWPEGS     ; Print ROWPEGS locations
NXTPRB  lda BOARD,X     ; Is the location empty?
        bne ECHOPEG     ; No
        lda #EMPTY      ; Swap in the "empty" character
ECHOPEG jsr ECHO
        jsr PRSPACE
        dex             ; Done with entire board?
        bmi ENDPBRD     ; Yes
        dey             ; Done with row?
        bne NXTPRB      ; No
        dec INDENT      ; Reduce indent by one
        inc ROWPEGS     ; And increase pegs to show by one
        bne NXTROW      ; Always taken
ENDPBRD jmp PRCR        ; End with a CR and return from there


        ; Get an on-board peg from player, ignoring all other input
        ; Returns BOARD offset of matching peg in X
GETPEG  jsr GETKEY
        sta CHOICE      ; Remember choice
        ldx #14         ; Start at end of board
GETCON  lda BOARD,X     ; Get board contents at current index
        cmp CHOICE      ; Does it match player choice?
        beq GOTPEG      ; Yes
        dex             ; Have we searched the whole board?
        bpl GETCON      ; No
        bmi GETPEG      ; Yes, invalid peg letter -- Try again
GOTPEG  rts


        ; Gets a key but doesn't show it on the screen
GETKEY  lda KBDCR       ; Check PIA for keyboard input
        bpl GETKEY      ; Loop if A is "positive" (bit 7 low)
        lda KBD         ; Get the keyboard character
        and #%01111111  ; Clear bit 7, which is always set for some reason
        rts


        ; Get the landing location of the move in MOVES indexed by X
        ; Returns with BOARD index of location in X, contents of that
        ; location in A, and the zero flag set if it's empty.
GETLAND lda MOVES,X
        lsr             ; Put landing location in low nibble
        lsr
        lsr
        lsr
        tax             ; Take a look at that location
        lda BOARD,X
        rts


        ; Version of PRINT that does a CR first
CRPRINT jsr PRCR
        ; Fall through...
        ;   |
        ;   |
        ;   V


        ; Print null-terminated text starting at address after the instruction.
        ; On return, execution resumes at the address after the null.
PRINT   pla             ; JSR stores the return address minus one on the stack
        sta TXTPTR      ; Pop it back off and put it in our text pointer
        pla             ; (Little end was last in!)
        sta TXTPTR+1
        jsr PRPTR       ; Call print routine now that TXTPTR is set up
        lda TXTPTR+1    ; Push current pointer onto the stack (big end first)
        pha             ;    This will be on the NULL, i.e. address-1 of the
        lda TXTPTR      ;    next operation after the end of the string,
        pha             ;    which is what RTS expects to see
        rts


        ; Print the null-terminated string found one byte **after** the address
        ; stored in TXTPTR.  Called by PRINT and when doing rating message.
PRPTR   SUBROUTINE
        ldx #0          ; No non-indexed indirect mode, so just keep X at zero
.nextch inc TXTPTR      ; Bump up the pointer one byte
        bne .readch     ; If we didn't wrap, read next character
        inc TXTPTR+1    ; We did wrap, so bump up the most-sig byte too
.readch lda (TXTPTR,X)
        beq .done       ; If we're on a NULL, stop printing
        jsr ECHO        ; Otherwise, display the character using WozMon routine
        jmp .nextch
.done   rts


PRCR    lda #CR
        jmp ECHO


PRSPACE lda #SP
        jmp ECHO


PRCHOICE
        lda CHOICE
        jmp ECHO


        ; Print last part of prompt and get player response
        ; Returns character in A with zero flag set if it's "Y" (else clear)
YESNO   jsr PRINT
        dc "? (Y/N) ", NULL
        jsr GETKEY
        jsr ECHO
        cmp #"Y"         ; Player pressed "Y"?
        rts



; Game Data  ------------------------------------------------------------------

; Valid moves for a peg at the given BOARD index, packed into one byte each:
;     Lower four bits are a nearby location it can hop over
;     Highest four bits are where it will land if it does so
; Up to four possible moves for each index
; Padded with $FF to align everything to four bytes each
; ($FF will never match a selected "hop over" index and when checking for game
;  over state it will always indicate a non-empty landing location.)
;
;           E
;         D   C
;       B   A   9
;     8   7   6   5
;   4   3   2   1   0

MOVES   dc $21, $95, $FF, $FF   ;  0 (Bottom right of board)
        dc $32, $A6, $FF, $FF   ;  1
        dc $01, $43, $96, $B7   ;  2
        dc $12, $A7, $FF, $FF   ;  3
        dc $23, $B8, $FF, $FF   ;  4
        dc $76, $C9, $FF, $FF   ;  5
        dc $87, $DA, $FF, $FF   ;  6
        dc $56, $CA, $FF, $FF   ;  7
        dc $67, $DB, $FF, $FF   ;  8
        dc $05, $26, $BA, $EC   ;  9
        dc $16, $37, $FF, $FF   ; 10
        dc $27, $48, $9A, $ED   ; 11
        dc $59, $7A, $FF, $FF   ; 12
        dc $6A, $8B, $FF, $FF   ; 13
        dc $9C, $BD, $FF, $FF   ; 14 (Top tip of board)


; Rating messages
RATE1   dc "GENIUS!", NULL
RATE2   dc "EXCELLENT", NULL
RATE3   dc "AVERAGE", NULL
RATE4   dc "LOUSY", NULL

; The low and high bytes of pointers to one byte BEFORE each message
MESSLO  dc <(RATE1-1), <(RATE2-1), <(RATE3-1), <(RATE4-1)
MESSHI  dc >(RATE1-1), >(RATE2-1), >(RATE3-1), >(RATE4-1)


