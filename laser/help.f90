!gfortran -std=gnu -fallow-argument-mismatch -O3 -o device help.f90
! =====================================================================================
! help.f90 -- Fortran 90 free-form version of the legacy fixed-form program "DEVICE"
!
! Mechanical modernisation of help.f (see CONVERSION_NOTES.md for the full change list).
! Numerical statements are unchanged; only program structure and declarations were modernised.
! Default (single-precision) REAL/COMPLEX kinds are deliberately retained.
! =====================================================================================

MODULE M_ECSBLK
   IMPLICIT NONE
   SAVE
   COMPLEX :: A(64,64)
   REAL :: AO(8192), UUS(65,65)
   ! Storage aliases that the original code obtained through EQUIVALENCE/COMMON overlay:
   REAL :: AFLAT(8192)       ! real view of the complex array A (8192 = 2 x 64 x 64)
   REAL :: A1(65,65)         ! scratch overlay of AO (used by ROTATE)
   EQUIVALENCE (A, AFLAT)
   EQUIVALENCE (AO, A1)
END MODULE M_ECSBLK

MODULE M_WAVEPR
   IMPLICIT NONE
   SAVE
   INTEGER :: NUMBER, NSEGMAX, NSTP(1000)
   REAL :: VELTRNS, GRNDLEV, TURBCST, THETASL, EALPZ, ZBAR, RELENEG, RADOUT, RADIN, BETA, WAVE, &
        BEAMSZ, CITOT, PMAXNTB, CKNEW, SNV, ZBARY, THWND, RHO, SOASP, SOOL, PSCAT, BLOSS, &
        RANGE, BMTURB, BMTURBA, ZTOTAL, GARE0(2), SEG(100)
END MODULE M_WAVEPR

MODULE M_BQ
   IMPLICIT NONE
   SAVE
   REAL :: CORRL, VARBQ, WAVESBQ
END MODULE M_BQ

MODULE M_ATMOSP
   IMPLICIT NONE
   SAVE
   REAL :: PETAM, PP0, PALPWAT, PALPCO2, PTAU
END MODULE M_ATMOSP

MODULE M_UPDATE
   IMPLICIT NONE
   SAVE
   INTEGER :: NUPDATE
END MODULE M_UPDATE

MODULE M_INTRFCE
   IMPLICIT NONE
   SAVE
   INTEGER :: IBOD, NRSS, NL, NSTPSIZ
   REAL :: ADAP, RNGMOS, THETAJ, AZANGLE, OMEGA1, FL, RATIO, COORUPD, TMSDFLT, RATE, TPULSE, &
        ALTTGT, ALTTRNS, ZEND, BV(2), WO(2)
END MODULE M_INTRFCE

MODULE M_CONST
   IMPLICIT NONE
   SAVE
   REAL :: DTR, PI, RE, ABSZDC, ABSZDF, FREZEF, XMTF, XITM, FTMET
END MODULE M_CONST

MODULE M_DIA
   IMPLICIT NONE
   SAVE
   REAL :: D
END MODULE M_DIA

MODULE M_DRIP
   IMPLICIT NONE
   SAVE
   REAL :: RH = 0.25
END MODULE M_DRIP

PROGRAM DEVICE
   USE M_WAVEPR, ONLY: VELTRNS, GRNDLEV, TURBCST, RADOUT, RADIN, BETA, WAVE, BEAMSZ, CITOT, &
        GARE0, RHO, SOASP, SOOL, PSCAT, BLOSS, RANGE, SEG, NSTP, NSEGMAX
   USE M_BQ, ONLY: CORRL, WAVESBQ
   USE M_ATMOSP, ONLY: PETAM, PP0, PALPWAT, PALPCO2, PTAU
   USE M_UPDATE, ONLY: NUPDATE
   USE M_INTRFCE, ONLY: ADAP, IBOD, RNGMOS, THETAJ, BV, WO, AZANGLE, FL, NRSS, RATIO, NSTPSIZ, &
        COORUPD, TMSDFLT, RATE, TPULSE, ALTTGT, ALTTRNS, ZEND
   IMPLICIT NONE
   INTEGER :: NPLNSPC, I, NS2, IOS
   REAL :: VEL, ELANGLE, DSEG, SUM, TMSDFLS, CORRLS, WAVESB, WAVES, CITOTS, BETAS, PPOS, RHOS
   NAMELIST /INPUT/ CITOT,WAVE,VEL,RANGE,FL,PALPWAT,PALPCO2,PTAU,PETAM,PP0,AZANGLE,ELANGLE, &
        TMSDFLT,RATIO,COORUPD,THETAJ,RADIN,RADOUT,BEAMSZ,BETA,TURBCST,GRNDLEV,RATE,TPULSE,ADAP, &
        NRSS,NSTPSIZ,GARE0,PSCAT,RHO,BLOSS,SOASP,SOOL,ALTTRNS,SEG,NSTP,NSEGMAX ,WAVESBQ,CORRL, &
        NPLNSPC,NUPDATE
   ! PROGRAM DEVICE(INPUT,OUTPUT,TAPE6=OUTPUT,TAPE5=INPUT,TAPE21)
   !
   ! CONTROLLING PROGRAM FOR READING INPUTS
   !
   ! CITOT = TOTAL POWER (WATTS)
   ! WAVE = WAVELENGTH (METERS)
   ! VEL = PLATFORM (OR WIND) SPEED (M/SEC)
   ! RANGE= DISTANCE TO TARGET (M)
   ! FL = FOCAL LENGTH OF TRANSMITTING TELESCOPE (M)
   ! GRNDLEV = ALTITUDE OF GROUND ABOVE SEA LEVEL (FEET)
   ! PALPWAT = ABSORPTION COEFFICIENT OF WATER (INVERSE METERS)
   ! PALPCO2 = ABSORPTION COEFFICIENT OF CO2 (INVERSE METERS)
   ! PSCAT = SCATTERING COEFFICIENT (INVERSE METERS)
   ! PTAU = RELAXATION RATE OF NITROGEN (SECONDS)
   ! PETAM = INDEX OF REFRACTION MINUS ONE
   ! PP0 = ATMOSPHERIC PRESSURE (MILLIBARS)
   ! TURBCST = TURBULENCE STRUCTURE CONSTANT AT GROUND LEVEL (M**2/3)
   ! RHO = YURAS TURBELENCE COHERENCE DIAMETER (M)
   ! WAVESBQ = RMS WAVES OF DISTORTION DUE TO BEAM QUALITY
   ! CORRL = CORRELATION LENGTH OF BEAM QUALITY PHASE DISTORTIONS (M)
   ! TMSDLT = NUMBER OF TIMES DIFFRACTION LIMITED
   ! RATIO = WAVELENGTH SCALING PARAMETER FOR NARROW ANGLE SCATTERING
   ! BLOSS = WIDE ANGLE SCATTERING BEAM QUALITY LOSS DUE TO A THIN
   ! BOUNDARY LAYER
   ! SOASP = B/A--A = HALF WIDTH OF LARGE RECTANGULAR BEAM
   ! SOASP = B/A--B=HALF WIDTH OF A SMALL RECTANGULAR BEAM
   ! SOOL = A/RADOUT
   ! THETAJ = ANGULAR JITTER, ONE SIGMA LINE-OF-SIGHT (RADIANS)
   ! RADIN = RADIUS INSIDE TELECCOPE OBSCURRATION (M)
   ! RADOUT = RADIUS OUTSIDE TELESCOPE DIMENSIONS (M)
   ! BEAMSZ = RADIUS (EXP(-2)) OF GAUSSIAN BEAM PROJECTED THROUGH
   ! TELESCOPE EXIT APERTURE (M)
   ! RATE = PULSES PER SECOND FOR REP-PULSE OPERATION
   ! TPULSE = LENGTH OF PULSES (SECONDS)
   ! ADAP = ATMOSPHERE TILT CORRECTOON FACTOR:1=NO CORRECTION
   !                                               0=FULL TILT CORRECTION
   ! COORUPD = CONTROL PARAMETER: DETERMINES IF COORDINATE UPDATE
   !                                   SHOULD BE PERFORMED
   ! BETA = CONTROL PARAMETER: SPECIFIES SIQE OF GRID TO SIZE OF BEAM
   ! AZANGLE = AZIMUTH ANGLE, WIND FROM AZANGLE = 0 (DEGREES)
   ! ELANGLE = ELEVATION ANGLE (DEGREES)
   ! ALTTRNS = ALTITUDE OF TRANSMITTER (FEET)
   ! GARE0 =  AZIMUTH, ELEVATION SLEW RATES (RADIANS/SECOND)
   ! NRSS = CONTROL PARAMETER:METHOD OF TREATMENT OF TURBULENCE,
   !             JITTER, BEAM QUALITY
   !             1 = SCALE DIFFRACTION WAVELENGTHS
   !             2 = ROOT SUM SQUARE OF VARIOUS EFFECTS
   !             3 = LOW BANDWIDTH DETAILED MODELS FOR EVERYTHING
   !             4 = HIGH BANDWIDTH DETAILED MODELS FOR EVERYTHING
   !             5 = SCALE DIFFRACTION WAVELENGTH AND PROPAGATION WAVELGTH
   ! NPLNSPC = SPECIFICATION OF PREDETERMINED Z-PLANE SPACING(=0)
   !                  OR UNIFORM PLANE SPACING(=1).
   ! NUPDATE= SELECTS COORDINATE UPDATE METHOD.
   !             0 = USE INTERPOLATION TO NEW GRID POINTS AS
   !                 BEAM SIZE CHANGES.
   !             1 = BEST FIT TO LOCAL FOCUS AND TILT IS USED AT
   !                EVERY PLANE WITH NO CHANGE IN COORDINATE GRID
   !                SIZE.
   !
   !
   READ(5,*) CITOT,WAVE,VEL,RANGE,FL,GRNDLEV
   READ(5,*) PALPWAT,PALPCO2,PSCAT,PTAU,PETAM,PP0
   READ(5,*) TURBCST,RHO,WAVESBQ,CORRL,TMSDFLT,RATIO,BLOSS,THETAJ
   READ(5,*) RADIN,RADOUT,BEAMSZ,SOASP,SOOL
   READ(5,*) RATE,TPULSE,ADAP,COORUPD,BETA
   READ(5,*) AZANGLE,ELANGLE,ALTTRNS,GARE0
   READ(5,*) NRSS,NPLNSPC,NUPDATE
   READ(5,*) (NSTP(I),SEG(I),I=1,8)
   IF (NPLNSPC.NE.0) THEN
      !
      ! IF NPLPSPC FLAG IS SET, A PAIR SPACED UNIFORM DISTRIBUTION OF
      ! STEPS IS DEFINED HERE. MAY BE USEFUL ESPECIALLY FOR MULTIPULSED
      ! PROPAGATION.
      !
      NSEGMAX=NSTP(1)
      NS2=NSEGMAX/2
      NSEGMAX=NS2
      IF(NSEGMAX.GT.500) STOP 'TOO MANY PLANES SPECIFIED'
      DSEG=1./NS2
      SUM=0.
      DO I=1,NS2
         SUM=SUM+DSEG
         SEG(I)=SUM
         NSTP(I)=2
      END DO
   END IF
   IF (NPLNSPC.LE.0) THEN
      !
      !        IF COORDINATE WEIGHTED SPACING OF PLANES OR DATA INPUT
      ! SPACING OF PLANES IS GIVEN, PERFORM THE FOLLOWING CALCULATIONS.
      !
      DO I=1,8
         IF(NSTP(I).NE.0)NSEGMAX=I
      END DO
   END IF
   !
   !
   !
   ! SAVE ARGUMENT DEFINITIONS TO RESET IN CASE MORE THAN ONE RUN IS
   ! TO BE MADE
   !
   open(25,file="int.out",status="replace",access='stream',form='unformatted')
   DO
      TMSDFLS=TMSDFLT
      CORRLS=CORRL
      WAVESB=WAVESBQ
      WAVES=WAVE
      CITOTS=CITOT
      BETAS=BETA
      PPOS=PP0
      RHOS = RHO
      RNGMOS=RANGE
      IBOD=1
      BV(IBOD) = VEL
      ZEND = RANGE
      WO(1)=ASIN(1.)/90.*AZANGLE
      WO(2)=ASIN(1.)/90.*ELANGLE
      VELTRNS=BV(IBOD)
      ALTTGT=RANGE*3.2789*SIN(WO(2))+ALTTRNS
      WRITE(6,INPUT)
      CALL PROPMD
      TMSDFLT=TMSDFLS
      CORRL=CORRLS
      WAVESBQ=WAVESB
      WAVE=WAVES
      CITOT=CITOTS
      BETA=BETAS
      PP0=PPOS
      RHO = RHOS
      READ (5, INPUT, IOSTAT=IOS)
      IF (IOS < 0) EXIT
      IF (IOS > 0) STOP 'ERROR READING NAMELIST INPUT'
   END DO
   close(25)
   STOP 'NORMAL'
   !
4  FORMAT (3I5)
5  FORMAT (8E10.0)
6  FORMAT (8(I5,F5.0))
END

FUNCTION ALAG3D (XO,YO,X,Y,Z,NX,NY)
   IMPLICIT NONE
   INTEGER :: NX, NY, L, M, I, J
   REAL :: XO, YO, ALAG3D, U1, U2, U3, U4, V1, V2, V3, V4, ZLAG1, ZLAG2, ZLAG3, ZLAG4, ZLAG5, &
        ZLAG6, ZLAG7, ZLAG8, X(NX), Y(NY), Z(NX,NY)
   SAVE
   ! ALAG3D, A THREE-DIMENSIONAL LAGRANGIAN INTERPOLATION ROUTINE.
   !
   ! ALAG3D INTERPOLATES A TABLE OF Z AS A FUNCTION OF THE INDEPENDENT
   ! VARIABLE ARRAYS, X AND Y, AT ENTRY POINTS XO, YO,
   ! ALAG3D USES TWO-WAY FOUR-POINT LAGRANGIAN INTERPOLATION.
   ! NOTE -  BOTH THE X AND Y ARRAYS MUST BE IN ASCENDING ORDER.
   ! ROUTINE BY CAPTAIN CHESTER F. DEAN AND HARRY M. MURPHY, JR.
   ! AIR FORCE WEAPONS LABORATORY, KIRTLAND A F.B., NEW MEXICO.
   ! SEPTEMBER 1969.
   !
   !              *****   AMERICAN STANDARD FORTRAN   *****
   !
   !
   !
   !
   !
   ! START. BINARY SEARCH X-ARRAY FOR ENTRY POINT, XO.
   !
   L=2
   M=NX-1
   IF (2-M <= 0) THEN
      !
      DO
         I=(L+M)/2
         IF (L-I >= 0) THEN
            IF (L-I == 0) EXIT
            CYCLE
         END IF
         IF (X(I)-XO >= 0) THEN
            IF (X(I)-XO == 0) EXIT
            M=I
            CYCLE
         END IF
         IF (X(I+1)-XO >= 0) EXIT
         L=I
      END DO
      !
      ! BINARY SEARCH Y-ARRAY FOR ENTRY POINT, YO.
      !
      L=2
      M=NY-1
      IF (2-M > 0) GO TO 14
      !
      DO
         J=(L+M)/2
         IF (L-J >= 0) THEN
            IF (L-J == 0) EXIT
            CYCLE
         END IF
         IF (Y(J)-YO >= 0) THEN
            IF (Y(J)-YO == 0) EXIT
            M=J
            CYCLE
         END IF
         IF (Y(J+1)-YO >= 0) EXIT
         L=J
      END DO
      !
      ! COMPUTE X-ARRAY LAGRANGIAN COEFFICIENTS.
      !
      U1=(XO-X(I))*(XO-X(I+1))*(XO-X(I+2))/((X(I-1)-X(I))*(X(I-1)-X(I+1))*(X(I-1)-X(I+2)))
      U2=(XO-X(I-1))*(XO-X(I+1))*(XO-X(I+2))/((X(I)-X(I-1))*(X(I)-X(I+1))*(X(I)-X(I+2)))
      U3=(XO-X(I-1))*(XO-X(I))*(XO-X(I+2))/((X(I+1)-X(I-1))*(X(I+1)-X(I))*(X(I+1)-X(I+2)))
      U4=(XO-X(I-1))*(XO-X(I))*(XO-X(I+1))/((X(I+2)-X(I-1))*(X(I+2)-X(I))*(X(I+2)-X(I+1)))
      !
      ! COMPUTE Y-ARRAY LAGRANGIAN COEFFICIENTS.
      !
      V1=(YO-Y(J))*(YO-Y(J+1))*(YO-Y(J+2))/((Y(J-1)-Y(J))*(Y(J-1)-Y(J+1))*(Y(J-1)-Y(J+2)))
      V2=(YO-Y(J-1))*(YO-Y(J+1))*(YO-Y(J+2))/((Y(J)-Y(J-1))*(Y(J)-Y(J+1))*(Y(J)-Y(J+2)))
      V3=(YO-Y(J-1))*(YO-Y(J))*(YO-Y(J+2))/((Y(J+1)-Y(J-1))*(Y(J+1)-Y(J))*(Y(J+1)-Y(J+2)))
      V4=(YO-Y(J-1))*(YO-Y(J))*(YO-Y(J+1))/((Y(J+2)-Y(J-1))*(Y(J+2)-Y(J))*(Y(J+2)-Y(J+1)))
      !
      ! INTERPOLATE Z VALUE AS MEAN OF X AND Y INTERPOLATIONS.
      !
      ZLAG1=(Z(I-1,J-1)*U1+Z(I,J-1)*U2+Z(I+1,J-1)*U3+Z(I+2,J-1)*U4)*V1
      ZLAG2=(Z(I-1,J)*U1+Z(I,J)*U2+Z(I+1,J)*U3+Z(I+2,J)*U4)*V2
      ZLAG3=(Z(I-1,J+1)*U1+Z(I,J+1)*U2+Z(I+1,J+1)*U3+Z(I+2,J+1)*U4)*V3
      ZLAG4=(Z(I-1,J+2)*U1+Z(I,J+2)*U2+Z(I+1,J+2)*U3+Z(I+2,J+2)*U4)*V4
      ZLAG5=(Z(I-1,J-1)*V1+Z(I-1,J)*V2+Z(I-1,J+1)*V3+Z(I-1,J+2)*V4)*U1
      ZLAG6=(Z(I,J-1)*V1+Z(I,J)*V2+Z(I,J+1)*V3+Z(I,J+2)*V4)*U2
      ZLAG7=(Z(I+1,J-1)*V1+Z(I+1,J)*V2+Z(I+1,J+1)*V3+Z(I+1,J+2)*V4)*U3
      ZLAG8=(Z(I+2,J-1)*V1+Z(I+2,J)*V2+Z(I+2,J+1)*V3+Z(I+2,J+2)*V4)*U4
      ALAG3D=0.5*(ZLAG1+ZLAG2+ZLAG3+ZLAG4+ZLAG5+ZLAG6+ZLAG7+ZLAG8)
      RETURN
   END IF
   !
14 WRITE (6,15) NX,NY
   ALAG3D=0.0
   ! (original PAUSE removed: execution continues with ALAG3D = 0.0)
   RETURN
   !
   !
