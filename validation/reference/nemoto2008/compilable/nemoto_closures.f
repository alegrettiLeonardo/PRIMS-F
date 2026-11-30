C     ===================================================================
C     Nemoto (2008), Apendices B e C -- VERSAO COMPILAVEL.
C     Mesmas instrucoes da transcricao fiel (../transcription), com as
C     correcoes minimas abaixo, todas marcadas com "CORR-n" no codigo:
C       CORR-1  as duas rotinas chamam-se CDUD_DRIFT no original; aqui
C               CDUD_BEND (Apendice B) e CDUD_CHEX (Apendice C).
C       CORR-2  Apendice C: o original calcula JL=JT-JG e depois usa JF
C               sem atribui-lo (XJF=JF). Aqui JF=JT-JG.
C       CORR-3  Apendice C: PAUSE (obsoleto) substituido por um indicador
C               de estado em COMMON /NEMST/ (ISTAT=1: "IMPOSSIBLE
C               CONDITION FOR AJG AND AJL"); a mensagem nao e impressa.
C       CORR-4  Apendice C: IPAS declarado inteiro implicitamente no
C               original seria DOUBLE PRECISION (IMPLICIT A-Z); mantido
C               como DOUBLE PRECISION, sem efeito numerico.
C       CORR-5  Apendice C: DMIN1(L,1.0) tem argumentos de tipos
C               diferentes (REAL*8 e REAL*4); aqui DMIN1(L,1.0D0).
C       VAR-1   COMMON /NEMST/ JFMODE=1 desfaz CORR-2 e usa JF=0 (o
C               que o codigo impresso faria com memoria nula), para
C               testar qual variante gerou as Figuras 6-11.
C     Nenhuma constante, expressao ou desvio foi alterado.
C     Nenhuma funcao do PRIMS-F e usada aqui.
C     ===================================================================
      SUBROUTINE CDUD_BEND(TETA, AJ, FRL0, CD, UD)
C
C     CALCULATES CD AND UD FROM DRIFT FLUX CORRELATION.
C     TETA:       INCLINATION ANGLE (RADIANS).
C     AJ:         TOTAL SUPERFICIAL VELOCITY.
C     FRL0:       REFERENCE FROUDE NUMBER.
C     OUTPUT: CD, UD.
C
      IMPLICIT REAL*8(A-H,O-Z)
      FRJ=DABS(AJ)*FRL0
      IF(FRJ.LE.3.495D0) THEN
          CD=1.05D0+0.15D0*DSIN(TETA)
          UD=(0.35D0*DSIN(TETA)+0.54D0*DCOS(TETA))/FRL0
      ELSE IF(FRJ.GE.3.505D0) THEN
          CD=1.2D0
          UD=0.35D0*DSIN(TETA)/FRL0
      ELSE
          CD1=1.05D0+0.15D0*DSIN(TETA)
          UD1=(0.35D0*DSIN(TETA)+0.54D0*DCOS(TETA))/FRL0
          CD2=1.2D0
          UD2=0.35D0*DSIN(TETA)/FRL0
          FRAC=(FRJ-3.495D0)/1.D-2
          CD=CD1*(1.D0-FRAC)+CD2*FRAC
          UD=UD1*(1.D0-FRAC)+UD2*FRAC
      END IF

      END

      SUBROUTINE CDUD_CHEX (TETA, AJ, P, AR, UGPC, FJ,
     *                        MG, MF, RF, SIG, GRAV, DH,
     *                        CD, UD)

      IMPLICIT DOUBLE PRECISION(A-Z)
      PARAMETER (PI=3.141592653589793D0)
      INTEGER ISTAT, JFMODE
      COMMON /NEMST/ ISTAT, JFMODE

      ISTAT=0
      AJG=AR*UGPC

      JT=AJ*FJ
      JG=AJG*FJ
C     CORR-2 (original: JL=JT-JG). JFMODE=1 reproduz o impresso: JF
C     nunca e atribuido (memoria nula => JF=0).
      JF=JT-JG
      IF(JFMODE.EQ.1) JF=0.D0

      XJG=JG
      XJF=JF

      IF ((XJG.LT.0D0).AND.(XJF.GT.0D0)) THEN
C         CORR-3 (original: WRITE(*,9000) ... PAUSE)
          ISTAT=1
      ENDIF

C     Densidade do Gas
      RG=P*RF

C     Ajuste entre as as inclinacoes dadas pelo
C     modelo e exigidas pela correlacao de Chexal
      TETAGRAD=TETA*180.D0/PI
      ORT=90.D0-TETAGRAD

C     Fracao de vazio
      AL=AR

C     Inicializacao para o sentido da velocidade
C     relativa entre liquido e vapor (sentido de Vgj)
      FVGJ=1.0

C     Indica se o caso e horizontal ou vertical;
C     FRA=1 => horizontal
      FRA=0.0

C     Este indice e usado para que se possa calcular
C     os coeficientes Co e Vgj para os casos vertical e horizontal
      IPAS = 1

C     Caso o duto esteja na horizontal
      IF(ORT.EQ.90.)THEN
        FRA=1.0
        IF(XJF.LT.0.0.AND.XJG.LT.0.0)THEN
          JF=DABS(XJF)
          JG=DABS(XJG)
          FVGJ=-1.0
        ENDIF
      ENDIF

C     Definicao da relacao entre as massas
C     especificas do liquido e do gas
      RR=RF/RG
      RR=(1./P)

      VJ0=1.41*((RR-1.0)*SIG*GRAV/(RR*RF))**0.25
      IF(RR.GE.18.)THEN
        C5=DSQRT(150./RR)
        C2=1.0
        IF(C5.LT.1.0)THEN
          ARG=C5/(1.-C5)
          IF(ARG.LT.170.)C2=1./(1.-DEXP(-ARG))
        ENDIF
      ELSE
        C2=0.4757*(DLOG(RR))**0.7
      ENDIF

C     C11 e identico a C4
      C11=1.
C     C9 e identico a C7
      C9=(0.09144/DH)**.6
      IF(C9.GE.1.)GOTO 10
      C10=C9/(1.-C9)
      C11=1./(1.-DEXP(-C10))
10    CONTINUE

      R1=RF*JF*DH/MF
      REG=RG*JG*DH/MG
      RE=REG
      IF(R1.GE.REG.AND.REG.GT.0.0)RE=R1

      B1=1.0
      IF(RE.LT.0.0)B1=1.0D-10
      IF(DABS(RE/60000.).LT.170.)B1= 1./(1.+DEXP(-RE/60000.))
      B1=DMIN1(0.8D0,B1)

      E1=B1
      IF(REG.LT.0.0)E1=0.65

      KZ=B1+(1.-B1)/(RR**0.25)
      R=(1.+1.57/RR)/(1.-B1)

      IF(R1.LT.0.)GO TO 20
      C3=0.0
      IF((R1/60000.).LT.170.)C3=2.*DEXP(-R1/60000.)
      IF(C3.LT.0.5)C3=0.5
      GO TO 30
20    CONTINUE
      FIRST=2.*DEXP((-R1/350000.)**.400)
      POWER=-(R1/50000.)*(0.0381/(DH))**2.0
      SEC=0.0
      IF(POWER.LT.170.)SEC=-(1.75*(-R1)**.030)*DEXP(-POWER)
      C3=FIRST+SEC+1.0*((0.0381/DH)**.250)*(-R1)**0.001
      POW2=(1.0/(1.0+.05*(-R1/350000.)))**0.4
      C3=2.0*((C3/2.0)**POW2)

30    CONTINUE
C     CALL ITERAT(R1,IER)

      FJJ=JF+JG
C---- CALCULATE DRIFT FLUX VELOCITY
      VJJ=VJ0*C11*C2*C3
C---- DOUBLE CHECK THAT INPUT IS IN RANGE
      IF(AL.GE.1.0)AL=.999999
      IF(AL.LE.0.)AL=1.D-6
      ALM1=(1.-AL)
      ALTOR=ALM1**E1
      IF(JG.LT.0.0.AND.ALTOR.GT.0.7)ALTOR=0.7
      VJ=VJJ*ALTOR

C---- AIR/WATER L FACTOR

C---- VERTICAL UP-FLOW
      L=1.15*(AL**0.45)
C---- VERTICAL DOWN-FLOW
      IF(JG.LT.0.0)L=1.05*AL**0.25
C---- HORIZONTAL FLOW
      IF(FRA.EQ.1.0)L=1.125*AL**0.6
      L=DMIN1(L,1.0D0)


C---- CALCULATE CONCENTRATION PARAMETER
      CZ=L/(KZ+(1.-KZ)*(AL**R))
      IF(JG.LT.0.0)THEN
         CZA=-VJJ*(ALM1**0.2)/FJJ
         CZ=DMAX1(CZA,CZ)
      ENDIF
      IF(FRA.EQ.1.0)THEN
C---- CALCULATE HORIZONTAL FLOW MULTIPLIER
         CZH=1.+(AL**.05)*ALM1**2
         CZ=CZ*CZH
      ENDIF

      GVGJ=VJ
      GCZ=CZ

      IF(ORT.EQ.0.0.OR.ORT.EQ.90.)THEN
        GVGJ = FVGJ*GVGJ
        GOTO 60
      ENDIF
C---- FOR FLOW AT AN ANGLE, CALCULATE HORIZONTAL C0
      IF(IPAS.GT.1)THEN
C---- SECOND PASS - CALC WEIGHTED AVG OF C0 AND VGJ AND THEN VOID
         FR = 1.- ORT/90.
         IF(XJF.LT.0.0.AND.XJG.LT.0.0)THEN
            FR = 1.0
            IF(ORT.GE.80.)FR = 9. - ORT/10.
         ENDIF
         GCZ = CZV*FR + GCZ*(1. - FR)
         GVGJ = VJV*FR + FVGJ*GVGJ*(1. - FR)
         GVOID=XJG/(GCZ*(XJG+XJF)+GVGJ)
         IF(GVOID.GT.1.0.OR.GVOID.LT.0.0)GVOID=1.0
      ELSE
C---- FIRST PASS - SAVE C0 AND VGJ AND SET FRA = 1.0
C     FOR HORIZONTAL FLOW CALC
        IF(JF.LT.0.0.AND.JG.LT.0.0)THEN
          JF=DABS(JF)
          JG=DABS(JG)
          FVGJ=-1.0
        ENDIF
        CZV = GCZ
        VJV = GVGJ
        IPAS = 2
        FRA = 1.0
        GOTO 10
      ENDIF
60    CONTINUE

      CD=GCZ
C     Admensionalizacao de UD
      UD=GVGJ/FJ

      RETURN
      END
