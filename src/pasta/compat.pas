{********>>>>>>>><<<<<<<<********

>>	MODULE:	COMPAT

		CHANGED: This module is new.  It contains helper routines that
	emulate OMSI's file buffer semantics for the text and vocabulary
	files.  In OMSI, SEEK(F,N) positions to record N and loads it into
	the buffer variable F^, GET(F) advances and loads the next record.
	Turbo Pascal has no buffer variables, so the records TXTREC and
	KATREC (see ADVGBL) take their place.

********>>>>>>>><<<<<<<<********}

{  Equivalent of SEEK(ADVTXT,REC), loads the record into TXTREC.  }
PROCEDURE SEEKTXT(REC:INTEGER);
BEGIN
    SEEK(ADVTXT,REC);
    READ(ADVTXT,TXTREC)
END;

{  Equivalent of GET(ADVTXT), loads the next record into TXTREC.  At the end
of the file, LOC is set to -1 so that message loops terminate.  }
PROCEDURE GETTXT;
BEGIN
    IF EOF(ADVTXT) THEN TXTREC.LOC:=-1
    ELSE READ(ADVTXT,TXTREC)
END;

{  Equivalent of SEEK(KATAB,N), loads the record into KATREC.  }
PROCEDURE SEEKKAT(N:INTEGER);
BEGIN
    SEEK(KATAB,N);
    READ(KATAB,KATREC)
END;

{  State of the word wrap: usable width (-1 = not yet known), current
column (0 = nothing written in the current line), and the last character
written.  }
CONST
    WRAPW:INTEGER=-1;
    WRAPCOL:INTEGER=0;
    WRAPCH:CHAR=' ';

{$IFDEF SYS_ZXNEXT}
{  Switches the Next to LAYER 1,1 (the ULA screen, but printed through the
NextZXOS window driver, which supports narrower fonts).  Uses IDE_MODE via
M_P3DOS (A=1, B'=layer, C'=sub-mode).  }
PROCEDURE NEXTLAYER; REGISTER; INLINE
(
    $11 / $D5 / $01 /	{ ld   de,$01d5	}
    $3E / $01 /		{ ld   a,1	}
    $D9 /		{ exx		}
    $01 / $01 / $01 /	{ ld   bc,$0101	}
    $D9 /		{ exx		}
    $0E / $07 /		{ ld   c,7	}
    $CF / $94		{ rst  8 / $94	}
);

{  Returns the number of columns of the current mode (IDE_MODE, A=0).  }
FUNCTION NEXTCOLS:INTEGER; REGISTER; INLINE
(
    $11 / $D5 / $01 /	{ ld   de,$01d5	}
    $AF /		{ xor  a	}
    $0E / $07 /		{ ld   c,7	}
    $CF / $94 /		{ rst  8 / $94	}
    $26 / $00		{ ld   h,0	}
);
{$ENDIF}

{  Outputs one line of message text.  The texts are filled to 72 columns.
On narrower screens the lines of a message are joined and wrapped at word
boundaries, so SAYEND has to follow the last line.  Lines starting with a
blank (or empty ones) start a new line, so they keep their layout.  With
--printer, or on screens with at least 73 columns, each line is written as
it is, like in the original.  }
PROCEDURE SAYLINE(VAR S:LINE);
VAR I,J,G:INTEGER;
BEGIN
{$IFDEF SYS_ZX}
    { CHANGED: Set the ROM's scroll counter (SCR_CT), so long messages never
    stop with "Scroll?".  }
    MEM[23692]:=255;
{$ENDIF}
{$IFDEF OPT_PRINTER}
    WRITELN(S)
{$ELSE}
    {  One column less than the screen, since writing the last column
    already moves the cursor to the next line on some machines.  }
    IF WRAPW<0 THEN WRAPW:=SCREENWIDTH-1;
    IF (WRAPW>=72) OR (WRAPW<=0) THEN WRITELN(S)
    ELSE IF (LENGTH(S)=0) OR (S[1]=' ') THEN BEGIN
	IF WRAPCOL>0 THEN WRITELN;
	{  Drop leading blanks only as far as needed to fit.  }
	I:=1;
	WHILE (LENGTH(S)-I>=WRAPW) AND (S[I]=' ') DO I:=I+1;
	WRITELN(COPY(S,I,72));
	WRAPCOL:=0
    END
    ELSE BEGIN
	{  Gap to the previous line: two blanks after the end of a sentence,
	as in the texts, one otherwise.  }
	IF WRAPCH IN ['.','!','?'] THEN G:=2 ELSE G:=1;
	I:=1;
	WHILE I<=LENGTH(S) DO BEGIN
	    J:=I;
	    WHILE (J<=LENGTH(S)) AND (S[J]<>' ') DO J:=J+1;
	    IF WRAPCOL>0 THEN
		IF WRAPCOL+G+J-I>WRAPW THEN BEGIN
		    WRITELN;
		    WRAPCOL:=0
		END
		ELSE BEGIN
		    WRITE(' ':G);
		    WRAPCOL:=WRAPCOL+G
		END;
	    WRITE(COPY(S,I,J-I));
	    WRAPCOL:=WRAPCOL+J-I;
	    WRAPCH:=S[J-1];
	    G:=0;
	    WHILE (J<=LENGTH(S)) AND (S[J]=' ') DO BEGIN
		G:=G+1;
		J:=J+1
	    END;
	    I:=J
	END
    END
{$ENDIF}
END;

{  Ends a message written with SAYLINE.  }
PROCEDURE SAYEND;
BEGIN
{$IFNDEF OPT_PRINTER}
    IF WRAPCOL>0 THEN BEGIN
	WRITELN;
	WRAPCOL:=0
    END
{$ENDIF}
END;
