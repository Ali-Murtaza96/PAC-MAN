INCLUDE Irvine32.inc

ROWS            = 15
COLS            = 21
MAZE_SIZE       = ROWS * COLS
X0              = 2
Y0              = 3
HELP_X          = X0 + COLS * 2 + 3
MSG_ROW         = Y0 + ROWS + 1
NUM_GHOSTS      = 3
START_LIVES     = 3
FRIGHT_TIME     = 50
BASE_DELAY      = 110
MIN_DELAY       = 60
PAC_START_ROW   = 11
PAC_START_COL   = 10
HOUSE_ROW       = 6
HOUSE_COL       = 10

DIR_UP          = 0
DIR_RIGHT       = 1
DIR_DOWN        = 2
DIR_LEFT        = 3
DIR_NONE        = 4

ST_WAIT         = 0
ST_CHASE        = 1
ST_FRIGHT       = 2

GS_PLAY         = 0
GS_DEAD         = 1
GS_QUIT         = 2

KEY_LEFT        = 25h
KEY_UP          = 26h
KEY_RIGHT       = 27h
KEY_DOWN        = 28h
KEY_ESC         = 1Bh

GetCell          PROTO, rowIn:DWORD, colIn:DWORD
SetCell          PROTO, rowIn:DWORD, colIn:DWORD, valIn:DWORD
NextPos          PROTO, rowIn:DWORD, colIn:DWORD, dirIn:DWORD
CanEnter         PROTO, rowIn:DWORD, colIn:DWORD, ghostFlag:DWORD
Manhattan        PROTO, r1:DWORD, c1:DWORD, r2:DWORD, c2:DWORD
GotoCell         PROTO, rowIn:DWORD, colIn:DWORD
DrawTile         PROTO, rowIn:DWORD, colIn:DWORD
DrawGhost        PROTO, idxIn:DWORD
ComputeTarget    PROTO, idxIn:DWORD
ChooseDirection  PROTO, idxIn:DWORD
UpdateGhost      PROTO, idxIn:DWORD
GetGlyph PROTO, fieldIn:DWORD

.data

NUM_PACKS       = 4
PACK_SIZE       = 10
G_PAC_OPEN      = 0
G_PAC_CLOSED    = 1
G_GHOST         = 2
G_FRIGHT        = 3
G_DOT           = 4
G_PELLET        = 5
G_WALL          = 6
G_WALL_MODE     = 7
G_DOOR          = 8
LEGEND_ITEMS    = 5

packTable       BYTE 'C', 'O', 'M', 'W', '.', 'o', '#', 0, '-', 0
                BYTE 2, 1, 234, 232, 250, 254, 178, 1, 196, 0
                BYTE 2, 1, 5, 3, 250, 4, 177, 1, 205, 0
                BYTE '@', '0', '&', '%', '.', '*', '+', 1, '=', 0

curPack         DWORD 0

pn0             BYTE "Classic    ",0
pn1             BYTE "Retro CP437",0
pn2             BYTE "Suits      ",0
pn3             BYTE "Minimal    ",0

packNames       DWORD OFFSET pn0, OFFSET pn1, OFFSET pn2, OFFSET pn3

legendFields    BYTE G_PAC_OPEN, G_GHOST, G_FRIGHT, G_DOT, G_PELLET
legendColors    BYTE yellow, lightRed, lightBlue, lightGray, white
strIcons        BYTE "ICONS (T): ",0

mazeTemplate    BYTE "#####################"
                BYTE "#o........#........o#"
                BYTE "#.###.###.#.###.###.#"
                BYTE "#...................#"
                BYTE "#.###.#.......#.###.#"
                BYTE "#......###-###......#"
                BYTE " ......#     #...... "
                BYTE "#......#######......#"
                BYTE "#.###.#.......#.###.#"
                BYTE "#...................#"
                BYTE "#.###.###.#.###.###.#"
                BYTE "#o..#...........#..o#"
                BYTE "###.#.#.#####.#.#.###"
                BYTE "#...................#"
                BYTE "#####################"

