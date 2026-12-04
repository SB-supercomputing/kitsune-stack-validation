#!/bin/bash
#SBATCH --job-name=stack-validation
#SBATCH --partition=sparky-short
#SBATCH --nodes=1
#SBATCH --ntasks-per-node=4
#SBATCH --cpus-per-task=8
#SBATCH --mem=4G
#SBATCH --time=00:15:00
#SBATCH --output=stack-validation-%j.out
set -eo pipefail
cd "$SLURM_SUBMIT_DIR"
module purge
module load stack/aocc-openmpi/2026.12
module list
set -u
run_dir="$PWD/results/$SLURM_JOB_ID"
mkdir -p "$run_dir"
failures=0
run_test() {
    local name=$1; shift
    echo "=== $name ==="
    if "$@" > "$run_dir/$name.log" 2>&1; then
        cat "$run_dir/$name.log"; echo "$name: PASS"
    else
        cat "$run_dir/$name.log"; echo "$name: FAIL"; failures=$((failures+1))
    fi
}
export OMP_NUM_THREADS=1 BLIS_NUM_THREADS=1
run_test fftw mpirun -np 4 --map-by core --bind-to core ./bin/test_fftw_mpi
export OMP_NUM_THREADS=8 BLIS_NUM_THREADS=8 OMP_PLACES=cores OMP_PROC_BIND=close
run_test scalapack mpirun -np 4 --map-by slot:PE=8 --bind-to core --report-bindings ./bin/test_scalapack
export OMP_NUM_THREADS=1 BLIS_NUM_THREADS=1
run_test hdf5 mpirun -np 4 --map-by core --bind-to core ./bin/test_hdf5_parallel "$run_dir/parallel.h5"
run_test netcdf mpirun -np 4 --map-by core --bind-to core ./bin/test_netcdf_parallel "$run_dir/parallel.nc"
run_test netcdf_fortran mpirun -np 1 --bind-to core ./bin/test_netcdf_fortran "$run_dir/fortran.nc"
echo "Failed tests: $failures / 5"
exit "$((failures != 0))"
