**FREE

ctl-opt dftactgrp(*no) actgrp(*new);

// File Declarations
dcl-f FRS000D sfile(logonr) workstn infds(wsds);
dcl-f AGENTSL keyed disk usage(*input) extfile;

// Data structure definitions
dcl-ds wsds qualified;
  key char(1) pos(369);
end-ds;

// Record format for AGENTSL
dcl-ds agentsl_rec extname('AGENTSL');
  agnmbr packed(4:0) pos(1);
  agname char(70) pos(5);
  agpass char(66) pos(71);
end-ds;

// API Error Data Structure
dcl-ds apierr qualified;
  errsiz packed(5:0);
  errlen packed(5:0) inz(0);
  errmic char(7);
  errnbr char(1);
  errdta char(240);
end-ds;

// Message Control Data Structure
dcl-ds msgctl qualified;
  msgctr packed(5:0) inz(0);
  msglen packed(5:0) inz(80);
  msgf char(20) inz('FRSMSGF   FLGHT400  ');
  msgtyp char(10) inz('*INFO     ');
  msgkey char(4) inz('    ');
end-ds;

// Remove Message Data Structure
dcl-ds rmvmsg qualified;
  rmvctr packed(5:0) inz(0);
  rmvmsq char(10) inz('*         ');
  rmvclr char(10) inz('*ALL      ');
  rmvkey char(4) inz('    ');
end-ds;

// Agent Name Key Data Structure
dcl-ds agnkey_ds qualified;
  agnlen packed(2:0);
  agnnam char(64);
end-ds;

// Password Key Data Structure
dcl-ds pwdkey_ds qualified;
  pwdlen packed(2:0);
  pwdnam char(64);
end-ds;

// Command Data Structures
dcl-ds crtcmd qualified;
  gocmd1 char(19) inz('GO FLGHT400/FRSMANT');
end-ds;

dcl-ds crtcm2 qualified;
  gocmd2 char(19) inz('GO FLGHT400/FRSREPT');
end-ds;

// Job Information Data Structure
dcl-ds sds qualified;
  pgm char(10) pos(1);
  stat char(5) pos(11);
  parms char(3) pos(37);
  msgid char(7) pos(40);
  data char(79) pos(91);
  jobna char(10) pos(244);
  usrna char(10) pos(254);
  jobno char(6) pos(264);
  srcf char(10) pos(304);
  srcl char(10) pos(314);
  srcm char(10) pos(324);
end-ds;

// Global Variables
dcl-s @f01 char(1) inz(x'31');
dcl-s @f02 char(1) inz(x'32');
dcl-s @f03 char(1) inz(x'33');
dcl-s @f04 char(1) inz(x'34');
dcl-s @f09 char(1) inz(x'39');
dcl-s @f10 char(1) inz(x'3A');
dcl-s @f12 char(1) inz(x'3C');
dcl-s @enter char(1) inz(x'F1');
dcl-s @help char(1) inz(x'F3');
dcl-s @print char(1) inz(x'F6');
dcl-s apost char(1) inz(x'7D');
dcl-s @false char(1) inz('0');
dcl-s @true char(1) inz('1');
dcl-s @exit char(1);
dcl-s msgid char(7);
dcl-s msgdta char(80);
dcl-s msgque char(10);
dcl-s pgmq char(10);
dcl-s agntnm char(66);
dcl-s passwd char(66);
dcl-s agnkey char(66);
dcl-s agnlen packed(2:0);
dcl-s agnnam char(64);
dcl-s pwdkey char(66);
dcl-s pwdlen packed(2:0);
dcl-s pwdnam char(64);
dcl-s agent# packed(9:0);
dcl-s cmdlen packed(5:0);
dcl-s runtyp char(6);
dcl-s key char(1);

// Local Data Structures
dcl-ds agentsrec extname('AGENTSL') end-ds;

//*---------BEGIN MAIN PROCEDURE---------

// Entry point
exsr inzsr;

@exit = @false;

dow @exit = @false;
  write msgctl;
  exfmt logonr;
  
  key = wsds.key;
  
  select;
    when key = @f02;
      exsr @f02sr;
    when key = @f03;
      exsr @f03sr;
    when key = @f04;
      exsr @f04sr;
    when key = @f09;
      exsr @f09sr;
    when key = @f12;
      exsr @f12sr;
    other;
      exsr @errck;
  endsl;
  
  if key = @f10 and *inlr = *off and *in50 = *off;
    exsr @f10sr;
    leave;
  endif;