maze            BYTE MAZE_SIZE DUP(?)

dRow            SBYTE -1, 0, 1, 0
dCol            SBYTE  0, 1, 0, -1
opposite        BYTE 2, 3, 0, 1, 4

pRow            DWORD ?
pCol            DWORD ?
pDir            DWORD ?
pNext           DWORD ?

gRow            DWORD NUM_GHOSTS DUP(0)
gCol            DWORD NUM_GHOSTS DUP(0)
gDir            DWORD NUM_GHOSTS DUP(DIR_NONE)
gState          DWORD NUM_GHOSTS DUP(ST_WAIT)
gTimer          DWORD NUM_GHOSTS DUP(0)

gStartRow       DWORD 4, 6, 6
gStartCol       DWORD 10, 9, 11
gRelease        DWORD 0, 25, 60
gColor          DWORD lightRed, lightMagenta, brown

tgtRow          DWORD ?
tgtCol          DWORD ?

score           DWORD 0
lives           DWORD 0
level           DWORD 1
dotsLeft        DWORD 0
frightTimer     DWORD 0
ghostCombo      DWORD 0
tickCount       DWORD 0
tickDelay       DWORD BASE_DELAY
gameState       DWORD GS_PLAY

strScore        BYTE "SCORE: ",0
strLives        BYTE "LIVES: ",0
strLevel        BYTE "LEVEL: ",0
strPad          BYTE "      ",0

msgReady        BYTE "  READY!          ",0
msgPaused       BYTE "  PAUSED (P)      ",0
msgOuch         BYTE "  OUCH!           ",0
msgClear        BYTE "  LEVEL CLEAR!    ",0
msgBlank        BYTE "                                        ",0
msgOver         BYTE "GAME OVER   Final score: ",0
msgRestart      BYTE "R = play again, any other key = quit",0

hTitle          BYTE "P A C - M A N   (x86 ASM)",0
hBlank          BYTE " ",0
hKeys1          BYTE "Arrows / WASD : move",0
hKeys2          BYTE "P pause  T icons  ESC quit",0

hLeg0           BYTE "Pac-Man = yellow",0
hLeg1           BYTE "Red ghost: chaser",0
hLeg2           BYTE "Pink ghost: ambusher",0
hLeg3           BYTE "Brown ghost: shy",0
hLeg4           BYTE "Blue ghost: eatable",0
hLeg5           BYTE "Dot 10 / pellet 50 pts",0

HELP_LINES      = 11

helpTable       DWORD OFFSET hTitle, OFFSET hBlank, OFFSET hKeys1, OFFSET hKeys2
                DWORD OFFSET hBlank, OFFSET hLeg0, OFFSET hLeg1, OFFSET hLeg2
                DWORD OFFSET hLeg3, OFFSET hLeg4, OFFSET hLeg5

.code
GetCell PROC, rowIn:DWORD, colIn:DWORD

    mov   eax, rowIn
    imul  eax, eax, COLS
    add   eax, colIn
    movzx eax, BYTE PTR maze[eax]
    ret

GetCell ENDP


SetCell PROC USES eax ebx, rowIn:DWORD, colIn:DWORD, valIn:DWORD

    mov   eax, rowIn
    imul  eax, eax, COLS
    add   eax, colIn
    mov   ebx, valIn
    mov   BYTE PTR maze[eax], bl
    ret

SetCell ENDP


NextPos PROC USES ebx, rowIn:DWORD, colIn:DWORD, dirIn:DWORD

    mov   ebx, dirIn

    movsx eax, SBYTE PTR dRow[ebx]
    add   eax, rowIn

    movsx edx, SBYTE PTR dCol[ebx]
    add   edx, colIn

    cmp   edx, -1
    jne   np_chkRight

    mov   edx, COLS - 1
    jmp   np_done

np_chkRight:
    cmp   edx, COLS
    jne   np_done

    xor   edx, edx

np_done:
    ret

NextPos ENDP


