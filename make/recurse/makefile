SHELL := /opt/homebrew/bin/bash
# the defalut mac shell is broken
recurse:
	ml gcc ; export OMP_NUM_THREADS=4 ; $(MAKE) -f  $(firstword $(MAKEFILE_LIST)) run

hello: mycpu.o hello.f90
	gfortran -fopenmp hello.f90 mycpu.o -o hello
	
run: hello
	ml
	printenv OMP_NUM_THREADS
	./hello

clean:
	rm -rf hello mycpu.o
	
