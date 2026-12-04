# Kitsune development stack validation

Initial target: `stack/aocc-openmpi/2026.12` (AOCC 6.0.0, Open MPI
5.0.10, AOCL 6.0.0, HDF5 2.2.0, NetCDF C 4.10.1).

## Build

On a Kitsune login node, after extracting the archive:

```bash
cd kitsune-stack-validation
module purge
module load stack/aocc-openmpi/2026.12
./build.sh
```

The build uses MPI compiler wrappers, `h5pcc`, `nc-config`, and `nf-config`.
It explicitly links the LP64 AOCL libraries from the external installation.
Set `AOCL_ROOT_OVERRIDE` to use a different compatible AOCL prefix.

Inspect the executable dependencies before running:

```bash
for exe in bin/test_*; do
    echo "=== $exe ==="
    ldd "$exe" | grep -Ei 'mpi|fftw|scalapack|blis|flame|hdf5|netcdf|omp|not found'
done
```

Check that all MPI libraries belong to the intended Spack Open MPI build,
that the correct AOCL libraries are selected, and that no libraries are missing.

## Run

Submit from the suite directory on GPFS:

```bash
sbatch validate.sbatch
```

The job requests one node, four MPI ranks, eight CPUs per rank, 4 GB RAM,
and 15 minutes in `sparky-short`. Change these resource requests if necessary.
Four tests use one thread (the Fortran test uses one process). The ScaLAPACK
run uses four ranks with eight threads per rank. Its binding is reported.

The Slurm output is `stack-validation-<jobid>.out`. Individual logs and
output datasets are retained in `results/<jobid>/`. All five tests are
attempted even if one fails. The job returns nonzero if any test fails.

## Tests

| Test | Acceptance criterion |
|---|---|
| MPI FFTW | Forward transform has the expected spectral peak; inverse recovers input, max error <= 1e-10 |
| ScaLAPACK | 8192 x 8192 PDGESV solve, block size 128, max solution error < 1e-10 |
| Parallel HDF5 | Collective write/read of rank-specific data, exact integer agreement and reported contiguous collective I/O |
| Parallel NetCDF | Collective NetCDF-4 write/read of rank-specific data, exact integer agreement |
| NetCDF Fortran | NetCDF-4 file write, reopen, read, exact integer agreement |

The HDF5 and NetCDF C tests have each rank read a different rank's data
(after closing and reopening the file). The NetCDF Fortran test is serial
and validates the Fortran module/API and linkage; it does not test parallel
Fortran I/O. The MPI FFTW test covers double precision only.

For the multithreaded ScaLAPACK test, configured thread counts and correct
numerical results do not prove that all eight threads were actually used.
Profile thread utilization separately if required. To compare the same
matrix with one thread per rank, rerun inside an allocation with:

```bash
export OMP_NUM_THREADS=1 BLIS_NUM_THREADS=1
mpirun -np 4 --map-by core --bind-to core ./bin/test_scalapack
```

The suite does not benchmark performance, directly test Parallel NetCDF
(PnetCDF), or validate inter-node communication. Repeat appropriate MPI
tests across two nodes once available.

## Reuse

Change the module in `validate.sbatch`, load that same module before
rebuilding, and adjust the AOCL prefix or linker flags to match the stack.
The launcher options here are specific to Open MPI. Do not reuse AOCL MPI
binaries across incompatible MPI implementations.

These programs have been prepared for Kitsune but have not been compiled
or executed against the target installation. Shell syntax was checked.