CanEnter PROC, rowIn:DWORD, colIn:DWORD, ghostFlag:DWORD

    INVOKE GetCell, rowIn, colIn

    cmp   al, '#'
    je    ce_no

    cmp   ghostFlag, 0
    jne   ce_yes

    cmp   al, '-'
    je    ce_no

ce_yes:
    mov   eax, 1
    ret

ce_no:
    xor   eax, eax
    ret

CanEnter ENDP
Manhattan PROC USES edx, r1:DWORD, c1:DWORD, r2:DWORD, c2:DWORD

    mov   eax, r1
    sub   eax, r2
    jns   mh_1
    neg   eax

mh_1:
    mov   edx, c1
    sub   edx, c2
    jns   mh_2
    neg   edx

mh_2:
    add   eax, edx
    ret

Manhattan ENDP

GotoCell PROC USES eax edx, rowIn:DWORD, colIn:DWORD

    mov   eax, rowIn
    add   eax, Y0
    mov   dh, al

    mov   eax, colIn
    shl   eax, 1
    add   eax, X0
    mov   dl, al

    call  Gotoxy
    ret

GotoCell ENDP


DrawTile PROC USES eax ebx, rowIn:DWORD, colIn:DWORD

    INVOKE GetCell, rowIn, colIn
    mov   bl, al

    INVOKE GotoCell, rowIn, colIn

    cmp   bl, '#'
    je    dt_wall

    cmp   bl, '.'
    je    dt_dot

    cmp   bl, 'o'
    je    dt_pellet

    cmp   bl, '-'
    je    dt_door

    mov   eax, black
    call  SetTextColor
    mov   al, ' '
    jmp   dt_put

dt_wall:
    INVOKE GetGlyph, G_WALL_MODE
    test  eax, eax
    jnz   dt_wallGlyph

    mov   eax, blue * 16
    call  SetTextColor
    mov   al, ' '
    call  WriteChar
    jmp   dt_second

dt_wallGlyph:
    mov   eax, lightBlue
    call  SetTextColor
    INVOKE GetGlyph, G_WALL
    call  WriteChar
    INVOKE GetGlyph, G_WALL
    call  WriteChar
    ret

dt_dot:
    mov   eax, lightGray
    call  SetTextColor
    INVOKE GetGlyph, G_DOT
    jmp   dt_put

dt_pellet:
    mov   eax, white
    call  SetTextColor
    INVOKE GetGlyph, G_PELLET
    jmp   dt_put

dt_door:
    mov   eax, lightMagenta
    call  SetTextColor
    INVOKE GetGlyph, G_DOOR
    call  WriteChar
    jmp   dt_second

dt_put:
    call  WriteChar
    mov   al, ' '
    jmp   dt_second

dt_second:
    mov   al, ' '
    cmp   bl, '-'
    jne   dt_out
    INVOKE GetGlyph, G_DOOR

dt_out:
    call  WriteChar
    ret

DrawTile ENDP


DrawMaze PROC USES esi edi

    xor   esi, esi

dm_row:
    xor   edi, edi

dm_col:
    INVOKE DrawTile, esi, edi

    inc   edi
    cmp   edi, COLS
    jb    dm_col

    inc   esi
    cmp   esi, ROWS
    jb    dm_row

    ret

DrawMaze ENDP


DrawPacman PROC USES eax edx

    INVOKE GotoCell, pRow, pCol

    mov   eax, yellow
    call  SetTextColor

    INVOKE GetGlyph, G_PAC_OPEN
    test  tickCount, 1
    jz    dp_put
    INVOKE GetGlyph, G_PAC_CLOSED

dp_put:
    call  WriteChar

    mov   al, ' '
    call  WriteChar

    ret

DrawPacman ENDP


DrawGhost PROC USES eax ebx edx esi, idxIn:DWORD

    mov   esi, idxIn

    INVOKE GotoCell, gRow[esi*4], gCol[esi*4]

    cmp   gState[esi*4], ST_FRIGHT
    jne   dg_normal

    mov   ebx, G_FRIGHT
    mov   eax, lightBlue
    cmp   frightTimer, 12
    ja    dg_set

    test  tickCount, 2
    jz    dg_set

    mov   eax, white
    jmp   dg_set

