      program sincos
      real*8 x(100),s(100),c(100)
      real*8 pi,dx
      integer i,j
      pi=4.0d0*atan(1.0d0)
      read(*,*)i
      dx=pi/(i-1)
      do j=1,i
       x(j)=dx*(j-1)
       s(j)=sin(x(j))
       c(j)=cos(x(j))
      enddo
      do j=1,i
       write(*,100)x(j),s(j),c(j)
      enddo
 100  format(3f10.5)
      end program
