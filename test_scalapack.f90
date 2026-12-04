program test_scalapack

    use mpi
    use, intrinsic :: ieee_arithmetic, only: ieee_is_finite
    implicit none

    integer, parameter :: n = 8192
    integer, parameter :: nb = 128

    integer :: nprow = 2, npcol = 2
    integer :: ierr, rank, nprocs
    integer :: ictxt, myrow, mycol
    integer :: mloc, nloc, lld, nrhs_loc
    integer :: i, j, ig, jg, info
    integer :: desca(9), descb(9)

    integer, external :: numroc, indxl2g
    integer, allocatable :: ipiv(:)

    double precision, allocatable :: a(:,:), b(:,:)
    double precision :: local_error, global_error
    double precision :: tstart, elapsed, max_elapsed

    call MPI_Init(ierr)
    call MPI_Comm_rank(MPI_COMM_WORLD, rank, ierr)
    call MPI_Comm_size(MPI_COMM_WORLD, nprocs, ierr)

    if (nprocs /= nprow*npcol) then
        if (rank == 0) print *, "ERROR: Requires exactly 4 MPI ranks"
        call MPI_Abort(MPI_COMM_WORLD, 1, ierr)
    end if

    ! Initialize BLACS process grid
    call blacs_get(-1, 0, ictxt)
    call blacs_gridinit(ictxt, 'R', nprow, npcol)
    call blacs_gridinfo(ictxt, nprow, npcol, myrow, mycol)

    ! Determine local matrix dimensions
    mloc = numroc(n, nb, myrow, 0, nprow)
    nloc = numroc(n, nb, mycol, 0, npcol)
    nrhs_loc = numroc(1, nb, mycol, 0, npcol)

    lld = max(1, mloc)

    allocate(a(lld, max(1,nloc)))
    allocate(b(lld, max(1,nrhs_loc)))
    allocate(ipiv(mloc + nb))

    ! Initialize ScaLAPACK descriptors
    call descinit(desca, n, n, nb, nb, 0, 0, &
                  ictxt, lld, info)

    if (info /= 0) then
        call MPI_Abort(MPI_COMM_WORLD, 2, ierr)
    end if

    call descinit(descb, n, 1, nb, nb, 0, 0, &
                  ictxt, lld, info)

    if (info /= 0) then
        call MPI_Abort(MPI_COMM_WORLD, 3, ierr)
    end if

    ! Construct a diagonally dominant matrix:
    ! Diagonal elements = 2*N
    ! Off-diagonal elements = 1
    do j = 1, nloc
        jg = indxl2g(j, nb, mycol, 0, npcol)

        do i = 1, mloc
            ig = indxl2g(i, nb, myrow, 0, nprow)

            if (ig == jg) then
                a(i,j) = 2.0d0*n
            else
                a(i,j) = 1.0d0
            end if
        end do
    end do

    ! Construct b so that the exact solution is x = 1
    b = 0.0d0

    if (nrhs_loc > 0) then
        b(1:mloc,1) = 3.0d0*n - 1.0d0
    end if

    call MPI_Barrier(MPI_COMM_WORLD, ierr)
    tstart = MPI_Wtime()

    ! Solve the distributed linear system
    call pdgesv(n, 1, a, 1, 1, desca, ipiv, &
                b, 1, 1, descb, info)

    elapsed = MPI_Wtime() - tstart

    if (info /= 0) then
        print *, "ERROR: PDGESV returned INFO =", info
        call MPI_Abort(MPI_COMM_WORLD, 4, ierr)
    end if

    ! Compare the computed solution against x = 1
    local_error = 0.0d0

    if (nrhs_loc > 0) then
        local_error = maxval(abs(b(1:mloc,1) - 1.0d0))
        if (.not. all(ieee_is_finite(b(1:mloc,1)))) local_error = huge(1.0d0)
    end if

    call MPI_Allreduce(local_error, global_error, 1, &
                       MPI_DOUBLE_PRECISION, MPI_MAX, &
                       MPI_COMM_WORLD, ierr)

    call MPI_Reduce(elapsed, max_elapsed, 1, &
                    MPI_DOUBLE_PRECISION, MPI_MAX, 0, &
                    MPI_COMM_WORLD, ierr)

    if (rank == 0) then
        print *, "========================================"
        print *, "ScaLAPACK PDGESV validation"
        print *, "Matrix size:        ", n
        print *, "Block size:         ", nb
        print *, "MPI ranks:          ", nprocs
        print *, "Maximum error:      ", global_error
        print *, "Elapsed time (s):   ", max_elapsed

        if (global_error < 1.0d-10) then
            print *, "RESULT: PASSED"
        else
            print *, "RESULT: FAILED"
        end if

        print *, "========================================"
    end if

    if (.not. (global_error < 1.0d-10)) then
        call MPI_Abort(MPI_COMM_WORLD, 5, ierr)
    end if

    deallocate(a, b, ipiv)

    call blacs_gridexit(ictxt)
    call MPI_Finalize(ierr)

end program test_scalapack