dg_normal:
    mov   ebx, G_GHOST
    mov   eax, gColor[esi*4]

dg_set:
    call  SetTextColor

    INVOKE GetGlyph, ebx
    call  WriteChar

    mov   al, ' '
    call  WriteChar

    ret

DrawGhost ENDP


DrawEntities PROC USES edx esi

    xor   esi, esi

de_loop:
    INVOKE DrawGhost, esi

    inc   esi
    cmp   esi, NUM_GHOSTS
    jb    de_loop

    call  DrawPacman

    mov   dl, 0
    mov   dh, MSG_ROW + 3
    call  Gotoxy

    ret

DrawEntities ENDP


EraseEntities PROC USES esi

    INVOKE DrawTile, pRow, pCol

    xor   esi, esi

ee_loop:
    INVOKE DrawTile, gRow[esi*4], gCol[esi*4]

    inc   esi
    cmp   esi, NUM_GHOSTS
    jb    ee_loop

    ret

EraseEntities ENDP
DrawHUD PROC USES eax edx

    mov   eax, white
    call  SetTextColor

    mov   dl, X0
    mov   dh, 0
    call  Gotoxy

    mov   edx, OFFSET strScore
    call  WriteString

    mov   eax, score
    call  WriteDec

    mov   edx, OFFSET strPad
    call  WriteString

    mov   dl, X0 + 22
    mov   dh, 0
    call  Gotoxy

    mov   edx, OFFSET strLives
    call  WriteString

    mov   eax, lives
    call  WriteDec

    mov   dl, X0
    mov   dh, 1
    call  Gotoxy

    mov   edx, OFFSET strLevel
    call  WriteString

    mov   eax, level
    call  WriteDec

    ret

DrawHUD ENDP


DrawHelp PROC USES eax ebx ecx edx esi

    mov   eax, lightGray
    call  SetTextColor

    mov   esi, OFFSET helpTable
    mov   ecx, HELP_LINES
    mov   ebx, Y0

dh_loop:
    mov   dh, bl
    mov   dl, HELP_X
    call  Gotoxy

    mov   edx, [esi]
    call  WriteString

    add   esi, 4
    inc   ebx

    loop  dh_loop

    ret

DrawHelp ENDP


ShowMessage PROC USES eax edx

    push  edx

    mov   dl, X0
    mov   dh, MSG_ROW
    call  Gotoxy

    mov   eax, yellow
    call  SetTextColor

    pop   edx
    call  WriteString

    ret

ShowMessage ENDP


ClearMessage PROC USES edx

    mov   edx, OFFSET msgBlank
    call  ShowMessage

    ret

ClearMessage ENDP


HandleInput PROC USES eax edx

hi_next:
    call  ReadKey
    jz    hi_done

    cmp   dx, KEY_UP
    je    hi_up
    cmp   dx, KEY_DOWN
    je    hi_down
    cmp   dx, KEY_LEFT
    je    hi_left
    cmp   dx, KEY_RIGHT
    je    hi_right
    cmp   dx, KEY_ESC
    je    hi_quit

    or    al, 20h

    cmp   al, 'w'
    je    hi_up
    cmp   al, 's'
    je    hi_down
    cmp   al, 'a'
    je    hi_left
    cmp   al, 'd'
    je    hi_right
    cmp   al, 'p'
    je    hi_pause
    cmp   al, 't'
    je    hi_theme

    jmp   hi_next

hi_up:
    mov   pNext, DIR_UP
    jmp   hi_next

hi_down:
    mov   pNext, DIR_DOWN
    jmp   hi_next

hi_left:
    mov   pNext, DIR_LEFT
    jmp   hi_next

hi_right:
    mov   pNext, DIR_RIGHT
    jmp   hi_next

hi_pause:
    call  PauseGame
    jmp   hi_next

hi_theme:
    call  NextPack
    jmp   hi_next

hi_quit:
    mov   gameState, GS_QUIT