15 FORMAT (' *****  FUNCTION ALAG3D.  INCORRECT VALUE OF NX AND/OR NY.  PAUSE WITH ALAG3D SET &
        &TO 0.0.   *****'/' NX = ',I4,',   NY = ',I4,'.'/1X)
END

SUBROUTINE ANLYZ(NL,NLP,PX,PMAX,XPMAX,YPMAX)
   USE M_WAVEPR, ONLY: EALPZ, ZBAR, ZBARY
   USE M_ECSBLK, ONLY: UUS
   IMPLICIT NONE
   INTEGER :: NL, NLP, I, J
   REAL :: PMAX, XPMAX, YPMAX, PX(NL)
   SAVE
   ! LOCATES MAXIMUM IRRADIANCE POINT
   PMAX=0.
   XPMAX=0.
   YPMAX=0.
   DO I=1,NL
      DO J=1,NL
         IF (UUS(I,J).LT.PMAX) CYCLE
         XPMAX=PX(I)
         YPMAX=PX(J)
         PMAX=UUS(I,J)
      END DO
   END DO
   PMAX=PMAX*EALPZ
   XPMAX=XPMAX-ZBAR
   YPMAX=YPMAX-ZBARY
   RETURN
END

SUBROUTINE BQIREL(NLM,FX,DXMTF,PREL,PNOBQ)
   USE M_ECSBLK, ONLY: A
   USE M_BQ, ONLY: VARBQ
   IMPLICIT NONE
   INTEGER :: NLM, I, J
   COMPLEX :: SUM
   REAL :: DXMTF, PREL, PNOBQ, D2I, D2J, FX(*)
   SAVE
   !
   !        COMPUTES THE RELATIVE INTENSITY DUE TO BEAM QUALITY LOSSES
   ! ASSUMING A GAUSSIAN PHASE CORRELATION FUNCTION. THE APERTURE
   ! MTF IS ALREADY DEFINED IN THE A(I,J) ARRAY. PX(I) IS THT MTF
   ! PLANE POSITION ARRAY.
   !
   SUM=(0.,0.)
   !
   DO I=1,NLM
      D2I=FX(I)
      DO J=1,NLM
         D2J=FX(J)
         SUM=SUM+A(I,J)*EXP(-VARBQ*(1.-D2I*D2J))
      END DO
   END DO
   PREL=SUM*DXMTF**2/PNOBQ
   RETURN
END

SUBROUTINE BQMTF(NL,NLM,D2,Z)
   USE M_ECSBLK, ONLY: A
   USE M_WAVEPR, ONLY: WAVE
   USE M_BQ, ONLY: CORRL, VARBQ
   IMPLICIT NONE
   INTEGER :: NL, NLM, I, J
   REAL :: Z, FAC, X, RC, D2I, D2J, D2(NL)
   SAVE
   !
   !        COMPUTES THE BEAM QUALITY MTF TIMES THE APERTURE MTF.
   !
   !
   FAC=(WAVE*Z/CORRL)**2
   DO I=1,NL
      X=D2(I)
      CALL GAUSCOR(FAC,X,RC)
      D2(I)=RC
   END DO
   DO I=1,NLM
      D2I=D2(I)
      DO J=1,NLM
         D2J=D2(J)
         A(I,J)=A(I,J)*EXP(-VARBQ*(1.-D2I*D2J))
      END DO
   END DO
   RETURN
END

SUBROUTINE BQPARDF(NLM,XB,YB,NN,FX,D2,PX,DSIGFX,PNOBQ,S1)
   USE M_ECSBLK, ONLY: UUS, A
   USE M_INTRFCE, ONLY: OMEGA1, FL, NL
   USE M_WAVEPR, ONLY: BETA, WAVE, NUMBER
   USE M_BQ, ONLY: CORRL
   IMPLICIT NONE
   INTEGER :: NLM, NLH, I, J, NN(2)
   REAL :: XB, YB, DSIGFX, PNOBQ, S1, RADOUT2, DEL, AREA, ZLAMB, SEARCH, DBG, AREAF, DBGT2, &
        FLX, FLX2, FAC, D2X, RC, FX(*), D2(*), PX(*)
   SAVE
   !
   !        COMPUTES PARAMETERS NECESSARY FOR THE FURTHER COMPUTATION
   ! OF THE BEAM QUALITY CHARACTERISTICS.
   !
   !
   !        COMPUTE IDEAL FARFIELD IRRADIANCE
   NLH=NLM/2.+1
   RADOUT2=OMEGA1*BETA
   DEL=RADOUT2*2/NLM
   AREA=DEL**2
   ZLAMB=FL*WAVE
   !          APERTURE COORDINATES
   DO I=1,NL
      PX(I)=-RADOUT2+(I-1)*DEL
   END DO
   !          DEFINE EXIT APERTURE PROFILE
   CALL PROFILE(PX,NL,NLM,FL,FL,XB,YB)
   !          COMPUTE FARFIELD PROFILE
   DO I=1,NLM
      DO J=1,NLM
         A(I,J)=A(I,J)/ZLAMB
      END DO
   END DO
   CALL FIT(NN,NLM,S1,-1,AREA)
   !          COMPUTE INTENSITY ARRAY
   DO I=1,NLM
      DO J=1,NLM
         UUS(I,J)=A(I,J)*CONJG(A(I,J))
         A(I,J)=CMPLX(UUS(I,J),0.)
      END DO
   END DO
   !          DEFINE  FARFIELD MAXIMUM INTENSITY. IF PROFILE IS NOT
   ! SYMETRIC THEN FARFIELD ARRAY SHOULD BE SEARCHED.
   PNOBQ=SEARCH(NLM)
   !
   !          COMPUTE IDEAL MTF
   !
   ! FARFIELD DELTA COORDINATE
   DBG=ZLAMB/2./RADOUT2
   AREAF=DBG**2
   !
   !        THIS IS THE FARFIELD COORDINATE ARRAY.
   !
   DBGT2=DBG*NLM/2.
   DO I=1,NL
      PX(I)=-DBGT2+(I-1)*DBG
   END DO
   !
   NUMBER=0
   CALL FIT(NN,NLM,S1,1,AREAF)
   NUMBER=1
   !          COMPUTE MTF PLANE PARAMETRERS
   FLX=1./DBG
   FLX2=FLX/2.
   DSIGFX=1./(NLM*DBG)
   !          DEFINE CORRELATION FUNCTIION ARRAY
   FAC=ZLAMB/CORRL
   FAC=FAC*FAC
   DO I=1,NLM
      D2X=-FLX2+(I-1)*DSIGFX
      D2(I)=D2X
      CALL GAUSCOR(FAC,D2X,RC)
      FX(I)=RC
   END DO
   !
   RETURN
END

SUBROUTINE BUCPOW(PXF,NL,NLP,BUCRAD,XBAR,YBAR,POWBUC)
   USE M_ECSBLK, ONLY: UUS
   IMPLICIT NONE
   INTEGER :: NL, NLP, NLH, NCOUNT, NLM, I, J
   REAL :: BUCRAD, XBAR, YBAR, POWBUC, SUMM, AREA, XU, YU, RADIUS, BRIGHT, PXF(NL)
   SAVE
   ! COMPUTE POWER COLLECTED IN A BUCKET OF FIXED RADIUS
   NLH=NL/2+1
   NCOUNT=0
   NLM=NL-1
   SUMM=0.
   AREA=(PXF(2)-PXF(1))**2
   DO I=2,NLM
      XU=PXF(I)-XBAR
      DO J=2,NLM
         YU=PXF(J)-YBAR
         RADIUS=XU**2+YU**2
         BRIGHT=UUS(I,J)
         RADIUS=SQRT(RADIUS)
         IF (RADIUS.GT.BUCRAD) CYCLE
         NCOUNT=NCOUNT+1
         SUMM=SUMM+BRIGHT*AREA
      END DO
   END DO
   POWBUC=SUMM
   IF(NCOUNT.LT.4) WRITE(6,9100)
   RETURN
9100 FORMAT (5X,'POOR SAMPLING FOR POWER IN RADIUS.WAVE/DIA BUCKET===='/)
END

SUBROUTINE CENTRO(XBAR,YBAR,XMAX,YMAX,PX,NL)
   USE M_ECSBLK, ONLY: UUS
   IMPLICIT NONE
   INTEGER :: NL, NLM, I, J
   REAL :: XBAR, YBAR, XMAX, YMAX, DXSQ, UMAX, SUM1, SUM2, SUM3, X, Y, U, PTOTAL, PX(NL)
   SAVE
   ! LOCATES IRRADIANCE CENTROID OF BEAM
   NLM=NL-1
   DXSQ=(PX(2)-PX(1))**2
   XMAX=0.
   YMAX=0.
   UMAX=0.
   SUM1=0.
   SUM2=0.
   SUM3=0.
   DO I=2,NLM
      X=PX(I)
      DO J=2,NLM
         Y=PX(J)
         U=UUS(I,J)
         SUM1=SUM1+U*X
         SUM2=SUM2+U*Y
         SUM3=SUM3+U
         IF (UMAX.GT.U) CYCLE
         UMAX=U
         XMAX=X
         YMAX=Y
      END DO
   END DO
   PTOTAL=SUM3*DXSQ
   XBAR=SUM1*DXSQ/PTOTAL
   YBAR=SUM2*DXSQ/PTOTAL
   RETURN
END

SUBROUTINE BEAMRAD(PXF,NL,OMCORT)
   USE M_ECSBLK, ONLY: UUS
   IMPLICIT NONE
   INTEGER :: NL, NLM, I, J
   REAL :: OMCORT, PI, DX, DXSQ, SUM1, SUM2, FLU, FLUSQ, PXF(NL)
   SAVE
   !
   ! THIS ROUTINE COMPUTES AN EFFECTIVE BEAM RADIUS BASED ON
   ! THE DEFINITION USED BY LINCOLN LABS AND HAL BREAUX OF BRL.
   !
   NLM=NL-1
   PI=3.1415926
   DX=PXF(2)-PXF(1)
   DXSQ=DX**2
   SUM1=0.
   SUM2=0.
   DO I=2,NLM
      DO J=2,NLM
         FLU=UUS(I,J)
         FLUSQ=FLU**2
         SUM1=SUM1+FLU
         SUM2=SUM2+FLUSQ
      END DO
   END DO
   SUM1=(SUM1*DXSQ)**2
   SUM2=SUM2*DXSQ
   OMCORT=SQRT(SUM1/SUM2/PI)
   RETURN
END

SUBROUTINE UPDPARA(XBAR,YBAR,AOM,OMCORT,XBARC,YBARC,OMCORTC,NXBARC,NYBARC,PXF,NL)
   IMPLICIT NONE
   INTEGER :: NXBARC, NYBARC, NL, NSIGNX, NSIGNY
   REAL :: XBAR, YBAR, AOM, OMCORT, XBARC, YBARC, OMCORTC, DX, DX2, DA, ABDA, SUM, ABXBAR, &
        ABYBAR, PXF(NL)
   SAVE
   !
   !        THIS ROUTINE COMPUTES THE TRANSLATION AND BEAM EXPANSION
   ! PARAMETERS THAT ARE COMPATIBLE WITH EXACT COORDINATE GRID
   ! DISPLACEMENTS.  THIS MEANS THAT IF A COORDINATE UPDATE MUST BE
   ! PERFORMED, THE NEW GRID POSITIONS WILL CORRESPOND EXACTLY TO
   ! THE OLD GRID POINTS.
   !        NOTE, HOWEVER,THAT ONLY IF A COORDINATE UPDATE CAUSED BY
   ! A SHIFT IN X OR Y ALONE OCCURS WILL THE NEW GRID POINTS
   ! CORRESPOND EXACTLY WITH THE OLD GRID POINTS.
   !
   DX=PXF(2)-PXF(1)
   DX2=DX/2.
   DA=OMCORT-AOM
   ABDA=ABS(DA)+DX2
   SUM=0.
   NSIGNX=0
   NSIGNY=0
   !
   !
   IF(XBAR.LT.0.) NSIGNX=-1
   IF(XBAR.GT.0.) NSIGNX=+1
   IF(YBAR.LT.0.) NSIGNY=-1
   IF(YBAR.GT.0.) NSIGNY=+1
   !
   !        DETERMINE BEAM SIZE
   !
   DO
      ABDA=ABDA-DX
      IF (ABDA.LE.0.) EXIT
      SUM=SUM+DX
   END DO
   OMCORTC=AOM+SUM*DA/ABS(DA)
   !
   !        DETERMINE X COORDINATE
   !
   ABXBAR=ABS(XBAR)+DX2
   SUM=0.
   NXBARC=0
   DO
      ABXBAR=ABXBAR-DX
      IF (ABXBAR.LE.0.) EXIT
      SUM=SUM+DX
      NXBARC=NXBARC+NSIGNX
   END DO
   XBARC=SUM*NSIGNX
   !
   !        DETERMINE Y COORDINATE SHIFT
   !
   ABYBAR=ABS(YBAR)+DX2
   SUM=0.
   NYBARC=0
   DO
      ABYBAR=ABYBAR-DX
      IF (ABYBAR.LE.0.) EXIT
      SUM=SUM+DX
      NYBARC=NYBARC+NSIGNY
   END DO
   YBARC=SUM*NSIGNY
   RETURN
END

SUBROUTINE CHEC(NL,C1,C2,C3)
   USE M_ECSBLK, ONLY: UUS
   IMPLICIT NONE
   INTEGER :: NL, NLH, NLM, I
   REAL :: C1, C2, C3, TWOPI, PMAX, PMAXOLD, DRHO, PHASE
   SAVE
   ! CHECK ON PHASE PERTURBATION SIZE ACCUMULATED BETWEEN TWO
   ! Z-PLANE STEPS
   TWOPI=4.*ASIN(1.)
   NLH=NL/2 +1
   NLM=NL-1
   PMAX=0.
   PMAXOLD=0.
   DO I=2,NLM
      PMAX=ABS(UUS(I,NLH))
      IF (PMAX.LT.PMAXOLD) CYCLE
      PMAXOLD=PMAX
   END DO
   DRHO=C1*PMAXOLD/C2/C3
   PHASE=PMAXOLD/TWOPI
   IF(DRHO.GT..1) WRITE(6,20)DRHO
   IF(PHASE.GT..2)WRITE(6,30)PHASE
20 FORMAT (/5X,'DELTA RHO/RHO IS GETTING TO LARGE = ',E12.5/)
30 FORMAT (/5X,'ACCUMULATED PHASE GETTING TO LARGE = ',E12.5, &
        '   SHOULD BE RERUN WITH MORE Z-STEPS'/)
END

SUBROUTINE CONTAVG(DIFLOS,ABSLOS,CORTURB,CITOT,AR,AVGIRAD,RELENEG,RENCTR,DA,NLM,XILRGP)
   USE M_ECSBLK, ONLY: UUS
   IMPLICIT NONE
   INTEGER :: NLM, NTWO, I, J
   REAL :: DIFLOS, ABSLOS, CORTURB, CITOT, AR, AVGIRAD, RELENEG, RENCTR, DA, XILRGP, SUMI, &
        SUMA, UUSIJ, UUSIJN
   SAVE
   !
   ! CALCULATES THE AREA AND AVERAGES BASED ONTHE 14 PERCENT
   ! IRRADIANCE CONTOUR AREA(ACTUALLY RELENEG CONTOUR).
   !
   SUMI=0.
   SUMA=0.
   NTWO=0
   DO I=2,NLM
      DO J=2,NLM
         UUSIJ=UUS(I,J)
         UUSIJN=UUSIJ/XILRGP
         IF (UUSIJN.LT.RELENEG) CYCLE
         ! IF((I.OR.J).EQ.2.OR.(I.OR.J).EQ.NLM) NTWO=1
         IF(((I.eq. 2) .OR. (J.EQ.2)) .OR. ((I.eq. NLM) .OR. (J.EQ.NLM))) NTWO=1
         SUMI=SUMI+UUSIJ
         SUMA=SUMA+1.
      END DO
   END DO
   AVGIRAD=SUMI/SUMA
   AR=SUMA*DA
   RENCTR=SUMI*DA/CITOT
   RENCTR=RENCTR*100.
   AVGIRAD=AVGIRAD*DIFLOS*ABSLOS*CORTURB**2
   IF(NTWO.GT.0) WRITE(6,2000)
   RETURN
2000 FORMAT (/5X,'CONPUTATIONB INVALID - EDGE MESH LIMIT'/)
END

SUBROUTINE CWTHM(THLOS,Z,PX,NN,S1,D2,C1,C2,EX,SEF,SIG,NL,NLM,NLH,NLP,NRSS)
   USE M_WAVEPR, ONLY: CKNEW, THWND
   USE M_ECSBLK, ONLY: UUS, A
   IMPLICIT NONE
   INTEGER :: NL, NLM, NLH, NLP, NRSS, I, J, NN(2)
   COMPLEX :: S1(NL)
   REAL :: THLOS, Z, C1, C2, EX, SEF, SIG, PI, SUMD, SUMD1, DP, DDI, DDII, SUM, PX(NL), D2(NL)
   SAVE
   ! THERMODYNAMICS FOR THE PROPAGATION OF STEADY STATE CONTINUOUS WAVE
   ! (CW) OPERATION
   PI=3.1415926
   DO I=1,NLM
      DO J=1,NLM
         UUS(I,J)=A(I,J)*CONJG(A(I,J))
      END DO
   END DO
   CALL ROW(NL,NLP)
   IF(THWND.NE.0.)CALL ROTATE(PX,NLM,NL,THWND)
   IF(NRSS.EQ.3.OR.NRSS.EQ.4) CALL DENSPD(PX,Z,S1,D2,NN,NLP,NL,NLM, NLH,THLOS,PI,NRSS)
   IF (SEF.NE.0.) THEN
      DO J=2,NLM
         SUMD=0.
         SUMD1=0.
         DP=0.
         DO I=2,NLM
            DDI=UUS(I,J)
            DDII=DDI*EX
            SUMD=SUMD+DDI+DP
            SUMD1=SUMD1*EX-SIG*(DDII+DP)
            DP=DDI
            SUM=(SUMD1+SUMD)
            UUS(I,J)=SUM*C1*C2/(1.-SUM*CKNEW)
         END DO
      END DO
      GO TO 5
   END IF
   DO J=2,NLM
      SUMD=0.
      DP=0.
      DO I=2,NLM
         DDI=UUS(I,J)
         SUMD=SUMD+DP+DDI
         DP=DDI
         UUS(I,J)=SUMD*C1*C2/(1.-SUMD*CKNEW)
      END DO
   END DO
5  CONTINUE
   IF(THWND.NE.0.)CALL ROTATE(PX,NLM,NL,-THWND)
   RETURN
END

SUBROUTINE DENSPD(PX,Z,S1,D2,NN,NLP,NL,NLM,NLH,THLOS,PI,NRSS)
   USE M_ECSBLK, ONLY: AO, AFLAT
   IMPLICIT NONE
   INTEGER :: NN, NLP, NL, NLM, NLH, NRSS, I
   REAL :: PX, Z, S1, D2, THLOS, PI
   SAVE
   ! CONTROLLING ROUTINE THAT SERVES TO SPREAD THE BEAM AT EACH
   ! Z-PLANE DUE TO JITTER,TURBULENCE, AND BEAM QUALITY FOR THE THERMO-
   ! DYNAMIC BLOOMING CALCULATION
   DO I = 1,8192
      AO(I) = AFLAT(I)
   END DO
   CALL MTFSPDZ(S1,PX,THLOS,NN,NL,NLM,NLH,NLP,Z,PI,D2,NRSS)
   DO I = 1,8192
      AFLAT(I) = AO(I)
   END DO
   RETURN
END

SUBROUTINE DETWAVE(NLM,FX,DSIGFX,PNOBQ)
   USE M_INTRFCE, ONLY: TMSDFLT
   USE M_BQ, ONLY: VARBQ, WAVESBQ
   IMPLICIT NONE
   INTEGER :: NLM
   REAL :: FX, DSIGFX, PNOBQ, REL0, DVBQ, TEST, SIGN0, REL, DREL, SIGN1, TWOPI
   SAVE
   !
   !        IF THE RMS WAVES OF DISTORTIN ARE NOT SPECIFIED, THEN THIS
   ! ROUTINE WILL DETERMINE THE APPROPRIATE WAVESBQ THAT PRODUCES
   ! THE SPECIFIED TMSDFLT.
   !
   !
   REL0=1./TMSDFLT**2
   VARBQ=-ALOG(REL0)
   DVBQ=VARBQ/10.
   TEST=.005
   SIGN0=1.
   !
   DO
      CALL BQIREL(NLM,FX,DSIGFX,REL,PNOBQ)
      DREL=REL-REL0
      IF (ABS(DREL)/REL0.LT.TEST) EXIT
      SIGN1=ABS(DREL)/DREL
      IF(SIGN1.NE.SIGN0) DVBQ=DVBQ/2.
      VARBQ=VARBQ+DVBQ*SIGN1
      SIGN0=SIGN1
   END DO
   !
   TWOPI=6.2831852
   WAVESBQ=SQRT(VARBQ)/TWOPI
   RETURN
END

SUBROUTINE ECONTP(AREA,DA,XILRG,NL,XP1,YP1,NPNT)
   USE M_ECSBLK, ONLY: UUS
   IMPLICIT NONE
   INTEGER :: NL, NPNT, NLM, L, I, J, K
   REAL :: AREA, DA, XILRG, DR, DI, RENCLO, ARAO, EPERCT, RELI, SUMI, SUMA, UN, ARA, RENCL, &
        DENG, DARA, ACONT, XP1(*), YP1(*)
   SAVE
   !
   ! COMPUTE THE AREA OF THE BEAM(XP1) REQUIRED TO ENCOMPASS
   ! EPERCT (YP1) OF THE POWER
   !
   NLM=NL-1
   DR=.025
   DI=.9/NPNT
   RENCLO=0.
   ARAO=0.
   !
   ! BEGIN WITH THE DI= OF THE POWER
   !
   DO L=1,NPNT
      EPERCT=L*DI
      RELI=1.0
      DO I=1,40
         SUMI=0.
         SUMA=0.
         RELI=RELI-DR
         DO J=1,NLM
            DO K=1,NLM
               UN=UUS(J,K)/XILRG
               IF (UN.LT.RELI) CYCLE
               SUMI=SUMI+UUS(J,K)
               SUMA=SUMA+1.
            END DO
         END DO
         ARA=SUMA*DA
         RENCL=SUMI*DA/AREA
         IF (RENCL.GT.EPERCT) EXIT
         RENCLO=RENCL
         ARAO=ARA
      END DO
      !
      !       INTERPOLATE
      !
      DENG=RENCL-RENCLO
      DARA=ARA-ARAO
      ACONT=ARA
      IF(DENG.NE.0)ACONT=(EPERCT-RENCLO)*DARA/DENG+ARAO
      XP1(L)=ACONT*1.E4
      YP1(L)=EPERCT
   END DO
   RETURN
END

SUBROUTINE ECONT(AREA,DA,XILRG,NL,EPERCT,ACONT,NT)
   USE M_ECSBLK, ONLY: UUS
   IMPLICIT NONE
   INTEGER :: NL, NT, NLM, I, J, K
   REAL :: AREA, DA, XILRG, EPERCT, ACONT, RENCLO, ARAO, RELI, DR, SUMI, SUMA, U, UN, ARA, &
        RENCL, DENG, DARA
   SAVE
   !
   ! ***  COMPUTE THE AREA OF THE BEAM (ACONT) REQUIRED TO ENCOMPASS
   !            EPERCT OF THE POWER
   !
   NLM=NL-1
   RENCLO=0.
   ARAO=0.
   NT=0
   ACONT=0.
   RELI=.525
   DR=.025
   !
   ! **   BEGIN SEARCH WITH THE 50 % INTENSITY CONTOUR
   !
   DO I=1,21
      RELI=RELI-DR
      SUMI=0.
      SUMA=0.
      DO J=1,NLM
         DO K=1,NLM
            U=UUS(J,K)
            UN=U/XILRG
            IF (UN.LT.RELI) CYCLE
            ! IF((K.OR.J).EQ.2.OR.(K.OR.J).EQ.NLM)NT=1
            IF(((K.eq.2).or.(j.eq.2)) .or. ((K.eq.NLM).or.(j.eq.NLM)) )NT=1
            SUMI=SUMI+U
            SUMA=SUMA+1.
         END DO
      END DO
      ARA=SUMA*DA
      RENCL=SUMI*DA/AREA
      IF(RENCL.GT.EPERCT)GO TO 3000
      RENCLO=RENCL
      ARAO=ARA
   END DO
   !
   ! ****  STOP...MORE THAN 1.-EPERCT OF THE POWER LOST IN THE TOTAL GRID
   !
   STOP 'ERR IN ENERGY CONTOUR'
   !
   ! ***  INTERPOLATE FOR THE EXACT AREA
   !
3000 DENG=RENCL-RENCLO
   DARA=ARA-ARAO
   ACONT=ARAO
   IF(DENG.NE.0)ACONT=(EPERCT-RENCLO)*DARA/DENG+ARAO
   RETURN
END

SUBROUTINE EXPAND(NL,HH,CCC)
   USE M_ECSBLK, ONLY: UUS
   IMPLICIT NONE
   INTEGER :: NL, I, J
   REAL :: CCC, HHEMP, HH(NL)
   SAVE
   ! PART OF PROPAGATION ALGORITHM
   DO I=1,NL
      DO J=1,NL
         HHEMP=1.+HH(I)+HH(J)
         UUS(I,J)=HHEMP*CCC+UUS(I,J)
      END DO
   END DO
   RETURN
END

FUNCTION FCN3 (Z)
   USE M_WAVEPR, ONLY: TURBCST
   IMPLICIT NONE
   REAL :: Z, FCN3, FCN2
   SAVE
   ! TURBULENCE STRUCTURE CONSTANT AS A FUNCTION OF ALTITUDE---ANY
   ! MODEL IS USABLE. Z IS IN METERS
   IF (Z.GT.3.279) THEN
      Z=Z/3./1.093
      FCN2=TURBCST*Z**(-1.075)
      GO TO 2
   END IF
   FCN2=TURBCST
2  CONTINUE
   RETURN
END

SUBROUTINE FHASE(NLM)
   USE M_ECSBLK, ONLY: UUS, A
   IMPLICIT NONE
   INTEGER :: NLM, I, J
   COMPLEX :: CI
   SAVE
   ! MULTIPLY PHASE BY THERMAL BLOOMING PHASE PERTURBATION
   CI=CMPLX(0.,1.)
   DO I=1,NLM
      DO J=1,NLM
         A(I,J)=A(I,J)*CEXP(-CI*UUS(I,J))
      END DO
   END DO
   RETURN
END

SUBROUTINE FIT(NN,NLM,DUMB,ISIGN,AREA)
   USE M_WAVEPR, ONLY: NUMBER
   USE M_ECSBLK, ONLY: A
   IMPLICIT NONE
   INTEGER :: NLM, ISIGN, NLH, I, J, IP, JP, NODD, NN(2)
   COMPLEX :: A1, A2, A3, A4, DUMB(NLM)
   REAL :: AREA
   SAVE
   ! CONTROLLING ROUTINE FOR TAKING THE FFT
   NLH=NLM/2
   CALL FOURT(A,NN,2,ISIGN,NUMBER,DUMB)
   DO I=1,NLH
      DO J=1,NLH
         IP=I+NLH
         JP=J+NLH
         A1=A(I,J)*AREA*NODD(I+J)
         A2=A(IP,JP)*AREA*NODD(IP+JP)
         A3=A(I,JP)*AREA*NODD(I+JP)
         A4=A(IP,J)*AREA*NODD(IP+J)
         A(IP,JP)=A1
         A(I,J)=A2
         A(IP,J)=A3
         A(I,JP)=A4
      END DO
   END DO
   RETURN
END

SUBROUTINE FOURT(DATA,NN,NDIM,ISIGN,IFORM,WORK)
   IMPLICIT NONE
   INTEGER :: NDIM, ISIGN, IFORM, NTOT, IDIM, NP1, N, NP2, M, NTWO, IF, IDIV, IQUOT, IREM, &
        INON2, NON2P, ICASE, IFMIN, I1RNG, NPREV, NP0, I, J, NP2HF, I2, I1MAX, I1, I3, J3, &
        NWORK, IFP2, IFP1, I2MAX, NP1TW, IPAR, K1, K2, MMAX, LMAX, L, KMIN, KDIF, KSTEP, K3, &
        K4, J1, J2MAX, J2, J3MAX, JMIN, NHALF, IMIN, IMAX, JMAX, NN(*), IFACT(32)
   REAL :: TWOPI, RTHLF, TEMPR, TEMPI, THETA, WR, WI, W2R, W2I, W3R, W3I, U1R, U1I, U2R, U2I, &
        U3R, U3I, U4R, U4I, T2R, T2I, T3R, T3I, T4R, T4I, WSTPR, WSTPI, THETM, WMINR, WMINI, &
        TWOWR, SR, SI, OLDSR, OLDSI, STMPR, STMPI, WTEMP, SUMR, SUMI, DIFR, DIFI, DATA(*), &
        WORK(*)
   SAVE
   ! CONTROL DATA 6600 VERSION
   !
   ! ABSTRACT
   !
   !        FOURT PERFORMS AN N-DIMENSIONAL FAST FOURIER TRANSFORM ON AN
   !        N-DIMENSIONAL ARRAY OF COMPLEX DATA.  THE TRANSFORM PERFORMED
   !        MAY BE EXPRESSED AS FOLLOWS --
   !
   !        TRANSFORM(J1,J2,...)=SUM(DATA(I1,I2,...)*W1**((I1-1)*(J1-1))
   !                                                *W2**((I2-1)*(J2-1))
   !                                                *...)
   !        WHERE I1 AND J1 RUN FROM 1 TO NN(1), AND
   !              I2 AND J2 RUN FROM 1 TO NN(2), ETC.
   !        AND
   !              W1 = EXP(ISIGN*2*PI*SQRT(-1)/NN(1)) , ETC.
   !
   !        FOR ONE DIMENSION, THE TRANSFORM IS PRECISELY
   !
   !        TRANSFORM(J1) = SUM(DATA(I1)*W1**((I1-1)*(J1-1)))
   !
   ! FOURT IS FASTEST WHEN THE NUMBER OF DATA VALUES IN EACH
   !        DIMENSION IS A HIGHLY COMPOSITE (FACTORABLE) NUMBER.
   !
   ! DESCRIPTION OF PARAMETERS
   !        DATA -- COMPLEX ARRAY IN WHICH THE DATA TO BE TRANSFORMED
   !                IS PLACED.  UPON RETURN TO CALLING PROGRAM DATA
   !                CONTAINS THE TRANSFORM VALUES.
   !        NN    - INTEGER ARRAY GIVING THE (POSITIVE) NUMBER OF POINTS,
   !                OR VALUES, IN EACH DIMENSION, RESPECTIVELY.
   !        NDIM  - NUMBER OF DIMENSIONS (INTEGER)  NDIM.GE.1
   !        ISIGN - INTEGER GIVING DIRECTION OF TRANSFORM TO BE DONE.
   !                = -1 IMPLIES FORWARD
   !                = +1 IMPLIES BACKWARD
   !        IFORM - INTEGER PARAMETER DESCRIBING THE FORM OF THE DATA.
   !                = 1 IMPLIES THE DATA IS COMPLEX (NON-TRIVIALLY).
   !                = 0 IMPLIES THE DATA IS ACTUALLY REAL.  I.E., THE
   !                    IMAGINARY PART OF EACH COMPLEX ELEMENT OF DATA
   !                    IS ZERO.  FOURT IS SIGNIFICANTLY FASTER WHEN
   !                    IFORM=0.
   !        WORK  - COMPLEX WORK ARRAY.  WORK MUST BE DIMENSIONED AS
   !                LARGE AS THE LARGEST DIMENSION OF DATA WHICH IS NOT
   !                A POWER OF TWO.  IF ALL DIMENSIONS OF DATA ARE
   !                POWERS OF TWO THEN WORK IS A DUMMY ARGUMENT.
   !
   ! WRITTEN BY N M BRENNER, MIT LINCOLN LAB
   ! PREPARED FOR SANDIA MATH PROG LIB BY R E JONES  ORG 9422
   !
   ! DIMENSION MES(8)
   ! DATA (MES=0,62H A DIMENSION OR THE NUMBER OF DIMENSIONS WAS ZERO O
   ! 1R NEGATIVE.)
   !
   TWOPI = 6.283185307179586
   RTHLF = 0.7071067811865475
   IF (NDIM-1 >= 0) THEN
      NTOT=2
      DO IDIM=1,NDIM
         ! IF(NN(IDIM))930,930,2
         NTOT=NTOT*NN(IDIM)
      END DO
      NP1=2
      DO IDIM=1,NDIM
         N=NN(IDIM)
         NP2=NP1*N
         IF (N-1 < 0) GO TO 930
         IF (N-1 /= 0) THEN
            M=N
            NTWO=NP1
            IF=1
            IDIV=2
            DO
               IQUOT=M/IDIV
               IREM=M-IDIV*IQUOT
               IF (IQUOT-IDIV < 0) GO TO 50
               IF (IREM /= 0) EXIT
               NTWO=NTWO+NTWO
               IFACT(IF)=IDIV
               IF=IF+1
               M=IQUOT
            END DO
            IDIV=3
            INON2=IF
            DO
               IQUOT=M/IDIV
               IREM=M-IDIV*IQUOT
               IF (IQUOT-IDIV < 0) GO TO 60
               IF (IREM == 0) THEN
                  IFACT(IF)=IDIV
                  IF=IF+1
                  M=IQUOT
                  CYCLE
               END IF
               IDIV=IDIV+2
            END DO
50          INON2=IF
            IF (IREM == 0) THEN
               NTWO=NTWO+NTWO
               GOTO 70
            END IF
60          IFACT(IF)=M
70          NON2P=NP2/NTWO
            ICASE=1
            IFMIN=1
            I1RNG=NP1
            IF (IDIM-4 < 0) THEN
               IF (IFORM > 0) GO TO 100
               ICASE=2
               I1RNG=NP0*(1+NPREV/2)
               IF (IDIM-1 > 0) GO TO 100
               ICASE=3
               I1RNG=NP1
               IF (NTWO-NP1 <= 0) GO TO 100
               ICASE=4
               IFMIN=2
               NTWO=NTWO/2
               N=N/2
               NP2=NP2/2
               NTOT=NTOT/2
               I=1
               DO J=1,NTOT
                  DATA(J)=DATA(I)
                  I=I+2
               END DO
            END IF
100         IF (NON2P-1 <= 0) THEN
               NP2HF=NP2/2
               J=1
               DO I2=1,NP2,NP1
                  IF (J-I2 < 0) THEN
                     I1MAX=I2+NP1-2
                     DO I1=I2,I1MAX,2
                        DO I3=I1,NTOT,NP2
                           J3=J+I3-I2
                           TEMPR=DATA(I3)
                           TEMPI=DATA(I3+1)
                           DATA(I3)=DATA(J3)
                           DATA(I3+1)=DATA(J3+1)
                           DATA(J3)=TEMPR
                           DATA(J3+1)=TEMPI
                        END DO
                     END DO
                  END IF
                  M=NP2HF
                  DO
                     IF (J-M <= 0) EXIT
                     J=J-M
                     M=M/2
                     IF (M-NP1 < 0) EXIT
                  END DO
                  J=J+M
               END DO
               GOTO 300
            END IF
            NWORK=2*N
            DO I1=1,NP1,2
               DO I3=I1,NTOT,NP2
                  J=I3
                  loop1: DO I=1,NWORK,2
                     IF (ICASE-3 /= 0) THEN
                        WORK(I)=DATA(J)
                        WORK(I+1)=DATA(J+1)
                        GOTO 240
                     END IF
                     WORK(I)=DATA(J)
                     WORK(I+1)=0.0
240                  IFP2=NP2
                     IF=IFMIN
                     DO
                        IFP1=IFP2/IFACT(IF)
                        J=J+IFP1
                        IF (J-I3-IFP2 < 0) CYCLE loop1
                        J=J-IFP2
                        IFP2=IFP1
                        IF=IF+1
                        IF (IFP2-NP1 <= 0) CYCLE loop1
                     END DO
                  END DO loop1
                  I2MAX=I3+NP2-NP1
                  I=1
                  DO I2=I3,I2MAX,NP1
                     DATA(I2)=WORK(I)
                     DATA(I2+1)=WORK(I+1)
                     I=I+2
                  END DO
               END DO
            END DO
300         IF (NTWO-NP1 > 0) THEN
               NP1TW=NP1+NP1
               IPAR=NTWO/NP1
               DO
                  IF (IPAR-2 < 0) GO TO 350
                  IF (IPAR-2 == 0) EXIT
                  IPAR=IPAR/4
               END DO
               DO I1=1,I1RNG,2
                  DO K1=I1,NTOT,NP1TW
                     K2=K1+NP1
                     TEMPR=DATA(K2)
                     TEMPI=DATA(K2+1)
                     DATA(K2)=DATA(K1)-TEMPR
                     DATA(K2+1)=DATA(K1+1)-TEMPI
                     DATA(K1)=DATA(K1)+TEMPR
                     DATA(K1+1)=DATA(K1+1)+TEMPI
                  END DO
               END DO
350            MMAX=NP1
               DO
                  IF (MMAX-NTWO/2 >= 0) EXIT
                  LMAX=MAX0(NP1TW,MMAX/2)
                  DO L=NP1,LMAX,NP1TW
                     M=L
                     IF (MMAX-NP1 <= 0) GO TO 420
                     THETA=-TWOPI*FLOAT(L)/FLOAT(4*MMAX)
                     IF (ISIGN >= 0) THEN
                        THETA=-THETA
                     END IF
                     ! 400 WR=COS(THETA)
                     ! WI=SIN(THETA)
                     WR=COS(THETA)
                     WI=SIN(THETA)
410                  W2R=WR*WR-WI*WI
                     W2I=2.0*WR*WI
                     W3R=W2R*WR-W2I*WI
                     W3I=W2R*WI+W2I*WR
420                  loop2: DO I1=1,I1RNG,2
                        KMIN=I1+IPAR*M
                        IF (MMAX-NP1 <= 0) THEN
                           KMIN=I1
                        END IF
                        KDIF=IPAR*MMAX
                        DO
                           KSTEP=4*KDIF
                           IF (KSTEP-NTWO > 0) CYCLE loop2
                           DO K1=KMIN,NTOT,KSTEP
                              K2=K1+KDIF
                              K3=K2+KDIF
                              K4=K3+KDIF
                              IF (MMAX-NP1 <= 0) THEN
                                 U1R=DATA(K1)+DATA(K2)
                                 U1I=DATA(K1+1)+DATA(K2+1)
                                 U2R=DATA(K3)+DATA(K4)
                                 U2I=DATA(K3+1)+DATA(K4+1)
                                 U3R=DATA(K1)-DATA(K2)
                                 U3I=DATA(K1+1)-DATA(K2+1)
                                 IF (ISIGN < 0) THEN
                                    U4R=DATA(K3+1)-DATA(K4+1)
                                    U4I=DATA(K4)-DATA(K3)
                                    GOTO 510
                                 END IF
                                 U4R=DATA(K4+1)-DATA(K3+1)
                                 U4I=DATA(K3)-DATA(K4)
                                 GOTO 510
                              END IF
                              T2R=W2R*DATA(K2)-W2I*DATA(K2+1)
                              T2I=W2R*DATA(K2+1)+W2I*DATA(K2)
                              T3R=WR*DATA(K3)-WI*DATA(K3+1)
                              T3I=WR*DATA(K3+1)+WI*DATA(K3)
                              T4R=W3R*DATA(K4)-W3I*DATA(K4+1)
                              T4I=W3R*DATA(K4+1)+W3I*DATA(K4)
                              U3R = DATA (K1)-T2R
                              U1I = DATA(K1+1)+T2I
                              U2R = T3R+T4R
                              U3I = DATA(K1+1)-T2I
                              U1R = DATA(K1)+T2R
                              U2I = T3I+T4I
                              IF (ISIGN < 0) THEN
                                 U4R=T3I-T4I
                                 U4I=T4R-T3R
                                 GOTO 510
                              END IF
                              U4R=T4I-T3I
                              U4I=T3R-T4R
510                           DATA(K1)=U1R+U2R
                              DATA(K1+1)=U1I+U2I
                              DATA(K2)=U3R+U4R
                              DATA(K2+1)=U3I+U4I
                              DATA(K3)=U1R-U2R
                              DATA(K3+1)=U1I-U2I
                              DATA(K4)=U3R-U4R
                              DATA(K4+1)=U3I-U4I
                           END DO
                           KDIF=KSTEP
                           KMIN=4*(KMIN-I1)+I1
                        END DO
                     END DO loop2
                     M=M+LMAX
                     IF (M-MMAX > 0) CYCLE
                     IF (ISIGN < 0) THEN
                        TEMPR=WR
                        WR=(WR+WI)*RTHLF
                        WI=(WI-TEMPR)*RTHLF
                        GOTO 410
                     END IF
                     TEMPR=WR
                     WR=(WR-WI)*RTHLF
                     WI=(TEMPR+WI)*RTHLF
                     GOTO 410
                  END DO
                  IPAR=3-IPAR
                  MMAX=MMAX+MMAX
               END DO
            END IF
            IF (NON2P-1 > 0) THEN
               IFP1=NTWO
               IF=INON2
               DO
                  IFP2=IFACT(IF)*IFP1
                  THETA=-TWOPI/FLOAT(IFACT(IF))
                  IF (ISIGN >= 0) THEN
                     THETA=-THETA
                  END IF
                  ! 612 WSTPR=COS(THETA)
                  ! WSTPI=SIN(THETA)
                  WSTPR=COS(THETA)
                  WSTPI=SIN(THETA)
                  DO J1=1,IFP1,NP1
                     THETM=-TWOPI*FLOAT(J1-1)/FLOAT(IFP2)
                     IF (ISIGN >= 0) THEN
                        THETM=-THETM
                     END IF
                     ! 614 WMINR=COS(THETM)
                     ! WMINI=SIN(THETM)
                     WMINR=COS(THETM)
                     WMINI=SIN(THETM)
                     I1MAX=J1+I1RNG-2
                     DO I1=J1,I1MAX,2
                        DO I3=I1,NTOT,NP2
                           I=1
                           WR=WMINR
                           WI=WMINI
                           J2MAX=I3+IFP2-IFP1
                           DO J2=I3,J2MAX,IFP1
                              TWOWR=WR+WR
                              J3MAX=J2+NP2-IFP2
                              DO J3=J2,J3MAX,IFP2
                                 JMIN=J3-J2+I3
                                 J=JMIN+IFP2-IFP1
                                 SR=DATA(J)
                                 SI=DATA(J+1)
                                 OLDSR=0.0
                                 OLDSI=0.0
                                 J=J-IFP1
                                 DO
                                    STMPR=SR
                                    STMPI=SI
                                    SR=TWOWR*SR-OLDSR+DATA(J)
                                    SI=TWOWR*SI-OLDSI+DATA(J+1)
                                    OLDSR=STMPR
                                    OLDSI=STMPI
                                    J=J-IFP1
                                    IF (J-JMIN <= 0) EXIT
                                 END DO
                                 WORK(I)=WR*SR-WI*SI-OLDSR+DATA(J)
                                 WORK(I+1)=WI*SR+WR*SI-OLDSI+DATA(J+1)
                                 I=I+2
                              END DO
                              WTEMP=WR*WSTPI
                              WR=WR*WSTPR-WI*WSTPI
                              WI=WI*WSTPR+WTEMP
                           END DO
                           I=1
                           DO J2=I3,J2MAX,IFP1
                              J3MAX=J2+NP2-IFP2
                              DO J3=J2,J3MAX,IFP2
                                 DATA(J3)=WORK(I)
                                 DATA(J3+1)=WORK(I+1)
                                 I=I+2
                              END DO
                           END DO
                        END DO
                     END DO
                  END DO
                  IF=IF+1
                  IFP1=IFP2
                  IF (IFP1-NP2 >= 0) EXIT
               END DO
            END IF
            SELECT CASE (ICASE)
               CASE (1)
                  GO TO 900
               CASE (2)
                  GO TO 800
               CASE (3)
                  GO TO 900
               CASE (4)
                  GO TO 701
            END SELECT
701         NHALF=N
            N=N+N
            THETA=-TWOPI/FLOAT(N)
            IF (ISIGN >= 0) THEN
               THETA=-THETA
            END IF
            ! 703 WSTPR=COS(THETA)
            ! WSTPI=SIN(THETA)
            WSTPR=COS(THETA)
            WSTPI=SIN(THETA)
            WR=WSTPR
            WI=WSTPI
            IMIN=3
            JMIN=2*NHALF-1
            GOTO 725
710         J=JMIN
            DO I=IMIN,NTOT,NP2
               SUMR=(DATA(I)+DATA(J))/2.0
               SUMI=(DATA(I+1)+DATA(J+1))/2.0
               DIFR=(DATA(I)-DATA(J))/2.0
               DIFI=(DATA(I+1)-DATA(J+1))/2.0
               TEMPR=WR*SUMI+WI*DIFR
               TEMPI=WI*SUMI-WR*DIFR
               DATA(I)=SUMR+TEMPR
               DATA(I+1)=DIFI+TEMPI
               DATA(J)=SUMR-TEMPR
               DATA(J+1)=-DIFI+TEMPI
               J=J+NP2
            END DO
            IMIN=IMIN+2
            JMIN=JMIN-2
            WTEMP=WR*WSTPI
            WR=WR*WSTPR-WI*WSTPI
            WI=WI*WSTPR+WTEMP
725         IF (IMIN-JMIN < 0) GO TO 710
            IF (IMIN-JMIN == 0) THEN
               IF (ISIGN < 0) THEN
                  DO I=IMIN,NTOT,NP2
                     DATA(I+1)=-DATA(I+1)
                  END DO
               END IF
            END IF
            NP2=NP2+NP2
            NTOT=NTOT+NTOT
            J=NTOT+1
            IMAX=NTOT/2+1
            DO
               IMIN=IMAX-2*NHALF
               I=IMIN
               GOTO 755
750            DATA(J)=DATA(I)
               DATA(J+1)=-DATA(I+1)
755            I=I+2
               J=J-2
               IF (I-IMAX < 0) GO TO 750
               DATA(J)=DATA(IMIN)-DATA(IMIN+1)
               DATA(J+1)=0.0
               IF (I-J >= 0) EXIT
               GO TO 770
765            DATA(J)=DATA(I)
               DATA(J+1)=DATA(I+1)
770            I=I-2
               J=J-2
               IF (I-IMIN > 0) GO TO 765
               DATA(J)=DATA(IMIN)+DATA(IMIN+1)
               DATA(J+1)=0.0
               IMAX=IMIN
            END DO
            DATA(1)=DATA(1)+DATA(2)
            DATA(2)=0.0
            GOTO 900
800         IF (I1RNG-NP1 >= 0) GO TO 900
            DO I3=1,NTOT,NP2
               I2MAX=I3+NP2-NP1
               DO I2=I3,I2MAX,NP1
                  IMIN=I2+I1RNG
                  IMAX=I2+NP1-2
                  JMAX=2*I3+NP1-IMIN
                  IF (I2-I3 > 0) THEN
                     JMAX=JMAX+NP2
                  END IF
                  IF (IDIM-2 > 0) THEN
                     J=JMAX+NP0
                     DO I=IMIN,IMAX,2
                        DATA(I)=DATA(J)
                        DATA(I+1)=-DATA(J+1)
                        J=J-2
                     END DO
                  END IF
                  J=JMAX
                  DO I=IMIN,IMAX,NP0
                     DATA(I)=DATA(J)
                     DATA(I+1)=-DATA(J+1)
                     J=J-NP0
                  END DO
               END DO
            END DO
         END IF
900      NP0=NP1
         NP1=NP2
         NPREV=N
      END DO
      RETURN
   END IF
930 CONTINUE
   STOP 50
END

FUNCTION FVV (Z)
   USE M_WAVEPR, ONLY: GARE0, THWND
   USE M_INTRFCE, ONLY: IBOD, BV, WO
   IMPLICIT NONE
   REAL :: Z, FVV, F1, F2
   SAVE
   ! WIND SPEED OBTAINED FROM PLATFORM MOTION OR NATURAL WIND PLUS
   ! THE SLEW CREATED WIND. NOTE THE WIND VECTORS CAN BE DIFFERENT ALON
   ! BEAM IF THE SLEW PLANE AND WIND AXIS ARE NOT COLINEAR
   ! ===      NOTE --  UNITS ARE METERS/SEC
   F1=BV(IBOD)*COS(WO(1))*SIN(WO(2))-GARE0(2)*Z
   F2=BV(IBOD)*SIN(WO(1))-GARE0(1)*Z
   THWND=ATAN2(F1,F2)
   IF (ABS(THWND).LT..001) THWND=0.
   FVV=SQRT(F1**2+F2**2)
   RETURN
END

SUBROUTINE GAUSCOR(FAC,X,RC)
   IMPLICIT NONE
   REAL :: FAC, X, RC
   SAVE
   !
   !       COMPUTES THE GAUSSIAN CORRELATION FUNCTION ASSUMED FOR THE
   ! PHASE ABERRATIONS.
   !
   !
   RC=EXP(-FAC*X**2)
   RETURN
END

SUBROUTINE JITTER(NLM,D2,NL,ZEND,THLOS)
   USE M_ECSBLK, ONLY: A
   IMPLICIT NONE
   INTEGER :: NLM, NL, I, J
   REAL :: ZEND, THLOS, PI, FAC, D2I, D2J, D2(NL)
   SAVE
   ! COMPUTES JITTER MTF FUNCTION
   PI=2.*ASIN(1.)
   FAC=(PI*ZEND*THLOS)**2
   DO I=1,NLM
      D2(I)=EXP(-FAC*D2(I)**2)
   END DO
   DO I=1,NLM
      D2I=D2(I)
      DO J=1,NLM
         D2J=D2(J)
         A(I,J)=A(I,J)*D2I*D2J
      END DO
   END DO
   RETURN
END

SUBROUTINE MTFSPDZ(S1,PXF,THLOS,NN,NL,NLM,NLH,NLP,ZEND,PI,D2,NRSS)
   USE M_ECSBLK, ONLY: UUS, A
   USE M_WAVEPR, ONLY: NUMBER, BMTURB, BMTURBA
   IMPLICIT NONE
   INTEGER :: NL, NLM, NLH, NLP, NRSS, NLHM1, I, J, NN(2)
   COMPLEX :: S1(NL)
   REAL :: THLOS, ZEND, PI, DX, AREA, LFX, LFX2, DSIGFX, PXF(NL), D2(NL)
   SAVE
   ! COMPUTES THE TOTAL MTF OF ALL THE EFFECTS SIMULTANEOUSLY
   NLHM1=NLH-1
   DO I=1,NLM
      DO J=1,NLM
         A(I,J)=CMPLX(UUS(I,J),0.)
      END DO
   END DO
   DX=PXF(NLH)-PXF(NLHM1)
   AREA=DX*DX
   NUMBER=0
   CALL FIT(NN,NLM,S1,-1,AREA)
   NUMBER=1
   LFX=1./DX
   LFX2=LFX/2.
   DSIGFX=1./(PXF(NL)-PXF(1))
   DO I=1,NL
      D2(I)=-LFX2+(I-1)*DSIGFX
   END DO
   IF(NRSS.EQ.4) CALL JITTER(NLM,D2,NL,ZEND,THLOS)
   DO I=1,NL
      D2(I)=-LFX2+(I-1)*DSIGFX
   END DO
   IF(NRSS.EQ.4)CALL TSPD(NLM,D2,NL,ZEND,BMTURBA)
   IF(NRSS.EQ.3) CALL TSPD(NLM,D2,NL,ZEND,BMTURB)
   !
   !          MULTIPLY MTF BY BEAM QUALITY MTF
   !                THIS OPERATION WRITES OVER D2(I).
   !
   CALL BQMTF(NL,NLM,D2,ZEND)
   !
   AREA=DSIGFX**2
   CALL FIT(NN,NLM,S1,+1,AREA)
   DO I=1,NLM
      DO J=1,NLM
         UUS(I,J)=CABS(A(I,J))
      END DO
   END DO
   CALL ROW(NL,NLP)
   RETURN
END

SUBROUTINE MTFSPD(S1,PXF,THLOS,NN,NL,NLM,NLH,NLP,ZEND,PI,D2,NRSS)
   USE M_ECSBLK, ONLY: UUS, A
   USE M_WAVEPR, ONLY: NUMBER, BMTURB
   IMPLICIT NONE
   INTEGER :: NL, NLM, NLH, NLP, NRSS, NLHM1, I, J, NN(2)
   COMPLEX :: S1(NL)
   REAL :: THLOS, ZEND, PI, DX, AREA, LFX, LFX2, DSIGFX, PXF(NL), D2(NL)
   SAVE
   ! COMPUTES THE OVERALL MTF FUNCTION INCLUDING THE VARIOUS
   ! EFFECTS OF TURBULENCE,BEAM QUALITY, AND JITTER
   NLHM1=NLH-1
   DO I=1,NLM
      DO J=1,NLM
         A(I,J)=CMPLX(UUS(I,J),0.)
      END DO
   END DO
   DX=PXF(NLH)-PXF(NLHM1)
   AREA=DX*DX
   NUMBER=0
   CALL FIT(NN,NLM,S1,-1,AREA)
   NUMBER=1
   LFX=1./DX
   LFX2=LFX/2.
   DSIGFX=1./(PXF(NL)-PXF(1))
   DO I=1,NL
      D2(I)=-LFX2+(I-1)*DSIGFX
   END DO
   IF(NRSS.NE.0)CALL JITTER(NLM,D2,NL,ZEND,THLOS)
   IF(NRSS.EQ.0)CALL TSPD(NLM,D2,NL,ZEND,THLOS)
   DO I=1,NL
      D2(I)=-LFX2+(I-1)*DSIGFX
   END DO
   IF(NRSS.EQ.10) CALL TSPD(NLM,D2,NL,ZEND,BMTURB)
   IF(NRSS.EQ.10)CALL BQMTF(NL,NLM,D2,ZEND)
   AREA=DSIGFX**2
   CALL FIT(NN,NLM,S1,+1,AREA)
   DO I=1,NLM
      DO J=1,NLM
         UUS(I,J)=CABS(A(I,J))
      END DO
   END DO
   CALL ROW(NL,NLP)
   RETURN
END

FUNCTION NODD (I)
   IMPLICIT NONE
   INTEGER :: I, NODD, J, K, NO(2)
   SAVE
   DATA NO/1,-1/
   !
   ! RETURN -1 IF I = ODD
   ! RETURN +1 IF I = EVEN
   !
   J=I/2
   K=I-J*2+1
   NODD=NO(K)
   RETURN
END

SUBROUTINE OMEGAI(PX,RADOUT,RADIN,BETA,NLM,NL,NLP,ZEND,FL,OMEGA1,XB,YB)
   USE M_ECSBLK, ONLY: UUS, A
   IMPLICIT NONE
   INTEGER :: NLM, NL, NLP, I, J
   REAL :: RADOUT, RADIN, BETA, ZEND, FL, OMEGA1, XB, YB, RADOUT2, DEL, AREA, SIGMAX, SIGMAY, &
        BASE, PXI, PYJ, U, HIX, HIY, HEIGHT, HEIGHTX, HEIGHTY, PX(NL)
   SAVE
   ! COMPUTES THE COORDINTAT SYSTEM SIZE AT THE TRANSMITTER PLANE
   !
   ! CALCULATE THE INITIAL SIZE OF THE COORDINATE SYSTEM
   !
   RADOUT2=RADOUT*BETA
   DEL=RADOUT2*2/NLM
   DO I=1,NL
      PX(I)=-RADOUT2+(I-1)*DEL
   END DO
   CALL PROFILE(PX,NL,NLM,ZEND,FL,XB,YB)
   DO I=1,NLM
      DO J=1,NLM
         UUS(I,J)=A(I,J)*CONJG(A(I,J))
      END DO
   END DO
   AREA=0.
   SIGMAX=0.
   SIGMAY=0.
   XB=0.
   YB=0.
   BASE=(PX(2)-PX(1))**2
   DO I=1,NLM
      PXI=PX(I)
      DO J=1,NLM
         PYJ=PX(J)
         U=UUS(I,J)
         HIX=PXI*U
         HIY=PYJ*U
         HEIGHT=U
         HEIGHTX=PXI**2*U
         HEIGHTY=PYJ**2*U
         SIGMAX=SIGMAX+BASE*HEIGHTX
         SIGMAY=SIGMAY+BASE*HEIGHTY
         XB=XB+BASE*HIX
         YB=YB+BASE*HIY
         AREA=AREA+BASE*HEIGHT
      END DO
   END DO
   XB=XB/AREA
   YB=YB/AREA
   OMEGA1=1.414*SQRT((SIGMAX+SIGMAY)/AREA-((XB*XB)+(YB*YB)))
   RETURN
END

SUBROUTINE PLOTI(NL,NM,XMAX,XMIN)
   USE M_ECSBLK, ONLY: UUS
   IMPLICIT NONE
   INTEGER :: NL, NM, JNCR, IDB, IC, J, JTH, KTH, JD, I, L, IBSE, JJ, K1, II, K2, INDX, JNUM(65)
   CHARACTER(LEN=2) :: ICHR(2,10), IAA1(65), IAA2(65)
   REAL :: XMAX, XMIN, SF, X, XFAC, MPR1(11)
   SAVE
   DATA ICHR/'  ','  ','..','  ','--','  ','++','  ','II','  ','XX','  ','II','--','II','==', &
        'II','SS','II','HH'/
   DATA JNCR/10/
   ! PLOTTING ROUTINE FOR CONTOUR AREAS AND ENERGY IN THE BUCKET PLOTS
   IDB=6
   IF (IDB.NE.0) THEN
      WRITE (IDB,6) XMIN,XMAX,JNCR
      WRITE (IDB,7) (ICHR(1,IC),IC=1,10)
      WRITE (IDB,8) (ICHR(2,IC),IC=1,10)
      DO J=1,11
         MPR1(J)=((XMAX-XMIN)/10*(J-1))+XMIN
      END DO
      JTH=NL/65+1
      KTH=NL/65+1
      JD=NL/JTH
      DO I=1,JD
         JNUM(I)=JTH*I
      END DO
      WRITE (IDB,9) (MPR1(J),J=1,10)
      WRITE (IDB,9) (MPR1(J),J=2,11)
      WRITE(IDB,10)(JNUM(J),J=1,JD)
      SF=(XMAX-XMIN)/10
      DO J=1,NL,KTH
         DO L=1,NL,JTH
            IBSE=(L-1)*NL+I
            X=0
            DO JJ=1,JTH
               K1=J+(JJ-1)
               DO II=1,KTH
                  K2=L+(II-1)
                  X=X+UUS(K1,K2)
               END DO
            END DO
            X=X/(JTH*KTH)
            XFAC=X
            INDX=(XFAC-XMIN)/SF+1
            IF (INDX.LT.1) INDX=1
            IF (INDX.GT.10) INDX=10
            I=L/JTH+1
            IF(JTH.EQ.1)I=L
            IAA1(I)=ICHR(1,INDX)
            IAA2(I)=ICHR(2,INDX)
         END DO
         WRITE(IDB,11) J,(IAA1(L),L=1,I)
         WRITE(IDB,12) (IAA2(L),L=1,I)
      END DO
   END IF
   RETURN
   !
6  FORMAT (45X,'MIN =',E12.4,3X,'MAX =',E12.4,3X,'INCR = ',I3)
7  FORMAT (11X,10(A1,9X))
8  FORMAT ('+',10X,10(A1,9X))
9  FORMAT (9X,10E10.4)
10 FORMAT (3X,65I2)
11 FORMAT (1X,I2,65A2)
12 FORMAT ('+',2X,65A2)
END

SUBROUTINE PLOT2(X1,Y1,NPTS1,IOPT1,TITLE1, X2,Y2,NPTS2,IOPT2,TITLE2)
   IMPLICIT NONE
   INTEGER :: NPTS1, IOPT1, NPTS2, IOPT2, I, NCOLS, NLINES, IDB, J, JCOL, K, L1, L2
   CHARACTER(LEN=*) :: TITLE1, TITLE2
   CHARACTER(LEN=8) :: XAXIS, Y1AXIS, Y1AX, Y1ORD, Y2AXIS, Y2AX, Y2ORD, YTITLE(3,2), XTITLE(2, &
        2), ORD(11), LEGEND(5,2,2), LINE1(40), LINE2(40)
   REAL :: DX1, DX2, DY, DP, PU, PL, X, DDX1, DDX2, XS1, XS2, X1(*), Y1(*), X2(*), Y2(*)
   SAVE
   DATA YTITLE / 'RELATIVE','  ENERGY','    ', 'RELATIVE', ' ENERGY','      '/
   DATA XTITLE/'RADIUS(C','M)      ','AREA-CM2','* 100 '/
   DATA ORD / '100',' 90',' 80',' 70',' 60',' 50',' 40',' 30', ' 20',' 10','  0'/
   DATA (LEGEND(I,1,1),I=1,5)/'ENERGY I','N BUCKET','S CENTER','ED AROUN','D THE   '/
   DATA (LEGEND(I,1,2),I=1,5)/'        ','     PEA','K  IRRAD','IANCE   ','        '/
   DATA (LEGEND(I,2,1),I=1,5)/'COUNTOUR','AREA MAP','PED AROU','ND THE B','        '/
   DATA (LEGEND(I,2,2),I=1,5)/'        ','        ','        ','        ','        '/
   DATA XAXIS/'----?'/
   DATA NLINES / 20/ , NCOLS / 40/ ,IDB/6/
   !
   ! PLOT TWO CURVES SIDE BY SIDE
   ! IOPT=1  RELATIVE ENERGY CURVE
   ! IOPT=2  IRRADIANCE CONTUER CURVE
   !
   DX1=X1(NPTS1)-X1(1)
   DX2=X2(NPTS2)-X2(1)
   DY=(1./NLINES)
   DP=DY/2.
   !
   ! LOOP THROUGH THE PERCENTAGES STARTING AT 100
   !
   WRITE(6,9150)TITLE1,TITLE2
   DO I=1,NLINES
      PU=1.-(I-1)*DY+DP
      PL=PU-DY
      IF(PU.GT.1.) PU=1.
      DO J=1,NCOLS
         LINE1(J)=' '
         LINE2(J)=' '
      END DO
      !
      ! FIRST PLOT  1
      !
      IF (NPTS1.NE.0) THEN
         DO J=1,NPTS1
            IF (Y1(J).GT.PU .OR. Y1(J).LT.PL) CYCLE
            JCOL=(X1(J)-X1(1))/DX1*NCOLS+1
            IF(JCOL.GT.NCOLS) JCOL=NCOLS
            LINE1(JCOL)='X'
         END DO
      END IF
      !
      ! NEXT, DO PLOT 2
      !
      IF (NPTS2.NE.0) THEN
         DO J=1,NPTS2
            IF (Y2(J).GT.PU .OR. Y2(J).LT.PL) CYCLE
            JCOL=(X2(J)-X2(1))/DX2*NCOLS+1
            IF(JCOL.GT.NCOLS) JCOL=NCOLS
            LINE2(JCOL)='X'
         END DO
      END IF
      Y1AXIS='        '
      Y1AX='        '
      Y1ORD='        '
      Y2AXIS='        '
      Y2AX='        '
      Y2ORD='        '
      !
      ! IF LINE   IS O  ...THEN PRINT THE Y-AXIS VALUE
      !
      X=I/2.
      K=X
      X=I-2.*K
      IF (NPTS1.NE.0) THEN
         Y1AXIS='I'
         IF(X.NE.0) Y1ORD=ORD(K+1)
         IF(I.EQ.10) Y1AX=YTITLE(1,IOPT1)
         IF(I.EQ.11) Y1AX=YTITLE(2,IOPT1)
         IF(I.EQ.12) Y1AX=YTITLE(3,IOPT1)
      END IF
      IF (NPTS2.NE.0) THEN
         Y2AXIS='I'
         IF(X.NE.0) Y2ORD=ORD(K+1)
         IF(I.EQ.10) Y2AX=YTITLE(1,IOPT2)
         IF(I.EQ.11) Y2AX=YTITLE(2,IOPT2)
         IF(I.EQ.12) Y2AX=YTITLE(3,IOPT2)
      END IF
      !
      ! NOW THAT EVERYTHING IS FILLED-IN ...PRINT THE LINE
      !
      WRITE(IDB,9100) Y1AX,Y1ORD,Y1AXIS,LINE1,Y2AX,Y2ORD,Y2AXIS,LINE2
   END DO
   !
   ! NOW THE X-AXIS
   !
   L1=1
   L2=8
   IF(NPTS2.NE.0) L2=16
   WRITE(IDB,9110) (XAXIS ,I=L1,L2)
   DDX1=DX1/8.
   DDX2=DX2/8.
   IF(IOPT1.EQ.2)DDX1=DDX1/100.
   IF(IOPT2.EQ.2)DDX2=DDX2/100.
   XS1=X1(1)
   XS2=X2(1)
   IF(IOPT1.EQ.2)XS1=XS1/100.
   IF(IOPT2.EQ.2)XS2=XS2/100.
   IF(NPTS2.EQ.0) WRITE(IDB,9120) (XS1+I*DDX1,I=1,8)
   IF(NPTS2.NE.0) WRITE(IDB,9120) (XS1+I*DDX1,I=1,8),(XS2+I*DDX2 ,I=1,8)
   LINE1(1)=XTITLE(1,IOPT1)
   LINE1(2)=XTITLE(2,IOPT1)
   LINE1(3)='         '
   LINE1(4)='         '
   IF(IOPT2.NE.0) LINE1(3)=XTITLE(1,IOPT2)
   IF(IOPT2.NE.0) LINE1(4)=XTITLE(2,IOPT2)
   WRITE(IDB,9130) (LINE1(I),I=1,4)
   DO J=1,2
      DO I=1,5
         LINE1(I)='         '
         LINE2(I)='         '
         LINE1(I)=LEGEND(I,J,IOPT1)
         IF(IOPT2.NE.0) LINE2(I)=LEGEND(I,J,IOPT2)
      END DO
      WRITE(IDB,9140)(LINE1(I),I=1,5),(LINE2(I),I=1,5)
   END DO
   !
   !
   ! THATS ALL
   ! ...AND ALL'S ENOUGH.
   !
   RETURN
9100 FORMAT (1X,A10,A3,41A1,5X,A10,A3,41A1)
9110 FORMAT (15X,8A5,18X,8A5)
9120 FORMAT (16X,8F5.1,19X,8F5.1)
9130 FORMAT (29X,2A8,42X,2A8)
9140 FORMAT (17X,5A8,21X,5A8)
9150 FORMAT (///26X,A10,55X,A10)
END

SUBROUTINE PLTDAT(XA,YA,XB,YB,NPTSA,NPTSB)
   IMPLICIT NONE
   INTEGER :: NPTSA, NPTSB, IDB, NQIT, I
   REAL :: XA(*), YA(*), XB(*), YB(*)
   !REAL :: XA(50), YA(50), XB(50), YB(50)
   SAVE
   !
   ! PLOT DATA FOR THE PLOT2 CURVES
   !
   WRITE(6,150)
   IDB=6
   IF(NPTSA.GE.NPTSB)NQIT=NPTSA
   IF(NPTSA.LE.NPTSB)NQIT=NPTSB
   DO I=1,NQIT
      IF (I-NPTSA <= 0) THEN
         WRITE(IDB,200)XA(I),YA(I)
      END IF
      IF (I-NPTSB > 0) CYCLE
      WRITE(IDB,250)XB(I),YB(I)
   END DO
   RETURN
150 FORMAT (16X,'X',22X,'Y',38X,'X',22X,'Y'/)
200 FORMAT (4X,E12.6,11X,E12.6)
250 FORMAT ('+',67X,E12.6,11X,E12.6)
END

SUBROUTINE PROFILE(PX,NL,NLM,ZEND,FL,XB,YB)
   USE M_WAVEPR, ONLY: RADOUT, RADIN, WAVE, BEAMSZ, CITOT, SOASP, SOOL
   USE M_ECSBLK, ONLY: A
   IMPLICIT NONE
   INTEGER :: NL, NLM, I, J
   COMPLEX :: CSTI
   REAL :: ZEND, FL, XB, YB, PI2, SM, CST, XBF, YBF, BM2, RO, RI, SO, SI, SOR, SIR, RIR, ROR, &
        SO2, SI2, RO2, RI2, SOR2, SIR2, ROR2, RIR2, DO, DI, DR, DN, X, Y, X2, Y2, R2, AMP, ARG, &
        AX, AY, PTOT, SCFT, PX(NL)
   SAVE
   ! DEFINES INITIAL INPUT BEAM PROFILE
   !
   ! COMPUTE THE PROFILE FOR A SQUARE BEAM THRU A
   ! ROUND APERTURE WITH A SQUARE OBSCURATION
   !
   !
   ! COMPUTE OUTER BOUNDS
   !
   ! ====  IN MAIN LOOP,ZEND IS LASER FOCAL LENGTH. XB AND YB ARE NONZERO
   !             ONLY FOR THAT CALL.     ============
   !
   ! ==== IF BEAM WITH NONUNIFORM PHASE IS INPUTED8 THE OVERAL PHASE
   !             TILT SHOULD BE REMOVED BEFOREHAND.    =======
   !

   CSTI=(0.,1.0)
   PI2=ASIN(1.)
   SM=.01
   CST=2.*PI2/WAVE
   XBF=-XB/ZEND*CST*2.
   YBF=-YB/ZEND*CST*2.
   BM2=BEAMSZ**2
   RO=RADOUT
   RI=RADIN
   SO=SOOL*RO
   SI=SOASP*SO
   SOR=(1.-SM)*SO
   SIR=(1.+SM)*SI
   RIR=(1.+SM)*RI
   ROR=(1.-SM)*RO
   SO2=SO**2
   SI2=SI**2
   RO2=RO**2
   RI2=RI**2
   SOR2=SOR**2
   SIR2=SIR**2
   SOR2=SOR**2
   SIR2=SIR**2
   ROR2=ROR**2
   RIR2=RIR**2
   DO=SO**2-SOR**2
   DI=SIR**2-SI**2
   DR=RO**2-ROR**2
   DN=RIR2-RI2
   DO I=1,NLM
      X=PX(I)+XB
      DO J=1,NLM
         Y=PX(J)+YB
         X2=X**2
         Y2=Y**2
         R2=X2+Y2
         AMP=EXP(-R2/BM2)
         ARG=R2*CST*(1./ZEND-1./FL)
         !
         ! ROUND THE APERTURE EDGES
         !
         IF (R2.GT.RO2) AMP=0
         IF (R2.GE.ROR2) THEN
            AMP=AMP*(COS(PI2*(R2-ROR2)/DR))**2
         END IF
         ! GO TO 500
         !
         ! CHECK FOR SQUARE OUTSIDE
         !
         IF (SO.NE.0) THEN
            IF (X2.GT.SO2) AMP=0
            IF (Y2.GT.SO2) AMP=0
            IF (Y2.GE.SOR2) AMP=AMP*(COS(PI2*(Y2-SOR2)/DO))**2
            IF (X2.GE.SOR2) AMP=AMP*(COS(PI2*(X2-SOR2)/DO))**2
         END IF
         !
         ! CHECK FOR SQUARE INSIDE
         !
         IF (SI.NE.0.) THEN
            IF (X2.LT.SI2.AND.Y2.LT.SI2) AMP=0
            IF (X2.GT.SIR2.OR.Y2.GT.SIR2) GO TO 4
            AX=1.
            AY=1.
            IF (X2.GT.SI2) AX=COS(PI2*(X2-SIR2)/DI)**2
            IF (Y2.GT.SI2) AY=COS(PI2*(Y2-SIR2)/DI)**2
            AMP=AMP*AX*AY
            GO TO 4
         END IF
         !
         ! NO ... ASSUME ROUND
         !
         IF (R2.LT.RI2) AMP=0.
         IF (R2.LT.RIR2) AMP=AMP*COS(PI2*(R2-RIR2)/DN)**2
4        A(I,J)=CMPLX(AMP*COS(ARG),AMP*SIN(ARG))
      END DO
   END DO
   PTOT=0.
   DO I=1,NLM
      DO J=1,NLM
         PTOT=PTOT+A(I,J)*CONJG(A(I,J))
      END DO
   END DO
   SCFT=SQRT(CITOT/(PTOT*(PX(2)-PX(1))**2))
   DO I=1,NLM
      DO J=1,NLM
         A(I,J)=A(I,J)*SCFT
      END DO
   END DO
   DO I=1,NLM
      X=PX(I)
      DO J=1,NLM
         Y=PX(J)
         A(I,J)=A(I,J)*CEXP(CSTI*(XBF*X+YBF*Y))
      END DO
   END DO
   RETURN
END

SUBROUTINE NUOMEGA(F,OMEGA1,OMCORTP,OMCORT,PXF,NL,WAVE,RF1,RF2,AZ,ALFAX,ALFAY,CN0)
   USE M_ECSBLK, ONLY: UUS, A
   IMPLICIT NONE
   INTEGER :: NL, NLM, NLH, NCT, I, NLOW, NHIGH, J, IN, NFLAG
   REAL :: F, OMEGA1, OMCORTP, OMCORT, WAVE, RF1, RF2, AZ, ALFAX, ALFAY, CN0, WVN0, OMTEST, DX, &
        SUM, ASQ, PHI0, COSPH, SINPH, X, XSQ, Y, YSQ, RSQ, UR0, UI0, UR, UI, PI, OM2, AXTILT, &
        AYTILT, SUM1, SUM2, SUM3, SUM4, SUM5, SUM6, RSQSQ, P, PHAS, AFC, DELF, RF2INV, OM0SQ, &
        Z1, AZ1, OMSQ, PXF(NL)
   SAVE
   !
   ! BASED ON THE SIZE OF THE BEAM AT Z,DETERMINE THE BEST FIT
   ! CURVATURE,AND THEN THE NECESSARY COMPATIBLE GAUSSIAN
   ! COORDINATE BEAM SIZE BACK AT THE APERTURE.
   !
   NLM=NL-1
   NLH=NLM/2+1
   WVN0=WAVE/CN0
   !
   ! DETERMINE EFFECTIVE SIZE OF BEAM GRID BASED
   ! ON HAL BREAUX BEAM SIZE
   !
   OMTEST=OMCORTP
   DX=PXF(2)-PXF(1)
   SUM=0.
   NCT=0
   DO I=1,NL
      NCT=NCT+1
      SUM=SUM+DX
      IF (SUM.GT.OMTEST) EXIT
   END DO
   NLOW=NLH-NCT
   NHIGH=NLH+NCT
   !
   ! COMPUTE THE PHASE OF THE BEAM OVER THE EFFECTIVE BEAM SIZE
   !
   ASQ=OMTEST**2
   !        SYMMETRIZING THE PHASE
   !
   PHI0=ATAN2(AIMAG(A(NLH,NLH)),REAL(A(NLH,NLH)))
   COSPH=COS(PHI0)
   SINPH=SIN(PHI0)
   DO I=NLOW,NHIGH
      X=PXF(I)
      XSQ=X**2
      DO J=NLOW,NHIGH
         Y=PXF(J)
         YSQ=Y**2
         RSQ=YSQ+XSQ
         IF (ASQ.GE.RSQ) THEN
            UR0=REAL(A(I,J))
            UI0=AIMAG(A(I,J))
            UR=UR0*COSPH+UI0*SINPH
            UI=UI0*COSPH-UR0*SINPH
            UUS(I,J)=ATAN2(UI,UR)
            CYCLE
         END IF
         UUS(I,J)=0.
      END DO
   END DO
   DO IN=NLOW,NHIGH
   END DO
   !
   ! DETERMINE THE BEST FOCUS FIT TO THIS PHASE FRONT.
   !
   PI=3.14159265359
   OM2=OMTEST**2/2.
   AXTILT=0.
   AYTILT=0.
   NFLAG=0
   DO
      !
      ! THE EXTRA PASSES THROUGH THIS ROUTINE ARE DESIGNED TO REMOVE
      ! AS MUCH RESIDUAL TILT AS POSSIBLE BEFORE AN ESTIMATE OF THE FOCUS
      ! CURVATURE IS MADE.
      !
      IF (NFLAG.EQ.2) EXIT
      NFLAG=NFLAG+1
      SUM1=0.
      SUM2=0.
      SUM3=0.
      SUM4=0.
      SUM5=0.
      SUM6=0.
      DO I=NLOW,NHIGH
         X=PXF(I)
         XSQ=X**2
         DO J=NLOW,NHIGH
            Y=PXF(J)
            YSQ=Y**2
            RSQ=XSQ+YSQ
            RSQSQ=RSQ*RSQ
            P=A(I,J)*CONJG(A(I,J))
            IF(RSQ.GT.ASQ)P=0.
            PHAS=UUS(I,J)
            PHAS=PHAS-AXTILT*X-AYTILT*Y
            UUS(I,J)=PHAS
            SUM1=SUM1+PHAS*RSQ*P
            SUM2=SUM2+X*PHAS*P
            SUM3=SUM3+Y*PHAS*P
            SUM4=SUM4+RSQSQ*P
            SUM5=SUM5+XSQ*P
            SUM6=SUM6+YSQ*P
         END DO
      END DO
      !
      !       AFC,AXTILT,AYTILT ARE THE BEST FIT COEFFICIENTS (IN
      !       THE LEAST SQUARES SENSE) TO FOCUS, HORIZONTAL TILT AND
      !       VERTICAL TILT.
      !
      AFC=SUM1/SUM4
      AXTILT=SUM2/SUM5+AXTILT
      AYTILT=SUM3/SUM6+AYTILT
      DO IN=NLOW,NHIGH
      END DO
   END DO
   !
   !        COMPUTE THE ACTUAL FOCUS,X-TILT, AND Y-TILT OF THE PHASE
   !        FRONT.
   !
   DELF=PI/(AFC*WVN0)
   ALFAX=-1.*AXTILT*WVN0/(2.*PI)
   ALFAY=-1.*AYTILT*WVN0/(2.*PI)
   RF2INV=1./RF1-1./DELF
   RF2=1./RF2INV
   !
   ! NEXT DEFINE THE NEW TRANSMITTER PLANE COORDINATE BEAM
   ! SIZE AND FOCAL RANGE
   !
   OM0SQ=OMCORT**2/(1.+(PI*OMCORT**2/WVN0/RF2)**2)
   Z1=RF2/(1.+(WVN0*RF2/PI/OMCORT**2)**2)
   AZ1=AZ-Z1
   OMSQ=OM0SQ*(1.+(WVN0*AZ1/PI/OM0SQ)**2)
   OMEGA1=SQRT(OMSQ)
   F=AZ1*(1.+(PI*OM0SQ/WVN0/AZ1)**2)
   RETURN
END

SUBROUTINE mySHIFT(NL,NLH,NLM,NXBARC,NYBARC)
   USE M_ECSBLK, ONLY: A
   IMPLICIT NONE
   INTEGER :: NL, NLH, NLM, NXBARC, NYBARC, NSTARTX, NSTARTY, NENDX, NENDY, NST0, NSTEPY, &
        NSTEPX, I, IX, J, JY
   SAVE
   !
   ! IF A SIMPLE GRID SHIFT IS TO BE DONE FOR THE COORDINATE
   ! UPDATE, THIS ROUTINE WILL DO THAT
   !
   NSTARTX=1
   NSTARTY=1
   IF(NXBARC.LT.0)NSTARTX=NLM
   IF(NYBARC.LT.0)NSTARTY=NLM
   NENDX=NL-NSTARTX
   NENDY=NL-NSTARTY
   NST0=NSTARTY
   !
   NSTEPY=1
   NSTEPX=1
   IF(NSTARTX.GT.NENDX)NSTEPX=-1
   IF(NSTARTY.GT.NENDY)NSTEPY=-1
   DO
      I=NSTARTX
      IX=I+NXBARC
      NSTARTY=NST0
      DO
         J=NSTARTY
         JY=J+NYBARC
         IF (.NOT. (IX.LT.1.OR.IX.GT.NLM)) THEN
            IF(JY.LT.1.OR.JY.GT.NLM) GO TO 20
            A(I,J)=A(IX,JY)
            GO TO 70
         END IF
20       CONTINUE
         A(I,J)=(0.,0.)
70       CONTINUE
         IF (NSTARTY.EQ.NENDY) EXIT
         NSTARTY=NSTARTY+NSTEPY
      END DO
      IF (NSTARTX.EQ.NENDX) EXIT
      NSTARTX=NSTARTX+NSTEPX
   END DO
   !
   RETURN
END

SUBROUTINE CORUPD(NLH,NL,PXF,FDMIN,DPHI,DCURVE,DIFANG,DIFANGY,RWAIST)
   USE M_ECSBLK, ONLY: A
   IMPLICIT NONE
   INTEGER :: NLH, NL, NLHM1, I, J, IR, IL, JU, JB
   COMPLEX :: CRU, CRB, CLU, CLB, AIRJU, AIRJB, AILJU, AILJB, A1, A2, A3, A4
   REAL :: FDMIN, DPHI, DCURVE, DIFANG, DIFANGY, RWAIST, PXFIR, PXFIL, PXFJU, PXFJB, RSQ, &
        PHASE, PHASERU, PHASERB, PHASELU, PHASELB, COSPHRU, COSPHRB, COSPHLU, COSPHLB, SINPHRU, &
        SINPHRB, SINPHLU, SINPHLB, AR1, AR2, AR3, AR4, AI1, AI2, AI3, AI4, FDMINP, PXF(NL)
   SAVE
   !
   ! ADJUST THE PHASE CURVATURE AND TILT TO THE SPECIFIED VALUES
   !
   !
   NLHM1=NLH-1
   FDMIN=0.0
   DO I=1,NLHM1
      DO J=1,NLHM1
         IR=NLH+I-1
         IL=NLH-I+1
         JU=NLH+J-1
         JB=NLH-J+1
         PXFIR=PXF(IR)
         PXFIL=PXF(IL)
         PXFJU=PXF(JU)
         PXFJB=PXF(JB)
         RSQ=PXFIR**2+PXFJB**2
         PHASE=DPHI-DCURVE*RSQ
         PHASERU=PHASE-DIFANG*PXFIR-DIFANGY*PXFJU
         PHASERB=PHASE-DIFANG*PXFIR-DIFANGY*PXFJB
         PHASELU=PHASE-DIFANG*PXFIL-DIFANGY*PXFJU
         PHASELB=PHASE-DIFANG*PXFIL-DIFANGY*PXFJB
         COSPHRU=COS(PHASERU)*RWAIST
         COSPHRB=COS(PHASERB)*RWAIST
         COSPHLU=COS(PHASELU)*RWAIST
         COSPHLB=COS(PHASELB)*RWAIST
         SINPHRU=SIN(PHASERU)*RWAIST
         SINPHRB=SIN(PHASERB)*RWAIST
         SINPHLU=SIN(PHASELU)*RWAIST
         SINPHLB=SIN(PHASELB)*RWAIST
         CRU=CMPLX(COSPHRU,SINPHRU)
         CRB=CMPLX(COSPHRB,SINPHRB)
         CLU=CMPLX(COSPHLU,SINPHLU)
         CLB=CMPLX(COSPHLB,SINPHLB)
         AIRJU=A(IR,JU)
         AIRJB=A(IR,JB)
         AILJU=A(IL,JU)
         AILJB=A(IL,JB)
         A1=AIRJB*CRB
         A(IR,JB)=A1
         A2=AIRJU*CRU
         A(IR,JU)=A2
         A3=AILJB*CLB
         A(IL,JB)=A3
         A4=AILJU*CLU
         A(IL,JU)=A4
         AR1=REAL(A1)
         AR2=REAL(A2)
         AR3=REAL(A3)
         AR4=REAL(A4)
         AI1=AIMAG(A1)
         AI2=AIMAG(A2)
         AI3=AIMAG(A3)
         AI4=AIMAG(A4)
         FDMINP=AMIN1(AR1,AR2,AR3,AR4,AI1,AI2,AI3,AI4)
         IF (FDMIN.GT.FDMINP) FDMIN=FDMINP
      END DO
   END DO
   !
   RETURN
END

SUBROUTINE INTERP(YAR,D2,PXF,PXF2,S1,NL,NLM,NLH,FDMIN,XBAR,YBAR)
   USE M_ECSBLK, ONLY: A
   IMPLICIT NONE
   INTEGER :: NL, NLM, NLH, I, J, NLHM1, NLMM1
   COMPLEX :: CFDMIN, CX1, SPLINE, YAR(NL), S1(NL)
   REAL :: FDMIN, XBAR, YBAR, PI4, SQ2, FDMINSQ, CXR, CXI, RPH, RMAG, UPLIM, LOWLIM, DXRA, AR1, &
        AI1, AR2, AI2, D2(NL), PXF(NL), PXF2(NL)
   SAVE
   !
   ! IF INTERPOLATION TO A NEW COORDINATEPOSITION IS NECESSARY,
   ! THIS ROUTINE WILL PERFORM THAT FUNCTION
   !
   !
   PI4=.78239163397
   SQ2=1.41421356237
   FDMIN=1.1*FDMIN
   CFDMIN=CMPLX(FDMIN,FDMIN)
   FDMINSQ=SQ2*ABS(FDMIN)
   DO I=1,NLM
      DO J=1,NLM
         CX1=A(I,J)-CFDMIN
         CXR=REAL(CX1)
         CXI=AIMAG(CX1)
         RPH=ATAN(CXI/CXR)
         RMAG=SQRT(CXR**2+CXI**2)
         A(I,J)=CMPLX(RMAG,RPH)
      END DO
   END DO
   NLHM1=NLH-1
   NLMM1=NLM-1
   YAR(1)=CMPLX(FDMINSQ,PI4)
   YAR(NL)=YAR(1)
   !
   !       ===   INTERPOLATE TRANSFORMED COORDINATE SYSTEM TO NEW PLANE
   !                  COORDINATE GRIDS   ===
   !
   DO I=1,NL
      D2(I)=PXF(I)-XBAR
   END DO
   UPLIM=D2(NL)
   LOWLIM=D2(1)
   DO J=2,NLM
      DO I=2,NLM
         YAR(I)=A(I,J)
      END DO
      CALL SP (NL,NLM,D2,YAR,S1)
      DO I=1,NLMM1
         DXRA=PXF2(I+1)
         !
         IF (.NOT. (DXRA.LT.LOWLIM.OR.DXRA.GT.UPLIM)) THEN
            CALL SPLIN (NL,NLM,DXRA,D2,YAR,S1,SPLINE)
            A(I+1,J)=SPLINE
            GO TO 32
         END IF
         A(I+1,J)=CMPLX(FDMINSQ,PI4)
32       CONTINUE
      END DO
   END DO
   !
   DO I=1,NL
      D2(I)=PXF(I)-YBAR
   END DO
   UPLIM=D2(NL)
   LOWLIM=D2(1)
   DO I=2,NLM
      DO J=2,NLM
         YAR(J)=A(I,J)
      END DO
      CALL SP (NL,NLM,D2,YAR,S1)
      DO J=1,NLMM1
         DXRA=PXF2(J+1)
         !
         IF (.NOT. (DXRA.LT.LOWLIM.OR.DXRA.GT.UPLIM)) THEN
            CALL SPLIN (NL,NLM,DXRA,D2,YAR,S1,SPLINE)
            A(I,J+1)=SPLINE
            GO TO 38
         END IF
         A(I,J+1)=CMPLX(FDMINSQ,PI4)
38       CONTINUE
      END DO
   END DO
   !
   DO I=1,NLM
      DO J=1,NLM
         AR1=REAL(A(I,J))
         AI1=AIMAG(A(I,J))
         AR2=AR1*COS(AI1)+FDMIN
         AI2=AR1*SIN(AI1)+FDMIN
         A(I,J)=CMPLX(AR2,AI2)
      END DO
   END DO
   !
   RETURN
END

SUBROUTINE PROP(T,NL,NLM)
   USE M_ECSBLK, ONLY: A
   IMPLICIT NONE
   INTEGER :: NL, NLM, I, J
   COMPLEX :: T(NL)
   SAVE
   ! MULTIPLY BY SPECTRAL PROPAGATIR
   DO I=1,NLM
      DO J=1,NLM
         A(I,J)=A(I,J)*T(I)*T(J)
      END DO
   END DO
   RETURN
END

SUBROUTINE PULSTHM(X,P,S,XX,NL,NLM,NLH,C1,C2,DELTAT,XS,COOL,THLOS,Z,NLP,NN,NRSS)
   USE M_ECSBLK, ONLY: UUS, A
   USE M_CONST, ONLY: PI
   USE M_WAVEPR, ONLY: THWND
   IMPLICIT NONE
   INTEGER :: NL, NLM, NLH, NLP, NRSS, I, J, NLMM1, NLMM2, NMAX, K, NN(2)
   REAL :: C1, C2, DELTAT, XS, THLOS, Z, CONST, AXMAX, P3, XI, XPOSIT, AXPOSIT, SPLINE, P2, &
        X(NL), P(NL), S(NL), XX(NL), COOL(200)
   SAVE
   ! THERMODYNAMICS FOR THE PROPAGATION OFSTEADY STATE
   ! MULTIPHASE OPERATION
   DO I=1,NLM
      DO J=1,NLM
         UUS(I,J)=A(I,J)*CONJG(A(I,J))
      END DO
   END DO
   CALL ROW(NL,NLP)
   IF(THWND.NE.0.)CALL ROTATE(XX,NLM,NL,THWND)
   IF(NRSS.EQ.3.OR.NRSS.EQ.4) CALL DENSPD(XX,Z,S,X,NN,NLP,NL,NLM,NLH, THLOS,PI,NRSS)
   NLMM1=NLM-1
   NLMM2=NLM-2
   CONST=C1*C2
   AXMAX=XX(NLM)
   NMAX=AXMAX*1.334/XS
   NMAX=NMAX+1
   DO I=2,NLM
      X(I-1)=XX(I)
   END DO
   DO I=2,NLM
      DO J=2,NLM
         UUS(I,J)=DELTAT*UUS(I,J)
      END DO
   END DO
   DO J=2,NLM
      DO I=2,NLM
         P(I-1)=UUS(I,J)
      END DO
      CALL SPL (NLMM1,NLMM2,X,P,S)
      DO I=2,NLM
         P3=0.
         XI=X(I-1)
         DO K=1,NMAX
            XPOSIT=-K*XS+XI
            AXPOSIT=ABS(XPOSIT)
            IF (AXPOSIT.LE.AXMAX) THEN
               P2=SPLINE(NLMM1,NLMM2,XPOSIT,X,P,S)
               P2=P2*COOL(K)
               GO TO 6
            END IF
            P2=0.0
6           P3=P3+P2
         END DO
         UUS(I,J)=P3*CONST
      END DO
   END DO
   IF(THWND.NE.0.)CALL ROTATE(XX,NLM,NL,-THWND)
   RETURN
END

SUBROUTINE ROTATE(PXF,NLM,NL,THETA)
   USE M_ECSBLK, ONLY: UUS, A1
   IMPLICIT NONE
   INTEGER :: NLM, NL, I, J
   REAL :: THETA, CT, ST, XCT, XST, YCT, YST, XO, YO, ALAG3D, PXF(NL)
   SAVE
   ! ROTATES IRRADIANCE PROFILE OR GRID POINTS SO THAT WIND AXIS
   ! CAN BE SLIGHTLY OFF THE COORDINATE LINES
   ! ROTATE THE AMPLITUDE MATRIX BY -THETA FOR WIND CORRECTION
   !
   !
   CT=COS(THETA)
   ST=SIN(THETA)
   DO I=1,NL
      XCT=PXF(I)*CT
      XST=PXF(I)*ST
      DO J=1,NL
         YCT=PXF(J)*CT
         YST=PXF(J)*ST
         XO=XCT-YST
         YO=XST+YCT
         A1(I,J)=ALAG3D(XO,YO,PXF,PXF,UUS,65,65)
      END DO
   END DO
   DO I=1,NL
      DO J=1,NL
         UUS(I,J)=A1(I,J)
      END DO
   END DO
   RETURN
END

SUBROUTINE ROW(NL,NLP)
   USE M_ECSBLK, ONLY: UUS
   IMPLICIT NONE
   INTEGER :: NL, NLP, I
   SAVE
   DO I=1,NL
      UUS(NL,I)=UUS(1,I)
      UUS(I,NL)=UUS(I,1)
   END DO
   RETURN
END

FUNCTION SEARCH(NLM)
   USE M_ECSBLK, ONLY: UUS
   IMPLICIT NONE
   INTEGER :: NLM, I, J
   REAL :: SEARCH, PM
   SAVE
   !
   ! SEARCH THE INTENSITY ARRAY (UUS) FOR THE MAXIMUN
   !
   PM=0.
   DO I=2,NLM
      DO J=2,NLM
         IF (PM.LT.UUS(I,J))PM=UUS(I,J)
      END DO
   END DO
   SEARCH=PM
   RETURN
END

SUBROUTINE SIGBM(PX,NLM,NL,OMEGAF)
   USE M_ECSBLK, ONLY: UUS
   IMPLICIT NONE
   INTEGER :: NLM, NL, I, J
   REAL :: OMEGAF, SUM, SUM1, SUM2, SUM3, SUM4, X1, X, Y1, Y, UUSIJ, XC, YC, PX(NL)
   SAVE
   ! DETERMINES COORDINATE SIZE OF BEAM (INITIALLY) AT TARGET PLANE
   SUM=0.
   SUM1=0.
   SUM2=0.
   SUM3=0.
   SUM4=0.
   DO I=1,NLM
      X1=PX(I)
      X=X1*X1
      DO J=1,NLM
         Y1=PX(J)
         Y=Y1*Y1
         UUSIJ=UUS(I,J)
         SUM=SUM+UUSIJ
         SUM1=SUM1+X*UUSIJ
         SUM3=SUM3+X1*UUSIJ
         SUM4=SUM4+Y1*UUSIJ
         SUM2=SUM2+Y*UUSIJ
      END DO
   END DO
   XC=(SUM3/SUM)**2
   YC=(SUM4/SUM)**2
   OMEGAF=SQRT(2.*((SUM1+SUM2)/SUM-(XC+YC)))
   RETURN
END

SUBROUTINE SLOPEI(AREA,PXF,NLM,SLOPMAX,DIFLOS,ABSLOS,CORTURB,XLOC, YLOC,CITOT,XP1,YP1,NPNT)
   USE M_ECSBLK, ONLY: UUS
   IMPLICIT NONE
   INTEGER :: NLM, NPNT, NSET, I, J, K
   REAL :: AREA, SLOPMAX, DIFLOS, ABSLOS, CORTURB, XLOC, YLOC, CITOT, PI, DLOS, FAC, PTOT, &
        DAREA, ASUM, SUM, RTST, X, XSQ, Y, YSQ, RSQ, SUM1, SUM2, APP, JANSLOP, PXF(*), XP1(*), &
        YP1(*), C(40,2), E(40)
   SAVE
   !
   ! THIS SUBROUTINE SOMPUTES THE MAXIMUM IRRADIANCE BASED ON THE
   ! SLOPE OF THE POWER VERSUS AREA CURVE AT THE ORIGIN.  THIS IS BASED O
   ! A SUGGESTION BY JAN HERRMANN.  IT IS SUPPOSED TO BE LESS SENSITIVE
   ! TO NOISE IN THE COMPUTATION AND IN INPUT DATA.
   !
   PI=2.*ASIN(1.)
   ! CORTURB LOSS ALREADY CONTAINED IN UUS(I,J)
   DLOS=DIFLOS*ABSLOS*CORTURB**2
   FAC=DLOS*(PXF(2)-PXF(1))**2
   PTOT=CITOT*DIFLOS*ABSLOS*CORTURB**2
   DAREA=AREA/NPNT
   DAREA=DAREA/3.2
   NSET=0
   DO
      IF(NSET.EQ.1) DAREA=2.*AREA/NPNT
      ASUM=DAREA
      ! COMPUTE X**2 AND X ARRAY
      DO I=1,NPNT
         C(I,1)=ASUM**2
         C(I,2)=ASUM
         ASUM=ASUM+DAREA
      END DO
      ! COMPUTE ENCIRCLED ENERGY ARRAY
      DO I=1,NPNT
         SUM=0.
         RTST= (C(I,2)/PI)
         DO J=1,NLM
            X=PXF(J)-XLOC
            XSQ=X*X
            DO K=1,NLM
               Y=PXF(K)-YLOC
               YSQ=Y*Y
               RSQ=XSQ+YSQ
               IF (RSQ.GT.RTST) CYCLE
               SUM=SUM+UUS(J,K)
            END DO
         END DO
         E(I)=SUM*FAC
         IF(E(I).EQ.0)RETURN
      END DO
      IF (NSET.NE.0) THEN
         DO I=1,NPNT
            XP1(I)=SQRT(C(I,2)/PI)*100.
            YP1(I)=E(I)/(CITOT*CORTURB**2*DIFLOS*ABSLOS)
         END DO
         RETURN
      END IF
      ! THIS IS A LEAST SQUARES FIT TO THE SLOPE.
      SUM1=0.
      SUM2=0.
      DO I=1,NPNT
         SUM1=SUM1+C(I,1)
         SUM2=SUM2+C(I,2)*ALOG(1.-E(I)/PTOT)
      END DO
      APP=-SUM1/SUM2
      JANSLOP=PTOT/APP
      SLOPMAX=JANSLOP
      NSET=1
   END DO
END

FUNCTION SPLINE (NDIM,N,Z,X,F,S)
   IMPLICIT NONE
   INTEGER :: NDIM, N, I
   REAL :: Z, SPLINE, H1, S1, HN, HI, ALPHA, BETA, X(NDIM), F(NDIM), S(NDIM)
   SAVE
   !
   ! THIS FUNCTION COMPUTES THE NATURAL CUBIC INTERPOLATORY
   ! SPLINE FOR F GIVEN THE ARRAY OF SECOND DERIVATIVES COMPUTED
   ! BY SUBROUTINE S2.
   ! NDIM = DECLARED DIMENSION OF X,F,S.
   ! N = NUMBER OF SUBINTERVALS.
   ! X = ARRAY OF INTERPOLATING POINTS.
   ! F = ARRAY OF FUNCTION VALUES.
   ! S = ARRAY OF SECOND DERIVATIVES (FROM S2).
   !
   !
   ! USE LINEAR APPROXIMATION OUTSIDE (X(1),X(N+1)).
   !
   IF (Z.LE.X(1)) THEN
      H1=X(2)-X(1)
      S1=(F(2)-F(1))/H1-H1*S(2)/6.
      SPLINE=F(1)+S1*(Z-X(1))
      RETURN
   END IF
   IF (Z.GE.X(N+1)) THEN
      HN=X(N+1)-X(N)
      S1=(F(N+1)-F(N))/HN-HN*S(N)/6.
      SPLINE=F(N+1)+S1*(Z-X(N+1))
      RETURN
   END IF
   DO I=2,N
      !
      ! USE THE APPROPRIATE CUBIC IN (X(1),X(N+1))
      !
      IF (Z.LE.X(I)) GO TO 4
   END DO
   I=N+1
4  I=I-1
   HI=X(I+1)-X(I)
   ALPHA=F(I+1)/HI-S(I+1)*HI/6.
   BETA=F(I)/HI-S(I)*HI/6.
   SPLINE=(S(I)*(X(I+1)-Z)**3+S(I+1)*(Z-X(I))**3)/(6.*HI)+ALPHA*(Z-X(I))+BETA*(X(I+1)-Z)
   RETURN
END

SUBROUTINE SPLIN (NDIM,N,Z,X,F,S,SPLINE)
   IMPLICIT NONE
   INTEGER :: NDIM, N, I
   COMPLEX :: SPLINE, S1, ALPHA, BETA, F(NDIM), S(NDIM)
   REAL :: Z, H1, HN, HI, X(NDIM)
   SAVE
   !
   ! THIS FUNCTION COMPUTES THE NATURAL CUBIC INTERPOLATORY
   ! SPLINE FOR F GIVEN THE ARRAY OF SECOND DERIVATIVES COMPUTED
   ! BY SUBROUTINE S2.
   ! NDIM = DECLARED DIMENSION OF X,F,S.
   ! N = NUMBER OF SUBINTERVALS.
   ! X = ARRAY OF INTERPOLATING POINTS.
   ! F = ARRAY OF FUNCTION VALUES.
   ! S = ARRAY OF SECOND DERIVATIVES (FROM S2).
   !
   !
   ! USE LINEAR APPROXIMATION OUTSIDE (X(1),X(N+1)).
   !
   IF (Z.LE.X(1)) THEN
      H1=X(2)-X(1)
      S1=(F(2)-F(1))/H1-H1*S(2)/6.
      SPLINE=F(1)+S1*(Z-X(1))
      RETURN
   END IF
   IF (Z.GE.X(N+1)) THEN
      HN=X(N+1)-X(N)
      S1=(F(N+1)-F(N))/HN-HN*S(N)/6.
      SPLINE=F(N+1)+S1*(Z-X(N+1))
      RETURN
   END IF
   DO I=2,N
      !
      ! USE THE APPROPRIATE CUBIC IN (X(1),X(N+1))
      !
      IF (Z.LE.X(I)) GO TO 4
   END DO
   I=N+1
4  I=I-1
   HI=X(I+1)-X(I)
   ALPHA=F(I+1)/HI-S(I+1)*HI/6.
   BETA=F(I)/HI-S(I)*HI/6.
   SPLINE=(S(I)*(X(I+1)-Z)**3+S(I+1)*(Z-X(I))**3)/(6.*HI)+ALPHA*(Z-X(I))+BETA*(X(I+1)-Z)
   RETURN
END

SUBROUTINE SPL (NDIM,N,X,F,S)
   IMPLICIT NONE
   INTEGER :: NDIM, N, NM1, I, IP1, NM2, J
   REAL :: DOLD, DNEW, X(NDIM), F(NDIM), S(NDIM), D(65), E(65)
   SAVE
   !
   ! THIS ROUTINE COMPUTES THE SECOND DERIVATIVES OF THE NATURAL
   ! CUBIC INTERPOLATORY SPLINE FOR A FUNCTION F.
   !        NDIM = THE DECLARED DIMENSION OF X, F AND S.
   !        X = ARRAY OF INTERPOLATING POINTS.
   !        F = ARRAY OF FUNCTION VALUES.
   !        N = NUMBER OF SUBINTERVALS.
   !        S = OUTPUT ARRAY OF SECOND DERIVATIVES.
   ! D AND E ARE WORK ARRAYS, IT IS ASSUMED THAT N.LT.50
   ! OTHERWISE THE DIMENSION STATEMENT MUST BE CHANGED.
   ! D ESSENTIALLY HOLDS THE SUPER-DIAGONAL ENTRIES OF THE
   ! TRIDIAGONAL COEFFICIENT MATRIX WHILE E HOLDS THE DIAGONAL.
   !
   NM1=N-1
   D(1)=X(2)-X(1)
   DOLD=(F(2)-F(1))/D(1)
   DO I=1,NM1
      IP1=I+1
      D(IP1)=X(I+2)-X(IP1)
      E(I)=2.*(D(IP1)+D(I))
      DNEW=(F(I+2)-F(IP1))/D(IP1)
      S(IP1)=6.*(DNEW-DOLD)
      DOLD=DNEW
   END DO
   S(2)=S(2)/E(1)
   NM2=NM1-1
   DO I=1,NM2
      IP1=I+1
      D(IP1)=D(IP1)/E(I)
      E(IP1)=E(IP1)-D(IP1)**2*E(I)
      S(I+2)=(S(I+2)-D(IP1)*E(I)*S(IP1))/E(IP1)
   END DO
   DO I=1,NM2
      J=N-I
      S(J)=S(J)-D(J)*S(J+1)
   END DO
   S(1)=0.
   S(N+1)=0.
   RETURN
END

SUBROUTINE SP (NDIM,N,X,F,S)
   IMPLICIT NONE
   INTEGER :: NDIM, N, NM1, I, IP1, NM2, J
   COMPLEX :: DOLD, DNEW, F(NDIM), S(NDIM)
   REAL :: X(NDIM), D(65), E(65)
   SAVE
   !
   ! THIS ROUTINE COMPUTES THE SECOND DERIVATIVES OF THE NATURAL
   ! CUBIC INTERPOLATORY SPLINE FOR A FUNCTION F.
   !        NDIM = THE DECLARED DIMENSION OF X, F AND S.
   !        X = ARRAY OF INTERPOLATING POINTS.
   !        F = ARRAY OF FUNCTION VALUES.
   !        N = NUMBER OF SUBINTERVALS.
   !        S = OUTPUT ARRAY OF SECOND DERIVATIVES.
   ! D AND E ARE WORK ARRAYS, IT IS ASSUMED THAT N.LT.50
   ! OTHERWISE THE DIMENSION STATEMENT MUST BE CHANGED.
   ! D ESSENTIALLY HOLDS THE SUPER-DIAGONAL ENTRIES OF THE
   ! TRIDIAGONAL COEFFICIENT MATRIX WHILE E HOLDS THE DIAGONAL.
   !
   NM1=N-1
   D(1)=X(2)-X(1)
   DOLD=(F(2)-F(1))/D(1)
   DO I=1,NM1
      IP1=I+1
      D(IP1)=X(I+2)-X(IP1)
      E(I)=2.*(D(IP1)+D(I))
      DNEW=(F(I+2)-F(IP1))/D(IP1)
      S(IP1)=6.*(DNEW-DOLD)
      DOLD=DNEW
   END DO
   S(2)=S(2)/E(1)
   NM2=NM1-1
   DO I=1,NM2
      IP1=I+1
      D(IP1)=D(IP1)/E(I)
      E(IP1)=E(IP1)-D(IP1)**2*E(I)
      S(I+2)=(S(I+2)-D(IP1)*E(I)*S(IP1))/E(IP1)
   END DO
   DO I=1,NM2
      J=N-I
      S(J)=S(J)-D(J)*S(J+1)
   END DO
   S(1)=CMPLX(0.,0.)
   S(N+1)=CMPLX(0.,0.)
   RETURN
END

SUBROUTINE TSPD(NLM,D2,NL,ZEND,THLOS)
   USE M_ECSBLK, ONLY: A
   USE M_WAVEPR, ONLY: WAVE, RHO
   IMPLICIT NONE
   INTEGER :: NLM, NL, I, J
   REAL :: ZEND, THLOS, CST, PI, RHOP, BWND, X, Y, RSQ, R, FAC, D2(NL)
   SAVE
   ! COMPUTES ATMOSPHERIC TURBULENCE MTF FUNCTION FOR SHORT AND
   ! LONG TERM TURBULENCE
   CST=5./3.
   PI=2.*ASIN(1.)
   RHOP=1.E10
   IF(ZEND.GT.0.) RHOP=RHO/(WAVE*ZEND)
   BWND=(PI*ZEND*THLOS)**2
   DO I=1,NLM
      X=D2(I)**2
      DO J=1,NLM
         Y=D2(J)**2
         RSQ=X+Y
         R=SQRT(RSQ)
         FAC=(R/RHOP)**CST-BWND*RSQ
         IF(FAC.LT.0.) FAC=10.
         !
         ! IF A INFINITE GAUSSIAN BEAM PROFILE IS USED, FAC=0 SHOULD BE USED
         !
         A(I,J)=A(I,J)*EXP(-FAC)
      END DO
   END DO
   RETURN
END

SUBROUTINE TURB(ALTGT,ALTRNS,RHO0,ZEND,WAVEP,BMWNDER,TURBSPD,ADAP)
   USE M_WAVEPR, ONLY: GRNDLEV, RADOUT, BEAMSZ, RHO, BMTURB, BMTURBA, ZTOTAL
   USE M_DIA, ONLY: D
   IMPLICIT NONE
   INTEGER :: I
   REAL :: ALTGT, ALTRNS, RHO0, ZEND, WAVEP, BMWNDER, TURBSPD, ADAP, TPI, ALTTGT, ALTTRNS, DIF, &
        DELDIF, ZZEND, DELDIFZ, CK, SUM, HEIGHTZ, ZZ, FACTOR, CN2, FCN2, FPID
   SAVE
   ! DETERMINES TURBULENCE PARAMETERS WHEN THEY ARE NOT SPECIFIED
   TPI=4.*ASIN(1.)
   D=2*RADOUT
   IF(BEAMSZ.LT.RADOUT/2.)D=2.*BEAMSZ
   ALTTGT=ALTGT-GRNDLEV
   ALTTRNS=ALTRNS-GRNDLEV
   DIF=ALTTGT-ALTTRNS
   !
   ! ADJUST ALTITUDE DIFFERENTIAL FOR Z LESS THAN ZTOTAL
   !
   DELDIF=DIF*ZEND/ZTOTAL/100.
   !
   ZZEND=ZEND*3.*1.093
   DELDIFZ=ZZEND/100.
   CK=TPI/WAVEP
   SUM=0.
   IF (RHO0.EQ.0.) THEN
      IF(ZEND.EQ.0.) GO TO 100
      DO I=1,100
         HEIGHTZ=ALTTRNS+(I-1)*DELDIF+DELDIF/2.
         ZZ=(I-1)*DELDIFZ+DELDIFZ/2.
         FACTOR=((ZZEND-ZZ)/ZZEND)**1.667
         CN2=FCN2(HEIGHTZ)
         SUM=SUM+CN2*FACTOR*DELDIFZ
      END DO
      SUM=SUM/(3.*1.093)
      RHO=(1.45*CK*CK*SUM)**(-.6)
      IF(DIF.EQ.0.) RHO0=RHO
      GO TO 200
   END IF
100 CONTINUE
   ! ADJUST RHO FOR RANGE DEPENDENCE
   ! IF Z EQUALS ZERO, RHO IS INFINITY
   IF(ZEND.EQ.0.)RHO=1.E10
   IF(ZEND.GT.0.) RHO=RHO0*(ZTOTAL/ZEND)**.6
200 CONTINUE
   ! ==== TWO SIGMA VALUES   =====
   FPID=8./(CK*D)**2
   BMWNDER=ZEND*(SQRT(FPID*(D/RHO)**(5./3.)))
   BMTURB=0.
   !
   ! COMPUTE AMOUNT OF TURBULENCE BEAM WANDER TOTAL
   !
   IF(ZEND.GT.0.)BMTURB=BMWNDER/SQRT(2.)/ZEND
   !
   ! COMPUTE AMOUNT OF TURBULENCE BEAMWANDER REMOVED
   !
   BMTURBA=BMTURB*SQRT(1.-ADAP)
   TURBSPD=ZEND/CK/RHO*2.*1.414
   RETURN
END

SUBROUTINE WAVSCAL(S1,D2,PX,NLP,NL,NLM,NLH,NN,THLOS,ZEND,FL,PI,CORRECT,OMEGAF,NRSS,OMEGA1,XB,YB)
   USE M_ECSBLK, ONLY: UUS, A
   USE M_WAVEPR, ONLY: BETA, WAVE, PMAXNTB, NUMBER
   IMPLICIT NONE
   INTEGER :: NLP, NL, NLM, NLH, NRSS, I, J, NN(2)
   COMPLEX :: S1(NL)
   REAL :: THLOS, ZEND, FL, PI, CORRECT, OMEGAF, OMEGA1, XB, YB, RADOUT2, DEL, AREA, ZLAMB, &
        SEARCH, PKBF, BG, DBG, PKAFT, D2(NL), PX(NL)
   SAVE
   ! CONTROLS THE COMPUTATION OF THE MTF, AND LOCATES MAXIMUM
   ! INTENSITIES AND RELATIVE VALUES
   RADOUT2=OMEGA1*BETA
   DEL=RADOUT2*2/NLM
   AREA=DEL**2
   ZLAMB=ZEND*WAVE
   DO I=1,NL
      PX(I)=-RADOUT2+(I-1)*DEL
   END DO
   CALL PROFILE(PX,NL,NLM,ZEND,FL,XB,YB)
   DO I=1,NLM
      DO J=1,NLM
         A(I,J)=A(I,J)/ZLAMB
      END DO
   END DO
   CALL FIT(NN,NLM,S1,-1,AREA)
   DO I=1,NLM
      DO J=1,NLM
         UUS(I,J)=A(I,J)*CONJG(A(I,J))
      END DO
   END DO
   PKBF=SEARCH(NLM)
   BG=WAVE*ZEND/DEL/2.
   DBG=2*BG/NLM
   DO I=1,NL
      PX(I)=-BG+(I-1)*DBG
   END DO
   IF(NRSS.EQ.4.AND.THLOS.EQ.0)CALL SIGBM(PX,NLM,NL,OMEGAF)
   IF (.NOT. (THLOS.EQ.0..AND.NRSS.NE.0.AND.NRSS.NE.10)) THEN
      NUMBER=0
      CALL MTFSPD(S1,PX,THLOS,NN,NL,NLM,NLH,NLP,ZEND,PI,D2,NRSS)
      NUMBER=1
   END IF
   PKAFT=SEARCH(NLM)
   CORRECT=SQRT(PKBF/PKAFT)
   PMAXNTB=PKAFT
   IF(NRSS.EQ.1.OR.NRSS.EQ.5)CALL SIGBM(PX,NLM,NL,OMEGAF)
   RETURN
END

SUBROUTINE ZERO(NLM)
   USE M_ECSBLK, ONLY: A
   IMPLICIT NONE
   INTEGER :: NLM, I
   SAVE
   DO I=1,NLM
      A(I,1)=CMPLX(0.,0.)
      A(1,I)=CMPLX(0.,0.)
   END DO
   RETURN
END

SUBROUTINE PROPMD
   USE M_CONST, ONLY: DTR, PI, XMTF
   USE M_WAVEPR, ONLY: GRNDLEV, TURBCST, THETASL, EALPZ, ZBAR, RELENEG, RADOUT, RADIN, BETA, &
        WAVE, BEAMSZ, CITOT, PMAXNTB, NUMBER, CKNEW, ZBARY, GARE0, THWND, RHO, SOASP, SOOL, &
        PSCAT, BLOSS, RANGE, SEG, NSTP, NSEGMAX, BMTURB, ZTOTAL
   USE M_BQ, ONLY: CORRL, VARBQ, WAVESBQ
   USE M_INTRFCE, ONLY: ADAP, IBOD, RNGMOS, THETAJ, BV, WO, AZANGLE, OMEGA1, FL, NRSS, NL, &
        RATIO, NSTPSIZ, COORUPD, TMSDFLT, RATE, TPULSE, ALTTGT, ALTTRNS, ZEND
   USE M_ATMOSP, ONLY: PETAM, PP0, PALPWAT, PALPCO2, PTAU
   USE M_UPDATE, ONLY: NUPDATE
   USE M_ECSBLK, ONLY: UUS, A
   IMPLICIT NONE
   INTEGER :: I, K, NFLAG, NMET, NPNT, IDB, JDB, KDB, LDB, ICASE, NLM, NLP, NLH, J, NT10, &
        NUMPLS, NFGBETA, KZEND, NSEG, IN, NMAX, NMAXOLD, II, NFLAG2, NNNFLAG, NSTFLG, KDTYPE, &
        IWHWPN, NXBARC, NYBARC, NLHM1, NT1, NT2, NN(2)
   CHARACTER(LEN=8) :: JMODEL(4,5)
   COMPLEX :: CPXI, S1(65), T(65), YAR(65)
   REAL :: CO3, WAT, FELINE, X, ZTEMP, XBTOTAL, YBTOTAL, ALFAX, ALFAY, RHO0, BRKDNI, SQ2, PI4, &
        PGAMMA, FOCUS, XKW, XCM, XCM2, XMW, CORDANG, CORANGY, ALPZZ, Z11, Z11TH, GAM, RZERO, &
        RONE, ERZERO, ERONE, RONE1, RZERO1, XB, YB, ANGLX, ANGLY, SPOTSZ, WAVEP, OMEGAST, DIA, &
        XILG, CORRECT, OMEGAF, PMAXVAC, EPERCT, ACONTOO, ARV, DUM1, DUM2, DSIGFX, PNOBQ, REL, &
        AREAT, PBQ, SEARCH, AIRELBQ, A64BQT, A64BQ, A14BQT, A14BQ, BMWNDER, TURBSPD, TWJIREL, &
        APLTRBL, ARTURBL, AITURBL, TNJIREL, APLTRBS, ATURB, ARTURBS, ARTURB, AITURBS, AITURB, &
        APLTURB, TJTTRK, AIJIT, APLJIT, AJIT, ARJIT, FHI2, RSS, THLOS, CORJT, TJTOT, TTOTAL, &
        AITOTT, AITOTS, ACONTO, SMAXNTB, AVGB4, ARVACM, RCTRB4, YMAX, YBAR, XBAR, XMAX, BUCRAD, &
        POWBUCI, CORTURB, FLND, RFNL, TEMP, ALPEXT, CN0, OM1SQ, T1, OMEGAFL, RAT, F, OM0SQ, &
        OM0, Z1, T0, Z1T, AZ1T, Q1, ZZ1T, AZZ1T, Q2, ST, OMTQ, DX, DX2, CK, CKDEX, CK6, TSEP, &
        AVEFACT, HEIGHTF, HEIGHTZ, ZF, ZB, ALPSS, ALPSSTH, ALPZP, ALPSP, Z, AZ, ALPZZTH, SENSE, &
        PERCENT, FWITCH, C1T0, TFRT, SFRT, Q2C, Q1C, DUM, FVV, THW0, GTOTAL, GZ, DELG, DG, CG, &
        FMIN, PISQDG, DF, AREAF, AREAX, C0T0, TBCK, SBCK, AZZ, ASINH, CT0FRNT, SINHCT, DRPH, &
        DNPH, ZFRT, VVZ, HOLD, DHT, DNHT, DIFRG, DZB, HOLDF, DHTF, DNHTF, DIFRGF, DZF, ETAMZ, &
        P0Z, TAUZ, ALPSTHP, ALPZTHP, HIGH, HIGHF, ZINC, ZINCF, SUM1, SUM2, SUM3, SUM4, SUM5, &
        SUM6, SUM7, SUM8, ALPZC, ALPZCF, ALPZW, ALPZWF, ALPS, ALPSF, VZ, S127, SIGMAZ, APOV, &
        TEMPV, ALPZ, SIGMAEF, AFZ, AFAZ, EALPZTH, ZZ1, ZT, ZTSQ, OMSQ, OM, AZZ1, AZT, AZTSQ, &
        ATZ, ATZSQ, AOMSQ, AOM, CTCT, CTCTN, CKFAC, CKNUM, CKNUMCW, EXPLAMD, XSHIF, DELTAT, &
        ALTAIR, SIGMAP, TPS, CORCT, PMAX, XPMAX, YPMAX, PMAXOLD, ZMAX, ZRANGE, RELI, POWMAXR, &
        XLOC, YLOC, XILRG, UUSMIN, UUSMAX, UUSSCALE, AREA, SIGMAX, SIGMAY, BASE, PXI, PYJ, UIJ, &
        HIX, HIY, HEIGHT, HEIGHTX, HEIGHTY, OMCORT, OMGTB, CHANGE, DXCHNG, ZXBAR, ZYBAR, &
        OMCORTP, OMGTBC, CHANGEC, OMCORTC, XBARC, YBARC, CHANOLD, AREAOLD, DCHANGE, ZBE4, &
        AREA0, CHAREA, CHECK, VTAU, PMAXI, VTAUP, VZI, OMCORTI, OMF1, RF1, PHIF1, TILTX, TILTY, &
        FDMIN, ADJUST, G, OMGOLD, RF2, YYY, ZZ1F2, ZTF2, ZTSQF2, TZ1F2, TZSQF2, OMSQF2, OMF2, &
        PHIF2, DIFANG, DIFANGY, DCURVE, DPHI, RWAIST, XILGB, ZCT, FALT, DEAL, ALT328, SIMP, &
        ABSLOS, DIFLOS, ATOTAL0, ELEVANG, XILRGP, OVLAP, TPULS, EPULSE, TF, EF, TRATIO, &
        RELCHGI, RHOTMP, SPDFAC, WFSQ, DIFLOST, CPTOT, RSCALE, XSQ, Y, YSQ, R, EPERCT1, DA, &
        ACONT, EPERCT2, ACONT2, SLOPMAX, AR, AVGIRAD, RENCTR, ATOTAL1, ABLOOM, ATOTAL2, XIREL, &
        ABLOOMI, AITOTTB, AITOTSB, ARBLOM, ARTOTM, ARTOTS, TMP, PADJM, PADJS, XILRG1M, XILRG1S, &
        PIADJM, PIADJS, XILRG2M, XILRG2S, XILRG3M, XILRG3S, XAVG1S, XAVG1M, POWBUC, XMNTB1, &
        XMWTB1, XANTB1, XAWTB1, XMNTB2, XMWTB2, XANTB2, XAWTB2, XMNTB3, XMWTB3, XANTB3, XAWTB3, &
        DIF, AMAX, AMIN, PX(65), D2(65), FX(65), XP1(40), YP1(40), XP2(40), YP2(40), AAA(65), &
        HH(65), PXF(65), COOL(200), PXF2(65), B(40), XP3(40), YP3(40), XP4(40), YP4(40)
   EXTERNAL CO3, WAT, FELINE
   SAVE
   DATA (JMODEL(I,1),I=1,4)/'(PROP WA','VELENGTH',' SCALED ','ONLY)   '/
   DATA (JMODEL(I,2),I=1,4)/'(SIMPLE ','RSS APPR','OACH)   ','        '/
   DATA (JMODEL(I,3),I=1,4)/'(MTF SPR','EAD ON L','AST PLAN','E)      '/
   DATA (JMODEL(I,4),I=1,4)/'(DETAILE','D HIGH F','REQUENCY',')       '/
   DATA (JMODEL(I,5),I=1,4)/'(PROP AN','D PHASE ','WVLNGTH ','SCALED) '/
   !
   ! ===  MAIN PROPAGATION ROUTINE  ===
   !
   !
   ! ===  INITIALIZE SOME PARAMETERS USED LATER  ===
   ZTEMP=0.
   XBTOTAL=0.
   YBTOTAL=0.
   ALFAX=0.
   ALFAY=0.
   NN(1)=64
   NN(2)=64
   CPXI=CMPLX(0.0,1.0)
   NL = NN(1) + 1
   NUMBER=1
   K=0
   NFLAG=0
   ZTOTAL=ZEND
   RHO0=RHO
   PI=3.1415927
   NMET=10.
   DTR=PI/180.
   NPNT=40
   IDB=6
   JDB=6
   KDB=6
   LDB=21
   ICASE=ICASE+1
   BRKDNI=.4E12
   SQ2=SQRT(2.0)
   PI4=PI/4.0
   PGAMMA=1.4
   FOCUS=1.
   XMTF = 3.279
   XKW = 1.E-7
   XCM = 100.
   XCM2=XCM*XCM
   XMW = 1.E+6
   RELENEG=.14
   CORDANG=0.
   CORANGY=0.
   ALPZZ=0.
   Z11=0.
   Z11TH=0.0
   GAM=PGAMMA
   !
   !
   !
   !        ===== CONVERT PRESSURE IN MILLIBARS TO NEWTONS/SQ METER ====
   !
   PP0=PP0*100.
   !
   !
   ! ===  BEGIN INITIALIZING COMPUTATIONAL GRID VALUES ===
   !
   RZERO=(RADIN/BEAMSZ)**2*2.
   RONE=(RADOUT/BEAMSZ)**2*2.
   ERZERO=EXP(-RZERO)
   ERONE=EXP(-RONE)
   RONE1=RONE+1.
   RZERO1=RZERO+1.
   NLM=NL-1
   NLP=NL+1
   NLH=NL/2+1
   XB=0.
   YB=0.
   !
   ! ===  DETERMINE COORDINATE GRID SIZE AT INPUT PLANE  ===
   !
   CALL OMEGAI(PX,RADOUT,RADIN,BETA,NLM,NL,NLP,ZEND,FL,OMEGA1,XB,YB)
   IF(ABS(XB/RADOUT).LT..001)XB=0.
   IF(ABS(YB/RADOUT).LT..001)YB=0.
   WRITE(6,500)XB,YB
   !
   ! ===  THESE ARE THE IRRADIANCE CENTROIDS OF INPUT BEAM  ===
   !
   ANGLX=XB/FL
   ANGLY=YB/FL
   SPOTSZ=OMEGA1
   !
   ! ===  SCALE WAVELENGTH IF THIS BEAM QUALITY APPROACH  ===
   ! ===  IS TO BE USED                                   ===
   !
   WAVE=WAVE*RATIO
   WAVEP=WAVE
   !
   OMEGAST=OMEGA1
   ! ******************************************************************
   ! ===  COMPUTE THE IREL VALUES FOR EVERYTHING  ===
   ! ===  EXCEPT THERMAL BLOOMING                 ===
   !
   ! ******************************************************************
   !
   ! PLOT INPUT PROFILE
   DIA=2.*RADOUT
   IF(BEAMSZ.GT.0.AND.BEAMSZ.LT.RADOUT)DIA=2.*BEAMSZ
   !
   DO I=1,NL
      PX(I)=-DIA/2.0+(I-1)*DIA/NLM
   END DO
   !
   CALL PROFILE(PX,NL,NLM,FL,FL,XB,YB)
   XILG=0.
   DO I=1,NLM
      DO J=1,NLM
         UUS(I,J)=A(I,J)*CONJG(A(I,J))
         IF (XILG.GT.UUS(I,J)) CYCLE
         XILG=UUS(I,J)
      END DO
   END DO
   CALL PLOTI(NL,NL,XILG,.1*XILG)
   !
   !
   !                     **********
   !
   ! COMPUTE IDEAL FARFIELD IRRADIANCE WITHOUT JITTER OR TURBULENCE
   !
   CALL WAVSCAL(S1,D2,PX,NLP,NL,NLM,NLH,NN,0.,ZEND,FL,PI,CORRECT,OMEGAF,4,OMEGA1,0.,0.)
   PMAXVAC=PMAXNTB
   !
   ! COMPUTE 64 PERCENT ENERGY CONTOUR AREA TOTAL
   !
   EPERCT=1.-EXP(-1.)
   CALL ECONT(CITOT,(PX(3)-PX(2))**2,PMAXNTB,NL,EPERCT,ACONTOO,NT10)
   !
   ! COMPUTE 14 PERCENT IRRADIANCE CONTOUR AREA
   !
   CALL CONTAVG(1.,1.,1.,CITOT, ARV,DUM1,RELENEG,DUM2,(PX(3)-PX(2))**2,NLM,PMAXNTB)
   WRITE(6,715)
   CALL PLOTI(NL,NL,PMAXNTB,.1*PMAXNTB)
   !
   !
   !                     **********
   IF(BLOSS.NE.1..AND.(NRSS.EQ.3.OR.NRSS.EQ.4))STOP &
        'BEAM QUALTY LOSS AND BOUNDARY LOSS ARE INCOMPATIBLE'
   ! IF(RATIO.NE.1..AND.NRSS.EQ.(3.OR.4)) STOP'NARROW ANGLE SCATTERING
   IF(RATIO.NE.1..AND.((NRSS.EQ.3).OR.(NRSS.eq.4))) STOP 'NARROW ANGLESHOULD NOT BE USED'
   !
   !          IF CORRELATION LENGTH IS UNDEFINED, ASSUME THE FOLLOWING.
   !
   IF(CORRL.EQ.0.) CORRL=DIA/5.
   !
   ! IF NARROW ANGLE SCATTERING IS SPECIFIED AS WAVELENGTH SCALING,
   ! MAKE THE OTHER BQ FACTOR(TMSDLT) VERY WIDE ANGLE
   !
   IF((NRSS.NE.3).AND.(NRSS.NE.4).AND.(RATIO.NE.1)) CORRL=DIA/20.
   !
   !          INITILIZE BQ PARAMETERS
   !
   CALL BQPARDF(NLM,XB,YB,NN,FX,D2,PX,DSIGFX,PNOBQ,S1)
   !
   !          IF DETAILED BQ MODEL IS TO BE USED, DETERMINE PERTINENT
   ! PARAMETERS IF THEY AR NOT SPECIFIED.
   IF( WAVESBQ.NE.0..AND.TMSDFLT.NE.0.) STOP 'BQ PARAMETERS POORLY DEFINED'
   !
   !          IF WAVESBQ IS SPECIFIED,DETERMINE CORRESPONDING TMSDFLT.
   !
   IF(WAVESBQ.NE.0.) CALL BQIREL(NLM,FX,DSIGFX,REL,PNOBQ)
   IF(WAVESBQ.NE.0.)TMSDFLT=SQRT(1./REL)
   !
   !          IF WAVESBQ IS NOT SPECIFIED, USE TMSDFLT TO DETERMINE IT.
   !
   IF(WAVESBQ.EQ.0.) CALL DETWAVE(NLM,FX,DSIGFX,PNOBQ)
   VARBQ=4.*PI**2*WAVESBQ**2
   !
   !          COMPUTE FARFIELD ARRAY INCLUDING BQ DISTORTION
   !
   CALL BQMTF(NL,NLM,D2,ZEND)
   AREAT=DSIGFX**2
   NUMBER=0
   CALL FIT(NN,NLM,S1,-1,AREAT)
   NUMBER=1
   DO I=1,NLM
      DO J=1,NLM
         UUS(I,J)=REAL(A(I,J))
      END DO
   END DO
   PBQ=SEARCH(NLM)
   !
   !
   !        COMPUTE IREL DETERMINED AREA INCREASE
   !
   AIRELBQ=ACONTOO*(TMSDFLT**2-1.)
   !
   !        COMPUTE 64 PERCENT ENERGY CONTOUR AREA
   !
   EPERCT=1.-EXP(-1.)
   CALL ECONT(CITOT,(PX(2)-PX(1))**2,PBQ ,NL,EPERCT,A64BQT,NT10)
   ! ''' AREA INCREASE IS'''
   A64BQ=A64BQT-ACONTOO
   !
   !        COMPUTE 14 PERCDNT IRRADIAN CONTOUR AREA
   !
   CALL CONTAVG(1.,1.,1.,CITOT,A14BQT,DUM1,RELENEG,DUM2,(PX(2)-PX(1))**2,NLM,PBQ)
   ! ''' AREA INCREASE IS'''
   A14BQ=A14BQT-ARV
   WRITE(6,720)
   CALL PLOTI(NL,NL,PBQ,.1*PBQ)
   !
   IF((NRSS.EQ.1).OR.(NRSS.EQ.2).OR.(NRSS.EQ.5)) VARBQ=0.0
   !
   !                     **********
   !
   !                     **********
   !
   ! COMPUTE FARFIELD IRRADIANCE FOR TOTAL TURBULENCE EFFECT ALONE
   !
   ! COMPUTE TURBULENCE PARAMETERS AT TARGET PLANE
   !
   CALL TURB(ALTTGT,ALTTRNS,RHO0,ZEND,WAVE,BMWNDER,TURBSPD,ADAP)
   BMTURB=BMWNDER/SQRT(2.)/ZEND
   !
   CALL WAVSCAL(S1,D2,PX,NLP,NL,NLM,NLH,NN,0.,ZEND,FL,PI,CORRECT, OMEGAF,0,OMEGA1,0.,0.)
   TWJIREL=1./CORRECT**2
   !
   ! COMPUTE LONG TERM TURBULENCE 64 PERCENT ENERGY CONTOUR AREA
   !
   CALL ECONT(CITOT,(PX(3)-PX(2))**2,PMAXNTB,NL,EPERCT,APLTRBL,NT10)
   !
   ! COMPUTE 14 PERCENT IRRADIANCE CONTOUR AREA
   !
   CALL CONTAVG(1.,1.,1.,CITOT,ARTURBL,DUM1,RELENEG,DUM2,(PX(3)-PX(2))**2,NLM,PMAXNTB)
   !
   ! COMPUTE IREL DETERMINED AREA INCREASE
   !
   AITURBL=ACONTOO*(CORRECT**2-1.)
   WRITE(6,725)
   CALL PLOTI(NL,NL,PMAXNTB,.1*PMAXNTB)
   !
   !
   !                     **********
   !
   ! COMPUTE FARFIELD IRRADIANCE FOR SHORT TERM TURBULENCE EFFECT
   ! ONLY(IE,NO BEAM WANDER)
   !
   CALL WAVSCAL(S1,D2,PX,NLP,NL,NLM,NLH,NN,BMTURB,ZEND,FL,PI,CORRECT, OMEGAF,0,OMEGA1,0.,0.)
   TNJIREL=1./CORRECT**2
   !
   ! COMPUTE SHORT TERM TURBULENCE 64 PERCENT ENERGY CONTOUR AREA
   !
   CALL ECONT(CITOT,(PX(3)-PX(2))**2,PMAXNTB,NL,EPERCT,APLTRBS,NT10)
   ! AREA INCREASE IS ----
   ATURB=APLTRBL-ACONTOO
   IF(ADAP.EQ.0)ATURB=APLTRBS-ACONTOO
   !
   ! COMPUTE 14 PERCENT IRRADIANCE CONTOUR AREA
   !
   CALL CONTAVG(1.,1.,1.,CITOT,ARTURBS,DUM1,RELENEG,DUM2,(PX(3)-PX(2))**2,NLM,PMAXNTB)
   ! AREA INCREASE IS-----
   ARTURB=ARTURBL-ARV
   IF(ADAP.EQ.0.) ARTURB=ARTURBS-ARV
   !
   ! COMPUTE IREL DETERMINED AREA INCREASE
   !
   AITURBS=ACONTOO*(CORRECT**2-1.)
   !
   AITURB=AITURBL
   IF(ADAP.EQ.0.) AITURB=AITURBS
   !
   !
   WRITE(6,730)
   CALL PLOTI(NL,NL,PMAXNTB,.1*PMAXNTB)
   IF (.NOT. (ADAP.EQ.1..OR.ADAP.EQ.0.)) THEN
      !
      !                     **********
      !
      ! COMPUTE FARFIELD IRRADIANCE FOR RESIDUAL TURBULENCE ONLY
      !
      CALL WAVSCAL(S1,D2,PX,NLP,NL,NLM,NLH,NN,BMTURB*SQRT(1.-ADAP),ZEND,FL,PI,CORRECT,OMEGAF,0, &
           OMEGA1,0.,0.)
      !
      ! COMPUTE IREL DETERMINED AREA INCREASE
      !
      AITURB=ACONTOO*(CORRECT**2-1.)
      !
      ! COMPUTE RESIDUAL TURBULENCE 64 PERCENT ENERGY CONTOUR AREA
      !
      CALL ECONT(CITOT,(PX(3)-PX(2))**2,PMAXNTB,NL,EPERCT,APLTURB,NT10)
      !
      ! AREA INCREASE IS-----
      ATURB=APLTURB-ACONTOO
      !
      ! COMPUTE 14 PERCENT IRRADIANCE CONTOUR AREA
      !
      CALL CONTAVG(1.,1.,1.,CITOT, ARTURB,DUM1,RELENEG,DUM2,(PX(3)-PX(2))**2,NLM,PMAXNTB)
      ! AREA INCREASE IS-----
      ARTURB=ARTURB-ARV
      WRITE(6,740)
      CALL PLOTI(NL,NL,PMAXNTB,.1*PMAXNTB)
   END IF
   !
   !
   !
   !                     **********
   !
   ! COMPUTE FARFIELD IRRADIANCE FOR JUST TRACKER JITTER EFFECTS ALONE
   !
   CALL WAVSCAL(S1,D2,PX,NLP,NL,NLM,NLH,NN,THETAJ,ZEND,FL,PI,CORRECT, OMEGAF,4,OMEGA1,0.,0.)
   TJTTRK=1./CORRECT**2
   !
   ! COMPUTE IREL DETERMINED AREA INCREASE
   !
   AIJIT=ACONTOO*(CORRECT**2-1.)
   !
   ! COMPUTE JITTER 64 PERCENT ENERGY CONTOUR AREA
   !
   CALL ECONT(CITOT,(PX(3)-PX(2))**2,PMAXNTB,NL,EPERCT,APLJIT,NT10)
   ! AREA INCREASE IS-----
   AJIT=APLJIT-ACONTOO
   !
   ! COMPUTE 14 PERCENT IRRADIANCE CONTOUR AREA
   !
   CALL CONTAVG(1.,1.,1.,CITOT, ARJIT,DUM1,RELENEG,DUM2,(PX(3)-PX(2))**2,NLM,PMAXNTB)
   ! AREA INCREASE IS-----
   ARJIT=ARJIT-ARV
   !
   ! CONVERT TO A 2-SIGMA-P JITTER
   !
   FHI2=THETAJ*1.414
   RSS=FHI2**2+BMWNDER**2*ADAP/ZEND**2
   !
   ! CONVERT BACK TO A 1-SIGMA-LOS JITTER
   !
   THLOS=SQRT(RSS/2.)
   WRITE(6,745)
   CALL PLOTI(NL,NL,PMAXNTB,.1*PMAXNTB)
   !
   !                     **********
   !
   ! COMPUTE FARFIELD IRRADIANCE FOR TRACKER JITTER AND BEAM WANDER
   ! DUE TO TURBULENCE
   !
   CALL WAVSCAL(S1,D2,PX,NLP,NL,NLM,NLH,NN,THLOS,ZEND,FL,PI,CORJT,OMEGAF,NRSS,OMEGA1,0.,0.)
   TJTOT=1./CORJT**2
   !
   !
   !                     **********
   !          COMPUTE FARFIELD IRRADIANCE DUE TO TRACKER JITTER PLUS
   ! BEAM QUALITY PLUS TURBULENCE WITH WHATERVER ADAP CORRECTION THERE IS
   ! FOR TURBULENCE BEAM WANDER.
   !
   ! ASIDE FROM EXTINCTION LOSSES, THIS IS WHAT THE BEAM WOULD BE
   ! IF THERE WERE NO THERMAL BLOOMING.
   !
   CALL WAVSCAL(S1,D2,PX,NLP,NL,NLM,NLH,NN,THLOS,ZEND,FL,PI,CORRECT,OMEGAF,10,OMEGA1,0.,0.)
   TTOTAL=1./CORRECT**2
   !
   ! COMPUTE ACCUMULATED AREAS BASED ON IREL AREAS
   !
   !          TOTAL INTEGRATED EFFECT
   AITOTT=ACONTOO*(CORRECT**2-1.)+ACONTOO
   !          SEPARATE EFFECTS ADDED TOGETHER
   AITOTS=AIJIT+AITURB+AIRELBQ+ACONTOO
   !
   !
   !        CALCULATE 64 PERCENT ENERGY CONTOUR AREAS
   !
   EPERCT=1.-EXP(-1.)
   CALL ECONT(CITOT,(PX(3)-PX(2))**2,PMAXNTB,NL,EPERCT,ACONTO,NT10)
   CALL ECONTP(CITOT,(PX(3)-PX(2))**2,PMAXNTB,NL,XP1,YP1,NPNT)
   !
   ! COMPUTE SLOPE DETERMINED MAXIMUM IRRADIANCE
   !
   CALL SLOPEI(ACONTO,PX,NLM,SMAXNTB,1.,1.,1.,0.,0.,CITOT, XP2,YP2,NPNT)
   !
   ! COMPUTE AVERAGE IRRADIANCE BASED ON THE 14 PERCENT IRRADIANCE
   ! CONTOUR
   !
   CALL CONTAVG(1.,1.,1.,CITOT,ARVACM,AVGB4,RELENEG,RCTRB4,(PX(2)-PX(1))**2,NLM,PMAXNTB)
   !
   !
   !          COMPUTE THE POWER CONTAINED IN A BUCKET OF RADIUS BUCRAD
   ! LOCATED AROUND THE FARFIELD CENTROID.
   !
   CALL CENTRO(XBAR,YBAR,XMAX,YMAX,PX,NL)
   BUCRAD=WAVEP*ZEND/DIA
   CALL BUCPOW(PX,NL,NLP,BUCRAD,XBAR,YBAR,POWBUCI)
   WRITE(6,750)
   CALL PLOTI(NL,NL,PMAXNTB,.1*PMAXNTB)
   !
   !
   !                     **********
   !
   ! SCALE VAVELENGTH IF THIS BEAM QUALITY EFFECT IS TO BE USED
   !
   IF(NRSS.EQ.1.OR.NRSS.EQ.5) WAVE=WAVE*CORJT
   !
   !        ADJUST THE FAR FIELD VACUUM SPOT ESTIMATE BY THE SCALED
   ! WAVE LENGTH IF NRSS EQUALS 1 OR 5.
   !
   IF(NRSS.EQ.1.OR.NRSS.EQ.5) OMEGAF=OMEGAF*CORJT
   !
   IF (NRSS.EQ.5) WAVEP=WAVE
   CORTURB=SQRT(TJTOT/TTOTAL)
   IF(NRSS.EQ.2.OR.NRSS.EQ.3.OR.NRSS.EQ.4) CORTURB=1.
   FLND=FL
   RFNL=PI*OMEGA1**2/WAVEP
   IF (ZEND.GT.RFNL.AND.RFNL.LT.FL) FLND=RFNL
   TEMP = (TMSDFLT * CORTURB * BLOSS) **2
   IF(NRSS.EQ.3.OR.NRSS.EQ.4)TEMP=1.
   ALPEXT=ALOG(TEMP)/FLND
   !
   ! ===  INITIALIZE SOME MORE PARAMETERS  ===
   !
   CN0=1.+PETAM
   OM1SQ=OMEGA1*OMEGA1
   !
   ! ===   CALCULATE FOCAL LENGTH OF COORDINATE SYSTEM   ===
   !
   T1=(PI*CN0*OM1SQ)/WAVE
   OMEGAFL=CN0*WAVE*FL/(PI*OMEGA1)
   RAT=(OMEGAF/OMEGAFL)**2
   IF(RAT.LT.1.)RAT=1.
   IF (RAT.EQ.0) RAT=1.
   F=T1*((T1*FL+FL**2*SQRT(RAT-1))/(T1**2+FL**2*(1-RAT)))
   IF (BEAMSZ.LT.RADOUT/2) F=FL
   IF (NUPDATE.EQ.1) F=FL
   WRITE (6,49) F
   !
   !       ===   CALCULATE MINIMUM WAIST OF COORDINATE SYSTEM AND IDEAL
   !                   LASER BEAM   ===
   !
   OM0SQ=OM1SQ/(1.+(T1/F)**2)
   OM0=SQRT(OM0SQ)
   !
   !       ===   CALCULATE DISTANCE FROM TRANSMITTER PLANE TO RESPECTIVE
   !                   MINIMUM WAISTS   ===
   !
   Z1=F/(1.+(F/T1)**2)
   !
   !       ===   CALCULATE Z COORDINATE TRANSFORMATION CONSTANTS, Q1,Q2,CT1
   !
   T0=PI*CN0*OM0SQ/WAVE
   Z1T=Z1/T0
   AZ1T=ABS(Z1T)
   Q1=(Z1T/AZ1T)*ALOG(AZ1T+SQRT(AZ1T**2+1.))
   ZZ1T=(ZEND-Z1)/T0
   AZZ1T=ABS(ZZ1T)
   Q2=(ZZ1T/AZZ1T)*ALOG(AZZ1T+SQRT(AZZ1T**2+1.))
   ST=(EXP(Q2)-EXP(-Q2))/2.
   Q2=Q2+Q1
   OMTQ=OM0SQ/(T0*Q2)
   !
   !       ===   CALCULATE TRANSVERSE MESH SPACING PARAMETERS   ===
   !
   DX=2.*BETA/(NL-1)
   DX2=DX/2.
   !
   !       ===   ADDITIONAL CONSTANTS TO BE USED LATER   ===
   !
   CK=2.*PI/WAVE
   CKDEX=2.*PI/WAVEP
   CK6=.5*CK*CN0
   NUMPLS=RATE
   TSEP=1.0/NUMPLS
   AVEFACT=1.
   IF (TSEP.GT.TPULSE) AVEFACT=TPULSE/TSEP
   IF (TSEP.GT.TPULSE) THEN
      IF(IDB.NE.0)WRITE(IDB,78)CITOT
      CITOT=CITOT*TSEP/TPULSE
      IF(IDB.NE.0)WRITE(IDB,79)CITOT,CITOT*TPULSE
   END IF
   !
   ! ===  INITIALIZE CONSTANTS TO BE USED LATER IN THE STEP BY  ===
   ! ===  STEP PROPAGATION ALGORITHM                            ===
   !
   HEIGHTF=ALTTRNS
   HEIGHTZ=ALTTRNS
   ZF=0.
   ZB=0.
   ALPSS=0.
   ALPSSTH=0.
   ALPZP=0.
   ALPSP=0.
   Z=0.
   AZ=0.
   NFGBETA=0
   KZEND=0
   ALPZZ=0.
   ALPZZTH=0.
   NSEG=0
   SENSE=.0025
   PERCENT=1.
   FWITCH=FL*PERCENT
   C1T0=0.
   TFRT=0.
   SFRT=0.
   Q2C=Q2
   Q1C=Q1
   !
   ! ==  SAVE THE WIND ROTATION ANGLE FOR Z=0.   ===
   !
   DUM=FVV(Z)
   THW0=THWND
   !
   !       ===   CALCULATE Z STEP SIZE   ===
   !
9253 CONTINUE
   NSEG=NSEG+1
   ZEND=RANGE*SEG(NSEG)
   NSTPSIZ=NSTP(NSEG)
   K=K-1
   GTOTAL=ATAN2((ZEND-Z1)/T0,1.)-ATAN2(-Z1/T0,1.)
   GZ=ATAN2((AZ-Z1)/T0,1.)-ATAN2(-Z1/T0,1.)
   DELG=GTOTAL-GZ
   DG=DELG/NSTPSIZ
   CG=TAN(DG)
   KZEND=KZEND+NSTPSIZ
   !
   !
   !       ===   REUSABLE QUANTITIES FOR FIELD CALCULATIONS,THERMODYNAMIC
   !                   CALCULATIONS AND TRANSVERSE MESH POSITIONS   ===
   !
   DO I=1,NL
      AAA(I)=(I-1)*DX-BETA
      HH(I)=-AAA(I)**2
   END DO
   FMIN=.5/DX
   PISQDG=PI*PI*DG
   DF=1./(2.*BETA)
   DO I=1,NL
      FX(I)=(I-1)*DF-FMIN
      T(I)=CEXP(CPXI*PISQDG*FX(I)**2)
   END DO
   AREAF=DF*DF
   AREAX=DX*DX
   !
   ! ******************************************************************
   ! ******            LOOP ON Z-PLANES                    ************
   ! ******************************************************************
   !
   !
   !       ===   MAIN LOOP IN Z PLANES   ===
   !
4  CONTINUE
   K=K+1
   IF(K.GT.KZEND.AND.NSEG.LT.NSEGMAX) GO TO 9253
   IF (.NOT. (K.GT.KZEND.AND.NSEG.EQ.NSEGMAX)) THEN
      !
      Z=AZ
      C0T0=C1T0
      TBCK=TFRT
      SBCK=SFRT
      ST=(Z-Z1)/T0
      AZ=(CG+ST)/(1-CG*ST)*T0+Z1
      IF (K.EQ.0) AZ=0.
      AZZ=(AZ-Z1)/T0
      ASINH=ALOG(AZZ+SQRT(AZZ**2+1.))
      C1T0=ASINH
      CT0FRNT=(C1T0+C0T0)*.5
      IF (K.EQ.0) CT0FRNT=C1T0
      SINHCT=SINH(CT0FRNT)
      TFRT=ATAN2(SINHCT,1.)
      DRPH=(TFRT-TBCK)
      SFRT=.25*SINH(2.*CT0FRNT)+CT0FRNT*.5
      SFRT=CT0FRNT
      DNPH=(SFRT-SBCK)
      ZFRT=T0*SINHCT+Z1
      !
      VVZ=FVV(Z)
      !
      ! ===   CHECK TO SEE IF RANGE DEPENDENT FUNCTIONS SHOULD
      !            BE EVALUATED AGAIN   ===
      !
      !
      ! CENTER EVALUATION OF DATA ON BACK PLANE
      !
      ZB=ZF
      ZF=SINHCT*T0+Z1
      HOLD=HEIGHTZ
      HEIGHTZ=ALTTRNS+ZF*(ALTTGT-ALTTRNS)/RNGMOS
      DHT=HEIGHTZ-HOLD
      DNHT=DHT/NMET
      DIFRG=(ZF-ZB)/NMET
      DZB=(ZF-ZB)/NMET
      !
      ! INTEGRATE ABSORPTION UP TO FRONT PLANE
      !
      HOLDF=HEIGHTF
      HEIGHTF=ALTTRNS+AZ*(ALTTGT-ALTTRNS)/RNGMOS
      DHTF=HEIGHTF-HOLDF
      DNHTF=DHTF/NMET
      DIFRGF=(AZ-Z)/NMET
      DZF=(AZ-Z)/NMET
      ETAMZ=PETAM
      P0Z=PP0
      TAUZ=PTAU
      ALPZZTH=ALPZZ
      ALPSSTH=ALPSS
      ! ABSORPTION AND SCATTERING FOR THE BACK PLANE COMPUTATIONS
      ALPSTHP=ALPSP
      ALPZTHP=ALPZP
      HIGH=HOLD+DNHT/2.
      HIGHF=HOLDF+DNHTF/2.
      ZINC=ZB+DZB/2.
      ZINCF=Z+DZF/2.
      SUM1=0.
      SUM2=0.
      SUM3=0.
      SUM4=0.
      SUM5=0.
      SUM6=0.
      SUM7=0.
      SUM8=0.
      !
      ! INTEGRATE ABSORPTION BETWEEN PLANES
      !
      DO IN=1,NMET
         ALPZC=CO3(HIGH/3.2808)
         ALPZCF=CO3(HIGHF/3.2808)
         ALPZW=WAT(HIGH/3.2808)
         ALPZWF=WAT(HIGHF/3.2808)
         ALPS=FELINE(HIGH/3.2808)
         ALPSF=FELINE(HIGHF/3.2808)
         SUM1=SUM1+ALPZC
         SUM2=SUM2+ALPZW
         SUM7=SUM7+ALPS
         SUM3=SUM3+ALPSF
         SUM4=SUM4+ALPZCF
         SUM5=SUM5+ALPZWF
         ! COMPUTE EFFECTIVE ALPHA/VELOCITY
         VZ=FVV(ZINC)
         S127=SUM1+SUM2+SUM7
         TEMP=(ALPZC+ALPZW)*EXP(-(S127)*DZB-(ALPZP+ALPSP)-ALPEXT*ZINC)
         SUM6=SUM6+TEMP/VZ
         SUM8=SUM8+TEMP
         HIGH=HIGH+DNHT
         HIGHF=HIGHF+DNHTF
         !
         ! HIGH IS IN FEET
         !
         ZINC=ZINC+DZB
         ZINCF=ZINCF+DZF
      END DO
      ! ACCUMULATE ABSORPTION AND SCATTERING TO THERMAL BLOOMING PLANE
      ALPSP=SUM7*DIFRG+ALPSP
      ALPZP=(SUM1+SUM2)*DIFRG+ALPZP
      ALPZZ=(SUM4+SUM5)*DIFRGF+ALPZZ
      ALPSS=SUM3*DIFRGF+ALPSS
      SIGMAZ=0.
      ! CALCULATE EFFECTIVE APOV AND WIND SPEED AT Z
      IF (ZF.NE.ZB) THEN
         APOV=SUM6*DZB/(ZF-ZB)
         TEMPV=SUM8*DZB/(ZF-ZB)
         IF(SUM6.GT.0.) VVZ=SUM8/SUM6
      END IF
      !
      ! EVALUATE EFFECTIVE ABSORPTION COEFFICIENT CENTERED ABOUT BACK PLANE
      !
      IF(AZ.NE.Z)ALPZ=(SUM1+SUM2)*DIFRG/(ZF-ZB)
      IF(ALPZ.GT.0.) SIGMAZ=2.441*SUM1/(SUM1+SUM2)
      SIGMAEF=SIGMAZ*TAUZ
      !
      ! COMPUTE EFFECTIVE SCATTERING COEFFICIENT
      !
      AFZ=ALPEXT*Z+ALPSSTH
      AFAZ=ALPEXT*AZ+ALPSS
      IF(Z.GT.FLND) AFZ=ALPEXT*FLND+ALPSSTH
      IF(AZ.GE.FLND)AFAZ=ALPEXT*FLND+ALPSS
      EALPZ=EXP(-ALPZZ-AFAZ)
      EALPZTH=EXP(-ALPZZTH-AFZ)
      !
      !
      ! ===== CALCULATE COORDINATE ARRAYS FOR FRONT (PXF) AND BACK(PX)
      !               PLANES ========
      !
      ZZ1=Z-Z1
      ZT=ZZ1/T0
      ZTSQ=ZT**2
      OMSQ=OM0SQ*(1.+ZTSQ)
      OM=SQRT(OMSQ)
      AZZ1=AZ-Z1
      AZT=AZZ1/T0
      AZTSQ=AZT**2
      ATZ=T0/AZZ1
      ATZSQ=ATZ**2
      AOMSQ=OM0SQ*(1.+AZTSQ)
      AOM=SQRT(AOMSQ)
      DO I=1,NL
         PXF(I)=AOM*AAA(I)
         PX(I)=OM*AAA(I)
      END DO
      CTCT=(OMEGA1/OM)**2
      CTCTN=(OMEGA1/AOM)**2
      IF (K.EQ.0) CTCTN=CTCT
      !
      !          === CALCULATION OF IDEALIZED BEAM AT FIRST PLANE ========
      !
      IF (K.LT.1) THEN
         !
         CALL PROFILE(PX,NL,NLM,FL,F,XB,YB)
         IF(JDB.GT.0) WRITE(JDB,60)
      END IF
      !
      !
      !
      !
      ! ******************************************************************
      ! ******             THERMODYNAMICS                     ************
      ! ******************************************************************
      !
      IF (K.NE.0) THEN
         !
         ! P0Z=PNM((HIGHF+HIGH)/(2.*3.2808))
         P0Z=10.**(-6.5429E-5*(HIGHF+HIGH)/(2.*3.2808)+5.005)
         WRITE(6,3280)P0Z
         IF (ALPZ.GE.1.E-10) THEN
            IF (ABS(VVZ).LT.1.E-10) VVZ=1.E-10
            CKFAC=CK*CKDEX*OM0*OMEGA1**2*.5*CN0*ETAMZ*DNPH
            CKNUM=-ALPZ*(GAM-1.)/GAM*EALPZTH/P0Z
            CKNUMCW=-APOV*(GAM-1.)/GAM*DX2/P0Z
            CKNEW=CKNUMCW*OMEGA1**2/(OM)
            IF(TAUZ.GT.0.) EXPLAMD=EXP(-DX*OM/(TAUZ*VVZ))
            XSHIF=TSEP*VVZ
            DELTAT=TPULSE/OM
            IF (TSEP.GT.TPULSE) THEN
               NMAX=PX(NL)*1.334/XSHIF
               NMAX=NMAX+1
               IF (NMAX.LE.NMAXOLD.AND.K.GT.2.AND.THETASL.EQ.0.) GO TO 11
               NMAXOLD=NMAX
               IF (NMAX.GT.200) THEN
                  WRITE (6,50)
                  STOP
               END IF
               IF (NMAX.EQ.0) NMAX=1
               ALTAIR=ALTTRNS+Z*SIN(WO(2))
               PALPWAT=WAT(ALTAIR)
               PALPCO2=CO3(ALTAIR)
               SIGMAP=(PALPWAT-1.441*PALPCO2)/ALPZ
               DO II=1,NMAX
                  IF (SIGMAEF.NE.0) THEN
                     IF(TAUZ.GT.0.) TPS=II*TSEP/TAUZ
                     CORCT=1.-EXP(-TPS)
                     COOL(II)=SIGMAZ*CORCT+SIGMAP
                     CYCLE
                  END IF
                  COOL(II)=1.
               END DO
            END IF
11          CONTINUE
            !
            ! COMPUTE RHO AT RANGE Z
            !
            IF(NRSS.EQ.3.OR.NRSS.EQ.4) CALL TURB(ALTTGT,ALTTRNS,RHO0,Z,WAVEP, BMWNDER,TURBSPD, &
                 ADAP)
            IF(TSEP.GT.TPULSE)CALL PULSTHM(D2,YAR,S1,PX,NL,NLM,NLH,CKNUM,CKFAC,DELTAT,XSHIF, &
                 COOL,THETAJ,Z,NLP,NN,NRSS)
            IF(TSEP.LE.TPULSE)CALL CWTHM(THETAJ,Z,PX,NN,S1,D2,CKNUMCW,CKFAC,EXPLAMD,SIGMAEF, &
                 SIGMAZ,NL,NLM,NLH,NLP,NRSS)
            !
            GO TO 14
         END IF
         DO I=1,NL
            DO J=1,NL
               UUS(I,J)=0.
            END DO
         END DO
14       CONTINUE
         !
         !
         ! ******************************************************************
         ! ******            FIELD CALCULATION                   ************
         ! ******************************************************************
         !
         !
         CALL EXPAND(NL,HH,DRPH)
         CALL FHASE(NLM)
         CALL ZERO(NLM)
         CALL FIT(NN,NLM,S1,-1,AREAX)
         CALL PROP(T,NL,NLM)
         CALL FIT(NN,NLM,S1,+1,AREAF)
         !
         IF(CKNEW.GT.0.) CALL CHEC(NL,CKNEW,CKNUMCW,CKFAC)
      END IF
      !
      ! ******************************************************************
      ! ********   DATA ANALYSIS AND OUTPUT   ********************
      ! ******************************************************************
      !
      DO
         !
         !       ===   CALCULATE INTENSITIES   ===
         !
         DO I=1,NLM
            DO J=1,NLM
               UUS(I,J)=CONJG(A(I,J))*A(I,J)*CTCTN
            END DO
         END DO
         CALL ROW(NL,NLP)
         !
         ! BEAM COORDINATE DEFLECTION CALCULATION
         !
         ! WHEN NUPDATE=1, ZTEMP=XBTOTAL=YBTOTAL=0.
         !
         ZBAR=CORDANG*(AZ-ZTEMP)-ANGLX*(FL-AZ)+XBTOTAL
         ZBARY=CORANGY*(AZ-ZTEMP)-ANGLY*(FL-AZ)+YBTOTAL
         !
         !
         IF (NFLAG2.NE.1) THEN
            !
            !
            ! ===  INCLUDE TURBULENCE,JITTER AND BEAM QUALITY ON BEAM  ===
            ! ===  IRRADIANCE PROFILE IF AT FINAL PLANE                ===
            !
            IF(K.EQ.KZEND.AND.(NRSS.EQ.3.OR.NRSS.EQ.4).AND.NSEG.EQ.NSEGMAX) CALL TURB(ALTTGT, &
                 ALTTRNS,RHO0,ZEND,WAVEP,BMWNDER,TURBSPD,ADAP)
            IF(K.EQ.KZEND.AND.(NRSS.EQ.3.OR.NRSS.EQ.4).AND.NSEG.EQ.NSEGMAX)CALL MTFSPDZ(S1,PXF, &
                 THETAJ,NN,NL,NLM,NLH,NLP,ZEND,PI,D2,4)
            !
            ! IF NRSS EQUALS 3 OR 4 THEN THE WIDE ANGLE SCATTERING DUE TO
            ! TURBULENCE IS INCLUDED IN THE FINAL PROFILE.  THE NET ENERGY IN
            ! EITHER CASE IS STILL CITOT.
            !
            ! ===  A QUICK LOOK ANALYSES            ===
            !
            CALL ANLYZ(NL,NLP,PXF,PMAX,XPMAX,YPMAX)
            IF (K.EQ.0) PMAXOLD=PMAX
            IF (PMAXOLD.LT.PMAX) NNNFLAG=0
            IF (.NOT. (K.EQ.KZEND.AND.NSEG.EQ.NSEGMAX)) THEN
               IF (PMAXOLD.LE.PMAX) GO TO 20
               IF (NNNFLAG.EQ.1) GO TO 20
               NNNFLAG=1
               ZMAX=Z
               IF (KDB.NE.0) WRITE (KDB,51) ZMAX,PMAXOLD,XPMAX,YPMAX
               GO TO 20
            END IF
            ZRANGE=AZ
            IF (KDB.NE.0) WRITE (KDB,52) PMAX,XPMAX,YPMAX,ZRANGE
            RELI=PMAX*AVEFACT
            POWMAXR=RELI
            NSTFLG=0
            !
            !          LOCATE AND DEFINE  THE MAXIMUM IRRADIANCE IN FAR FIELD
            !
            XLOC=0.
            YLOC=0.
            XILRG=0.
            DO I=2,NLM
               DO J=2,NLM
                  IF (UUS(I,J).LT.XILRG) CYCLE
                  XILRG=UUS(I,J)
                  XLOC=PXF(I)
                  YLOC=PXF(J)
               END DO
            END DO
            IF (YLOC.NE.0) NSTFLG=1
20          CONTINUE
            PMAXOLD=PMAX
            !
            ! WRITE OUT THE INTENSITY ARRAY FOR LATER PLOTTING
            !
            IF (LDB.NE.0) THEN
               ! ENCODE(10,72,IWHWPN)ICASE
               write(25)UUS
               KDTYPE=100
               IF(K.NE.KZEND) KDTYPE=KDTYPE+K
               WRITE(LDB) KDTYPE,NLM,NLH,IWHWPN,NRSS,AZ,PX,PXF
               WRITE(*,*) KDTYPE,NLM,NLH,"CASE NO ",icase,NRSS,AZ,PX,PXF
               UUSmin=UUS(1,1)
               UUSmax=UUS(1,1)
               DO I=1,NLM
                  DO J=1,NLM
                     if(UUS(I,J) .gt. UUSmax)UUSmax=UUS(I,J)
                     if(UUS(I,J) .lt. UUSmin)UUSmin=UUS(I,J)
                  END DO
               END DO
               WRITE(LDB) ((UUS(I,J),I=1,NLM),J=1,NLM)
               write(19,*)"size= ",NLM,NLM,"  max and min",UUSmax,UUSmin
               uusscale=255/(UUSmax-UUSmin)
               DO I=1,NLM
                  write(19,1977)((int(uusscale*(UUS(I,J)-uusmin))),J=1,NLM)
               END DO
            END IF


         END IF
         !
         !       ===   TOTAL ENERGY CALCULATION CHECK   ===
         !
         AREA=0.0
         XBAR=0.0
         SIGMAX=0.0
         SIGMAY=0.0
         YBAR=0.
         BASE=(PXF(2)-PXF(1))**2
         DO I=2,NLM
            PXI=PXF(I)
            DO J=2,NLM
               PYJ=PXF(J)
               UIJ=UUS(I,J)
               HIX=PXI*UIJ
               HIY=PYJ*UIJ
               HEIGHT=UIJ
               HEIGHTX=PXI**2*UIJ
               HEIGHTY=PYJ**2*UIJ
               YBAR=YBAR+BASE*HIY
               SIGMAX=SIGMAX+BASE*HEIGHTX
               SIGMAY=SIGMAY+BASE*HEIGHTY
               XBAR=XBAR+BASE*HIX
               AREA=AREA+BASE*HEIGHT
            END DO
         END DO
         !
         ! THIS AREA IS REALLY THE ENERGY IN THE BEAM.  IT SHOULD BE
         ! APPROXIMATELY CITOT.
         !
         XBAR=XBAR/AREA
         YBAR=YBAR/AREA
         OMCORT=1.414*SQRT((SIGMAX/AREA-XBAR**2)+(SIGMAY/AREA-YBAR**2))
         OMGTB=1.414*SQRT((SIGMAX+SIGMAY)/AREA)
         CHANGE=(OMCORT-AOM)/AOM
         DXCHNG=PXF(2)-PXF(1)
         !
         ZXBAR=-ZBAR+XBAR
         ZYBAR=-ZBARY+YBAR
         !
         IF (NFLAG2.NE.1) THEN
            !        DETERMINE THE SIZE OF THE BEAM BASED ON HAL BREAUX AND
            ! LINCOLN LABS WEIGHTED AREA DEFINITION.
            !
            CALL BEAMRAD(PXF,NL,OMCORTP)
            !
            !
            ! THESE PARAMETERS ARE NOT USED IN THE PRESENT VERSION OF THE CODE.
            ! HOWEVER, NUMEROUS RESEARCHERS HAVE FOUND THAT THIS SPECIFICATION
            ! OF BEAM SIZE BETTER DESCRIBES THE ACTUAL SIZE OF THE BEAM,
            ! ESPECIALLY FOR COMPARISONTO EXPERIMENTAL DATA. AS A CHECK ON BEAM
            ! SIZE FOR GUARD BAND DETERMINATION, IT IS GENERALLY TOO SMALL.
            !
            OMGTBC=SQRT(OMCORTP**2+2.*(XBAR**2+YBAR**2))
            CHANGEC=(OMGTBC-AOM)/AOM
            !
            !        DETERMINE THE BEAM SIZE, AND BEAM DEFLECTIONS THAT ARE
            ! CONSISTANT WITH INTERGER GRID DISTANCES.
            !
            CALL UPDPARA(XBAR,YBAR,AOM,OMCORT,XBARC,YBARC,OMCORTC,NXBARC,NYBARC,PXF,NL)
         END IF
         !
         !
         !
         !       ===   CHECK TO SEE IF BEAM HAS GROWN TOO LARGE COMPARED TO
         !                  COORDINATE SYSTEM   ===
         !
         !
         IF (NFLAG2.EQ.1) THEN
            CHANOLD=CHANGE
            AREAOLD=AREA
            NFLAG2=0
            GO TO 4
         END IF
         IF (K.NE.0) THEN
            DCHANGE=(CHANGE-CHANOLD)/((AZ+Z)/2.-ZBE4)
            IF ((DCHANGE+SENSE*2.).LT.0..AND.OMGTB.LT.AOM) FOCUS=1.0
            IF (Z.GT.FWITCH.OR.DCHANGE.GT.SENSE) FOCUS=-1.0
         END IF
         CHANOLD=CHANGE
         ZBE4=(AZ+Z)/2.
         IF (K.EQ.0) ZBE4=0.
         IF (ABS(CHANGE).GT.COORUPD) NFLAG=1
         !
         IF (.NOT. (K.EQ.KZEND.AND.NSEG.EQ.NSEGMAX)) THEN
            IF(ABS(XBAR).LT.DXCHNG.AND.ABS(YBAR).LT.DXCHNG) GO TO 7900
            IF (NFLAG.EQ.1) GO TO 7900
            !
            !
            !        A COORDINATE UPDATE MAY BE INITIATED BY EITHER A SHIFT OF
            ! THE BEAM CENTROID OR AN EXPANSION OR COMPRESSION OF THE BEAM
            ! SIZE. FOR A BEAM SHIFT ONLY, THE GRID POSITIONS ARE SIMPLY
            ! SHIFTED A MULTIPLE OF THE GRID SPACINGS.
            !
            XBAR=XBARC
            YBAR=YBARC
            NFLAG=1
         END IF
7900     CONTINUE
         !
         ! IF UPDATE IS DUE TO BEAM SIZE CHANGE, USE EXACT GRID OMCORTC
         ! SPECIFICATION INSTEAD
         !
         IF(NFLAG.EQ.1) OMCORT=OMCORTC
         !
         ! IF UPDATE IS DUE TO BEAM MOTION, USE PRESENT BEAM COORDINATE
         ! SIZE IN ORDER TO AVOID INTERPOLATION.
         !
         IF(ABS(CHANGE).LT.COORUPD.AND.NFLAG.EQ.1) OMCORT=AOM
         !
         !       IF NUPDATE=1, PERFORM A COORDINATE UPDATE AT EVERY
         !       PLANE, BUT DONOT CHANGE COORDINATE BEAM SIZE.
         !
         IF (.NOT. (NUPDATE.EQ.0.OR.K.EQ.0)) THEN
            IF(K.EQ.KZEND.AND.NSEG.EQ.NSEGMAX) GO TO 7910
            NFLAG=1
            XBAR=XBARC
            YBAR=YBARC
            OMCORT=AOM
         END IF
7910     CONTINUE
         !
         IF (K.EQ.0) AREA0=AREA
         !
         !       ===   CHECK TO SEE IF ENERGY IS BEING CONSERVED   ===
         IF (K.EQ.0) AREAOLD=AREA
         CHAREA=(AREAOLD-AREA)/AREAOLD
         AREAOLD=AREA
         IF(ABS(CHAREA).GT..001.AND.K.NE.KZEND.AND.BETA.NE.3.)NFGBETA=1
         !
         !       IF UPDATE USES BEST FOCUS AND,TILT DONT CHANGE BETA
         !
         IF(NUPDATE.EQ.1) NFGBETA=0
         !
         CHECK=ABS((AREA-AREA0)/AREA)
         !
         !
         ! ===  PRINT PLANE INFORMATION =====
         VTAU=VVZ*TAUZ
         PMAXI=PMAX
         VTAU=VVZ*TAUZ
         VTAUP=VTAU/OMCORT
         IF (K.EQ.0) VZI=VVZ
         IF (K.EQ.0) OMCORTI=OMCORT
         IF (JDB.GT.0) WRITE (JDB,64) K,AZ,VVZ,OMCORT,ZXBAR,ZYBAR,XPMAX,PMAX,VTAUP
         IF(CHECK.GT..05) WRITE(6,53)
         IF(CHECK.GT..05)WRITE(6,6578)AREA
         IF(CHECK.GT..05) GO TO 44
         !
         !
         ! ===   COORDINATE UPDATE DECISIONS   ========
         !       ===   CHECK TO SEE IF A COORDINATE UPDATE SHOULD BE
         !                      PERFORMED   ===
         !
         IF(K.EQ.0)GO TO 4
         IF (NFGBETA.LE.0) THEN
            IF(NFLAG.EQ.0.OR.(K.EQ.KZEND.AND.NSEG.EQ.NSEGMAX)) GO TO 4
            NFLAG=0
            IF (NUPDATE.EQ.1) GO TO 200
         END IF
         IF (NFGBETA.NE.0) THEN
            BETA=BETA*1.1
            IF(BETA.GT.3.)BETA=3.
            DX=2.*BETA/(NL-1)
            DX2=DX/2.
            DO I=1,NL
               AAA(I)=(I-1)*DX-BETA
               HH(I)=-AAA(I)**2
            END DO
            FMIN=.5/DX
            DF=1./(2.*BETA)
            DO I=1,NL
               FX(I)=(I-1)*DF-FMIN
               T(I)=CEXP(CPXI*PISQDG*FX(I)**2)
            END DO
            AREAF=DF*DF
            AREAX=DX*DX
         END IF
200      CONTINUE
         NFLAG=0
         !
         !
         OMF1=AOM
         RF1=AZZ1*(1.+ATZSQ)
         PHIF1=ATAN2(AZT,1.)
         !
         !        REMOVE PART OF THE PHASE TILT FROM PHASE FRONT
         !
         TILTX=XBAR/AZ*CK
         TILTY=YBAR/AZ*CK
         IF(NUPDATE.EQ.1)CALL CORUPD(NLH,NL,PXF,FDMIN,0.,0.,-TILTX,-TILTY,1.)
         IF(NUPDATE.EQ.1) TILTX=0.
         IF(NUPDATE.EQ.1) TILTY=0.
         !
         !       ===   DETERMINE CHARACTERISTICS OF NEW COORDINATE SYSTEM   ===
         !
         ADJUST=1.0
         G=(OMCORT/OMEGA1)**2-(AZ/T1)**2
         IF (.NOT. (G.GT.0..AND.OMEGAST.EQ.OMEGA1.AND.NUPDATE.EQ.0)) THEN
            OMGOLD=OMEGA1
            OMEGA1=AZ*WAVE/(CN0*PI*OMCORT)
            IF (OMEGA1.LT.OMEGAST) OMEGA1=OMEGAST
            !
            IF(NUPDATE.EQ.1)CALL NUOMEGA(F,OMEGA1,OMCORTP,OMCORT,PXF,NL,WAVE,RF1,RF2,AZ,ALFAX, &
                 ALFAY,CN0)
            !
            OM1SQ=OMEGA1**2
            IF(NUPDATE.EQ.1)TILTX=ALFAX*CK
            IF(NUPDATE.EQ.1)TILTY=ALFAY*CK
            G=0.
            T1=PI*CN0*OM1SQ/WAVE
            IF (OMEGA1.EQ.OMEGAST) G=(OMCORT/OMEGA1)**2-(AZ/T1)**2
            ADJUST=OMGOLD/OMEGA1
            IF (KDB.LE.0) GO TO 25
            WRITE (KDB,54)
            WRITE (KDB,55) OMEGA1
         END IF
25       CONTINUE
         IF(NUPDATE.EQ.0)F=AZ*(1.+FOCUS*SQRT(G))/(1.-G)
         YYY=1.+(F/T1)**2
         Z1=F/YYY
         OM0SQ=OM1SQ*(F/T1)**2/YYY
         T0=F**2/T1/YYY
         OM0=SQRT(OM0SQ)
         Z1T=Z1/T0
         AZ1T=ABS(Z1T)
         Q1C=(Z1T/AZ1T)*ALOG(AZ1T+SQRT(AZ1T**2+1.))
         ZZ1T=(ZEND-Z1)/T0
         AZZ1T=ABS(ZZ1T)
         Q2C=(ZZ1T/AZZ1T)*ALOG(AZZ1T+SQRT(AZZ1T**2+1.))
         Q2C=Q2C+Q1C
         ZZ1F2=AZ-Z1
         ZTF2=ZZ1F2/T0
         ZTSQF2=ZTF2**2
         TZ1F2=T0/ZZ1F2
         TZSQF2=TZ1F2**2
         OMSQF2=OM0SQ*(1.+ZTSQF2)
         OMF2=SQRT(OMSQF2)
         !
         !       ===   DEVELOP APPROPRIATE TRANSFORMATION FUNCTIONS   ===
         !
         PHIF2=ATAN2(ZTF2,1.)
         RF2=ZZ1F2*(1.+TZSQF2)
         DIFANG=CK*XBAR/RF2-TILTX
         DIFANGY=CK*YBAR/RF2-TILTY
         !
         !        IF NUPDATE=1, COORDINATE TILT IS REFERENCED TO ACTUAL
         !        WAVE FRONT DIRECTION AT EACH PLANE
         !
         CORANGY=CORANGY-YBAR/AZ-ALFAY
         CORDANG=CORDANG-XBAR/AZ-ALFAX
         !
         !          STORE COORDINATE POSITION AT EACH UPDATE PLANE
         !
         IF (NUPDATE.EQ.1) THEN
            XBTOTAL=ZBAR-XBAR
            YBTOTAL=ZBARY-YBAR
            ZTEMP=AZ
         END IF
         IF(KDB.NE.0)WRITE(KDB,56)CORDANG,CORANGY,XBAR,YBAR,AREA,BETA,F
         DCURVE=CK6*(1./RF1-1./RF2)
         DPHI=PHIF1-PHIF2
         RWAIST=OMF2/OMF1*ADJUST
         !
         !       ===   DEVELOP NEW PLANE COORDINATE PARAMETERS   ===
         !
         DO I=1,NL
            PXF2(I)=OMF2*AAA(I)
         END DO
         NLHM1=NLH-1
         !
         !       ===   PERFORM COORDINATE SYSTEM TRANSFORMATION   ===
         !
         !
         ! SELECT TYPE OF COORDINATE UPDATE NEEDED TO BE PERFORMED
         !
         CALL CORUPD(NLH,NL,PXF,FDMIN,DPHI,DCURVE,DIFANG,DIFANGY,RWAIST)
         !
         IF(NUPDATE.EQ.0.AND.OMCORT.EQ.AOM.AND.NFGBETA.EQ.0) CALL mySHIFT(NL,NLH,NLM,NXBARC, &
              NYBARC)
         !
         IF(NUPDATE.EQ.0.AND.OMCORT.EQ.AOM.AND.NFGBETA.EQ.1) CALL INTERP(YAR,D2,PXF,PXF2,S1,NL, &
              NLM,NLH,FDMIN,XBAR,YBAR)
         NFGBETA=0
         !
         IF(NUPDATE.EQ.0.AND.OMCORT.NE.AOM) CALL INTERP(YAR,D2,PXF,PXF2,S1,NL,NLM,NLH,FDMIN, &
              XBAR,YBAR)
         !
         IF(NUPDATE.EQ.1.AND.(NXBARC.NE.0.OR.NYBARC.NE.0)) CALL mySHIFT(NL,NLH,NLM,NXBARC, &
              NYBARC)
         XILGB=0.
         DO I=1,NLM
            DO J=1,NLM
               UUS(I,J)=A(I,J)*CONJG(A(I,J))
               IF (XILGB.GT.UUS(I,J)) CYCLE
               XILGB=UUS(I,J)
            END DO
         END DO
         CALL PLOTI(NL,NL,XILGB,.1*XILGB)
         !
         !       ===   MODIFY SYSTEM CONSTRAINTS APPROPRIATE TO NEW
         !                  COORDINATE SYSTEM   ===
         !
         OMTQ=OM0SQ/T0/Q2C
         ASINH=ALOG(ZTF2+SQRT(ZTF2**2+1.))
         C1T0=ASINH
         ZCT=(ZFRT-Z1)/T0
         CT0FRNT=ALOG(ZCT+SQRT(1.+ZCT**2))
         TFRT=ATAN2(SINH(CT0FRNT),1.)
         SFRT=.25*SINH(2.*CT0FRNT)+.5*CT0FRNT
         SFRT=CT0FRNT
         CTCTN=(OMEGA1/OMF2)**2
         AOM=OMF2
         DO I=1,NL
            PXF(I)=PXF2(I)
         END DO
         !
         !        IF K EQUALS KZEND WHEN PRIOR SPECIFIED COORDINATE PLANE
         ! SPACING IS USED, THESE OPERATIONS WILL BE PERFORMED ABOVE.
         !
         IF (K.NE.KZEND) THEN
            GTOTAL=ATAN2((ZEND-Z1)/T0,1.)-ATAN2(-Z1/T0,1.)
            GZ=ATAN2((AZ-Z1)/T0,1.)-ATAN2(-Z1/T0,1.)
            DELG=GTOTAL-GZ
            DG=DELG/(KZEND-K)
            CG=TAN(DG)
            PISQDG=PI*PI*DG
            DO I=1,NL
               T(I)=CEXP(CPXI*PISQDG*FX(I)**2)
            END DO
         END IF
         !
         NFLAG2=1
      END DO
   END IF
44 CONTINUE
   NNNFLAG=0
   !
   ! ===   SUMMARY RESULTS FOR ENTIRE RUN   ===
   !
   IF (IDB.GT.0) THEN
      FALT=ALTTRNS/3.2808+RANGE*SIN(WO(2))
      DEAL=FALT-ALTTRNS/3.2808
      IF (DEAL.NE.0.) THEN
         ALT328=ALTTRNS/3.2808
         CALL SIMPSN(SIMP,WAT,ALT328,FALT,100)
         PALPWAT=SIMP/DEAL
         CALL SIMPSN(SIMP,CO3,ALT328,FALT,100)
         PALPCO2=SIMP/DEAL
         CALL SIMPSN(SIMP,FELINE,ALT328,FALT,100)
         PSCAT=SIMP/DEAL
      END IF
      ABSLOS=EXP(-ALPZZ)
      DIFLOS=EXP(-AFAZ)
      PMAXNTB=PMAXNTB*DIFLOS*ABSLOS
      !
      ! ADJUST DIFLOS FOR THE CORTURB FACTOR SINCE LAST CALL TO WAVESCAL GI
      !       THE PMAX THAT INCLUDES THIS FACTOR
      !
      PMAXNTB=PMAXNTB*CORTURB**2
      !
      BMWNDER=BMWNDER/ZEND
      TURBSPD=TURBSPD/ZEND
      ATOTAL0=ACONTOO+ATURB+AJIT+A64BQ
      ELEVANG=WO(2)/DTR
      AZANGLE=WO(1)/DTR
      !
      B( 1) = AVEFACT * CITOT/XMW
      B( 2) = RANGE
      B( 3) = RANGE * XMTF
      B( 4) = CITOT/XMW
      B( 5) = FL
      B( 6) = FL * XMTF
      B( 7) = WAVEP * XMW
      B( 8) = ALTTGT/XMTF
      B( 9) = ALTTGT
      B(10) = WAVE * XMW
      B(11) = ALTTRNS/XMTF
      B(12) = ALTTRNS
      B(13) = BV(IBOD)
      B(14) = BV(IBOD) * XMTF
      B(15) = WO(1)
      B(16) = AZANGLE
      B(17) = 2. * RADIN * XCM
      B(18) = WO(2)
      B(19) = ELEVANG
      B(20) = 2. * RADOUT * XCM
      B(21) = GARE0(1)
      B(22) = GARE0(1)/DTR
      B(23) = 2. * BEAMSZ * XCM
      B(24) = GARE0(2)
      B(25) = GARE0(2)/DTR
      B(26) = SOASP * 2. * RADOUT * XCM
      B(27) = GRNDLEV/XMTF
      B(28) = GRNDLEV
      B(29) = SOOL * 2. * RADOUT * XCM
      B(30) = THW0
      B(31) = THW0/DTR
      B(32) = THWND
      B(33) = THWND/DTR
      WRITE(IDB,57)(B(I),I=1,33)
      B( 1) = PALPWAT
      B( 2) = ABSLOS
      B( 3) = PALPCO2
      B( 4) = DIFLOS
      B( 5) = PSCAT
      B( 6) = EXP(-PSCAT * AZ)
      B( 7) = PTAU * 1.E+3
      B( 8) = CORTURB **(-2)
      B( 9) = TMSDFLT **(-2)
      B(10) = BLOSS **(-2)
      B(11) = RATIO
      B(12) = THETAJ * XMW*SQRT(2.)
      B(13) = TMSDFLT
      B(14) = BLOSS
      B(15) = TURBCST
      B(16) = BMWNDER *XMW
      B(17) = TURBSPD * XMW
      B(18) = ADAP
      B(19) = RHO * XCM
      WRITE(IDB,58) (B(I),I=1,13),NRSS,(JMODEL(I,NRSS),I=1,3), (B(I),I=14,19)
      WRITE(IDB,80)
      WRITE(IDB,81)
      B( 1) = ACONTOO*XCM2
      B( 2) = ARV*XCM2
      B( 3) =AJIT*XCM2
      B( 4) = AIJIT*XCM2
      B( 5) = ARJIT*XCM2
      B( 6) = CORRL
      B( 7) = (APLTRBL-ACONTOO)*XCM2
      B( 8) = AITURBL*XCM2
      B( 9) = (ARTURBL-ARV)*XCM2
      B(10) = WAVESBQ
      B(11) = (APLTRBS-ACONTOO)*XCM2
      B(12) = AITURBS*XCM2
      B(13) = (ARTURBS-ARV)*XCM2
      B(14) = TMSDFLT
      B(15) = ATURB*XCM2
      B(16) = AITURB*XCM2
      B(17) = ARTURB*XCM2
      B(18) = A64BQ*XCM2
      B(19) = AIRELBQ*XCM2
      B(20) = A14BQ*XCM2
      B(21) = (ACONTO-ACONTOO)*XCM2
      B(22) = (AITOTT-ACONTOO)*XCM2
      B(23) = (ARVACM-ARV)*XCM2
      B(24) = (ATOTAL0)*XCM2
      B(25) = AITOTS*XCM2
      B(26) = (ARTURB+ARJIT+ARV+A14BQ)*XCM2
      B(27) = ACONTO*XCM2
      B(28) = AITOTT*XCM2
      B(29) = ARVACM*XCM2
      WRITE(IDB,82) (B(I),I=1,29)
      CALL PLOT2(XP1,YP1,NPNT,2,'LIN ONLY',XP2,YP2,NPNT,1,'LIN ONLY')
      CALL PLTDAT(XP1,YP1,XP2,YP2,NPNT,NPNT)
      IF(K.LT.KZEND) GO TO 48
      WRITE(IDB,71)
      !
      ! MODIFY XILRG FOR ABSORPTION,SCATTERING,BQ,BOUNDARY LAYER,AND TURBULENC
      ! LOSSES
      !
      XILRGP=XILRG
      XILRG=XILRG*DIFLOS*ABSLOS
      !
      ! IF A MULTIPULSE CASE IS RUN, DO THESE COMPUTATUONS
      !
      IF (TPULSE.LT.TSEP) THEN
         OVLAP = 2.*OMCORTI/(TSEP*VZI)
         TPULS=TSEP*PMAXNTB/BRKDNI
         EPULSE=CITOT*AVEFACT*ABSLOS*DIFLOS*TSEP
         TF=AOM/(1.414*330.)
         EF=1.E20
         IF (ABS(PALPWAT-1.441*PALPCO2).GT.1.E-10) &
              EF=PI/ETAMZ*(GAM/(GAM-1.))*P0Z/(PALPWAT-1.441*PALPCO2)/(CK*CKDEX)
         TRATIO=(TPULS/TF)**2*.3
         IF (TPULS.GT.TF) TRATIO=.55
         RELCHGI=1.-EPULSE*TRATIO/EF
         B( 1) = RATE
         B( 2) = RELCHGI
         B( 3) = TPULS
         B( 4) = BRKDNI * XKW
         B( 5) = EPULSE
         B( 6) = OVLAP
         WRITE(IDB,59) (B(I),I=1,6)
      END IF
      !
      ! ADJUST IRRADIANCE FOR WIDE ANGLE SCATTERED ENERGY DUE TO TURBULENCE
      !
      ! IF DETAILED CALCULATIONS ARE USED THIS IS UNNECESSARY
      !
      ! THIS WILL NOT MAKE THE ENERGY AREAS PERFECT,BUT IT HELPS SOME
      ! FOR WHEN NRSS EQUALS 1 OR 5
      !
      !
      ! THESE ENERGY CONTOURS NEGLECT THE WIDE ANGLE SCATTERING EFFECTS
      ! OF BEAM QUALITY AND BOUNDARY LOSS AS DO THE FIRST CONTOUR CALCULATIO
      !
      IF (.NOT. (NRSS.EQ.2.OR.NRSS.EQ.3.OR.NRSS.EQ.4)) THEN
         RHOTMP=RHO
         IF(RHO.GT.OMEGA1/2.) RHOTMP=OMEGA1/4.
         SPDFAC=2.
         WFSQ=RHOTMP**2*(1.-ZEND/FL)**2+(WAVEP*ZEND/PI/RHOTMP)**2
         WFSQ=WFSQ*SPDFAC
         DIFLOST=1./CORTURB**2
         CPTOT=2.*CITOT*(1.-DIFLOST)/PI/WFSQ
         RSCALE=WFSQ/2.
         DO I=1,NLM
            X=PXF(I)
            XSQ=X*X
            DO J=1,NLM
               Y=PXF(J)
               YSQ=Y*Y
               R=XSQ+YSQ
               UUS(I,J)=UUS(I,J)*DIFLOST+CPTOT*EXP(-R/RSCALE)
            END DO
         END DO
         !
         XILRGP=SEARCH(NLM)
      END IF
      !
      ! THE ENERGY IN THIS PROFILE IS STILL CITOT.  NO SCATTERING
      ! OR ABSORPTION OR BQ OR BOUNDARY LAYER LOSS HAS BEEN INCLUDED YET.
      !
      !
      !
      !        CALCULATE 64 AND 83 PERCENT ENERGY CONTOUR AREAS
      !
      EPERCT1=1.-EXP(-2.)
      DA=(PXF(3)-PXF(2))**2
      CALL ECONT(CITOT,DA,XILRGP,NL,EPERCT1,ACONT,NT1)
      EPERCT2=1.-EXP(-1.)
      CALL ECONT(CITOT,DA,XILRGP,NL,EPERCT2,ACONT2,NT2)
      CALL ECONTP(CITOT,DA,XILRGP,NL,XP3,YP3,NPNT)
      !
      ! CALCULATE SLOPE IRRADIANCE MAXIMUM
      !
      ! AND PRINT ENERGY IN BUCKETS AROUND THE CENTROID
      !
      CALL SLOPEI(ACONT2,PXF,NLM,SLOPMAX,DIFLOS,ABSLOS,CORTURB,XLOC, YLOC,CITOT,XP4,YP4,NPNT)
      !
      ! COMPUTE AREA AND AVERAGES BASED ON THE 14 PERCENT IRRADIANCE CONT
      !
      CALL CONTAVG(DIFLOS,ABSLOS,CORTURB,CITOT,AR,AVGIRAD,RELENEG,RENCTR,DA,NLM,XILRGP)
      !
      ! THIS USES THE AREA SUMS TO ADJUST THE MAXIMUM IRRADIANCE
      !
      ! 64 PERCENT CONTOUR AREA SUMMARIES
      !
      ATOTAL1=ACONT2+ATURB+AJIT
      ABLOOM = ACONT2-ACONTOO
      IF(NRSS.NE.2)ABLOOM=ACONT2-ACONTO
      IF(PALPCO2.EQ.0.AND.ABLOOM.LT.0) ABLOOM=0
      ATOTAL2=ACONTO+ABLOOM
      !
      !
      ! IREL DETERMINED AREA SUMMARIES
      !
      XIREL=XILRG*AVEFACT/PMAXNTB
      ! COMPUTE IREL DETERMINED AREA INCREASE
      ABLOOMI=AITOTT*(1./XIREL-1.)
      IF(NRSS.EQ.2)ABLOOMI=ACONTOO*(1./XIREL-1.)
      IF(PALPCO2.EQ.0 .AND. ABLOOMI.LT.0) ABLOOMI=0.
      AITOTTB=ABLOOMI+AITOTT
      AITOTSB=ABLOOMI+AITOTS
      !
      ! 14 PERCENT IRRADIANCE CONTOUR AREA SUMMARIES
      !
      ARBLOM=AR-ARVACM
      IF(NRSS.EQ.2)ARBLOM=AR-ARV
      IF(PALPCO2.EQ.0 .AND.ARBLOM.LT.0) ARBLOM=0
      ARTOTM=ARVACM+ARBLOM
      ARTOTS=ARTURB+ARJIT+ARBLOM+ARV
      !
      !
      ! THIS MAXIMUM IS BASED ON THE 64 PERCENT ENERGY CONTOUR AREAA
      !
      TMP=PMAXVAC*ABSLOS*DIFLOS/AVEFACT
      PADJM=ACONTOO/ATOTAL2
      PADJS=ACONTOO/ATOTAL1
      XILRG1M=PADJM*TMP
      XILRG1S=PADJS*TMP
      !
      ! THIS MAXIMUM IS BASED ON IREL COMPUTED AREA RATIOS
      !
      PIADJM=ACONTOO/AITOTTB
      PIADJS=ACONTOO/AITOTSB
      XILRG2M=PIADJM*TMP
      XILRG2S=PIADJS*TMP
      IF(NRSS.EQ.2) XILRG=XILRG2M
      !
      ! THIS MAXIMUN IS BASED ON 14 PERCENT IRRADIANCE CONTOUR AREA RATIO
      !
      PADJM=ARV/ARTOTM
      PADJS=ARV/ARTOTS
      XILRG3M=PADJM*TMP
      XILRG3S=PADJS*TMP
      !
      !
      ! THIS AVERAGE IS BASED ON THE 64 PERCENT ENERGY CONTOUR AREAS
      !
      TMP=(1.-EXP(-1.))*CITOT*ABSLOS*DIFLOS
      !
      XAVG1S=TMP/ATOTAL1
      XAVG1M=TMP/ATOTAL2
      !
      !
      !
      ! COMPUTE 1-R-LAMBDA/DIAMETER PARAMETERS OF INTEREST
      !
      CALL BUCPOW(PXF,NL,NLP,BUCRAD,XBAR,YBAR,POWBUC)
      !
      ! THIS ADJUSTS FOR ABSORPTION AND SCATTERING LOSSES AND FOR BQ,
      ! BOUNDARY LAYER AND TURBULENCE WIDE ANGLE SCATTERING LOSSES.
      !
      POWBUC=POWBUC*DIFLOS*ABSLOS*CORTURB**2
      POWBUCI=POWBUCI*DIFLOS*ABSLOS*CORTURB**2
      !
      !
      B( 1) = -ZBAR *XCM
      B( 2) = -ZBARY *XCM
      B( 3) = PMAXNTB * XKW
      B( 4) = PMAXNTB/AVEFACT * XKW
      B(5)=XILRG*AVEFACT*XKW
      B( 6) = XILRG * XKW
      B(7)=XILRG*AVEFACT/PMAXNTB
      B( 8) = XLOC * XCM
      B( 9) = TJTTRK
      B(10) = YLOC*XCM
      B(11) = TWJIREL
      B(12) = BUCRAD * XCM
      B(13) = TNJIREL
      B(14) = POWBUC
      B(15) = PBQ/PNOBQ
      B(16) = RELENEG*100.
      B(17) = AR*1.E4
      B(18) = RENCTR
      B(19) = TTOTAL
      B(20) = AVGIRAD * XKW
      B(21) = TJTOT
      B(22) = 1./CORTURB**2
      WRITE(IDB,61)(B(I),I=1,17)
      WRITE(IDB,67)(B(I),I=18,22)
      WRITE(IDB,70)
      B( 1) = EPERCT*100.
      B( 2) = ACONTO * 1.E4
      WRITE(IDB,65)(B(I),I=1,2)
      IF(NT10.GT.0)WRITE(IDB,62)
      B( 1) = EPERCT2*100.
      B( 2) = ACONT2 * 1.E4
      WRITE(IDB,66)(B(I),I=1,2)
      IF(NT2.GT.0)WRITE(IDB,62)
      B( 1) = EPERCT1*100.
      B( 2) = ACONT * 1.E4
      WRITE(IDB,66)(B(I),I=1,2)
      IF(NT1 .GT.0)WRITE(IDB,62)
      B( 1) = 2. * OMCORT * XCM
      B( 2) = XBAR * XCM
      B( 3) = YBAR * XCM
      B( 4) = SQRT(DA)*XCM
      WRITE(IDB,63) (B(I),I=1,4)
      !
      ! CALCULATE MAXIMUM AND AVERAGE IRRADIANCE SUMMARIES
      !
      ! PEAK IRRADIANCE ON GRID
      XMNTB1=PMAXNTB*XKW
      XMWTB1=XILRG*AVEFACT*XKW
      ! AVERAGES BASED ON THE 1R LAMDA/D ENERGY AREA
      XANTB1=POWBUCI/PI/BUCRAD**2*XKW
      XAWTB1=POWBUC/PI/BUCRAD**2*XKW
      XAWTB1=XAWTB1*AVEFACT
      ! HERRMANN'S ALTERNATE DEFINITION OF MAXIMUM IRRADIANCE
      XMNTB2=CITOT*ABSLOS*DIFLOS/ACONTO*XKW*CORTURB**2
      XMWTB2=CITOT*ABSLOS*DIFLOS/ACONT2*XKW*CORTURB**2
      XMNTB2=XMNTB2*AVEFACT
      XMWTB2=XMWTB2*AVEFACT
      ! AVERAGE DETERMINED BY THE 64 PERCENT ENERGY CONTOUR AREA
      XANTB2=CITOT*ABSLOS*DIFLOS*(1.-EXP(-1.))/ACONTO*XKW*CORTURB**2
      XAWTB2=CITOT*ABSLOS*DIFLOS*(1.-EXP(-1.))/ACONT2*XKW*CORTURB**2
      XANTB2=XANTB2*AVEFACT
      XAWTB2=XAWTB2*AVEFACT
      ! SLOPE DETERMINED MAXIMUM IRRADIANCE
      XMNTB3=SMAXNTB*ABSLOS*DIFLOS*CORTURB**2*XKW
      XMWTB3=SLOPMAX*AVEFACT*XKW
      ! AVERAGES BASED ON 14 PERCENT IRRADIANCE CONTOUR
      XANTB3=AVGB4*DIFLOS*ABSLOS*CORTURB**2*XKW
      XAWTB3=AVGIRAD*AVEFACT*XKW
      WRITE(IDB,83)
      WRITE(IDB,81)
      IF (NRSS.NE.2) THEN
         B( 1) = ABLOOM *XCM2
         B( 2) = ABLOOMI *XCM2
         B( 3) = ARBLOM *XCM2
         B( 4) = ACONT2 *XCM2
         B( 5) = (AITOTT +ABLOOMI)*XCM2
         B( 6) = AR *XCM2
         WRITE(IDB,84) (B(I),I=1,6)
         GO TO 710
      END IF
      B( 1) = ABLOOM *XCM2
      B( 2) = ABLOOMI *XCM2
      B( 3) = ARBLOM *XCM2
      B( 4) = ATOTAL1 *XCM2
      B( 5) = AITOTSB *XCM2
      B( 6) = ARTOTS *XCM2
      B( 7) = ATOTAL2 *XCM2
      B( 8) = AITOTTB *XCM2
      B( 9) = ARTOTM *XCM2
      WRITE(IDB,85) (B(I),I=1,9)
      WRITE(IDB,86)
      WRITE(IDB,87)
      B( 1) = XILRG1S *XKW
      B( 2) = XILRG2S *XKW
      B( 3) = XILRG3S *XKW
      B( 4) = XILRG1M *XKW
      B( 5) = XILRG2M *XKW
      B( 6) = XILRG3M *XKW
      WRITE(IDB,88) (B(I),I=1,6)
      WRITE(IDB,89)
      WRITE(IDB,87)
      B(1)=XAVG1S*XKW
      B(2)=0.
      B(3)=0.
      B( 4) = XAVG1M *XKW
      WRITE(IDB,88) (B(I),I=1,4)
      GO TO 48
710   WRITE(IDB,86)
      WRITE(IDB,90)
      B( 1) = XMNTB1
      B( 2) = XMWTB1
      B( 3) = XMWTB1/XMNTB1
      B( 4) = XMNTB2
      B( 5) = XMWTB2
      B( 6) = XMWTB2/XMNTB2
      B( 7) = XMNTB3
      B( 8) = XMWTB3
      B( 9) = XMWTB3/XMNTB3
      WRITE(IDB,91) (B(I),I=1,9)
      WRITE(IDB,89)
      WRITE(IDB,90)
      B( 1) = XANTB1
      B( 2) = XAWTB1
      B( 3) = XAWTB1/XANTB1
      B( 4) = XANTB2
      B( 5) = XAWTB2
      B( 6) = XAWTB2/XANTB2
      B( 7) = XANTB3
      B( 8) = XAWTB3
      B( 9) = XAWTB3/XANTB3
      WRITE(IDB,92) (B(I),I=1,9)
      CALL PLOT2(XP3,YP3,NPNT,2,'INC NONLIN',XP4,YP4,NPNT,1, 'INC NONLIN')
      CALL PLTDAT(XP3,YP3,XP4,YP4,NPNT,NPNT)
   END IF
48 CONTINUE
   DIF=(XILRG-AVGIRAD)*.8
   AMAX=AVGIRAD+DIF
   AMIN=AVGIRAD-DIF
   IF (AMIN.LT.0)AMIN=0.
   CALL PLOTI(NL,NL,AMAX,AMIN)
   RETURN
   !
   !
500 FORMAT (/5X,'XB= ',E12.5,'   YB= ',E12.5)
715 FORMAT ('1  IDEAL,DIFFRACTION LIMITED FARFIELD IRRADIANCE PROFILE')
720 FORMAT ('1  BEAM QUALITY ABERRATED FARFIELD IRRADIANCE PROFILE')
725 FORMAT ('1 TOTAL TURBULENCE ABERRATED FARFIELD IRRADIANCE PROFILE')
730 FORMAT ('1  SHORT TERM (TILT CORRECTED) TURBULENCE ABERRATED FAR   FIELD IRRADIANCE PROFIL&
        &E')
740 FORMAT ('1  EFFECTIVE TURBULENCE ABERRATED FARFIELD IRRADIANCE     PROFILE')
745 FORMAT ('1 TELESCOPE JITTER ABERRATED FARFIELD IRRADIANCE PROFILE')
750 FORMAT ('1  TOTAL FARFIELD IRRADIATION DEGRADATION CAUSED BY       TURBULENCE, BEAM QUALIT&
        &Y AND JITTER')
3280 FORMAT (' P0Z= ',G20.10)
1977 FORMAT (64(i4))
6578 FORMAT (' AREA= ',G20.10)
49 FORMAT (//5X,'CALCULATED FOCUS=',E25.16)
50 FORMAT (///' ******  DIMESIONED BOUNDS OF ARRAY /COOL/ EXCEDED')
51 FORMAT (//10X,"THE MAXIMUM IRRADIANCE OCCURRED AT Z =",E16.8,"METERS",10X,"ITS VALUE IS ", &
        E16.8,"  WATTS/M X M"//10X,"AND ITS POSITION ALONG THE X-AXIS IS AT ",E16.8, &
        "METERS AND ALONG THE Y-AXIS IS AT ",E16.8,"METERS"///)
52 FORMAT (10X,'THE MAXIMUM IRRADIANCE IN THE FOCAL PLANE IS ',E16.8,' WATTS/M X M'/10X, &
        'THE POSITION OF THE MAXIMUM ALONG THE X-AXIS IS AT ',E16.8,' METERS',/, &
        ' AND ALONG THE Y-AXIS IS AT ',E16.8,' METERS',//10X, &
        'THE EXACT PLANE OF THE RESULTS IS AT ',E16.8,' METERS'///)
53 FORMAT (//10X,'******************************   ENERGY STOP   *****************************&
        &*'//)
54 FORMAT (//10X,'*********************** G IS LESS THAN ZERO **********************'//)
55 FORMAT (//10X,'  NEW OMEGA1 IS  ',E16.8//)
56 FORMAT (///' NEW COORD ANGULAR DEFLECT-X-AXIS = ',E16.8,' AND Y-AXIS= ',E16.8,' XBAR= ', &
        E16.8,' YBAR= ',E16.8,/28X,'AREA = ',E16.8,' BETA= ',E16.8,' FOCUS=',E16.8////)
57 FORMAT ('1',3X,'AVERAGE POWER IN EXIT APERATURE  = ',E12.6, &
        ' MEGAWATTS    RANGE TO TARGET      = ',E12.6,'  M    ',E12.6,' FT'/4X, &
        'PEAK    POWER IN EXIT APERATURE  = ',E12.6,'MEGAWATTS    TELESCOPE FOCUS       = ', &
        E12.6,'  M    ',E12.6,' FT'/4X,'CAVITY WAVELENGTH',16X,'= ',E12.6,' UM',11X, &
        'ALTITUDE (TARGET)    = ',E12.6,'  M    ',E12.6,' FT'/4X,'EFFECTIVE WAVELENGTH',13X, &
        '= ',E12.6,' UM',11X,'ALTITUDE(PLATFORM)   = ',E12.6,'  M    ',E12.6,' FT'/65X, &
        'PLATFORM VELOCITY    = ',E12.6,'  M/S  ',E12.6,' F/S'//4X,'TELESCOPE DIMENSIONS -- ', &
        37X,'AZIMUTH   TO TARGET  = ',E12.6,'  RAD  ',E12.6,' DEG'/6X,'INNER DIAMETER',17X, &
        '= ',E12.6,' CM',11X,'ELEVATION TO TARGET  = ',E12.6,'  RAD  ',E12.6,' DEG'/6X, &
        'OUTER DIAMETER',17X,'= ',E12.6,' CM',11X,'SLEW RATE (AZ)       = ',E12.6,'  R/S  ', &
        E12.6,' D/S'/6X,'BEAM WIDTH DIAMETER',12X,'= ',E12.6,' CM',11X, &
        'SLEW RATE (EL)       = ',E12.6,'  R/S  ',E12.6,' D/S'/6X,'SQUARE INSIDE',18X,'= ', &
        E12.6,' CM',11X,'GROUND LEVEL',9X,'= ',E12.6,'  M    ',E12.6,' FT'/6X,'SQUARE OUTSIDE', &
        17X,'= ',E12.6,' CM',11X,'WIND ROTATION (Z =0) = ',E12.6,'  RAD  ',E12.6,' DEG'/73X, &
        '(Z=TARGET)   = ',E12.6,'  RAD  ',E12.6,' DEG'//)
58 FORMAT (4X,'ATMOSPHERIC COEFFICIENTS -- ',33X,'TRANSMISSION -- '/6X,'H2O',28X,'= ',E12.6, &
        ' 1/M',12X,'ABSORPTION',9X,'= ',E12.6/6X,'CO2',28X,'= ',E12.6,' 1/M',12X, &
        'TOTAL SCATTERING   = ',E12.6/6X,'SCATTERING',21X,'= ',E12.6,' 1/M',14X,'AEROSOL',10X, &
        '= ',E12.6/6X,'TAU (N)',24X,'= ',E12.6,' MSEC',13X,'TURBULENCE',7X,'= ',E12.6/69X, &
        'BEAM QUAL(WIDE)  = ',E12.6/69X,'BOUNDARY  LAYER  = ',E12.6/4X, &
        'LOSS COEFFICIENTS -- '/6X,'NARROW',25X,'= ',E12.6,14X,'JITTER (2 SIG-P)     = ',E12.6, &
        '  URAD'/6X,'WIDE',27X,'= ',E12.6,14X,'JITTER MODEL (NRSS)  = ',I2,3A10/6X, &
        'BOUNDARY LAYER',17X,'= ',E12.6/65X,'TURBULENCE --'/4X,'GROUND LEVEL TURBULENCE',10X, &
        '= ',E12.6,' M**(-2/3)',6X,'BEAM WNDR (2 SIG-P)= ',E12.6,'  URAD'/67X, &
        'BEAM SPRD (2 SIG-P)= ',E12.6,'  URAD'/67X,'ADAP OPTICS CONST  = ',E12.6/67X,'RHO',16X, &
        '= ',E12.6,'  CM'//)
59 FORMAT (4X,'SINGLE PULSE THER''MAL BLOOMING EFFECTS'/6X,'PULSE REPITITION RATE',10X,'= ', &
        E12.6/6X,'RELATIVE INTENSITY CHANGE',5X,' = ',E12.6/6X,'BREAKDOWN PULSE LENGTH',9X, &
        '= ',E12.6,' SEC'/6X,'BREAKDOWN THRESHOLD LIMIT',6X,'= ',E12.6,' KW/CM2'/6X, &
        'ENERGY/PULSE',19X,'= ',E12.6,' JOULES'/6X,'PULSE OVERLAP',18X,'= ',E12.6//)
60 FORMAT (/3X,'PLANE',6X,'RANGE',9X,'WIND',6X,'SPOT SIZE',6X,'X-POW',8X,'Y-POW',7X,'XIMAXZ', &
        8X,'IMAXZ',7X,'COOLING'/4X,'NUM',8X,'(M)',9X,'SPEED',20X,'CENTROID',5X,'CENTROID',32X, &
        'FACTOR'/)
61 FORMAT (4X,'COORDINATE SYSTEM TRANSLATION  X = ',E12.6,' CM'/4X, &
        '                               Y = ',E12.6,' CM'//4X, &
        'TARGET PLANE MAXIMUM IRRADIANCE DATA --'/6X,'CW IRRADIANCE - NO THERMAL BL  = ',E12.6, &
        ' KW/CM2',6X,'PEAK IRRADIANCE - NTB = ',E12.6,' KW/CM2'/6X,'CW IRRADIANCE - COMPUTED', &
        7X,'= ',E12.6,' KW/CM2',6X,'PEAK IRRADIANCE - CMP = ',E12.6,' KW/CM2'/6X,'IREL',27X, &
        '= ',E12.6/6X,'POSITION OF MAX (REL TO GRID)',30X,'RELATIVE IRRADIANCE DUE TO  --'/35X, &
        'X = ',E12.6,' CM',13X,'INPUT JITTER',16X,'=',F8.4/35X,'Y = ',E12.6,' CM',13X, &
        'TURBULENCE --'/4X,'TARGET PLANE AVERAGED IRRADIANCE DATA --',24X, &
        'WITH LONG-TERM BEAM WANDER =',F8.4/6X,'1''R''LAMBDA/D BUCKET RADIUS',5X,'= ',E12.6, &
        ' CM',15X,'W/O LONG-TERM BEAM WANDER =',F8.4/6X,'ENERGY IN BUC AROUND CENTROID  = ', &
        E12.6,' WATTS',11X,'BEAM QUALITY',15X,'=',E13.6/6X,F4.1,'= INTENSITY CONTOUR AREA   =', &
        E12.6,'  CM2',8X,'COMBINATIONS --')
67 FORMAT (6X,'PERCENT ENERGY ENCLOSED ',7X,'= ',E12.6,16X,'TOTAL TURB + JIT + BQ =',F8.4/6X, &
        'AVERAGE IRRADIANCE',13X,'= ',E12.6,'KW/CM2',10X,'JUST BEAM WANDER + JIT',2X,'=', &
        F8.4/67X,'EFF TURB WIDE ANG SCAT  =',F8.4)
62 FORMAT ('+',64X,'COMPUTATION INVALID - EDGE MESH LIMIT'/)
63 FORMAT (6X,'RMS SPOT SIZE (2 SIG-P)',8X,'= ',E12.6,' CM'//6X,'POSITIONS OF IRRADIANCE'/9X, &
        'CENTROID (REL TO GRID)',4X,'X = ',E12.6,' CM'/35X,'Y = ',E12.6,' CM'/,6X, &
        'GRID SPACING ','IN FAR FIELD',5X,'= ',E12.6,' CM'/)
64 FORMAT (3X,I3,3X,9E13.5)
65 FORMAT (6X,F4.1,'% POWER (NTB) CONTOUR AREA = ',E12.6,' CM2')
66 FORMAT (6X,F4.1,'% POWER (CMP) CONTOUR AREA = ',E12.6,' CM2')
70 FORMAT (//,5X,'CONTOUR AREAS CONTAINING PERCENTAGE OF ARRIVING ','ENERGY')
71 FORMAT ('1',5X,'**** PROPAGATION RESULTS **** '//)
72 FORMAT ('CASE NO',I3)
78 FORMAT (5X,'AVERAGE POWER = ',1PG15.7,' WATTS'/)
79 FORMAT (5X,'PEAK PULSE POWER = ',1PG15.7,'WATTS',10X,'ENERGY IN EACH PULSE = ',G15.7, &
        ' JOULES'/)
80 FORMAT (4X,'BEAM AREA SUMMARY -- LINEAR EFFECTS ONLY')
81 FORMAT (34X,'BASED UPON   (CM2)'/5X,'DELTA AREA SOURCES   64= ENG ', &
        'CONT   IREL AREAS  14= IRR CONT')
82 FORMAT (6X,'DIFFRACTION ONLY =',E13.6,15X,E13.6,10X,'BEAM QUALITY --       '/6X, &
        'JITTER ONLY',6X,'=',3(E13.6,1X),15X,'CORRELATION LENGTH',' =',E13.6,'CM'/6X, &
        'TURB - LONG TIME =',3(E13.6,1X),15X,'WAVES OF',' DISTORTION =',E13.6/11X, &
        '- SHORT TIME=',3(E13.6,1X),15X,'BEAM QUALITY',7X,'=',E13.6/11X,'- EFFECTIVE =', &
        3(E13.6,1X)/6X,'BQ',' ONLY          =',3(E13.6,1X)/6X,'MTF-TRB+JIT+BQ   =',3(E13.6, &
        1X)/,5X,'TOTALS'/6X,'AREA ','SUMS',8X,'=',3(E13.6,1X)/6X,'MTF',14X,'=',3(E13.6,1X))
83 FORMAT (/4X,'BEAM AREA SUMMARY -- INCLUDING NON-LINEAR EFFECTS')
84 FORMAT (6X,'BLOOMING ONLY    =',3(E13.6,1X)/5X,'TOTAL BEAM AREA',3X,'=',3(E13.6,1X))
85 FORMAT (6X,'BLOOMING ONLY     =',3(E13.6,1X)/5X,'TOTAL SEPRATE AREAS','=',3(E13.6,1X)/5X, &
        'TOTAL MTF AREAS    =',3(E13.6,1X))
86 FORMAT (//,4X,'MAXIMUM IRRADIANCE SUMMARY --')
87 FORMAT (36X,' BASED UPON(KW/CM2)'/8X,'SOURCE',11X,'64= ENG CONT',3X, &
        'IREL AREAS 14= IRR CONT')
88 FORMAT (5X,'SUM SEPARATE AREAS =',3(E13.6,1X)/5X,'SUM MTF AREAS',6X,'=',3(E13.6,1X))
89 FORMAT (//,4X,'AVERAGE IRRADIANCE SUMMARY --')
90 FORMAT (30X,'IRRADIANCES IN KW/CM2'/10X,'SOURCE',11X,'LIN EFFECTS',3X,'INCL TB + KC   IREL')
91 FORMAT (5X,'FAR-FIELD GRID PEAK=',2(E13.6,1X),F7.2/5X,'HERRMANNS ALTERNATE=',2(E13.6,1X), &
        F7.2/5X,'ZERO SLOPE APPROX  =',2(E13.6,1X),F7.2)
92 FORMAT (5X,'1''R''LAMBDA/DIAM',4X,'=',2(E13.6,1X),F7.2/5X,'64= ENERGY CONTOUR =',2(E13.6, &
        1X),F7.2/5X,'14= IRRAD CONTOUR  =',2(E13.6,1X),F7.2)
   CONTAINS
FUNCTION SINH (X)
   REAL :: SINH, X
   SINH = (EXP(X)-EXP(-X))/2.
   END FUNCTION SINH
END

FUNCTION FCN2 (HEIGHT)
   IMPLICIT NONE
   REAL :: HEIGHT, FCN2, FNC2
   SAVE
   ! NOTE: THIS FUNCTION MAN NOT WORK ON THE VAX AT HIGH ALT.
   !
   ! CALCULATE ATMOSPHERIC VERTICAL TURBULENCE
   !
   ! HUFNAGELS LATEST MODEL-GOOD ONLY ABOVE 3 KILOMETERS
   !
   !
   !
   ! HEIGHT IS IN METERS
   !
   FCN2=2.2*(1.E-5*10.**(-3.)*HEIGHT)**10*EXP(-HEIGHT/1000.)
   FCN2=FCN2+1.E-16*EXP(-HEIGHT/1500.)
   FNC2=FCN2*2.7
   FCN2=FCN2+1.E-14*EXP(-HEIGHT/100.)
   IF(FCN2.EQ.0.0)FCN2=5.E-39
   RETURN
END

FUNCTION CO3(Z)
   IMPLICIT NONE
   REAL :: Z, CO3
   SAVE
   ! CALCULATES THE CO2 ABSORPTION COEFFICIENT FOR LAMBDA=3.8E-6 METERS
   ! AT AN ALTITUDE Z IN METERS
   ! CALCULATION BASED ON AFWL TR-72-95 DATA
   IF(Z.LE.7500.)CO3=1.848E-6*EXP(-2.272E-4*Z)
   IF(Z.GT.7500.)CO3=4.25E-6*EXP(-3.36E-4*Z)
   RETURN
END

FUNCTION WAT(Z)
   USE M_DRIP, ONLY: RH
   IMPLICIT NONE
   INTEGER :: NTIME
   REAL :: Z, WAT, ALT, SPLINE, P, T, PW, PHIGH, F(21), X(21), XP(11), BAR(11), S(21), S2(11)
   SAVE
   DATA F/290.,255.,225.,217.,217.,220.,227.,235.,247.,260.,270.,265.,255.,240.,220.,200.,180., &
        180.,180.,190.,210./
   DATA X/0.,5.,10.,15.,20.,25.,30.,35.,40.,45.,50.,55.,60.,65.,70.,75.,80.,85.,90.,95.,100./, &
        NTIME/0/
   DATA XP/0.,10.,20.,30.,40.,50.,60.,70.,80.,90.,100./
   DATA BAR/3.0213,2.5106,1.7872,1.1064,.42553,-.085106,-.6383,-1.2766,-2.000,-2.766,-3.5319/
   ! CALCULATES THE H2O ABSORPTION COEFFICIENT FOR LAMBDA=3.8E-6 METERS
   ! AT AN ALTITUDE Z IN METERS AND AT A GIVEN RELATIVE HUMITY "RH"
   ! THE CALCULATION IS BASED ON AFWL TR-72-95 DATA
   ! F(I) IS THE TEMP IN DEG KA AT A ALTITUDE GIVEN BY X(I)
   ! ABOVE 100 KM WAT DEREASES IN PROPORTION TO THE PRESSURE
   ! 234567
   IF (NTIME.NE.1) THEN
      NTIME=1
      CALL SPL(21,20,X,F,S)
      CALL SPL(11,10,XP,BAR,S2)
   END IF
   ALT=Z/1000.
   IF(ALT.GT.100.)ALT=100.
   P=10.**SPLINE(11,10,ALT,XP,BAR,S2)
   P=P/1.3332
   T=SPLINE(21,20,ALT,X,F,S)
   PW=6.07E-10*RH*P*EXP(T*.0596)
   WAT=-5.923E-7+8.3633E-6*PW+3.1184E-8*PW*PW
   IF(PW.LT..2)WAT=5.4E-6*PW
   ALT=Z/1000.
   IF(ALT.LE.100)RETURN
   ! PHIGH IS BASED ON A LOG LEAST SQUARE OF THE AFWL DATA
   PHIGH=10.**(-.06460*ALT+3.09864)/1.3332
   WAT=WAT*PHIGH/P
   RETURN
END

FUNCTION FELINE(Z)
   USE M_DRIP, ONLY: RH
   IMPLICIT NONE
   INTEGER :: NTIME
   REAL :: Z, FELINE, ALT, RATIO, SPLINE, P35, P, H(42), RAT(42), S3(42)
   SAVE
   DATA H/0.,.848,1.697,2.545,3.394,4.242,5.091,5.939,6.788,7.636,8.485,9.333,10.182,11.030, &
        11.879,12.727,13.576,14.424,15.273,16.121,16.970,17.818,18.667,19.515,20.364,21.212, &
        22.061,22.909,23.758,24.606,25.455,26.303,27.151,28.000,28.848,29.697,30.545,31.394, &
        32.242,33.091,33.939,34.788/
   DATA RAT/0.,-.2944,-.5892,-.8836,-1.1780,-1.4728,-1.7672,-2.1435,-2.5194,-2.8957,-3.2720, &
        -3.6483,-3.8362,-3.8362,-3.8362,-3.8362,-3.8362,-3.7069,-3.5345,-3.4483,-3.3621, &
        -3.3405,-3.2972,-3.2972,-3.2972,-3.3109,-3.3405,-3.3836,-3.4698,-3.5776,-3.7500, &
        -3.9224,-3.9772,-4.0319,-4.0862,-4.1409,-4.1957,-4.2504,-4.3052,-4.3599,-4.4142,-4.4690/
   DATA NTIME/0/
   ! 234567
   IF (NTIME.NE.1) THEN
      CALL SPL(42,41,H,RAT,S3)
      NTIME=1
   END IF
   ALT=Z/1000.
   IF (ALT.LE.35.) THEN
      RATIO=10.**SPLINE(42,41,ALT,H,RAT,S3)
      FELINE=RATIO*.0000036*EXP(4.1056*RH)
      RETURN
   END IF
   P35=10.**(-.06460*35.+3.09864)/1.3332
   P=10.**(-.06460*ALT+3.09864)/1.3332
   FELINE=RATIO*.0000036*EXP(4.1056*RH)
   FELINE=FELINE*P/P35
   RETURN
END

FUNCTION PNM(Z)
   IMPLICIT NONE
   INTEGER :: NTIME
   REAL :: Z, PNM, ALT, SPLINE, XSP, H(11), OGP(11), S3(11)
   SAVE
   DATA H/0.,10.,20.,30.,40.,50.,60.,70.,80.,90.,100./
   DATA OGP/5.005,4.42,3.74,3.069,2.44,1.88,1.32,.724,-.0269,-.796,-1.52/
   DATA NTIME/0/
   ! CALCULATES ATMOSPHERIC PRESSURE IN N/M**2 AT ALTITUDE Z IN METERS
   ! BASED ON PW AERONAUTICAL HANDBOOK AND AFWL TR-72-95
   ! THIS IS MORE ACCURATE THEN THE LEAST SQUARE ROUTINE
   ! POZ=10.**(-6.5249E-5*Z+5.005)
   ! 234567
   IF (NTIME.NE.1) THEN
      CALL SPL(11,10,H,OGP,S3)
      NTIME=1
   END IF
   ALT=Z/1000.
   XSP=SPLINE(11,10,ALT,H,OGP,S3)
   PNM=10.**XSP
   ! WRITE(6,2)PNM,Z
   ! 2      FORMAT(' PRESSURE = ',G20.10,' AT ALTITUDE =',G20.10)
   RETURN
END


SUBROUTINE SIMPSN(AREA,DUMMYF,XMIN,XMAX,N)
   IMPLICIT NONE
   INTEGER :: N, I
   REAL :: AREA, XMIN, XMAX, H, SUM, X
   REAL :: DUMMYF
   EXTERNAL DUMMYF
   SAVE
   ! THIS SUB INTEGRATED A FUNCTION BY SIMPSON'S RULE
   ! DUMMYF IS A DUMMY NAME FOR THE FUNCTION INTEGRATED
   H=(XMAX-XMIN)/N
   SUM=0.0
   X=XMIN+H
   DO I=2,N
      IF (MOD(I,2) <= 0) THEN
         SUM=SUM+4.*DUMMYF(X)
         GOTO 4
      END IF
      SUM=SUM+2.*DUMMYF(X)
4     X=X+H
   END DO
   AREA=H/3.*(DUMMYF(XMIN)+SUM+DUMMYF(XMAX))
   RETURN
END
