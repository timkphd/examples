default: helloc hellof hellon

PF=mpif90
PC=mpicc
OMP=-fopenmp

hellof: docol.f90 makefile
	$(PF)  -o hellof docol.f90
	rm -rf mympi.mod  numz.mod

hellot: docol.f90 makefile
	$(PF) $(OMP)  -o hellot docol.f90
	rm -rf mympi.mod  numz.mod

helloc: helloc.c node_color.o makefile
	$(PC) $(DO_ENV) helloc.c node_color.o -o helloc

hellon: helloc.c node_color.o makefile
	$(PC) -DDO_NEW helloc.c node_color.o -o hellon

node_color.o: node_color.c
	$(PC) -c node_color.c

phostname: phostname.c color.o makefile
	$(PC) $(OMP) phostname.c color.o ${FLIBS} -o phostname
	rm -rf *.o


clean:
	rm -rf *.o helloc hellof hellon hellot mympi.mod  numz.mod phostname

tgz: color.f90 docol.f90 helloc.c aun_script mc2_script makefile
	tar -czf example.tgz color.f90 docol.f90 helloc.c aun_script mc2_script makefile