hi_done:
    ret

HandleInput ENDP


PauseGame PROC USES eax edx

    mov   edx, OFFSET msgPaused
    call  ShowMessage

pg_wait:
    call  ReadChar
    or    al, 20h
    cmp   al, 'p'
    jne   pg_wait

    call  ClearMessage
    ret

PauseGame ENDP


MovePacman PROC USES eax ebx ecx edx

    cmp   pNext, DIR_NONE
    je    mp_straight

    INVOKE NextPos, pRow, pCol, pNext
    INVOKE CanEnter, eax, edx, 0

    test  eax, eax
    jz    mp_straight

    mov   eax, pNext
    mov   pDir, eax
    mov   pNext, DIR_NONE

mp_straight:
    cmp   pDir, DIR_NONE
    je    mp_done

    INVOKE NextPos, pRow, pCol, pDir

    mov   ebx, eax
    mov   ecx, edx

    INVOKE CanEnter, ebx, ecx, 0

    test  eax, eax
    jz    mp_blocked

    INVOKE DrawTile, pRow, pCol

    mov   pRow, ebx
    mov   pCol, ecx

    call  EatItem
    jmp   mp_done

mp_blocked:
    mov   pDir, DIR_NONE

mp_done:
    ret

MovePacman ENDP


EatItem PROC USES eax

    INVOKE GetCell, pRow, pCol

    cmp   al, '.'
    je    ei_dot

    cmp   al, 'o'
    je    ei_pellet

    ret

ei_dot:
    add   score, 10
    jmp   ei_eaten

ei_pellet:
    add   score, 50
    mov   frightTimer, FRIGHT_TIME
    mov   ghostCombo, 0

    call  FrightenGhosts

ei_eaten:
    dec   dotsLeft

    INVOKE SetCell, pRow, pCol, ' '

    call  DrawHUD
    ret

EatItem ENDP
ComputeTarget PROC USES eax ebx ecx edx esi, idxIn:DWORD

    mov   esi, idxIn

    mov   eax, gRow[esi*4]
    mov   ebx, gCol[esi*4]

    cmp   eax, 5
    jb    ct_outside
    cmp   eax, 6
    ja    ct_outside
    cmp   ebx, 8
    jb    ct_outside
    cmp   ebx, 12
    ja    ct_outside

    mov   tgtRow, 4
    mov   tgtCol, 10
    ret

ct_outside:
    cmp   esi, 1
    je    ct_pinky
    cmp   esi, 2
    je    ct_clyde

ct_blinky:
    mov   eax, pRow
    mov   tgtRow, eax
    mov   eax, pCol
    mov   tgtCol, eax
    ret

ct_pinky:
    mov   ecx, pDir
    cmp   ecx, DIR_NONE
    je    ct_blinky

    mov   eax, pRow
    mov   ebx, pCol

    movsx edx, SBYTE PTR dRow[ecx]
    shl   edx, 2
    add   eax, edx

    movsx edx, SBYTE PTR dCol[ecx]
    shl   edx, 2
    add   ebx, edx

    cmp   eax, 0
    jge   ct_r1
    xor   eax, eax

ct_r1:
    cmp   eax, ROWS - 1
    jle   ct_r2
    mov   eax, ROWS - 1

ct_r2:
    cmp   ebx, 0
    jge   ct_c1
    xor   ebx, ebx

ct_c1:
    cmp   ebx, COLS - 1
    jle   ct_c2
    mov   ebx, COLS - 1

ct_c2:
    mov   tgtRow, eax
    mov   tgtCol, ebx
    ret

ct_clyde:
    INVOKE Manhattan, gRow[esi*4], gCol[esi*4], pRow, pCol

    cmp   eax, 8
    ja    ct_blinky

    mov   tgtRow, ROWS - 2
    mov   tgtCol, 1
    ret

ComputeTarget ENDP


