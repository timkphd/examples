program fft_demo
  implicit none
  integer, parameter :: dp = kind(1.0d0)
  integer, parameter :: N = 256
  complex(dp) :: x(N)
  integer :: i

  ! Initialize a sample signal (e.g., a simple step or wave)
  x = [(cmplx(1.0_dp, 0.0_dp, kind=dp), i = 1, N/2), &
       (cmplx(0.0_dp, 0.0_dp, kind=dp), i = N/2+1, N)]

  print *, "Input Signal:"
  do i = 1, N
    print '(I2, ": ", F8.4, " + ", F8.4, "i")', i-1, real(x(i)), aimag(x(i))
  end do

  ! Compute forward FFT in-place
  call fft(x)

  print *, new_line('a'), "FFT Output:"
  do i = 1, N
    print '(I4, ": ", F8.4, " + ", F8.4, "i")', i-1, real(x(i)), aimag(x(i))
  end do

contains

  ! Recursive Radix-2 Cooley-Tukey FFT
  recursive subroutine fft(a)
    complex(dp), intent(inout) :: a(:)
    complex(dp), allocatable :: even(:), odd(:)
    complex(dp) :: t
    integer :: n_len, half, k
    real(dp), parameter :: pi = 3.14159265358979323846_dp

    n_len = size(a)
    if (n_len <= 1) return

    half = n_len / 2
    allocate(even(half), odd(half))

    ! Split into even and odd indexed elements (1-based indexing in Fortran)
    even = a(1:n_len:2)
    odd  = a(2:n_len:2)

    ! Recursively compute FFT on both halves
    call fft(even)
    call fft(odd)

    ! Combine results using twiddle factors
    do k = 1, half
      t = exp(cmplx(0.0_dp, -2.0_dp * pi * (k - 1) / n_len, kind=dp)) * odd(k)
      a(k)        = even(k) + t
      a(k + half) = even(k) - t
    end do

    deallocate(even, odd)
  end subroutine fft

end program fft_demo