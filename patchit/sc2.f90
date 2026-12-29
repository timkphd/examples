      program sincos
      integer, parameter:: b8 = selected_real_kind(14)
      real(b8) x(100),s(100),c(100)
      real(b8) pi,dx
      integer i,j
      pi=4.0_b8*atan(1.0_b8)
      read(*,*)i
      dx=pi/(i-1)
      do j=1,i
       x(j)=dx*(j-1)
       s(j)=sin(x(j))
       c(j)=cos(x(j))
      enddo
      do j=1,i
       write(*,"(3f10.5)")x(j),s(j),c(j)
      enddo
      end program
