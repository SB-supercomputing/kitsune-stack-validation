program test_netcdf_fortran
    use netcdf
    implicit none
    integer :: ncid, dimid, varid, i
    integer :: written(16), actual(16)
    character(len=1024) :: path
    path = 'fortran.nc'
    if (command_argument_count() > 0) call get_command_argument(1,path)
    written = [(i*i, i=1,16)]
    call check(nf90_create(trim(path),ior(nf90_clobber,nf90_netcdf4),ncid))
    call check(nf90_def_dim(ncid,'sample',16,dimid))
    call check(nf90_def_var(ncid,'values',nf90_int,(/dimid/),varid))
    call check(nf90_enddef(ncid))
    call check(nf90_put_var(ncid,varid,written))
    call check(nf90_close(ncid))
    call check(nf90_open(trim(path),nf90_nowrite,ncid))
    call check(nf90_inq_varid(ncid,'values',varid))
    actual = -1
    call check(nf90_get_var(ncid,varid,actual))
    call check(nf90_close(ncid))
    if (any(actual /= written)) then
        print *, 'NetCDF Fortran: RESULT: FAILED'
        stop 1
    end if
    print *, 'NetCDF Fortran: RESULT: PASSED'
contains
    subroutine check(status)
        integer, intent(in) :: status
        if (status /= nf90_noerr) then
            print *, trim(nf90_strerror(status))
            stop 1
        end if
    end subroutine
end program
