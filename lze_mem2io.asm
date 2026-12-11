;------------------------------------------------------------------------------
; lze decorder for SHARP X1(memory to I/O) by hex125(293) version 20250316
;------------------------------------------------------------------------------
;in	HL	lzeデータ先頭(RAM)
;------------------------------------------------------------------------------
;use	BC	展開先(VRAM)
;	BC'	転送元(VRAM)
;	A	bit command
;	D	bit command len
;	E	-
;	E'	カウンタ
;	HL'	計算用
;------------------------------------------------------------------------------
;(example)
;	LD	HL, DATA
;	LD	BC, $4000	; 10	BC=展開先(GVRAM)
;	CALL	LZE_DECODE_MEM2VRAM
;
;------------------------------------------------------------------------------
LZE_DECODE_MEM2VRAM:
	LD	IY, DECODE01	; 14
	LD	D, $01		;  7
	EXX			;  4	裏
	LD	DE, $0000	; 10
	EXX			;  4	表

;------------------------------------------------------------------------------
WRITEDATA:
	; 1:1バイトの未圧縮のデータを書き込む
	INC	B		;  4
	OUTI			; 18
	INC	BC		;  6

;------------------------------------------------------------------------------
DECODE01:
	DEC	D		;  4	bit command len--
	JP	NZ, DECODE02	; 10
	LD	A, (HL)		;  7
	INC	HL		;  6
	LD	D, 8		;  7
DECODE02:
	RLCA			;  4
	JP	C, WRITEDATA	; 10

	PUSH	BC		; 11
	EXX			;  4	裏
	POP	BC		; 10
	EXX			;  4	表

	DEC	D		;  4	bit command len--
	JP	NZ, DECODE03	; 10
	LD	A, (HL)		;  7
	INC	HL		;  6
	LD	D, 8		;  7
DECODE03:
	RLCA			;  4
	JP	C, COPYWORD	; 10



;------------------------------------------------------------------------------
COPYBYTE:
	LD	E, 0		;  7

	; 00:コピー:次のビットパターン2bitが長さ、1バイトの距離情報
	DEC	D		;  4	bit command len--
	JP	NZ, DECODE04	; 10
	LD	A, (HL)		;  7
	INC	HL		;  6
	LD	D, 8		;  7
DECODE04:
	RLCA			;  4
	RL	E		;  8

	DEC	D		;  4	bit command len--
	JP	NZ, DECODE05	; 10
	LD	A, (HL)		;  7
	INC	HL		;  6
	LD	D, 8		;  7
DECODE05:
	RLCA			;  4
	RL	E		;  8	E=長さ(0～3)

	LD	IXH, E		;  8

	EX	AF, AF'		;  4	bitcmd退避

	LD	A, (HL)		;  7
	INC	HL		;  6

	EXX			;  4	裏

	LD	L, A		;  4
	LD	H, $FF		;  7	HL=距離情報

	LD	E, IXH		;  8	E=長さ

COPYBYTE01:
	INC	E		;  4	E=長さ(1～4)
COPYBYTE02:
	INC	E		;  4	E=長さ(2～5) or (1～256)

COPYBYTE03:
	ADD	HL,BC		; 11	HL=転送元/BC=転送先
	LD	B, H		;  4	BC裏=転送元
	LD	C, L		;  4

COPYBYTE04:
	IN	A, (C)		; 15
	INC	BC		;  6
	EXX			;  4	表

	OUT	(C), A		; 15
	INC	BC		;  6
	EXX			;  4	裏

	DEC	E		;  4
	JP	NZ, COPYBYTE04	; 10

	EXX			;  4	表
	EX	AF, AF'		;  4

	JP	(IY)		;  8

;------------------------------------------------------------------------------
COPYWORD:
	; 01:コピー:2バイトの"距離+長さ"情報;長さが0の時はさらに1バイトの長さ情報
	;           上位13bit=距離情報 下位3bit=長さ情報
	EX	AF, AF'		;  4	bitcmd退避

	LD	A, (HL)		;  7	AE=距離+長さ情報
	INC	HL		;  6
	LD	E, (HL)		;  7
	INC	HL		;  6

	LD	IXH, E		;  9

	EXX			;  4	裏
REWRITE2:
	LD	E, IXH		;  9
	LD	L, E		;  4	AL=距離+長さ情報を右シフト3回
	RRA			;  4
	RR	L		;  8
	RRA			;  4
	RR	L		;  8
	RRA			;  4
	RR	L		;  8
	OR	$E0		;  7	上位3bitを立てる（マイナスの値になる）
	LD	H, A		;  4	HL=距離情報

	LD	A, E		;  4
	AND	7		;  7
	LD	E, A		;  4	E=長さ情報
	JP	NZ, COPYBYTE01	; 10	長さ0でなければ出力

	EXX			;  4	表
	LD	A, (HL)		;  7
	INC	HL		;  6

	OR	A		;  4
	RET	Z		;  5/11	0なら抜ける

	EXX			;  4	裏

	LD	E, A		;  4	E=長さ情報
	JP	COPYBYTE02	; 10

