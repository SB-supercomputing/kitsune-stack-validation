#!/bin/bash
set -euo pipefail
cd "$(dirname "$0")"
AOCL_ROOT=${AOCL_ROOT_OVERRIDE:-/mmfs/software/aocl/6.0.0/spack-prefixes/MT_LP64}
AOCL_LIB="$AOCL_ROOT/lib"
mkdir -p bin
set -x
mpicc -O2 -I"$AOCL_ROOT/include" test_fftw_mpi.c -L"$AOCL_LIB" -Wl,-rpath,"$AOCL_LIB" -lfftw3_mpi -lfftw3 -lm -o bin/test_fftw_mpi
mpifort -O2 -fopenmp test_scalapack.f90 -L"$AOCL_LIB" -Wl,-rpath,"$AOCL_LIB" -lscalapack -lflame -lblis-mt -laoclutils -o bin/test_scalapack
h5pcc -O2 test_hdf5_parallel.c -lm -o bin/test_hdf5_parallel
mpicc -O2 $(nc-config --cflags) test_netcdf_parallel.c $(nc-config --libs) -lm -o bin/test_netcdf_parallel
mpifort -O2 $(nf-config --fflags) test_netcdf_fortran.f90 $(nf-config --flibs) -o bin/test_netcdf_fortran