enddo;

*inlr = *on;
return;

//*--------SUBROUTINE: INZSR (Initialize)--------
begsr inzsr;
  *in50 = *off;
  *in51 = *off;
  *in52 = *off;
  
  msgid = ' ';
  msgdta = *blanks;
  msgque = sds.pgm;
  
  @exit = @false;
  pgmq = sds.pgm;
endsr;

//*--------SUBROUTINE: @ERRCK (Check Input Data)--------
begsr @errck;
  *in44 = *off;
  *in50 = *off;
  *in51 = *off;
  *in52 = *off;
  
  exsr @rmvms;
  
  if agntnm = *blanks;
    *in50 = *on;
    *in51 = *on;
    msgid = 'FRS0050';
    exsr @sndms;
  endif;
  
  if passwd = *blanks;
    *in50 = *on;
    *in52 = *on;
    msgid = 'FRS0055';
    exsr @sndms;
    goto errend;
  endif;
  
  agnkey = *blanks;
  agnlen = %scan(' ' : agntnm);
  agnnam = agntnm;
  
  chain agnkey agentsl_rec;
  if %found();
    *in44 = *on;
    *in50 = *on;
    *in51 = *on;
    msgid = 'FRS0052';
    exsr @sndms;
    goto errend;
  endif;
  
  pwdkey = *blanks;
  pwdlen = %scan(' ' : passwd);
  pwdnam = passwd;
  
  if pwdkey <> agentsrec.agpass;
    *in50 = *on;
    *in52 = *on;
    msgid = 'FRS0057';
    exsr @sndms;
    goto errend;
  endif;
  
  errend:
  
endsr;

//*--------SUBROUTINE: @RMVMS (Remove Messages)--------
begsr @rmvms;
  call 'QMHRMVPM' rmvmsg.rmvmsq rmvmsg.rmvctr 
                  rmvmsg.rmvkey rmvmsg.rmvclr apierr;
endsr;

//*--------SUBROUTINE: @SNDMS (Send Message)--------
begsr @sndms;
  call 'QMHSNDPM' msgid msgctl.msgf msgdta msgctl.msglen
                  msgctl.msgtyp msgque msgctl.msgctr 
                  msgctl.msgkey apierr;
endsr;

//*--------SUBROUTINE: @F02SR (F2 Refresh)--------
begsr @f02sr;
  *in50 = *off;
  *in51 = *off;
  *in52 = *off;
  reset logonr;
  exsr @rmvms;
endsr;

//*--------SUBROUTINE: @F03SR (F3 Exit)--------
begsr @f03sr;
  @exit = @true;
endsr;

//*--------SUBROUTINE: @F04SR (F4 Select Interval)--------
begsr @f04sr;
  agntnm = *blanks;
  call 'FRS401' agntnm;
endsr;

//*--------SUBROUTINE: @F09SR (F9 Command Line)--------
begsr @f09sr;
  call 'QUSCMDLN';
endsr;

//*--------SUBROUTINE: @F10SR (F10 Submit)--------
begsr @f10sr;
  agent# = %int(agnmbr);
  
  select;
    when runtyp = 'CREATE';
      call 'FRS001' agent#;
    when runtyp = 'UPDATE';
      call 'FRS009' agent# runtyp;
    when runtyp = 'DSPLAY';
      call 'FRS009' agent# runtyp;
    when runtyp = 'DELETE';
      call 'FRS009' agent# runtyp;
    when runtyp = 'FAX   ';
      call 'FRS009' agent# runtyp;
    when runtyp = 'MAINT ';
      cmdlen = 19;
      call 'QCMDEXC' crtcmd.gocmd1 cmdlen;
    when runtyp = 'REPORT';
      cmdlen = 19;
      call 'QCMDEXC' crtcm2.gocmd2 cmdlen;
  endsl;
  
endsr;

//*--------SUBROUTINE: @F12SR (F12 Cancel)--------
begsr @f12sr;
  @exit = @true;
endsr;
