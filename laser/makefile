all: images

device: help.f90
	gfortran -std=gnu -fallow-argument-mismatch -O3 -o device help.f90
	rm *mod

int.out: device help.in
	./device < help.in
	
images: int.out
	rm -rf *png
	split -b 16900 int.out 
	./mkview.py x*

clean:
	rm -rf device x* fort* int.out


#Movie
#In the QuickTime Player app on your Mac, choose File > Open Image Sequence.
#Select the image sequence folder in the Finder, then click “Choose media.”
#You can choose to select specific images and not the entire folder.
#Set the movie quality.
#To keep or change the quality of the image sequence, choose any of the 
#following options in the image sequence pop-up menu:
#Resolution: Choose the frame size.
#Depending on the video format, some frame sizes may not be available.
#Frame Rate: Choose the number of frames per second (fps).
#Encode For: Choose from Greater Compatibility (H.264), Better Compression (HEVC), and 
#Higher Quality (ProRes).