ChooseDirection PROC USES ebx ecx edx esi edi, idxIn:DWORD

    LOCAL bestDir:DWORD, bestScore:DWORD
    LOCAL nr:DWORD, nc:DWORD, reverseDir:DWORD

    mov   esi, idxIn

    INVOKE ComputeTarget, esi

    mov   bestDir, DIR_NONE
    mov   bestScore, 7FFFFFFFh
    mov   reverseDir, DIR_NONE

    mov   ebx, gDir[esi*4]

    cmp   ebx, DIR_NONE
    je    cd_scan

    movzx eax, opposite[ebx]
    mov   reverseDir, eax

cd_scan:
    xor   edi, edi

cd_try:
    cmp   edi, reverseDir
    je    cd_next

    INVOKE NextPos, gRow[esi*4], gCol[esi*4], edi

    mov   nr, eax
    mov   nc, edx

    INVOKE CanEnter, nr, nc, 1

    test  eax, eax
    jz    cd_next

    INVOKE GetCell, nr, nc

    cmp   al, '-'
    jne   cd_score

    cmp   edi, DIR_DOWN
    je    cd_next

cd_score:
    cmp   gState[esi*4], ST_FRIGHT
    jne   cd_chase

    mov   eax, 100
    call  RandomRange
    jmp   cd_have

cd_chase:
    INVOKE Manhattan, nr, nc, tgtRow, tgtCol

cd_have:
    cmp   eax, bestScore
    jge   cd_next

    mov   bestScore, eax
    mov   bestDir, edi

cd_next:
    inc   edi
    cmp   edi, 4
    jb    cd_try

    cmp   bestDir, DIR_NONE
    jne   cd_finish

    cmp   reverseDir, DIR_NONE
    je    cd_finish

    INVOKE NextPos, gRow[esi*4], gCol[esi*4], reverseDir

    INVOKE CanEnter, eax, edx, 1

    test  eax, eax
    jz    cd_finish

    mov   eax, reverseDir
    mov   bestDir, eax

cd_finish:
    mov   eax, bestDir
    ret

ChooseDirection ENDP


UpdateGhost PROC USES eax ebx ecx edx esi, idxIn:DWORD

    mov   esi, idxIn

    mov   eax, gState[esi*4]

    cmp   eax, ST_WAIT
    jne   ug_active

    dec   gTimer[esi*4]
    jnz   ug_done

    mov   gState[esi*4], ST_CHASE
    jmp   ug_done

ug_active:
    cmp   eax, ST_FRIGHT
    jne   ug_normalSpeed

    test  tickCount, 1
    jnz   ug_done

    jmp   ug_move

ug_normalSpeed:
    mov   eax, tickCount
    and   eax, 7
    cmp   eax, 7
    je    ug_done

ug_move:
    INVOKE ChooseDirection, esi

    cmp   eax, DIR_NONE
    je    ug_done

    mov   gDir[esi*4], eax
    mov   ebx, eax

    INVOKE DrawTile, gRow[esi*4], gCol[esi*4]

    INVOKE NextPos, gRow[esi*4], gCol[esi*4], ebx

    mov   gRow[esi*4], eax
    mov   gCol[esi*4], edx

ug_done:
    ret

UpdateGhost ENDP


UpdateGhosts PROC USES esi

    xor   esi, esi

ugs_loop:
    INVOKE UpdateGhost, esi

    inc   esi
    cmp   esi, NUM_GHOSTS
    jb    ugs_loop

    ret

UpdateGhosts ENDP


FrightenGhosts PROC USES eax ebx esi

    xor   esi, esi

fg_loop:
    cmp   gState[esi*4], ST_CHASE
    jne   fg_next

    mov   gState[esi*4], ST_FRIGHT

    mov   ebx, gDir[esi*4]
    movzx eax, opposite[ebx]

    mov   gDir[esi*4], eax

fg_next:
    inc   esi
    cmp   esi, NUM_GHOSTS
    jb    fg_loop

    ret

FrightenGhosts ENDP


EndFright PROC USES esi

    xor   esi, esi

ef_loop:
    cmp   gState[esi*4], ST_FRIGHT
    jne   ef_next

    mov   gState[esi*4], ST_CHASE

