default: docol docol3 docol_omp docol3_omp helloc hello3

PF=mpif90
PC=mpicc
OMP=-fopenmp

#Fortran MPI-2 version
docol: docol.f90 makefile
	$(PF)  -o docol  docol.f90
	rm -rf mympi.mod  numz.mod

#Fortran MPI-3 version
docol3: docol.f90 makefile
	cat docol.f90 | sed "s/false/true/" > docol3.f90
	$(PF)  -o docol3 docol3.f90
	rm -rf mympi.mod  numz.mod

#Fortran MPI-2 version with openmp
docol_omp: docol.f90 makefile
	$(PF) $(OMP) -o docol_omp  docol.f90
	rm -rf mympi.mod  numz.mod

#Fortran MPI-3 version with openmp
docol3_omp: docol.f90 makefile
	cat docol.f90 | sed "s/false/true/" > docol3.f90
	$(PF) $(OMP) -o docol3_omp docol3.f90
	rm -rf mympi.mod  numz.mod

#C MPI-2 version
helloc: helloc.c node_color.o makefile
	$(PC)  helloc.c node_color.o -o helloc

#C MPI-3 version
hello3: helloc.c node_color.o makefile
	$(PC) -DDO_NEW helloc.c node_color.o -o hello3

node_color.o: node_color.c
	$(PC) -DMAP -c node_color.c

phostname: phostname.c color.o makefile
	$(PC) $(OMP) phostname.c color.o ${FLIBS} -o phostname
	rm -rf *.o


clean:
	rm -rf *.o helloc hellof hello3 hellot mympi.mod  numz.mod phostname docol3.f90 *omp

tgz: color.f90 docol.f90 helloc.c aun_script mc2_script makefile
	tar -czf example.tgz color.f90 docol.f90 helloc.c aun_script mc2_script makefile