ef_next:
    inc   esi
    cmp   esi, NUM_GHOSTS
    jb    ef_loop

    ret

EndFright ENDP


UpdateFright PROC

    cmp   frightTimer, 0
    je    uf_done

    dec   frightTimer
    jnz   uf_done

    call  EndFright

uf_done:
    ret

UpdateFright ENDP

GetGlyph PROC USES ebx, fieldIn:DWORD

    mov   ebx, curPack
    imul  ebx, ebx, PACK_SIZE
    add   ebx, fieldIn
    movzx eax, BYTE PTR packTable[ebx]

    ret

GetGlyph ENDP

DrawLegend PROC USES eax ebx edx esi

    mov   dl, HELP_X
    mov   dh, Y0 + HELP_LINES + 1
    call  Gotoxy

    mov   eax, white
    call  SetTextColor

    mov   edx, OFFSET strIcons
    call  WriteString

    mov   ebx, curPack
    mov   edx, packNames[ebx*4]
    call  WriteString

    mov   dl, HELP_X
    mov   dh, Y0 + HELP_LINES + 3
    call  Gotoxy

    xor   esi, esi

lg_loop:
    movzx eax, legendColors[esi]
    call  SetTextColor

    movzx eax, legendFields[esi]
    INVOKE GetGlyph, eax

    call  WriteChar

    mov   al, ' '
    call  WriteChar
    call  WriteChar

    inc   esi
    cmp   esi, LEGEND_ITEMS
    jb    lg_loop

    ret

DrawLegend ENDP

NextPack PROC

    inc   curPack
    cmp   curPack, NUM_PACKS
    jb    nx_redraw

    mov   curPack, 0

nx_redraw:
    call  DrawMaze
    call  DrawEntities
    call  DrawLegend

    ret

NextPack ENDP

CheckCollisions PROC USES eax ecx esi

    xor   esi, esi

cc_loop:
    cmp   gState[esi*4], ST_WAIT
    je    cc_next

    mov   eax, gRow[esi*4]
    cmp   eax, pRow
    jne   cc_next

    mov   eax, gCol[esi*4]
    cmp   eax, pCol
    jne   cc_next

    cmp   gState[esi*4], ST_FRIGHT
    je    cc_eat

    call  LoseLife
    ret

cc_eat:
    mov   eax, 200
    mov   ecx, ghostCombo
    shl   eax, cl

    add   score, eax
    inc   ghostCombo

    INVOKE DrawTile, gRow[esi*4], gCol[esi*4]

    mov   gRow[esi*4], HOUSE_ROW
    mov   gCol[esi*4], HOUSE_COL
    mov   gDir[esi*4], DIR_NONE
    mov   gState[esi*4], ST_WAIT
    mov   gTimer[esi*4], 25

    call  DrawHUD

cc_next:
    inc   esi
    cmp   esi, NUM_GHOSTS
    jb    cc_loop

    ret

CheckCollisions ENDP

LoseLife PROC USES eax edx

    dec   lives
    call  DrawHUD

    mov   edx, OFFSET msgOuch
    call  ShowMessage

    mov   eax, 900
    call  Delay

    call  EraseEntities

    cmp   lives, 0
    jne   ll_respawn

    mov   gameState, GS_DEAD
    ret

ll_respawn:
    mov   frightTimer, 0

    call  ResetEntities
    call  DrawEntities
    call  ClearMessage

    ret

LoseLife ENDP

ResetEntities PROC USES eax esi

    mov   pRow, PAC_START_ROW
    mov   pCol, PAC_START_COL
    mov   pDir, DIR_NONE
    mov   pNext, DIR_NONE

    xor   esi, esi

re_loop:
    mov   eax, gStartRow[esi*4]
    mov   gRow[esi*4], eax

    mov   eax, gStartCol[esi*4]
    mov   gCol[esi*4], eax

    mov   gDir[esi*4], DIR_NONE

    mov   eax, gRelease[esi*4]
    mov   gTimer[esi*4], eax

    mov   gState[esi*4], ST_WAIT

    test  eax, eax
    jnz   re_next

    mov   gState[esi*4], ST_CHASE

re_next:
    inc   esi
    cmp   esi, NUM_GHOSTS
    jb    re_loop

    ret

ResetEntities ENDP

CountDots PROC USES eax ebx ecx esi

    xor   eax, eax
    mov   esi, OFFSET maze
    mov   ecx, MAZE_SIZE

cdt_loop:
    mov   bl, [esi]

    cmp   bl, '.'
    je    cdt_count

    cmp   bl, 'o'
    jne   cdt_next

cdt_count:
    inc   eax

cdt_next:
    inc   esi
    loop  cdt_loop

    mov   dotsLeft, eax

    ret

CountDots ENDP

LoadLevel PROC USES eax ebx ecx edx esi edi

    cld

    mov   esi, OFFSET mazeTemplate
    mov   edi, OFFSET maze
    mov   ecx, MAZE_SIZE

    rep   movsb

    call  CountDots

    mov   frightTimer, 0
    mov   gameState, GS_PLAY

    mov   eax, BASE_DELAY
    mov   ebx, level
    dec   ebx

    imul  ebx, ebx, 10
    sub   eax, ebx

    cmp   eax, MIN_DELAY
    jge   ll_speedOk

    mov   eax, MIN_DELAY

ll_speedOk:
    mov   tickDelay, eax

    call  DrawMaze
    call  DrawHUD
    call  ResetEntities
    call  DrawEntities

    mov   edx, OFFSET msgReady
    call  ShowMessage

    mov   eax, 1200
    call  Delay

    call  ClearMessage

    ret

LoadLevel ENDP

LevelComplete PROC USES eax edx

    mov   eax, level
    imul  eax, eax, 100

    add   score, eax
    inc   level

    mov   edx, OFFSET msgClear
    call  ShowMessage

    mov   eax, 1200
    call  Delay

    call  EraseEntities
    call  LoadLevel

    ret

LevelComplete ENDP

NewGame PROC USES eax

    mov   score, 0
    mov   lives, START_LIVES
    mov   level, 1

    mov   eax, lightGray
    call  SetTextColor

    call  Clrscr
    call  DrawHelp
    call  DrawLegend
    call  LoadLevel

    ret

NewGame ENDP

ShowGameOver PROC USES eax edx

    mov   dl, X0
    mov   dh, MSG_ROW
    call  Gotoxy

    mov   eax, lightRed
    call  SetTextColor

    mov   edx, OFFSET msgOver
    call  WriteString

    mov   eax, score
    call  WriteDec

    mov   dl, X0
    mov   dh, MSG_ROW + 1
    call  Gotoxy

    mov   eax, white
    call  SetTextColor

    mov   edx, OFFSET msgRestart
    call  WriteString

    mov   eax, 700
    call  Delay

sg_drain:
    call  ReadKey
    jnz   sg_drain

    ret

ShowGameOver ENDP

GameLoop PROC

game_loop:
    cmp gameState, GS_PLAY
    jne gl_done

    call HandleInput

    cmp gameState, GS_PLAY
    jne gl_done

    call MovePacman
    call CheckCollisions

    cmp gameState, GS_PLAY
    jne gl_done

    call UpdateFright
    call UpdateGhosts
    call CheckCollisions

    cmp gameState, GS_PLAY
    jne gl_done

    cmp dotsLeft, 0
    jne gl_draw

    call LevelComplete

gl_draw:
    call DrawEntities

    inc tickCount

    mov eax, tickDelay
    call Delay

    jmp game_loop

gl_done:
    ret

GameLoop ENDP

main PROC

    call  Randomize

play_again:
    call  NewGame
    call  GameLoop

    cmp   gameState, GS_QUIT
    je    quit_game

    call  ShowGameOver
    call  ReadChar

    or    al, 20h
    cmp   al, 'r'
    je    play_again

quit_game:
    mov   eax, lightGray
    call  SetTextColor

    call  Clrscr

    exit

main ENDP

END main